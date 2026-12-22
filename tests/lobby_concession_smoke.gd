extends SceneTree

const SAVE := "res://.godot/lobby_concession_save.json"
const Rules := preload("res://resources/upgrades/incremental_rules.gd")
var failures: Array[String] = []

func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/lobby_concession_settings.cfg")
	call_deferred("_run")

func _run() -> void:
	# Include a position saved before the counter existed. It must be relocated.
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":16,"trash_layout_seed":1211,"trash_layout_revision":Rules.TRASH_LAYOUT_REVISION,
		"moved_trash":{"lobby:small:001":[14.95,0.05,21.55,0,0,0],
			"lobby:small:002":[18.33,0.05,24.3,0,0,0]}}))
	file.close()
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await physics_frame
	var expansion := main.get_node("CinemaExpansionBlockout")
	var cabinet := expansion.get_node("LobbyPopcornCabinet") as StaticBody3D
	var counter := expansion.get_node("LobbyConcessionCounter") as StaticBody3D
	var cabinet_box := _box(cabinet)
	var counter_box := _box(counter)
	_check(cabinet_box.size.x > 6.4 and cabinet_box.position.x >= 11.4 and cabinet_box.end.x <= 18.38, "Enlarged cabinet does not span nearly the full wall or clips a side wall")
	_check(cabinet_box.end.z < 24.63 and cabinet_box.end.z > 24.45, "Popcorn cabinet is not close to the wall opposite the entrance")
	_check(cabinet_box.position.z-counter_box.end.z >= 1.15, "Staff passage between cabinet and counter is too narrow")
	_check(counter_box.position.z > 20.6, "Counter obstructs the corridor door cross-passage")
	_check(counter.get_child(0).rotation_degrees.y == 180.0 and cabinet.get_child(0).rotation_degrees.y == 180.0, "Concession fronts do not face the entrance")
	var player := main.get_node("Player") as PlayerController
	player.global_position = Vector3(14.95,0.03,23.0)
	player.reset_camera_interpolation()
	await physics_frame
	_check(not player.test_move(player.global_transform,Vector3(1.8,0,0)), "Staff gap is blocked towards the side passage")
	_check(player.test_move(player.global_transform,Vector3(0,0,-2.0)), "Player can walk through the counter")
	var manager := main.get_node("GameplayManager") as GameplayManager
	var registry := manager.get_dense_registry()
	var count := 0
	for item in registry.entries:
		if String(item.room) != "lobby" or not item.alive: continue
		count += 1
		var info: Dictionary = registry._template(item.definition)
		var bounds: AABB = Transform3D(Basis.from_euler(item.rot),item.pos) * (info.bounds as AABB)
		_check(not bounds.intersects(cabinet_box) and not bounds.intersects(counter_box), "Trash intersects concession furniture: " + String(item.id))
	_check(count == 1500, "Concession placement changed the lobby trash count")
	var relocated: Array = manager.moved_trash["lobby:small:001"]
	_check(not counter_box.has_point(Vector3(relocated[0],relocated[1],relocated[2])), "Saved litter remained trapped inside the new counter")
	var edge_relocated: Array = manager.moved_trash["lobby:small:002"]
	_check(float(edge_relocated[2]) < cabinet_box.position.z, "Saved litter remained in the inaccessible wall-side gap")
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	if failures.is_empty():
		print("LOBBY_CONCESSION_SMOKE_OK")
		quit()
	else:
		for failure in failures: push_error(failure)
		quit(1)

func _box(body: StaticBody3D) -> AABB:
	var collision := body.get_child(1) as CollisionShape3D
	return collision.global_transform * AABB(-collision.shape.size*0.5,collision.shape.size)

func _check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)
