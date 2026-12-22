extends SceneTree

# Independent rendered benchmark. Example:
# godot --path . --rendering-method forward_plus --rendering-driver vulkan --script res://tests/pec4_performance_profile.gd -- 1280 720 8 2
const SEED := 5517
const ROUTES := [
	{"id":"sala_1", "room":&"room_01", "start":Vector2(0, 9), "end":Vector2(0, -9), "direction":Vector3.FORWARD},
	{"id":"sala_2", "room":&"room_02", "start":Vector2(16.7, 33), "end":Vector2(16.7, 50), "direction":Vector3.BACK},
	{"id":"sala_3", "room":&"room_03", "start":Vector2(-13.775, 33), "end":Vector2(-13.775, 50), "direction":Vector3.BACK},
	{"id":"sala_4", "room":&"room_04", "start":Vector2(27.9, 6), "end":Vector2(27.9, -23), "direction":Vector3.FORWARD},
	{"id":"vestibulo", "room":&"lobby", "start":Vector2(14.75, -9), "end":Vector2(14.75, 15), "direction":Vector3.BACK},
	{"id":"exterior", "room":&"palace_exterior", "start":Vector2(12.9, -19.0), "end":Vector2(17, -19.0), "direction":Vector3.BACK},
]

var _resolution := Vector2i(1280, 720)
var _duration := 8.0
var _repetitions := 2
var _vacuum_followup := false
var _tag := ""
var _main: Node3D
var _player: PlayerController
var _manager: GameplayManager
var _registry: Node
var _output: FileAccess
var _metadata: Dictionary
var _sample_times: Array[Dictionary] = []
var _paths: Dictionary = {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 2:
		_resolution = Vector2i(int(args[0]), int(args[1]))
	if args.size() >= 3:
		_duration = float(args[2])
	if args.size() >= 4:
		_repetitions = int(args[3])
	_tag = "pec4_perf_%dx%d" % [_resolution.x, _resolution.y]
	if args.size() >= 5 and args[4] == "vacuum_followup":
		_vacuum_followup = true
		_tag += "_vacuum_followup"
	var isolated := "%s_%d" % [_tag, Time.get_ticks_usec()]
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", "res://.godot/%s.json" % isolated)
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/%s.cfg" % isolated)
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A rendered viewport is required.")
		quit(1)
		return
	var settings := root.get_node("UserSettings")
	settings.set_value("vsync", false)
	settings.set_value("fps_limit", 0)
	root.size = _resolution
	root.scaling_3d_scale = 1.0
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var load_begin := Time.get_ticks_usec()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_manager = _main.get_node("GameplayManager") as GameplayManager
	_manager._trash_layout_seed = SEED
	root.add_child(_main)
	for i in 8:
		await physics_frame
	var intro = _main.get_node("GameIntro")
	intro.complete_immediately()
	intro._recording_canvas.hide()
	intro._recording_state = &"idle"
	intro._cassette_player.stop()
	intro._typing_player.stop()
	_main.get_node("RecordingDirector").set_process(false)
	_player = _main.get_node("Player") as PlayerController
	# Manual pose control keeps the exact same camera route in each run.
	# Gameplay manager, HUD, streaming, physical objects and renderer stay active.
	_player.set_physics_process(false)
	_player.velocity = Vector3.ZERO
	physics_frame.connect(_player._update_interaction)
	_registry = _manager.get_dense_registry()
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for i in 12:
		await RenderingServer.frame_post_draw
	var frame_image := root.get_texture().get_image()
	var actual_size := frame_image.get_size()
	print("PEC4_INITIAL_RENDER_SIZE ", actual_size)
	if actual_size != _resolution:
		root.content_scale_size = _resolution
		root.size = _resolution
		for i in 12:
			await RenderingServer.frame_post_draw
		frame_image = root.get_texture().get_image()
		actual_size = frame_image.get_size()
	_metadata = {
		"project_version": ProjectSettings.get_setting("application/config/version"),
		"godot": Engine.get_version_info().string,
		"date": Time.get_datetime_string_from_system(),
		"os": OS.get_name(),
		"cpu": OS.get_processor_name(),
		"threads": OS.get_processor_count(),
		"memory": OS.get_memory_info(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"gpu_api": RenderingServer.get_video_adapter_api_version(),
		"method": RenderingServer.get_current_rendering_method(),
		"driver": RenderingServer.get_current_rendering_driver_name(),
		"window": [root.size.x, root.size.y],
		"viewport_texture": [root.get_texture().get_width(), root.get_texture().get_height()],
		"render_image": [actual_size.x, actual_size.y],
		"content_scale_size": [root.content_scale_size.x, root.content_scale_size.y],
		"display_size": [DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y],
		"scale_3d": root.scaling_3d_scale,
		"vsync": DisplayServer.window_get_vsync_mode(),
		"fps_limit": Engine.max_fps,
		"msaa_3d": root.msaa_3d,
		"trash_count": _registry.entries.size(),
		"seed": _manager._trash_layout_seed,
		"warmup_seconds": 3.0,
		"sample_seconds": _duration,
		"repetitions": _repetitions,
		"ready_ms": (Time.get_ticks_usec() - load_begin) / 1000.0,
	}
	print("PEC4_PERF_METADATA ", JSON.stringify(_metadata))
	if actual_size != _resolution:
		push_error("Resolution mismatch: expected %s, rendered %s" % [_resolution, actual_size])
		_main.queue_free()
		quit(2)
		return
	_output = FileAccess.open("res://.godot/%s.csv" % _tag, FileAccess.WRITE)
	_output.store_line("scenario,run,elapsed_s,frame_ms,physics_ms,gpu_ms,draw_calls,primitives,active_bodies,static_memory_mib")
	if not _vacuum_followup:
		for route in ROUTES:
			_build_route(route)
		for run_index in _repetitions:
			var order := range(ROUTES.size())
			if run_index % 2:
				order.reverse()
			for route_index in order:
				var route: Dictionary = ROUTES[route_index]
				await _sample(route, run_index + 1)

	# Exercise moving objects and genuine vacuum capture on a fresh dirty aisle.
	# The interaction is measured once, after the comparable traversal samples.
	var vacuum_route: Dictionary = ROUTES[3].duplicate()
	vacuum_route.id = "aspiradora_sala_4"
	vacuum_route.start = Vector2(27.9, 4)
	vacuum_route.end = Vector2(27.9, -19)
	_build_route(vacuum_route)
	_manager.purchased_tools["vacuum"] = true
	_manager.upgrade_levels["vacuum_reach"] = 4
	_manager.upgrade_levels["vacuum_battery"] = 4
	_manager.upgrade_levels["multi_pickup"] = 4
	_manager.upgrade_levels["quick_hands"] = 5
	_manager.upgrade_levels["reinforced_bag"] = 5
	_manager._apply_upgrades()
	_manager._vacuum_charge = _manager.vacuum_battery
	_manager.equip_tool(&"vacuum")
	await _sample(vacuum_route, 1, true)
	if _vacuum_followup:
		# Compare the first activation with another activation in the same
		# session, on an adjacent stretch with uncollected trash.
		var second_route := vacuum_route.duplicate()
		second_route.id = "aspiradora_segunda_activacion"
		second_route.start = Vector2(20.2, 4)
		second_route.end = Vector2(20.2, -19)
		_build_route(second_route)
		_manager.bag_contents.clear()
		_manager.bag_volume = 0
		_manager._pending_base_value = 0
		_manager._vacuum_charge = _manager.vacuum_battery
		await _sample(second_route, 1, true)
	_output.close()
	var meta := FileAccess.open("res://.godot/%s.json" % _tag, FileAccess.WRITE)
	meta.store_string(JSON.stringify({"conditions":_metadata, "samples":_sample_times}, "\t"))
	meta.close()
	print("PEC4_PERF_COMPLETE ", _tag)
	physics_frame.disconnect(_player._update_interaction)
	_main.queue_free()
	for i in 4:
		await process_frame
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
	PointerTheme._default_cursor = null
	PointerTheme._clickable_cursor = null
	quit(0)


func _build_route(route: Dictionary) -> void:
	var points := PackedVector3Array()
	var space := _main.get_world_3d().direct_space_state
	for i in 101:
		var xz: Vector2 = route.start.lerp(route.end, float(i) / 100.0)
		var ray := PhysicsRayQueryParameters3D.create(Vector3(xz.x, 3.0, xz.y), Vector3(xz.x, -1.0, xz.y), 1)
		ray.exclude = [_player.get_rid()]
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			push_error("Missing floor on route %s at %s" % [route.id, str(xz)])
		var y: float = float(hit.position.y) if not hit.is_empty() else 0.0
		points.append(Vector3(xz.x, y + 0.035, xz.y))
	_paths[route.id] = points


func _pose(route: Dictionary, progress: float, cleaning: bool) -> void:
	var points: PackedVector3Array = _paths[route.id]
	var offset := clampf(progress, 0.0, 1.0) * (points.size() - 1)
	var index := floori(offset)
	var at := points[index].lerp(points[mini(index + 1, points.size() - 1)], offset - index)
	_player.global_position = at
	var heading := (route.direction as Vector3).rotated(Vector3.UP, sin(progress * TAU) * (0.25 if cleaning else 0.38))
	_player.look_at(at + heading)
	var angle := -0.55 if cleaning else (-0.08 if route.id == "exterior" else -0.20)
	_player.head.rotation.x = angle
	_player.reset_camera_interpolation()


func _sample(route: Dictionary, repetition: int, cleaning := false) -> void:
	var exterior := _main.get_node("PalaceExterior")
	var outdoors: bool = route.room == &"palace_exterior"
	exterior._set_weather(1.0 if outdoors else 0.0)
	exterior.palace_sign.set_lit(outdoors)
	_player.set_current_room_id(route.room)
	_pose(route, 0.0, cleaning)
	var warm_start := Time.get_ticks_usec()
	while float(Time.get_ticks_usec() - warm_start) / 1000000.0 < 3.0:
		await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	if shot.get_size() != _resolution:
		push_error("Render resolution changed during %s" % route.id)
	if repetition == 1:
		shot.resize(800, 450, Image.INTERPOLATE_LANCZOS)
		shot.save_jpg("res://.godot/%s_%s.jpg" % [_tag, route.id], 0.92)
	await RenderingServer.frame_post_draw
	var before := int(_manager.room_trash_remaining.room_04)
	if cleaning:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_manager.set_vacuum_trigger_held(true)
	var start := Time.get_ticks_usec()
	var previous := start
	var frame_count := 0
	var peak_bodies := 0
	var times: Array[float] = []
	var rows := PackedStringArray()
	while true:
		var progress := float(previous - start) / 1000000.0 / _duration
		_pose(route, progress, cleaning)
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var elapsed := float(now - start) / 1000000.0
		var dt_ms := float(now - previous) / 1000.0
		previous = now
		frame_count += 1
		times.append(dt_ms)
		var bodies := int(_registry.bodies.size())
		peak_bodies = maxi(peak_bodies, bodies)
		rows.append("%s,%d,%.6f,%.6f,%.6f,%.6f,%d,%d,%d,%.4f" % [
			route.id, repetition, elapsed, dt_ms,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), bodies,
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		])
		if elapsed >= _duration:
			var data := {
				"scenario":route.id, "run":repetition, "seconds":elapsed,
				"frames":frame_count, "fps":float(frame_count)/elapsed,
				"peak_bodies":peak_bodies,
				"collected":before - int(_manager.room_trash_remaining.room_04) if cleaning else 0,
			}
			times.sort()
			data.p50_ms = times[int((times.size() - 1) * 0.5)]
			data.p95_ms = times[ceili(times.size() * 0.95) - 1]
			data.max_ms = times.back()
			_sample_times.append(data)
			_output.store_string("\n".join(rows) + "\n")
			_output.flush()
			print("PEC4_PERF_SAMPLE ", JSON.stringify(data))
			break
	if cleaning:
		_manager.set_vacuum_trigger_held(false)
