extends SceneTree

const SAVE := "res://.godot/figure_held_save.json"
var failures: Array[String] = []
var player: PlayerController
var manager: GameplayManager
var intro: GameIntro


func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/figure_held.cfg")
	call_deferred("_run")


func _run() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	root.size = Vector2i(1280, 720)
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await create_timer(2.0).timeout
	player = main.get_node("Player")
	intro = main.get_node("GameIntro")
	manager = main.get_node("GameplayManager")
	intro.complete_immediately()
	while intro._recording_state != &"idle": intro._update_recording(60.0)
	player.set_physics_process(false)
	# Stage a real figure in front of a real pickup along the interaction ray.
	var ray := player.interaction_raycast
	ray.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 3.8, 0))
	await _frames("baseline", 60)
	for attempt in 3:
		if attempt == 1:
			# The fifth figure also has a commentary. Release during this one.
			for i in 3:
				var extra := get_first_node_in_group("collectible_pickup") as CollectiblePickup
				extra.interact(player)
		var figure := get_first_node_in_group("collectible_pickup") as CollectiblePickup
		figure.global_position = ray.global_position + Vector3(0, -0.39, -0.9)
		var trash := preload("res://scenes/gameplay/trash_item.tscn").instantiate() as RigidBody3D
		trash.set("definition", preload("res://resources/trash/can.tres"))
		main.add_child(trash)
		trash.freeze = true
		trash.gravity_scale = 0.0
		trash.linear_velocity = Vector3.ZERO
		trash.global_position = ray.global_position + Vector3(0, 0, -1.8)
		await physics_frame
		await physics_frame
		if attempt == 2:
			manager.upgrade_levels["quick_hands"] = 1
			var settings := root.get_node("UserSettings")
			_check(settings.rebind_control("collect_hand_secondary", KEY_F).is_empty(), "Could not assign F to pickup")
			_key(true, KEY_F)
			_check(Input.is_action_pressed("collect_hand_secondary") and not Input.is_action_pressed("collect_item"), "F should only engage the hand")
		else:
			_mouse(true)
		await physics_frame
		await physics_frame
		ray.force_raycast_update()
		_check(player.get_interaction_target() == figure, "Figure missing from ray")
		_key(true)
		await physics_frame
		var start := Time.get_ticks_usec()
		player._update_interaction()
		print("figure_", attempt, " callback_ms=", (Time.get_ticks_usec()-start)/1000.0)
		_key(false)
		_check(manager.is_collectible_found(figure.collectible_id), "E failed to collect figure")
		await _frames("pickup_%d" % attempt, 30, start)
		var bag := manager.bag_volume
		if attempt < 2:
			_check(intro._current_recording_id == ("09" if attempt == 0 else "10"), "Figure recording missing")
			if attempt == 1: _mouse(false)
			ray.force_raycast_update()
			player._update_interaction()
			_check(not trash.is_being_collected(), "Base hand consumed the resumed pickup before commentary ended")
			var last := Time.get_ticks_usec()
			var worst_ms := 0.0
			while intro._recording_state != &"idle":
				await process_frame
				var now := Time.get_ticks_usec()
				worst_ms = maxf(worst_ms, (now-last)/1000.0)
				last = now
			print("recording_", attempt, " max_ms=", worst_ms)
		ray.force_raycast_update()
		_check(player.get_interaction_target() == trash, "Trash missing from ray: %s vs %s, ray=%s trash=%s" % [ray.get_collider(), trash, ray.global_position, trash.global_position])
		physics_frame.connect(player._update_interaction)
		await _frames("after_%d" % attempt, 40)
		await create_timer(0.35).timeout
		physics_frame.disconnect(player._update_interaction)
		_check((manager.bag_volume > bag) == (attempt != 1), "Incorrect pickup after E in case %d" % attempt)
		if attempt == 2:
			_key(false, KEY_F)
			_check(not Input.is_action_pressed("collect_hand_secondary"), "F remained held after release")
			root.get_node("UserSettings").reset_section("controls")
		else:
			_mouse(false)
		if is_instance_valid(trash): trash.queue_free()
		await physics_frame
	main.queue_free()
	for i in 4: await process_frame
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
	PointerTheme._default_cursor = null
	PointerTheme._clickable_cursor = null
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("FIGURE_HELD_PICKUP_OK" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)


func _frames(label: String, count: int, start_usec: int = 0) -> void:
	var spans: Array[float] = []
	var last := start_usec if start_usec else Time.get_ticks_usec()
	for i in count:
		await process_frame
		var now := Time.get_ticks_usec()
		spans.append((now-last)/1000.0)
		last = now
	spans.sort()
	print(label, " p95_ms=", spans[ceili(0.95 * count)-1], " max_ms=", spans[-1])


func _mouse(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _key(pressed: bool, code: Key = KEY_E) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)
