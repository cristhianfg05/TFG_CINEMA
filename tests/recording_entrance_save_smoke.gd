extends SceneTree

const SAVE_PATH := "res://.godot/recording_entrance_save_smoke.json"

func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE_PATH)
	call_deferred("_run")

func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var manager := main.get_node("GameplayManager") as GameplayManager
	var player := main.get_node("Player") as PlayerController
	var director := main.get_node("RecordingDirector")
	player.set_current_room_id(&"lobby")
	player.global_position = Vector3(14.75, 1.0, -14.64)
	director._process(0.0)
	if not manager.is_recording_found("07") or not manager.is_recording_found("08"):
		push_error("Entrance recordings were not discovered")
		quit(1)
		return
	if not manager._save_dirty:
		push_error("Entrance recordings did not request an autosave")
		quit(1)
		return
	await create_timer(1.1).timeout
	manager._finish_save_task(true)
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var saved: Dictionary = JSON.parse_string(file.get_as_text()) if file else {}
	if file:
		file.close()
	if not saved.get("recordings_found", []).has("07") or not saved.get("recordings_found", []).has("08"):
		push_error("Entrance recordings were not persisted")
		quit(1)
		return
	manager.bag_contents = {"ticket": 1}
	manager.bag_volume = 1
	manager._deposit_target = main.get_node("TrashBin")
	if not manager.deposit_one():
		push_error("Bag item could not be delivered")
		quit(1)
		return
	manager.stop_deposit()
	await create_timer(1.1).timeout
	manager._finish_save_task(true)
	file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	saved = JSON.parse_string(file.get_as_text()) if file else {}
	if file:
		file.close()
	if not saved.get("bag_contents", {}).is_empty() or int(saved.get("coins", 0)) < 1:
		push_error("Delivered item or money was not persisted")
		quit(1)
		return
	main.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("RECORDING_ENTRANCE_SAVE_OK")
	quit(0)
