extends SceneTree

func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH","res://.godot/exterior_capture_%s.json" % Time.get_ticks_usec())
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH","res://.godot/exterior_capture_settings.cfg")
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1600,900)
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await physics_frame
	main.get_node("GameIntro").complete_immediately()
	main.get_node("Player").set_physics_process(false)
	main.get_node("GameplayHUD").set_gameplay_hud_visible(false)
	main.get_node("RecordingDirector").set_process(false)
	main.get_node("CinemaExpansionBlockout/LobbyMainEntranceShutter").open_door()
	var camera := Camera3D.new()
	main.add_child(camera)
	camera.fov = 68
	camera.current = true
	await create_timer(1.5).timeout
	main.get_node("GameIntro/RecordingCanvas").visible = false
	main.get_node("GameIntro")._recording_state = &"idle"
	main.get_node("GameIntro")._typing_player.stop()
	main.get_node("GameIntro")._cassette_player.stop()
	var directory := "res://.godot/palace_night"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var views := [
		["archive",Vector3(-13.65,1.65,18.55),Vector3(-18.8,1.82,18.68)],
		["switches",Vector3(-15.5,1.65,20.0),Vector3(-15.5,2.1,24.5)],
		["seats",Vector3(16.7,2.8,33.2),Vector3(19,1,44)],
		["aisle",Vector3(27.9,3.35,7.7),Vector3(27.9,1,-7)],
		["01_facade",Vector3(14.75,1.75,-24.0),Vector3(14.75,3.7,-15.4)],
		["02_street",Vector3(14.5,1.75,-18.3),Vector3(-12,2.5,-31.5)],
		["03_inside_exit",Vector3(14.75,1.65,-12.0),Vector3(14.75,1.65,-25)],
		["04_clara_note",Vector3(16.85,1.6,-17.6),Vector3(16.85,1.45,-15.35)],
		["05_final",Vector3(14.75,1.65,-20.0),Vector3(14.75,4.1,-15.4)],
		["06_palace",Vector3(14.75,1.65,-20.0),Vector3(14.75,4.1,-15.4)],
	]
	for view in views:
		if view[0] == "05_final":
			# The final reverse shot follows collection of the last note.
			main.get_node("GameplayManager").debug_unlock_and_clean_all()
		if view[0] == "06_palace":
			main.get_node("PalaceExterior").palace_sign.set_lit(true)
		camera.look_at_from_position(view[1],view[2])
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(directory+"/"+view[0]+".png")
		print(view[0], " draw calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	print("PALACE_EXTERIOR_CAPTURE_OK")
	main.queue_free()
	for i in 4: await process_frame
	Input.set_custom_mouse_cursor(null,Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null,Input.CURSOR_POINTING_HAND)
	PointerTheme._default_cursor = null
	PointerTheme._clickable_cursor = null
	quit()
