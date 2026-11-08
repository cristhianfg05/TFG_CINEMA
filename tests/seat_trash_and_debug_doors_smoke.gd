extends SceneTree

const SAVE := "res://.godot/seat_trash_and_debug_doors_smoke.json"
var failures: Array[String] = []


func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	call_deferred("_run")


func expect(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		push_error(message)


func _run() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.get_node("GameplayManager")._trash_layout_seed = 5517
	root.add_child(main)
	for frame in 8: await physics_frame
	main.get_node("GameIntro").complete_immediately()
	var manager := main.get_node("GameplayManager") as GameplayManager
	var player := main.get_node("Player") as PlayerController
	var registry := manager.get_dense_registry()
	manager.set_physics_process(false)
	player.set_physics_process(false)
	player.set_process(false)
	registry.set_physics_process(false)

	await _test_doors(manager)
	await _test_generated_seat_trash(main, manager, player, registry)
	expect(manager.bag_volume >= 6, "Seat pickup checks did not finish")
	expect(player.collision_mask == 9, "Picking trash changed player movement collisions")

	# Keep the older shortcut and its broader effect covered separately.
	var all_content := _shortcut(KEY_F8)
	manager._input(all_content)
	expect(manager.remaining_trash == 0 and manager.owns_tool(&"vacuum"), "Ctrl+Shift+F8 stopped unlocking and cleaning")
	manager._save_dirty = false
	main.queue_free()
	for frame in 3: await process_frame
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
	PointerTheme._default_cursor = null
	PointerTheme._clickable_cursor = null
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	if failures.is_empty():
		print("SEAT_TRASH_AND_DEBUG_DOORS_SMOKE_OK")
		quit(0)
	else:
		print("SEAT_TRASH_AND_DEBUG_DOORS_SMOKE_FAILED: ", failures)
		quit(1)


func _shortcut(key: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	event.ctrl_pressed = true
	event.shift_pressed = true
	return event


func _test_doors(manager: GameplayManager) -> void:
	var doors := get_nodes_in_group("roller_shutter_door")
	expect(doors.size() >= 7, "Expected all cinema accesses in the shared door group")
	var event := _shortcut(KEY_F7)
	event.shift_pressed = false
	manager._input(event)
	for door in doors:
		expect(not door.is_open, "Ctrl+F7 opened a door without Shift")
	event.shift_pressed = true
	event.echo = true
	manager._input(event)
	for door in doors:
		expect(not door.is_open, "Repeated F7 triggered debug access")

	manager._save_progress()
	var before := FileAccess.get_file_as_string(SAVE)
	event.echo = false
	manager._input(event)
	manager.state_changed.emit()
	for door in doors:
		door.close_door()
		expect(door.is_open, "A progression refresh closed debug-open access: " + str(door.get_path()))
	manager._save_progress()
	expect(before == FileAccess.get_file_as_string(SAVE), "Opening doors changed persistent gameplay state")
	expect(manager.remaining_trash > 0 and not manager.is_hammer_unlocked(), "Doors shortcut cleaned rooms or unlocked the hammer")
	await create_timer(1.3).timeout
	for door in doors:
		expect(not door.is_animating() and door.collision_shape.disabled and door.door_panel.collision_layer == 0, "Open door still blocks passage: " + str(door.get_path()))
	var fresh := (load("res://scenes/gameplay/roller_shutter_door.tscn") as PackedScene).instantiate() as RollerShutterDoor
	root.add_child(fresh)
	expect(not fresh.is_open and not fresh._debug_keep_open, "Debug access leaked into a fresh door instance")
	fresh.queue_free()
	await process_frame
	print("DEBUG_DOORS_CHECKED ", doors.size())


func _test_generated_seat_trash(main: Node, manager: GameplayManager, player: PlayerController, registry: Node3D) -> void:
	var checked := {"room_01": 0, "room_02": 0}
	for seat in main.find_children("*", "StaticBody3D", true, false):
		if not is_instance_valid(seat) or not seat.has_meta("seat_variant") or String(seat.get_meta("seat_variant")) == "ButacaPlegada":
			continue
		for index in registry.nearby(seat.global_position + Vector3.UP * .65, .65):
			var entry: Dictionary = registry.entries[index]
			var room := String(entry.room)
			if not checked.has(room) or int(checked[room]) >= 3: continue
			var relative: Vector3 = entry.pos - seat.global_position
			if relative.y < .60 or relative.y > 1.05 or absf(relative.x) > .5 or absf(relative.z) > .45: continue
			var front := Vector3.BACK if room == "room_02" else Vector3.FORWARD
			var origin: Vector3 = seat.global_position + front * 1.25 + Vector3.UP * 1.65
			player.global_position = origin - Vector3.UP * 1.65
			registry._refresh_proxies()
			await physics_frame
			var bounds: AABB = registry.templates[String(entry.definition.id)].bounds
			var target: Vector3 = entry.pos + Basis.from_euler(entry.rot) * bounds.get_center()
			var ray := player.interaction_raycast
			ray.global_transform = Transform3D(Basis.looking_at(target - origin), origin)
			ray.force_raycast_update()
			var proxy: Node = registry.proxies.get(index)
			var selected := player.get_interaction_target() as Node
			# Another overlapping piece is also a legitimate visible pickup.
			if selected != proxy and selected != null and selected.is_in_group("trash_item"): continue
			expect(selected == proxy, "Seat hull blocked generated trash: " + String(entry.id))
			if selected != proxy: continue
			if room == "room_01" and int(checked[room]) == 0:
				await _test_wall_blocks_pickup(player, origin, target)
			var bag_before := manager.bag_volume
			manager._pickup_cooldown_remaining = 0.0
			selected.collect_interact(player)
			for frame in 20: await physics_frame
			expect(manager.is_world_trash_collected(String(entry.id)) and manager.bag_volume == bag_before + int(entry.definition.size_units), "Selected seat trash did not reach the bag")
			checked[room] = int(checked[room]) + 1
			break
		if int(checked.room_01) >= 3 and int(checked.room_02) >= 3: break
	for room in checked:
		expect(int(checked[room]) >= 3, "Insufficient generated cushion pickups checked in " + room)
	print("SEAT_TRASH_CHECKED ", JSON.stringify(checked))


func _test_wall_blocks_pickup(player: PlayerController, origin: Vector3, target: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(.75, .75, .10)
	collision.shape = shape
	wall.add_child(collision)
	root.add_child(wall)
	wall.global_transform = Transform3D(Basis.looking_at(target - origin), origin.lerp(target, .5))
	await physics_frame
	player.interaction_raycast.force_raycast_update()
	expect(player.get_interaction_target() == null, "Trash can be picked through a wall")
	wall.queue_free()
	await physics_frame
	player.interaction_raycast.force_raycast_update()
