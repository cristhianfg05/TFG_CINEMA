extends SceneTree

const SAVE := "res://.godot/interior_trash_recovery_save.json"
const Rules := preload("res://resources/upgrades/incremental_rules.gd")
var failures: Array[String] = []


func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/interior_trash_recovery_settings.cfg")
	call_deferred("_run")


func _run() -> void:
	var save := FileAccess.open(SAVE, FileAccess.WRITE)
	save.store_string(JSON.stringify({"version":16,"trash_layout_seed":1211,
		"trash_layout_revision":Rules.TRASH_LAYOUT_REVISION,
		"moved_trash":{"lobby:small:001":[11.2,-3000,23,0,0,0],
			"lobby:small:002":[14.75,0.5,-19,0,0,0],
			"lobby:small:003":[14.75,4.85,5,0,0,0],
			"lobby:small:004":[14.75,0.12,8,0,0,0]}}))
	save.close()
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(main)
	for frame in 5: await physics_frame
	var manager := main.get_node("GameplayManager") as GameplayManager
	var registry := manager.get_dense_registry()
	var player := main.get_node("Player") as PlayerController
	_check(registry.entries.size() == 6270, "Incorrect initial trash count")
	_check(registry._interior_regions.size() == 10, "Interior floor coverage is incomplete")

	# Check the actual physics surface across the former 28 cm gap,
	# including the two ends of the wall and the original door threshold.
	var space := main.get_world_3d().direct_space_state
	for z in [15.15, 15.5, 16.5, 17.5, 18.5, 19.5, 20.5, 22.0, 24.5, 24.8]:
		for x in [11.14, 11.23, 11.35]:
			var query := PhysicsRayQueryParameters3D.create(Vector3(x,0.06,z), Vector3(x,-0.3,z), 1)
			var hit := space.intersect_ray(query)
			_check(not hit.is_empty() and absf(float(hit.position.y)) < 0.015,
				"No floor over former lobby gap at %.2f, %.2f" % [x,z])
	for joint in [
		[Vector3(9,0,15),Vector3.BACK], [Vector3(9,0,25),Vector3.BACK],
		[Vector3(-8,0,25),Vector3.BACK], [Vector3(27.9,0,15),Vector3.BACK],
		[Vector3(-12,0,18.5),Vector3.RIGHT], [Vector3(11,0,18.5),Vector3.RIGHT],
		[Vector3(18.5,0,18.5),Vector3.RIGHT], [Vector3(36.9,0,20),Vector3.RIGHT],
	]:
		for offset in [-0.08, 0.0, 0.08]:
			var point: Vector3 = joint[0] + joint[1] * offset
			var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP*0.06, point - Vector3.UP*0.3, 1)
			var hit := space.intersect_ray(query)
			_check(not hit.is_empty() and absf(float(hit.position.y)) < 0.015,
				"No continuous floor at doorway %s" % point)
	_audit_perimeter(space, registry._interior_regions)

	# Every generated piece must start inside the real floor footprint.
	var lobby_indices: Array[int] = []
	for index in registry.entries.size():
		var entry: Dictionary = registry.entries[index]
		var bounds: AABB = registry._template(entry.definition).bounds
		_check(not registry._is_outside_interior(entry.pos,entry.rot,bounds),
			"Piece initially outside the cinema: " + String(entry.id))
		if entry.id in ["lobby:small:001","lobby:small:002","lobby:small:003"]:
			lobby_indices.append(index)
			_check(Vector3(entry.pos).is_equal_approx(entry.origin_pos)
				and Vector3(entry.rot).is_equal_approx(entry.origin_rot),
				"Invalid saved pose did not return to its original position")
			_check(not manager.moved_trash.has(entry.id), "Invalid moved pose was kept in the save")
		elif entry.id == "lobby:small:004":
			lobby_indices.append(index)
			_check(manager.moved_trash.has(entry.id) and not Vector3(entry.pos).is_equal_approx(entry.origin_pos),
				"Valid moved pose did not remain distinct from the original scatter")
	_check(lobby_indices.size() == 4, "Saved test pieces are missing")

	var totals: Dictionary = manager.room_trash_remaining.duplicate()
	var coins := manager.coins
	var bag := manager.bag_volume
	var escaped_positions := [
		Vector3(11.25,-5.0,23.0), Vector3(14.75,0.1,-19.0),
		Vector3(14.75,4.85,5.0), Vector3(14.75,-10.0,5.0),
	]
	for i in lobby_indices.size():
		var index := lobby_indices[i]
		var entry: Dictionary = registry.entries[index]
		player.global_position = Vector3(entry.pos) + Vector3.UP * 0.1
		registry._refresh_proxies()
		if not registry.proxies.has(index):
			_check(false, "Recovered piece has no interaction proxy")
			continue
		registry._wake(index, Vector3.ZERO)
		_check(registry.bodies.has(index), "Could not activate trash physics")
		if not registry.bodies.has(index): continue
		var body: RigidBody3D = registry.bodies[index].body
		body.global_position = escaped_positions[i]
		body.linear_velocity = Vector3.DOWN * 3.0
		await physics_frame
		await physics_frame
		_check(not registry.bodies.has(index), "Escaped body not retired")
		_check(entry.alive and not entry.reserved, "Escaped trash was removed or reserved")
		_check(Vector3(entry.pos).is_equal_approx(entry.origin_pos)
			and Vector3(entry.rot).is_equal_approx(entry.origin_rot),
			"Escaped trash did not recover its exact original pose")
		_check(not manager.moved_trash.has(entry.id), "Escaped position persisted")
		_check(registry.nearby(entry.origin_pos,0.25).has(index), "Recovered piece missing from spatial grid")
		_check(registry.proxies.has(index) and registry.proxies[index].collision_layer == 18,
			"Recovered piece cannot be interacted with")
	_check(manager.room_trash_remaining == totals and manager.coins == coins and manager.bag_volume == bag,
		"Recovery changed cleaning progress, bag or money")

	# Reproduce the final moments of an otherwise complete lobby and use the
	# normal animated pickup route to finish the room with the returned IDs.
	for index in registry.entries.size():
		var entry: Dictionary = registry.entries[index]
		if entry.room == &"lobby" and index not in lobby_indices:
			manager._collected_world_trash_ids[entry.id] = true
			registry.remove_entry(index)
	manager.register_room_trash(&"lobby", manager.room_trash_totals["lobby"], manager.room_trash_unit_totals["lobby"])
	_check(manager.room_trash_remaining["lobby"] == 4, "Incorrect last-residue setup")
	for index in lobby_indices:
		var entry: Dictionary = registry.entries[index]
		player.global_position = Vector3(entry.pos) + Vector3.UP * 0.1
		registry._refresh_proxies()
		if not registry.proxies.has(index):
			_check(false, "Recovered piece has no proxy for final pickup")
			continue
		manager._pickup_cooldown_remaining = 0.0
		_check(manager.request_collect(registry.proxies[index], player), "Recovered piece cannot be collected")
		for frame in 22: await physics_frame
		_check(manager.is_world_trash_collected(entry.id), "Recovered ID was not recorded as collected")
	_check(manager.is_room_fully_clean(&"lobby") and is_equal_approx(manager.get_room_clean_percent(&"lobby"), 100.0),
		"Recovered pieces did not allow 100 percent lobby completion")

	manager._save_dirty = false
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("INTERIOR_TRASH_RECOVERY_OK" if failures.is_empty() else "INTERIOR_TRASH_RECOVERY_FAILED")
	quit(0 if failures.is_empty() else 1)


