extends Node3D

func _enter_tree() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", "res://.godot/lobby_concession_playtest_save.json")
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/lobby_concession_playtest_settings.cfg")

func _ready() -> void:
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().physics_frame
	var intro := main.get_node("GameIntro") as GameIntro
	intro.complete_immediately()
	intro._recording_state = &"idle"
	intro._typing_player.stop()
	intro._cassette_player.stop()
	intro.get_node("RecordingCanvas").hide()
	main.get_node("RecordingDirector").set_process(false)
	var player := main.get_node("Player") as PlayerController
	player.global_position = Vector3(14.95,0.03,17.0)
	player.rotation.y = PI
	player.head.rotation = Vector3.ZERO
	player.set_current_room_id(&"lobby")
	player.reset_camera_interpolation()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
