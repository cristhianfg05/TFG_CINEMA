extends CanvasLayer

const Pointer := preload("res://scripts/pointer_theme.gd")
const UI := preload("res://scripts/menu_ui.gd")
const SettingsPanel := preload("res://scripts/settings_panel.gd")

var _overlay: Control
var _buttons: VBoxContainer
var _resume: Button
var _settings_button: Button
var _settings: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Pointer.apply_menu_cursors()
	_build_ui()
	_overlay.hide()


func _input(event: InputEvent) -> void:
	if get_viewport().is_input_handled() or _settings.is_open() or _is_game_intro_active():
		return
	if event.is_action_pressed("pause") and not event.is_echo():
		for group in ["arcade_minigame", "arcade_usher_minigame", "upgrade_menu", "tool_shop_panel"]:
			var menu := get_tree().get_first_node_in_group(group)
			if menu and menu.has_method("is_open") and menu.is_open():
				return
		toggle_pause()
		get_viewport().set_input_as_handled()


func toggle_pause() -> void:
	if _is_game_intro_active():
		return
	var should_pause := not get_tree().paused
	if should_pause:
		var manager := get_tree().get_first_node_in_group("gameplay_manager")
		if manager and manager.has_method("set_vacuum_trigger_held"):
			manager.set_vacuum_trigger_held(false)
	get_tree().paused = should_pause
	_overlay.visible = should_pause
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if should_pause else Input.MOUSE_MODE_CAPTURED
	if should_pause:
		_buttons.show()
		_resume.grab_focus()


func is_open() -> bool:
	return _overlay != null and _overlay.visible


func _is_game_intro_active() -> bool:
	var intro = get_tree().get_first_node_in_group("game_intro")
	return bool(intro and intro.has_method("is_active") and intro.is_active())


func _build_ui() -> void:
	_overlay = Control.new()
	_overlay.name = "PauseOverlay"
	_overlay.theme = UI.theme()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.025, 0.04, 0.90)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	_buttons = VBoxContainer.new()
	_buttons.custom_minimum_size = Vector2(470, 0)
	_buttons.add_theme_constant_override("separation", 18)
	center.add_child(_buttons)
	var title := Label.new()
	title.text = "PAUSA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	_buttons.add_child(title)
	_resume = UI.button("Continuar", toggle_pause)
	_buttons.add_child(_resume)
	_settings_button = UI.button("Ajustes", _open_settings.bind("audio"))
	_buttons.add_child(_settings_button)
	_buttons.add_child(UI.button("Controles", _open_settings.bind("controls")))
	_buttons.add_child(UI.button("Volver al menú", _return_to_menu))
	_buttons.add_child(UI.button("Salir del juego", _exit_game))
	_settings = SettingsPanel.new()
	_overlay.add_child(_settings)
	_settings.closed.connect(func():
		_buttons.show()
		_settings_button.grab_focus()
	)


func _open_settings(section: String) -> void:
	_buttons.hide()
	_settings.open_menu(section)


func _flush_save() -> void:
	var manager := get_tree().get_first_node_in_group("gameplay_manager")
	if manager:
		manager._save_progress()


func _return_to_menu() -> void:
	_flush_save()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")


func _exit_game() -> void:
	_flush_save()
	get_tree().quit()