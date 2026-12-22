extends SceneTree

func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", "res://.godot/crt_preview_save.json")
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/crt_preview_settings.cfg")
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	create_timer(30.0).timeout.connect(func(): push_error("CRT preview timed out"); quit(1))
	root.add_child(main)
	await process_frame
	main.get_node("GameIntro").complete_immediately()
	var player := main.get_node("Player") as PlayerController
	player.set_physics_process(false)
	player.global_position = Vector3(-9.375, 1.3, 28.0)
	player.rotation.y = PI
	player.get_node("Head").rotation = Vector3.ZERO
	var manager := main.get_node("GameplayManager") as GameplayManager
	manager.purchased_tools["vacuum"] = true
	manager.equip_tool(&"vacuum")
	var crt := main.get_node("CinemaCRT") as CanvasLayer
	if "--baseline" in OS.get_cmdline_user_args():
		crt.free()
		await create_timer(3.0).timeout
		main.queue_free()
		await process_frame
		await process_frame
		print("CINEMA_CRT_BASELINE_OK")
		quit()
		return
	assert(crt.layer > main.get_node("GameplayHUD").layer)
	assert(crt.layer > 8) # Held-tool CanvasLayer.
	assert(crt.layer > main.get_node("GameplayHUD").get_node("CoinCanvas").layer)
	assert(crt.get_node("Glass").mouse_filter == Control.MOUSE_FILTER_IGNORE)
	await create_timer(3.0).timeout
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/crt_preview_on.png")
	var menu := main.get_node("UpgradeMenu") as UpgradeMenu
	var hud := main.get_node("GameplayHUD")
	manager.first_room_exit_seen = true
	menu.open_menu(&"abilities")
	await create_timer(0.5).timeout
	assert(crt.layer == 60)
	assert(not hud.is_gameplay_hud_visible())
	assert(not hud.get_node("CoinCanvas").visible)
	assert(not hud.get_node("ToolViewCanvas").visible)
	var target: Vector2 = menu._section_bar.get_child(1).get_global_rect().get_center()
	var screen_position := _content_to_screen(target)
	assert(crt.screen_to_content(screen_position).distance_to(target) < 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = screen_position
	root.push_input(motion, true)
	await process_frame
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = screen_position
		root.push_input(click, true)
		await process_frame
	assert(menu._section == &"objectives", "Curved archive button click missed")
	await create_timer(0.3).timeout
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/crt_preview_archive.png")
	for code in [KEY_F9, KEY_F10]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = true
		root.push_input(key, true)
	assert(crt.visible and crt.layer == 60)
	menu.open_menu(&"recordings")
	await process_frame
	assert(paused and crt.layer == 60)
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	root.push_input(tab, true)
	await process_frame
	assert(not menu.is_open() and not paused)
	assert(hud.is_gameplay_hud_visible())
	assert(hud.get_node("CoinCanvas").visible and hud.get_node("ToolViewCanvas").visible)
	print("CINEMA_CRT_PREVIEW_OK")
	main.queue_free()
	await process_frame
	await process_frame
	quit()

func _content_to_screen(position: Vector2) -> Vector2:
	var size := root.get_visible_rect().size
	var q := (position / size * 2.0 - Vector2.ONE) * 0.92
	var p := q
	for i in 12:
		p = Vector2(q.x / (1.0 + 0.055 * p.y * p.y), q.y / (1.0 + 0.055 * p.x * p.x))
	return (p + Vector2.ONE) * 0.5 * size
