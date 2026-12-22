extends SceneTree

func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", "res://.godot/seat_scatter_%s.json" % Time.get_ticks_usec())
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/seat_scatter.cfg")
	call_deferred("_run")


func _run() -> void:
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	var manager := main.get_node("GameplayManager") as GameplayManager
	manager._trash_layout_seed = 5517
	var started := Time.get_ticks_msec()
	root.add_child(main)
	for i in 5: await physics_frame
	var registry := manager.get_dense_registry()
	print("SCATTER_READY_MS ", Time.get_ticks_msec() - started)
	var ok: bool = registry.entries.size() == 6270
	for room in [&"room_01", &"room_02", &"room_03", &"room_04"]:
		var cells := {}
		var crowded := 0
		var count := 0
		for item in registry.entries:
			if item.room != room: continue
			count += 1
			var p: Vector3 = item.pos
			cells[Vector2i(floori(p.x * 2), floori(p.z * 2))] = true
			if registry.nearby(p, 0.12).size() > 1: crowded += 1
		print(room, " pieces=", count, " 50cm_cells=", cells.size(), " within_12cm=", crowded)
		ok = ok and count == manager.room_trash_totals[room] and cells.size() > count * 0.82
		ok = ok and crowded < count * 0.01
	manager._save_dirty = false
	main.queue_free()
	for i in 3: await process_frame
	quit(0 if ok else 1)
