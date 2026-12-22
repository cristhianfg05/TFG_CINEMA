extends SceneTree

const SAVE_PATH := "res://.godot/arcade_objective_migration_smoke_save.json"
var failures: Array[String] = []


func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE_PATH)
	call_deferred("_run")


func _run() -> void:
	var old_save := {
		"version": 14,
		"first_room_exit_seen": true,
		"arcade_discovered": true,
		"second_arcade_discovered": true,
		"collectibles_found": ["capitan_orbita", "arcade_reel_rescue_hard_poster", "arcade_second_game_normal_poster"],
		"collectibles_viewed": ["arcade_reel_rescue_hard_poster"],
		"last_selected_collectible_id": "arcade_reel_rescue_hard_poster",
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(old_save))
	file.close()
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var manager := main.get_node("GameplayManager") as GameplayManager
	_expect(manager.loaded_save and manager.get_total_collectible_count() == 13, "Old save did not load the expanded collection")
	_expect(manager.get_found_collectible_count() == 1 and manager.is_collectible_found("capitan_orbita"), "Migration changed figure progress")
	_expect(manager.get_arcade_best_difficulty(manager.ARCADE_REEL_RESCUE) == 1, "Old Difficult poster did not become a Difficult victory")
	_expect(manager.get_arcade_best_difficulty(manager.ARCADE_LAST_USHER) == 0, "Old Normal poster did not become a Normal victory")
	_expect(manager.last_selected_collectible_id.is_empty(), "Removed poster remained selected")
	_expect(_completed(manager, "arcade_normal") and _completed(manager, "arcade_found"), "Migrated Difficult victory did not complete both goals")
	_expect(_completed(manager, "arcade_second_normal") and not _completed(manager, "arcade_second"), "Migrated Normal victory completed the wrong goals")
	_expect(manager.get_upgrade_level(&"sealed_bags") == 1 and manager.get_upgrade_level(&"all_seeing_eye") == 0, "Migrated Difficult reward unlocked the wrong abilities")
	_expect(FileAccess.file_exists(SAVE_PATH + ".pre_arcade_objectives.bak"), "Old save was not backed up")
	manager._save_progress()
	var saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	_expect(saved is Dictionary and int(saved.get("version", 0)) == GameplayManager.SAVE_VERSION, "Migrated save was not upgraded")
	_expect(not ("arcade_reel_rescue_hard_poster" in saved.get("collectibles_found", [])), "Removed poster remained in collectible save")
	main.queue_free()
	await process_frame
	var restored := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(restored)
	await process_frame
	var restored_manager := restored.get_node("GameplayManager") as GameplayManager
	_expect(restored_manager.get_arcade_best_difficulty(restored_manager.ARCADE_REEL_RESCUE) == 1 and restored_manager.get_arcade_best_difficulty(restored_manager.ARCADE_LAST_USHER) == 0, "Arcade victories were not persisted")
	restored.queue_free()
	await process_frame
	for path in [SAVE_PATH, SAVE_PATH + ".pre_arcade_objectives.bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if failures.is_empty():
		print("ARCADE_OBJECTIVE_MIGRATION_SMOKE_OK")
		quit(0)
	else:
		print("ARCADE_OBJECTIVE_MIGRATION_SMOKE_FAILED: " + ", ".join(failures))
		quit(1)


func _completed(manager: GameplayManager, objective_id: String) -> bool:
	for objective in manager.get_cinema_objectives():
		if String(objective.id) == objective_id:
			return bool(objective.completed)
	return false


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)
