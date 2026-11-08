extends SceneTree

const SAVE := "res://.godot/settings_menu_smoke_save.json"
const PREFS := "res://.godot/settings_menu_smoke.cfg"
var failures: Array[String] = []


func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", PREFS)
	call_deferred("_run")


func _run() -> void:
	var settings := root.get_node("UserSettings")
	settings.values = settings.Catalog.DEFAULTS.duplicate()
	var sentinel := "existing single-slot progress"
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(sentinel)
	file.close()
	var menu := (load("res://scenes/main/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	_check(not menu._continue_button.disabled, "Continue is disabled despite an existing save")
	menu._start_new_game()
	_check(menu._overwrite_dialog.visible and FileAccess.get_file_as_string(SAVE) == sentinel, "New game overwrote the save before confirmation")
	menu._overwrite_dialog.canceled.emit()
	menu._overwrite_dialog.hide()
	_check(FileAccess.get_file_as_string(SAVE) == sentinel, "Cancel damaged the existing save")
	menu._open_settings("audio")
	var panel: Control = menu._settings
	panel._select_section("controls")
	_check(panel._controls_overlay.visible and not panel._frame.visible, "Controls PNG is not shown on its own screen")
	_check(panel._controls_overlay.get_node("ControlsImage").texture.get_width() == 1920, "Controls PNG is missing")
	panel._back_from_controls()
	_check(panel.is_open() and panel._section == "audio", "Controls did not return to the previous settings section")
	panel._widgets.effects.value = 0.5
	panel._widgets.effects.grab_focus()
	_send_key(KEY_RIGHT)
	await process_frame
	_check(is_equal_approx(settings.get_value("effects"), 0.51), "Keyboard adjustment must remain 1 percent with smooth mouse steps")
	panel._widgets.effects.value = 0.37
	var bus := AudioServer.get_bus_index("SFX")
	_check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(bus)), 0.37), "Effects slider does not change the real SFX bus")
	settings.set_value("master", 0.0)
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "Zero master volume is not silent")
	settings.set_value("master", 1.0)
	settings.set_value("fov", 91.0)
	settings.set_value("sensitivity", 0.2)
	settings.set_value("invert_y", true)
	settings.set_value("camera_bob", 0.0)
	settings.set_value("brightness", 1.2)
	settings.set_value("fps_limit", 120)
	_check(Engine.max_fps == 120, "FPS cap was not applied")
	settings.set_value("sensitivity", NAN)
	_check(is_finite(settings.get_value("sensitivity")), "Invalid configuration made mouse sensitivity unusable")
	settings.set_value("sensitivity", 0.2)
	var accepted_mode: int = settings.get_value("window_mode")
	var accepted_resolution: Vector2i = settings.get_value("resolution")
	panel._select_section("display")
	settings.preview_display(2, Vector2i(960, 540))
	_check(panel._display_dialog.visible and settings.display_preview_active(), "Display changes did not request confirmation")
	settings.set_value("music", 0.4)
	# Saving is coalesced while dragging, even when the game is paused.
	paused = true
	await create_timer(0.4, true).timeout
	var config := ConfigFile.new()
	config.load(PREFS)
	_check(config.get_value("preferences", "window_mode") == accepted_mode, "Unconfirmed display mode was persisted")
	_check(is_equal_approx(config.get_value("preferences", "music"), 0.4), "Slider changes were not saved while paused")
	settings._confirmation_timer.start(0.05)
	await create_timer(0.15, true).timeout
	paused = false
	_check(not settings.display_preview_active() and not panel._display_dialog.visible, "Display timeout did not work while paused")
	_check(settings.get_value("window_mode") == accepted_mode and settings.get_value("resolution") == accepted_resolution, "Display timeout did not restore accepted settings")
	settings.preview_display(1, Vector2i(1280, 720))
	settings.confirm_display()
	config.load(PREFS)
	_check(config.get_value("preferences", "window_mode") == 1, "Confirmed display mode was not saved")
	settings.values = settings.Catalog.DEFAULTS.duplicate()
	settings._load_preferences()
	_check(is_equal_approx(settings.get_value("music"), 0.4) and is_equal_approx(settings.get_value("fov"), 91.0), "Preferences did not survive reload")
	panel.close_menu()
	menu._confirm_new_game()
	for frame in 4:
		await process_frame
	var main := current_scene
	var manager := main.get_node("GameplayManager") as GameplayManager
	var player := main.get_node("Player") as PlayerController
	_check(not manager.loaded_save, "Confirmed new game loaded the old slot")
	_check(is_equal_approx(player.camera.fov, 91.0) and is_equal_approx(player.mouse_sensitivity, 0.2), "Camera settings did not carry into the game")
	_check(is_zero_approx(player._camera_bob_strength), "Camera motion cannot be disabled")
	player.head.rotation.x = 0.0
	player._apply_mouse_look(Vector2(0, 10))
	_check(player.head.rotation.x > 0.0, "Invert Y did not reverse actual camera input")
	settings.set_value("invert_y", false)
	player.head.rotation.x = 0.0
	player._apply_mouse_look(Vector2(0, 10))
	_check(player.head.rotation.x < 0.0, "Normal Y input is reversed")
	var environment: Environment = main.get_node("WorldEnvironment").environment
	_check(environment.adjustment_enabled and is_equal_approx(environment.adjustment_brightness, 1.2), "Brightness does not affect the real 3D environment")
	var pause := main.get_node("PauseMenu")
	pause.toggle_pause()
	_check(paused and pause.is_open(), "Escape menu does not pause gameplay")
	pause._open_settings("camera")
	panel = pause._settings
	panel._widgets.sensitivity.grab_focus()
	var before := root.gui_get_focus_owner()
	_send_key(KEY_TAB)
	await process_frame
	_check(root.gui_get_focus_owner() != before and not main.get_node("UpgradeMenu").is_open(), "Tab is consumed by the archive instead of moving menu focus")
	_send_key(KEY_ESCAPE)
	await process_frame
	_check(not panel.is_open() and paused and pause.is_open(), "Escape should return from settings to the paused menu")
	pause._open_settings("controls")
	_send_key(KEY_ESCAPE)
	await process_frame
	_check(not panel.is_open() and paused, "Direct controls access did not return to pause")
	_send_key(KEY_ESCAPE)
	await process_frame
	_check(not paused and not pause.is_open(), "Escape should resume from the paused menu")
	settings.flush_pending()
	main.queue_free()
	current_scene = null
	for frame in 3:
		await process_frame
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
	PointerTheme._default_cursor = null
	PointerTheme._clickable_cursor = null
	for path in [SAVE, PREFS]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("SETTINGS_MENU_SMOKE_OK" if failures.is_empty() else "SETTINGS_MENU_SMOKE_FAILED: " + str(failures))
	quit(0 if failures.is_empty() else 1)


func _send_key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)
