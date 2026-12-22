extends Node3D

@export var hold_for_capture := false

func _enter_tree() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", "res://.godot/ending_playtest_save.json")
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/ending_playtest_settings.cfg")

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
	intro.get_node("RecordingCanvas").visible = false
	main.get_node("RecordingDirector").set_process(false)
	var player := main.get_node("Player") as PlayerController
	var manager := main.get_node("GameplayManager") as GameplayManager
	player.global_position = Vector3(14.75,0.03,-12.1)
	manager.discover_recording("18")
	manager.mark_recording_heard("18")
	main.get_node("CinemaExpansionBlockout/PalaceManualExit").interact(player)
	await get_tree().create_timer(1.5).timeout
	player.global_position = Vector3(16.85,0.03,-17.2)
	player.rotation.y = PI
	player.head.rotation = Vector3.ZERO
	player.reset_camera_interpolation()
	manager.collect_document("Doc12")
	var menu := main.get_node("UpgradeMenu") as UpgradeMenu
	menu.open_menu(&"documents", "Doc12")
	# The archive pauses the tree; this timer models closing it after reading.
	await get_tree().create_timer(2.0, true).timeout
	menu.close_menu()
	if hold_for_capture:
		await get_tree().create_timer(5.0).timeout
		main.get_node("PalaceEnding")._sequence.pause()
		print("PALACE_ENDING_PLAYTEST_HOLD: sign lit, resume PalaceEnding._sequence.play() for credits")
