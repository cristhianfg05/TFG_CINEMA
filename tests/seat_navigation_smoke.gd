extends SceneTree

const SAVE := "res://.godot/seat_navigation_save.json"
const GROUPS := [&"phase_1_seat", &"room_02_seat", &"room_03_seat", &"room_04_seat"]
const EXPECTED_VARIANTS := [
	{"ButacaEstandar":72,"ButacaPlegada":24,"ButacaRota":24},
	{"ButacaEstandar":97,"ButacaPlegada":33,"ButacaRota":32},
	{"ButacaEstandar":98,"ButacaPlegada":32,"ButacaRota":32},
	{"ButacaEstandar":88,"ButacaPlegada":28,"ButacaRota":28},
]
var _failures: Array[String] = []
var _walk_checks := 0
var _traversal_checks := 0
var _escape_checks := 0
var _shared_shapes: Dictionary = {}


func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/seat_navigation_settings.cfg")
	call_deferred("_run")


func _run() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for frame in 5: await physics_frame
	main.get_node("GameIntro").complete_immediately()
	var player := main.get_node("Player") as PlayerController
	var manager := main.get_node("GameplayManager") as GameplayManager
	player.set_physics_process(false)
	manager.get_dense_registry().set_physics_process(false)
	player.velocity = Vector3.ZERO
	for room in GROUPS.size():
		var rows := _rows(GROUPS[room])
		var row_positions: Array = rows.keys()
		row_positions.sort()
		var expected: int = [120,162,162,144][room]
		_check(get_nodes_in_group(GROUPS[room]).size() == expected, "Unexpected seat count in room %d" % (room+1))
		_audit_colliders(rows, room)
		_audit_rows(player, rows, row_positions, room+1)
		await _audit_traversal(player, rows, row_positions, room+1)
		var front := -1.0 if room in [0,3] else 1.0
		await _audit_escapes(player, rows, row_positions, front, room+1)
		await _audit_sitting(player, manager, rows[row_positions[row_positions.size()/2]], front, room+1)
		print("SEAT_ROOM_AUDIT ", room+1, " walk_checks=", _walk_checks, " traversal_checks=", _traversal_checks, " escape_checks=", _escape_checks)
	_check(_shared_shapes.size() == 6, "The four rooms do not share six collision resources")
	manager._save_dirty = false
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("SEAT_NAVIGATION_METRICS ", JSON.stringify({"walk_checks":_walk_checks,"traversal_checks":_traversal_checks,"escape_checks":_escape_checks,"shared_shapes":_shared_shapes.size(),"failures":_failures}))
	print("SEAT_NAVIGATION_OK" if _failures.is_empty() else "SEAT_NAVIGATION_FAILED")
	quit(0 if _failures.is_empty() else 1)


func _rows(group: StringName) -> Dictionary:
	var rows: Dictionary = {}
	for item in get_nodes_in_group(group):
		var seat := item as StaticBody3D
		var z := snappedf(seat.global_position.z, 0.001)
		if not rows.has(z): rows[z] = []
		rows[z].append(seat)
	for row in rows.values():
		row.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.x < b.global_position.x)
	return rows


func _floor_height(player: PlayerController, at: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP*2.0, at - Vector3.UP*2.0, 1)
	ray.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
	return float(hit.position.y) if not hit.is_empty() else at.y


func _audit_colliders(rows: Dictionary, room: int) -> void:
	var variants := {"ButacaEstandar":0,"ButacaPlegada":0,"ButacaRota":0}
	for row in rows.values():
		for body in row:
			var variant: String = body.get_meta("seat_variant")
			variants[variant] += 1
			var visual := body.get_node(variant) as Node3D
			_check(visual.scale.is_equal_approx(Vector3.ONE*1.55) and body.collision_layer == 8,
				"Seat visual scale or player-only layer changed")
			for label in ["SeatBaseCollision","SeatBackrestCollision"]:
				var collider := body.get_node_or_null(label) as CollisionShape3D
				_check(collider != null and collider.shape is ConvexPolygonShape3D, "Missing simplified %s for %s" % [label,variant])
				if collider == null or not collider.shape is ConvexPolygonShape3D: continue
				_check(collider.scale.is_equal_approx(Vector3.ONE) and is_equal_approx(collider.rotation.y,visual.rotation.y),
					"Collider does not match the seat orientation")
				var shape_key: String = variant + label
				if _shared_shapes.has(shape_key):
					_check(_shared_shapes[shape_key] == collider.shape, "Seat collision resource was unnecessarily duplicated")
				else:
					_shared_shapes[shape_key] = collider.shape
				_check((collider.shape as ConvexPolygonShape3D).points.size() == 16,"Unexpected convex mesh complexity")
	_check(variants == EXPECTED_VARIANTS[room], "Room %d seat proportions changed" % (room+1))


