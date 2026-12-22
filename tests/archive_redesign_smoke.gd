extends SceneTree

const SAVE := "res://.godot/archive_redesign_smoke_save.json"
var failures: Array[String] = []
var capture := false


func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/archive_redesign_smoke.cfg")
	capture = "--capture" in OS.get_cmdline_user_args()
	call_deferred("_run")


func _run() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	root.content_scale_size = Vector2i(1920, 1080)
	root.size = Vector2i(1920, 1080)
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	await physics_frame
	main.get_node("GameIntro").complete_immediately()
	var manager := main.get_node("GameplayManager") as GameplayManager
	var menu := main.get_node("UpgradeMenu") as UpgradeMenu
	manager.coins = 5000
	menu.open_menu()
	await _settle()
	_check(menu._is_category_locked(&"broom") and menu._is_category_locked(&"vacuum"), "Tools were revealed before purchase")
	_check(menu._section_bar.get_child(2).disabled and menu._section_bar.get_child(3).disabled, "Undiscovered archive tabs were revealed")
	var branch := UpgradeCatalog.get_branch(&"quick_hands")
	var balance := manager.coins
	menu._select_level(&"quick_hands", 3)
	_check(menu._buy_button.disabled and menu._detail_cost.text == manager.format_money(int(branch.costs[2])), "Future preview did not show its actual price")
	_check(menu._detail_description.text.contains("0,5 s  →  0,4 s"), "Future preview showed the next purchasable level instead")
	menu._purchase_selected()
	_check(manager.coins == balance and manager.get_upgrade_level(&"quick_hands") == 0, "Previewing a future level allowed a different purchase")
	menu._select_level(&"quick_hands", 1)
	_check(not menu._buy_button.disabled, "Available next level cannot be purchased")
	menu._purchase_selected()
	_check(manager.get_upgrade_level(&"quick_hands") == 1 and manager.coins == balance - int(branch.costs[0]), "Purchase changed the cost or skipped a level")
	_check(menu._selected_level == 1 and menu._buy_button.disabled and menu._buy_button.text == "ADQUIRIDA", "Purchased level did not stay selected")
	menu._select_branch(&"quick_hands")
	_check(menu._selected_level == 2, "Selecting a branch did not select its next level")
	manager.coins = 0
	menu._refresh()
	_check(menu._buy_button.disabled and menu._detail_status.text.begins_with("TE FALTAN"), "Insufficient balance is not explained")
	manager.coins = 5000
	manager.purchased_tools["broom"] = true
	manager.purchased_tools["vacuum"] = true
	menu._refresh()
	var tree_id := menu._tree.get_instance_id()
	await _capture("abilities")
	menu._select_category(&"vacuum")
	await _capture("vacuum")
	menu._select_category(&"broom")
	_check(menu._tree.get_child_count() == 2, "Broom must have exactly two branches")
	_check(menu._load_icon("broom_speed") != menu._load_icon("broom_width"), "Broom branches share the same icon")
	await _capture("broom")
	menu._select_level(&"broom_speed", 1)
	menu._purchase_selected()
	menu._purchase_selected()
	_check(manager.get_upgrade_level(&"broom_speed") == 1, "Repeated purchase advanced the selected level")
	menu._select_level(&"broom_speed", 2)
	menu._purchase_selected()
	_check(manager.get_upgrade_level(&"broom_speed") == 2 and menu._buy_button.disabled and menu._detail_status.text == "RAMA COMPLETADA", "Completed broom branch remains purchasable")
	menu._select_category(&"collection")
	_check(menu._tree.get_instance_id() == tree_id, "Switching categories rebuilt cached rows")
	manager.collect_collectible("capitan_orbita")
	manager.collect_document("Doc1")
	manager.discover_recording("03")
	menu._hide_discovery_notification()
	for section in [&"objectives", &"collectibles", &"documents", &"recordings"]:
		menu._select_primary_section(section)
		await _capture(String(section))
		_check(menu._frame.get_global_rect().end.y < menu._menu_shell.get_node("TabHint").get_global_rect().position.y, "Footer overlaps " + String(section))
	_check(menu._collectibles_view.get_card_count() == manager.get_total_collectible_count(), "Archive omits collectible cards")
	_check(not menu._recordings_view.get_node("RecordingsHeader").text.contains("/"), "Hidden recording total was exposed")
	for resolution in [Vector2i(960, 540), Vector2i(1280, 960)]:
		root.content_scale_size = resolution
		root.size = resolution
		menu._select_primary_section(&"abilities")
		await _capture("abilities_%dx%d" % [resolution.x, resolution.y])
		var footer: Control = menu._menu_shell.get_node("TabHint")
		_check(Rect2(Vector2.ZERO, Vector2(resolution)).encloses(footer.get_global_rect()), "Footer is outside viewport after resize")
		var hud := get_first_node_in_group("gameplay_hud")
		_check(not hud._coin_canvas.visible and not hud.is_gameplay_hud_visible(), "Gameplay HUD was shown over the resized archive")
		menu._select_primary_section(&"collectibles")
		await _capture("collectibles_%dx%d" % [resolution.x, resolution.y])
	var escape := InputEventAction.new()
	escape.action = &"pause"
	escape.pressed = true
	root.push_input(escape, true)
	await process_frame
	_check(not menu.is_open() and not paused, "Escape did not close archive and resume")
	menu.open_menu(&"abilities")
	var tab := InputEventAction.new()
	tab.action = &"upgrade_menu"
	tab.pressed = true
	root.push_input(tab, true)
	await process_frame
	_check(not menu.is_open(), "Tab did not close the menu")
	main.queue_free()
	current_scene = null
	for frame in 3:
		await process_frame
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
	PointerTheme._default_cursor = null
	PointerTheme._clickable_cursor = null
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("ARCHIVE_REDESIGN_SMOKE_OK" if failures.is_empty() else "ARCHIVE_REDESIGN_SMOKE_FAILED: " + str(failures))
	quit(0 if failures.is_empty() else 1)


func _settle() -> void:
	for frame in 26 if capture else 5:
		await process_frame


func _capture(name: String) -> void:
	await _settle()
	if capture and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/archive_%s.png" % name)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)
