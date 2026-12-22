extends SceneTree

const SAVE := "res://.godot/upgrade_selection_smoke_save.json"
var failures: Array[String] = []
var crt: CanvasLayer


func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/upgrade_selection_smoke.cfg")
	call_deferred("_run")


func _run() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	root.content_scale_size = Vector2i(1920,1080)
	root.size = Vector2i(1920,1080)
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await physics_frame
	main.get_node("GameIntro").complete_immediately()
	var manager := main.get_node("GameplayManager") as GameplayManager
	var menu := main.get_node("UpgradeMenu") as UpgradeMenu
	crt = main.get_node("CinemaCRT") as CanvasLayer
	manager.coins = 5000
	menu.open_menu(&"abilities")
	await create_timer(0.35).timeout

	var chosen := _level(menu,&"reinforced_bag",1)
	var other := _level(menu,&"quick_hands",2)
	var later := _level(menu,&"reinforced_bag",2)
	await _click(chosen)
	_check_selection(menu,&"reinforced_bag",1,"Clicked level was not selected")
	var title := menu._detail_title.text
	var cost := menu._detail_cost.text
	await _hover(_branch_info(menu,&"quick_hands"))
	await _hover(other)
	await _hover(later)
	await _hover(menu._buy_button)
	_check_selection(menu,&"reinforced_bag",1,"Moving the mouse changed the selected upgrade")
	_check(menu._detail_title.text == title and menu._detail_cost.text == cost,
		"Hover changed the detail panel")
	_check(not menu._buy_button.disabled and bool(chosen.get_meta("upgrade_selected",false))
		and not bool(other.get_meta("upgrade_selected",false)), "Purchase or selected border changed during hover")
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/pec4_upgrade_selection.png")

	var balance := manager.coins
	var branch := UpgradeCatalog.get_branch(&"reinforced_bag")
	await _click(menu._buy_button)
	_check(manager.get_upgrade_level(&"reinforced_bag") == 1
		and manager.get_upgrade_level(&"quick_hands") == 0
		and manager.coins == balance-int(branch.costs[0]),"Buy purchased an unintended level or branch")
	_check_selection(menu,&"reinforced_bag",1,"Purchase advanced the selection without a click")
	_check(menu._buy_button.disabled and menu._buy_button.text == "ADQUIRIDA",
		"Purchased level did not stay selected")

	# Clicking the already active tab and updating the balance must retain the
	# selected level. Keyboard focus may move but selection requires activation.
	await _click(menu._tab_bar.get_child(0) as Button)
	manager.state_changed.emit()
	await process_frame
	_check_selection(menu,&"reinforced_bag",1,"Same category or refresh reset the selection")
	later.grab_focus()
	await process_frame
	_check_selection(menu,&"reinforced_bag",1,"Keyboard focus alone selected a level")
	for pressed in [true,false]:
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		enter.pressed = pressed
		root.push_input(enter,true)
		await process_frame
	_check_selection(menu,&"reinforced_bag",2,"Keyboard activation no longer selects a level")
	_check(not menu._buy_button.disabled,"Next level became unavailable")
	await _click(_branch_info(menu,&"quick_hands"))
	_check_selection(menu,&"quick_hands",1,"Clicking a branch did not select its available level")

	# Check the same behavior on the two tool tabs, which are built lazily.
	manager.purchased_tools["vacuum"] = true
	manager.purchased_tools["broom"] = true
	menu._refresh()
	for category_index in [1,2]:
		await _click(menu._tab_bar.get_child(category_index) as Button)
		var branches := UpgradeCatalog.get_category_branches(UpgradeCatalog.CATEGORIES[category_index])
		var first := StringName(branches[0].id)
		var second := StringName(branches[1].id)
		await _click(_level(menu,second,1))
		await _hover(_level(menu,first,1))
		await _hover(_level(menu,second,2))
		_check_selection(menu,second,1,"Hover selected another upgrade in tool category")
		await _click(_level(menu,first,1))
		_check_selection(menu,first,1,"Click did not change the selected tool upgrade")

	menu.close_menu()
	manager._save_dirty = false
	main.queue_free()
	for frame in 3: await process_frame
	Input.set_custom_mouse_cursor(null,Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null,Input.CURSOR_POINTING_HAND)
	PointerTheme._default_cursor = null
	PointerTheme._clickable_cursor = null
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("UPGRADE_SELECTION_SMOKE_OK" if failures.is_empty() else "UPGRADE_SELECTION_SMOKE_FAILED")
	quit(0 if failures.is_empty() else 1)


func _level(menu: UpgradeMenu, branch: StringName, level: int) -> Button:
	return menu._branch_widgets[branch].levels[level-1].button as Button


func _branch_info(menu: UpgradeMenu, branch: StringName) -> Button:
	return menu._branch_widgets[branch].panel.get_child(0).get_child(1) as Button


func _check_selection(menu: UpgradeMenu, branch: StringName, level: int, message: String) -> void:
	_check(menu._selected_branch == branch and menu._selected_level == level,
		"%s (selected %s %d)" % [message,menu._selected_branch,menu._selected_level])


func _hover(button: Button) -> void:
	var position := _screen_position(button.get_global_rect().get_center())
	var event := InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	root.push_input(event,true)
	await process_frame


func _click(button: Button) -> void:
	await _hover(button)
	var position := _screen_position(button.get_global_rect().get_center())
	for pressed in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = position
		click.global_position = position
		root.push_input(click,true)
		await process_frame


func _screen_position(content: Vector2) -> Vector2:
	# The archive uses the curved CRT, which remaps screen mouse coordinates.
	var size := root.get_visible_rect().size
	var material := (crt.get_node("Glass") as ColorRect).material as ShaderMaterial
	var curvature: float = material.get_shader_parameter("curvature")
	var inset: float = material.get_shader_parameter("screen_inset")
	var q := (content/size*2.0-Vector2.ONE)*(1.0-2.0*inset)
	var p := q
	for i in 12:
		p = Vector2(q.x/(1.0+curvature*p.y*p.y),q.y/(1.0+curvature*p.x*p.x))
	return (p+Vector2.ONE)*0.5*size


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)
