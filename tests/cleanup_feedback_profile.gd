extends SceneTree

var manager: Node
var main: Node
var pipeline_monitors: Dictionary = {}

func _initialize() -> void:
	for key in ClassDB.class_get_integer_constant_list("RenderingServer"):
		if "PIPELINE_COMPILATIONS" in key:
			pipeline_monitors[key] = ClassDB.class_get_integer_constant("RenderingServer", key)
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", "res://.godot/cleanup_bug_profile_save.json")
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/cleanup_bug_profile.cfg")
	if FileAccess.file_exists("res://.godot/cleanup_bug_profile_save.json"):
		DirAccess.remove_absolute("res://.godot/cleanup_bug_profile_save.json")
	call_deferred("_run")

func _sample(label: String, action: Callable) -> void:
	var start := Time.get_ticks_usec()
	action.call()
	var cpu := (Time.get_ticks_usec()-start)/1000.0
	var spans: Array[float] = []
	for i in 45:
		var before := Time.get_ticks_usec()
		await process_frame
		var duration := (Time.get_ticks_usec()-before)/1000.0
		spans.append(duration)
		if duration > 40:
			print("SPIKE ",label," frame=",i," duration=",duration," save_task=",manager._save_task_id," process=",Performance.get_monitor(Performance.TIME_PROCESS)," physics=",Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
			for key in pipeline_monitors:
				print(key, "=",RenderingServer.get_rendering_info(pipeline_monitors[key]))
	spans.sort()
	print(label, " cpu_ms=",cpu," frame_p95_ms=",spans[42]," frame_max_ms=",spans[-1])

func _run() -> void:
	main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await create_timer(4.0).timeout
	main.get_node("GameIntro").complete_immediately()
	manager = main.get_node("GameplayManager")
	var player: Node3D = main.get_node("Player")
	player.rotation.y = 0.0
	player.get_node("Head").rotation.x = 0.0
	player.reset_camera_interpolation()
	await _sample("BASELINE",func():pass)
	await _sample("SAVE_ONLY",func():manager._save_progress())
	var document: Node = get_nodes_in_group("document_pickup")[0]
	await _sample("DOCUMENT_FOCUS",func(): document.set_focused(true))
	await _sample("DOCUMENT_PICKUP",func(): manager.collect_document(document.document_id,document))
	await _sample("DOCUMENT_SECOND",func(): manager.collect_document("Doc2"))
	manager.upgrade_levels["all_seeing_eye"] = 1
	manager._apply_upgrades()
	manager.state_changed.emit()
	await _sample("EYE_FIRST",func(): manager._activate_all_seeing_eye())
	if DisplayServer.get_name() != "headless":
		player.rotation.y = PI
		player.get_node("Head").rotation.x = -0.25
		player.reset_camera_interpolation()
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/cleanup_eye_profile.png")
	manager._all_seeing_active_remaining = 0.0
	manager._set_all_seeing_reveal(false)
	manager.ability_ready_at_unix.clear()
	await process_frame
	await _sample("EYE_SECOND",func(): manager._activate_all_seeing_eye())
	main.queue_free()
	current_scene = null
	for i in 4: await process_frame
	Input.set_custom_mouse_cursor(null,Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null,Input.CURSOR_POINTING_HAND)
	PointerTheme._default_cursor = null
	PointerTheme._clickable_cursor = null
	quit()
