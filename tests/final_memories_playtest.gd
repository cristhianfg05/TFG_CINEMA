extends Node3D

func _enter_tree() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", "res://.godot/final_memories_visual_save.json")
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/final_memories_visual_settings.cfg")

func _ready() -> void:
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await get_tree().process_frame
	main.get_node("GameIntro").complete_immediately()
	main.get_node("GameplayHUD").set_gameplay_hud_visible(false)
	main.get_node("CinemaCRT").visible = false
	main.get_node("Player").set_physics_process(false)
	var manager := main.get_node("GameplayManager") as GameplayManager
	manager.final_wall_open = true
	main.get_node("CinemaExpansionBlockout/FutureFinalRoomBrickBarrier")._restore_visual_state()
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 65
	camera.look_at_from_position(Vector3(33.9, 1.6, 20), Vector3(37.5, 1.35, 20))
	camera.current = true
	await get_tree().create_timer(2.0).timeout
	main.get_node("GameIntro/RecordingCanvas").visible = false
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/pipeline/screenshots/final_memories"))
	get_viewport().get_texture().get_image().save_png("res://docs/pipeline/screenshots/final_memories/01_niche.png")
	print("FINAL_MEMORIES_VISUAL_READY")
	await show_photo()

func show_photo(back := false) -> void:
	var main := get_node("Main")
	for definition in main.get_node("GameplayManager").get_collectible_definitions(false):
		main.get_node("GameplayManager").collect_collectible(String(definition.id))
	main.get_node("UpgradeMenu").open_menu(&"collectibles", "foto_primer_dia")
	await get_tree().process_frame
	await get_tree().process_frame
	var view := main.get_node("UpgradeMenu")._collectibles_view as CollectiblesView
	if back: view.get_large_model_pivot().rotation.y = PI
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://docs/pipeline/screenshots/final_memories/%s.png" % ("03_photo_back" if back else "02_photo_front"))
	if not back:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		view._on_large_preview_gui_input(press)
		var drag := InputEventMouseMotion.new()
		drag.relative = Vector2(PI / 0.012, 0)
		view._on_large_preview_gui_input(drag)
		press.pressed = false
		view._on_large_preview_gui_input(press)
		assert(is_equal_approx(view.get_large_model_pivot().rotation.y, PI))
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://docs/pipeline/screenshots/final_memories/03_photo_back.png")
		print("FINAL_MEMORIES_PHOTO_ROTATION_OK")