func _audit_perimeter(space: PhysicsDirectSpaceState3D, floors: Array[AABB]) -> void:
	# Probe the outside perimeter of the real floor union at litter height.
	# Shared floor boundaries are traversable and are tested separately above.
	var samples := 0
	for floor_bounds in floors:
		for axis in [0, 2]:
			var along := 2 if axis == 0 else 0
			var span: float = floor_bounds.size[along]
			var steps := ceili(span / 0.35)
			for side in [-1, 1]:
				for step in steps:
					var point := floor_bounds.get_center()
					point.y = 0.14
					point[axis] = floor_bounds.position[axis] if side < 0 else floor_bounds.end[axis]
					point[along] = floor_bounds.position[along] + (step + 0.5) * span / steps
					var outward := Vector3.ZERO
					outward[axis] = float(side)
					var outside := point + outward * 0.35
					var shared := false
					for other in floors:
						if outside.x >= other.position.x and outside.x <= other.end.x \
								and outside.z >= other.position.z and outside.z <= other.end.z:
							shared = true
							break
					if shared: continue
					var query := PhysicsRayQueryParameters3D.create(point - outward*0.65, outside, 1)
					_check(not space.intersect_ray(query).is_empty(), "Unsealed exterior perimeter near %s" % point)
					samples += 1
	print("INTERIOR_PERIMETER_RAYS ", samples)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)
