extends SceneTree

const OUTPUT := "res://assets/pipeline/ui/main_menu/room_01_rear.png"

func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", "res://.godot/main_menu_capture_save.json")
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/main_menu_capture_settings.cfg")
	call_deferred("_capture")

func _capture() -> void:
	root.size = Vector2i(1600, 900)
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.get_node("GameIntro").complete_immediately()
	main.get_node("GameIntro/RecordingCanvas").visible = false
	main.get_node("GameplayHUD").set_gameplay_hud_visible(false)
	main.get_node("CinemaCRT").visible = false
	var player := main.get_node("Player") as PlayerController
	player.set_physics_process(false)
	player.global_position = Vector3(0.0, 1.2, 12.4)
	player.rotation = Vector3.ZERO
	player.get_node("Head").rotation = Vector3.ZERO
	player.reset_camera_interpolation()
	await create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var err := image.save_png(OUTPUT)
	if err == OK:
		print("MAIN_MENU_ROOM_01_CAPTURE_OK")
	else:
		push_error("Could not save menu still: %s" % error_string(err))
	main.queue_free()
	await process_frame
	quit(0 if err == OK else 1)