func _audit_rows(player: PlayerController, rows: Dictionary, row_positions: Array, room: int) -> void:
	for row_index in row_positions.size()-1:
		var row: Array = rows[row_positions[row_index]]
		var z: float = (float(row_positions[row_index]) + float(row_positions[row_index+1]))*0.5
		var block_start := 0
		for i in range(1, row.size()+1):
			if i != row.size() and row[i].global_position.x-row[i-1].global_position.x < 1.8:
				continue
			var left: float = row[block_start].global_position.x - 0.65
			var right: float = row[i-1].global_position.x + 0.65
			for offset in [-0.10, 0.0, 0.10]:
				var start := Vector3(left, row[block_start].global_position.y, z+offset)
				var middle := Vector3((left+right)*0.5, start.y, start.z)
				start.y = _floor_height(player,middle)+0.08
				var collision := KinematicCollision3D.new()
				var blocked := player.test_move(Transform3D(Basis.IDENTITY,start), Vector3(right-left,0,0), collision, 0.001)
				# Check the seat collision itself; auditorium tier transitions are
				# tested with actual motion when entering from the aisles.
				var collider := collision.get_collider() as Node if blocked else null
				var seat_blocked := blocked and is_instance_valid(collider) and (
					collider.has_meta("seat_variant") or (collider.get_parent() != null and collider.get_parent().has_meta("seat_variant")))
				_check(not seat_blocked,"Room %d row gap z=%.2f x=%.2f blocked by %s" % [room,start.z,left,collider.name if seat_blocked else ""])
				_walk_checks += 1
			block_start = i


func _audit_traversal(player: PlayerController, rows: Dictionary, row_positions: Array, room: int) -> void:
	# Enter and leave each seating block at three elevations with the player's
	# actual CharacterBody3D, rather than only testing a horizontal shape cast.
	for row_index in [0, (row_positions.size()-1)/2, row_positions.size()-2]:
		var row: Array = rows[row_positions[row_index]]
		var z: float = (float(row_positions[row_index]) + float(row_positions[row_index+1]))*0.5
		var block_start := 0
		for i in range(1, row.size()+1):
			if i != row.size() and row[i].global_position.x-row[i-1].global_position.x < 1.8: continue
			var left: float = row[block_start].global_position.x-0.75
			var right: float = row[i-1].global_position.x+0.75
			for direction in [-1.0,1.0]:
				var start := Vector3(left if direction > 0 else right, row[block_start].global_position.y,z)
				start.y = _floor_height(player,start)+0.06
				player.global_position = start
				player.velocity = Vector3.ZERO
				await _move(player,Vector3.ZERO,10)
				var frames := ceili((right-left)/4.5*60)+8
				await _move(player,Vector3.RIGHT*direction*4.5,frames)
				_check((player.global_position.x-start.x)*direction >= right-left-0.25,
					"Room %d row z=%.2f blocked from aisle direction %.0f (%.2fm of %.2fm)" %
					[room,z,direction,(player.global_position.x-start.x)*direction,right-left])
				_traversal_checks += 1
			block_start = i


func _audit_escapes(player: PlayerController, rows: Dictionary, row_positions: Array, front: float, room: int) -> void:
	var tested: Dictionary = {}
	for row_index in range(1, row_positions.size()-1):
		var row: Array = rows[row_positions[row_index]]
		for i in row.size()-1:
			var first := row[i] as StaticBody3D
			var second := row[i+1] as StaticBody3D
			if second.global_position.x-first.global_position.x >= 1.8: continue
			var combination := "%s/%s at %.2fm" % [first.get_meta("seat_variant"),second.get_meta("seat_variant"),
				second.global_position.x-first.global_position.x]
			if tested.has(combination): continue
			tested[combination] = true
			# Land in the narrow gap between adjacent seats, both at their
			# center and near the backrests, then walk toward the open row.
			for offset in [0.0,-0.22,-0.10,0.15]:
				var start := (first.global_position+second.global_position)*0.5
				start.y += 1.48
				start.z += front*offset
				player.global_position = start
				player.velocity = Vector3.ZERO
				await _move(player,Vector3.ZERO,48)
				var landed := player.global_position
				await _move(player,Vector3(0,0,front)*4.5,45)
				var distance := (player.global_position.z-landed.z)*front
				_check(distance >= 0.75 and player.global_position.is_finite(),
					"Room %d %s gap %.2f trapped player (%.2fm travel, landing y %.2f)" % [room,combination,offset,distance,landed.y])
				_escape_checks += 1


func _audit_sitting(player: PlayerController, manager: GameplayManager, row: Array, front: float, room: int) -> void:
	var interaction: CinemaSeatInteractable
	for body in row:
		interaction = body.get_node_or_null("CinemaSeatInteraction") as CinemaSeatInteractable
		if interaction != null: break
	_check(interaction != null, "Room %d has no usable seat" % room)
	if interaction == null: return
	var seat_position := interaction.seat_body.global_position
	var entry := seat_position + Vector3(0,0,front*1.05)
	entry.y = _floor_height(player,entry) + 0.06
	player.global_position = entry
	player.velocity = Vector3.ZERO
	await physics_frame
	var room_key := String(interaction.room_id)
	manager.room_trash_remaining[room_key] = 0
	manager.activated_rooms[room_key] = true
	_check(player.sit_in_cinema_seat(interaction), "Room %d seat cannot be entered" % room)
	await create_timer(0.7).timeout
	_check(player.is_sitting() and not player.is_seat_transitioning(), "Room %d sitting transition did not finish" % room)
	_check(player.stand_up_from_cinema_seat(), "Room %d seat cannot be exited" % room)
	await create_timer(0.7).timeout
	_check(not player.is_sitting() and player.collision_mask == 9, "Room %d movement collision did not restore" % room)
	_check(Vector2(player.global_position.x,player.global_position.z).distance_to(Vector2(entry.x,entry.z)) < 0.16,
		"Room %d stand-up displaced the player to a different row" % room)


func _move(player: PlayerController, horizontal: Vector3, frames: int) -> void:
	for frame in frames:
		await physics_frame
		player.velocity.x = horizontal.x
		player.velocity.z = horizontal.z
		player.velocity.y -= 9.8/60.0
		player.move_and_slide()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
		push_error(message)
