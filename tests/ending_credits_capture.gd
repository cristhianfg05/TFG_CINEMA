extends SceneTree

func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/credits_capture_settings.cfg")
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1600, 900)
	var scene := (load("res://scenes/ui/ending_credits.tscn") as PackedScene).instantiate() as PalaceEndingCredits
	root.add_child(scene)
	await process_frame
	await create_timer(1.0).timeout
	scene.set_process(false)
	var directory := "res://docs/pipeline/screenshots/ending_credits"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	for card in [0, 2, 3, 4, 5]:
		scene._show_card(card)
		scene._process(1.2)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(directory + "/card_%02d.png" % card)
	print("ENDING_CREDITS_CAPTURE_OK")
	scene.queue_free()
	var music := root.get_node_or_null("PalaceEndingMusic")
	if music: music.queue_free()
	await process_frame
	quit()
