extends SceneTree

const SAVE := "res://.godot/cleanup_feedback_regressions.json"
var failures: Array[String] = []
var manager: GameplayManager
var player: PlayerController
var arena: Node3D
var floor_body: StaticBody3D
var origin := Vector3(200, 0, 200)

func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/cleanup_feedback_regressions.cfg")
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	call_deferred("_run")

func _run() -> void:
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for i in 4: await physics_frame
	manager = main.get_node("GameplayManager")
	player = main.get_node("Player")
	main.get_node("GameIntro").complete_immediately()
	player.set_physics_process(false)
	player.head.rotation = Vector3.ZERO
	player.head.position.y = player.standing_eye_height
	arena = Node3D.new()
	main.add_child(arena)
	floor_body = _wall(origin + Vector3.DOWN * 0.1, Vector3(16, 0.2, 16))
	manager.max_active_sacks = 10
	for angle in [0.0, PI / 2.0, PI, -PI / 2.0]:
		player.global_position = origin + Vector3.UP * 0.05
		player.rotation.y = angle
		player.reset_camera_interpolation()
		var forward := -player.global_basis.z
		var wall := _wall(origin + forward * 0.50 + Vector3.UP * 2.0, Vector3(6, 4, 0.12), angle)
		for i in 2: await physics_frame
		_fill_bag()
		_check(manager.try_seal_full_bag(), "Could not seal beside wall at angle %s" % angle)
		var sack := manager.sealed_bags.get_child(0) as SealedBag
		_check(_clear_of_walls(sack), "Created sack intersects a wall")
		_check((sack.global_position-origin).dot(forward)<0.5, "Created sack crossed the wall")
		_check(manager.bag_volume==0 and sack.contained_base_value==123, "Sealing lost bag contents/value")
		_check(manager.pick_up_sealed_bag(sack), "Safe sack cannot be picked up")
		_check(manager.throw_carried_sack(forward), "Safe release rejected near wall")
		await create_timer(0.5).timeout
		_check((sack.global_position-origin).dot(forward)<0.5, "Thrown sack tunneled through wall")
		sack.free()
		wall.free()
		await physics_frame
	# A corner must find a reachable side; an enclosure smaller than the sack
	# must reject sealing without consuming the inventory.
	player.rotation = Vector3.ZERO
	player.reset_camera_interpolation()
	var walls: Array[StaticBody3D] = []
	walls.append(_wall(origin+Vector3(0,2,-0.42),Vector3(6,4,0.12)))
	walls.append(_wall(origin+Vector3(0.42,2,0),Vector3(0.12,4,6)))
	for i in 2: await physics_frame
	_fill_bag()
	_check(manager.try_seal_full_bag(), "Corner has safe space but cannot seal")
	var corner_sack := manager.sealed_bags.get_child(0) as SealedBag
	_check(_clear_of_walls(corner_sack), "Corner placement overlaps wall")
	corner_sack.free()
	walls.append(_wall(origin+Vector3(0,2,0.42),Vector3(6,4,0.12)))
	walls.append(_wall(origin+Vector3(-0.42,2,0),Vector3(0.12,4,6)))
	for i in 2: await physics_frame
	_fill_bag()
	_check(not manager.try_seal_full_bag(), "Sack created inside a fully blocked enclosure")
	_check(manager.bag_volume==manager.bag_capacity and manager._pending_base_value==123 and not manager.bag_contents.is_empty(), "Rejected sealing consumed inventory")
	for wall in walls: wall.free()
	await physics_frame
	var old_wall := _wall(origin+Vector3(0,2,-0.5), Vector3(6,4,0.12))
	var restored := manager.SEALED_BAG_SCENE.instantiate() as SealedBag
	restored.freeze = true
	restored.contained_base_value = 123
	manager.sealed_bags.add_child(restored)
	restored.global_position = origin+Vector3(0,0,-0.5)
	manager._validate_restored_sack(restored)
	for i in 5: await physics_frame
	_check(_clear_of_walls(restored) and not restored.freeze and restored.contained_base_value==123, "Saved embedded sack was not recovered intact")
	restored.free()
	old_wall.free()
	await _check_collection()
	var registry := manager.get_dense_registry()
	registry.reveal(&"room_01",true)
	registry.reveal(&"room_02",true)
	for group in registry.groups.values():
		for view in group.views:
			_check((view.material_overlay!=null)==(group.room=="room_02"), "Eye leaked into another room")
	registry.reveal(&"",false)
	for group in registry.groups.values():
		for view in group.views: _check(view.material_overlay==null,"Eye overlay did not clear")
	var document: DocumentPickup
	for candidate in get_nodes_in_group("document_pickup"):
		if candidate.document_id == "Doc1": document = candidate
	document.set_focused(true)
	_check(manager.collect_document("Doc1", document), "Document was not collected")
	_check(not manager.collect_document("Doc1"), "Document collected twice")
	_check(not document.visible and document.collision_layer==0 and not document.is_in_group("document_pickup"), "Collected document remained visible or interactive")
	await create_timer(0.85).timeout
	manager._finish_save_task(true)
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	_check("Doc1" in saved.documents_found,"Coalesced save lost the document")
	# A synchronous boundary must join the old worker before committing newer
	# state. Leaving the scene must also finish a pending snapshot.
	manager.coins = 321
	manager._save_dirty = true
	manager._queue_save_progress()
	manager.coins = 654
	manager._save_dirty = true
	manager._save_progress()
	saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	_check(int(saved.coins)==654 and manager._save_task_id==-1,"Older worker overwrote a newer explicit save")
	manager.coins = 987
	manager._save_dirty = true
	manager._queue_save_progress()
	main.queue_free()
	current_scene = null
	for i in 4: await process_frame
	saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	_check(int(saved.coins)==987,"Exiting the scene lost an outstanding autosave")
	Input.set_custom_mouse_cursor(null,Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null,Input.CURSOR_POINTING_HAND)
	PointerTheme._default_cursor = null
	PointerTheme._clickable_cursor = null
	print("CLEANUP_FEEDBACK_REGRESSIONS_OK" if failures.is_empty() else "CLEANUP_FEEDBACK_REGRESSIONS_FAILED: %s" % str(failures))
	quit(0 if failures.is_empty() else 1)

