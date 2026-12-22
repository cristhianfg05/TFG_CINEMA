extends Node3D

func _enter_tree() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH","res://.godot/exterior_playtest_save.json")
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH","res://.godot/exterior_playtest_settings.cfg")

func _ready() -> void:
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().physics_frame
	main.get_node("GameIntro").complete_immediately()
	var player := main.get_node("Player") as PlayerController
	player.global_position = Vector3(14.75,0.03,-12.1)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player.reset_camera_interpolation()
	var manager := main.get_node("GameplayManager") as GameplayManager
	manager.discover_recording("18")
	manager.mark_recording_heard("18")
	main.get_node("RecordingDirector").set_process(false)
	main.get_node("GameIntro/RecordingCanvas").visible = false
	main.get_node("GameIntro")._recording_state = &"idle"
	main.get_node("GameIntro")._typing_player.stop()
	main.get_node("GameIntro")._cassette_player.stop()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
