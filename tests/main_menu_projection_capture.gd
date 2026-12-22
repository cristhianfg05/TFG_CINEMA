extends SceneTree

func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", "res://.godot/main_menu_projection_save.json")
	call_deferred("_capture")

func _capture() -> void:
	root.size = Vector2i(1600, 900)
	var menu := (load("res://scenes/main/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var err := image.save_png("res://.godot/main_menu_projection_preview.png")
	if err == OK:
		print("MAIN_MENU_PROJECTION_CAPTURE_OK")
	else:
		push_error("Could not capture main menu: %s" % error_string(err))
	menu.queue_free()
	await process_frame
	quit(0 if err == OK else 1)