func _check_collection() -> void:
	var registry := manager.get_dense_registry()
	var definition: Resource = manager.ONE_UNIT_DEFINITIONS[0]
	for dense in [true,false]:
		var item: Node3D
		if dense:
			var index: int = registry.add_entry(definition,&"room_01","test:flight",origin,Vector3.ZERO)
			item = load("res://scripts/dense_trash_proxy.gd").new()
			item.registry = registry
			item.entry_index = index
		else:
			item = manager.TRASH_SCENE.instantiate()
		item.definition = definition
		arena.add_child(item)
		item.global_position = origin
		player.head.position.y = player.standing_eye_height
		player.reset_camera_interpolation()
		var standing := player.get_collection_target_position()
		var result := {}
		item.begin_collection(player,func(arrived: Node3D): result["point"]=arrived.global_position)
		await create_timer(0.12).timeout
		player.head.position.y = player.crouching_eye_height
		player.reset_camera_interpolation()
		await create_timer(0.3).timeout
		var target := player.get_collection_target_position()
		_check(target.y<standing.y-0.5,"Pickup point did not follow crouching")
		_check(result.has("point") and Vector3(result.point).distance_to(target)<0.025,"Collection flight did not arrive at the live camera")
		item.free()

func _fill_bag() -> void:
	manager.bag_volume = manager.bag_capacity
	manager._pending_base_value = 123
	manager.bag_contents = {"ticket":manager.bag_capacity}

func _wall(at: Vector3, dimensions: Vector3, yaw := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = dimensions
	shape.shape = box
	body.add_child(shape)
	arena.add_child(body)
	body.global_position = at
	body.rotation.y = yaw
	return body

func _clear_of_walls(sack: SealedBag) -> bool:
	var collision := sack.get_node("CollisionShape3D") as CollisionShape3D
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = collision.shape
	query.transform = collision.global_transform
	query.collision_mask = 1
	query.exclude = [sack.get_rid(), player.get_rid(), floor_body.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)
