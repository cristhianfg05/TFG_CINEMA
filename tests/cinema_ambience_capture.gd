extends SceneTree

var failures: Array[String] = []

# Capture the same views before and after the ceiling lights come on.
func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", "res://.godot/ambience_%s.json" % Time.get_ticks_usec())
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/ambience_settings.cfg")
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await physics_frame
	main.get_node("GameIntro").complete_immediately()
	main.get_node("GameIntro").hide()
	main.get_node("GameIntro")._recording_canvas.hide()
	main.get_node("RecordingDirector").set_process(false)
	main.get_node("GameplayHUD").set_gameplay_hud_visible(false)
	for frame in 4:
		await physics_frame
	_check_office(main)
	if DisplayServer.get_name() == "headless":
		main.queue_free()
		await process_frame
		quit(0 if failures.is_empty() else 1)
		return
	var camera := Camera3D.new()
	camera.fov = 72.0
	main.add_child(camera)
	camera.make_current()
	var views := [
		["romance", Vector3(16.7, 2.8, 33.2), Vector3(20, 3.05, 54)],
		["action", Vector3(-5, 2.8, 33.2), Vector3(-9, 3.05, 54)],
		["horror", Vector3(27.9, 3.35, 7.7), Vector3(27.9, 2.85, -22)],
	]
	for view in views:
		await _shot(main, camera, view[0] + "_off", view[1], view[2])
	for i in range(2, 5):
		var grid := main.get_node("Room0%dBlockout/CeilingPlafonGrid" % i)
		grid.activation_delay = 0.01
		grid.row_interval = 0.01
		main.get_node("GameplayManager").room_activated.emit(StringName("room_0%d" % i))
	await _shot(main, camera, "office", Vector3(-12.4, 1.65, 18.5), Vector3(-17.8, 1.65, 18.0))
	await _shot(main, camera, "switches", Vector3(-15.9, 1.65, 19.55), Vector3(-15.5, 1.75, 24.7))
	await _shot(main, camera, "desk", Vector3(-16.1, 1.65, 19.5), Vector3(-15.4, 1.65, 15.0))
	for view in views:
		await _shot(main, camera, view[0], view[1], view[2])
	await _shot(main, camera, "rear2", Vector3(22.0, 2.4, 36), Vector3(21, 3, 25))
	await _shot(main, camera, "rear3", Vector3(-9, 2.5, 35), Vector3(-9, 3, 25))
	await _shot(main, camera, "front4", Vector3(27.9, 1.7, -27), Vector3(27.9, 3.2, -39))
	await _shot(main, camera, "rear4", Vector3(27.9, 3.1, 0), Vector3(27.9, 3.45, 15))
	main.queue_free()
	for frame in 4:
		await process_frame
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
	PointerTheme._default_cursor = null
	PointerTheme._clickable_cursor = null
	quit(0 if failures.is_empty() else 1)


func _check_office(main: Node3D) -> void:
	var wing := main.get_node("LeftWingBlockout")
	var registry := (main.get_node("GameplayManager") as GameplayManager).get_dense_registry()
	var count := 0
	for item in registry.entries:
		if item.room != &"manager_office":
			continue
		count += 1
		var bounds: AABB = Transform3D(Basis.from_euler(item.rot), item.pos) * registry._template(item.definition).bounds
		for path in ["OfficeLocker", "OfficeSofa"]:
			var shape := wing.get_node(path).get_child(1) as CollisionShape3D
			var size := (shape.shape as BoxShape3D).size
			if bounds.intersects(shape.global_transform * AABB(-size * 0.5, size)):
				failures.append("Blocked litter " + item.id)
	if count != 40:
		failures.append("Unexpected office litter count")
	var views := {
		"HandVacuumDisplay/InteractionArea": Vector3(-14.6, 1.65, 17.68),
		"ManagerHammerPickup/InteractionBody": Vector3(-17.25, 1.65, 22.95),
	}
	for i in 4:
		views["ManagerLeverBox/Room0%dLever" % (i + 1)] = Vector3(-15.5, 1.65, 22.7)
	for path in views:
		var target := wing.get_node(path) as CollisionObject3D
		var shape := target.find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D
		var ray := PhysicsRayQueryParameters3D.create(views[path], shape.global_position, 3)
		ray.collide_with_areas = true
		var hit := main.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.get("collider") != target:
			failures.append("Obstructed interaction " + path)
	print("OFFICE_ACCESS_OK" if failures.is_empty() else str(failures))


func _shot(main: Node3D, camera: Camera3D, label: String, at: Vector3, target: Vector3) -> void:
	main.get_node("Player").global_position = at - Vector3.UP
	camera.global_position = at
	camera.look_at(target)
	await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png("res://.godot/ambience_" + label + ".png")
	if result != OK:
		failures.append(label)
	print("AMBIENCE ", label, " ", error_string(result))
