extends SceneTree

const SAVE_PATH := "res://.godot/cinema_music_only_smoke_save.json"
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for frame in 4:
		await physics_frame
	main.get_node("GameIntro").complete_immediately()
	var manager := main.get_node("GameplayManager") as GameplayManager
	var player := main.get_node("Player") as PlayerController
	var listening := main.get_node("CinemaMusicListening")
	listening.set_process(false)
	_check(main.find_children("*", "VideoStreamPlayer", true, false).is_empty(), "Video decoders still exist in the game")
	_check(not main.has_node("CinemaMovieSystem"), "The old projection system is still active")
	for number in range(1, 5):
		var room := StringName("room_%02d" % number)
		var audio := main.get_node("CinemaRoomAudioSystem/Room%02dAudio" % number)
		_check(audio.has_enabled_music() and not audio.is_music_playing(), "Room %d music is missing or starts before its lever" % number)
		manager.room_trash_remaining[String(room)] = 0
		_check(manager.activate_room(room), "Clean room %d could not activate" % number)
		_check(audio.is_music_playing() and audio._side_music_players[0].playing, "Room %d front/side music did not start" % number)
		var loop_duration: float = audio.get_music_loop_duration()
		_check(loop_duration > 1.0 and absf(loop_duration - audio._music_players[0].stream.get_length()) < 0.05, "Room %d loop duration does not match its music" % number)
		print("ROOM_%02d_MUSIC_LOOP_SECONDS=%.3f" % [number, loop_duration])
		player.sat_in_cinema_seat.emit(room, &"test_seat")
		listening._process(loop_duration * 0.6)
		_check(not manager.is_movie_watched(room), "Listening completed too early")
		player.stood_from_cinema_seat.emit(room, &"test_seat")
		player.sat_in_cinema_seat.emit(room, &"test_seat")
		listening._process(loop_duration - 0.01)
		_check(not manager.is_movie_watched(room), "Standing did not reset continuous listening")
		listening._process(0.02)
		_check(manager.is_movie_watched(room), "Room %d listening objective did not complete" % number)
		var coins := manager.coins
		listening._process(60.0)
		_check(manager.coins == coins, "Listening paid a reward twice")
	player.set_current_room_id(&"room_04")
	player.global_position = main.get_node("Room04Blockout").to_global(Vector3(-44, 1, -10))
	var registry: Node = manager.get_dense_registry()
	registry._refresh_proxies()
	var distant_visible := 0
	for group in registry.groups.values():
		if group.room != "room_04":
			continue
		for view in group.views:
			var bounds: AABB = view.multimesh.custom_aabb
			if bounds.get_center().distance_to(player.global_position) > 35.0:
				distant_visible += 1
				_check(view.visible, "Distant trash disappears in the fear room")
	_check(distant_visible > 0, "The visibility check did not cover distant trash")
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("CINEMA_MUSIC_ONLY_SMOKE_OK" if failures.is_empty() else "CINEMA_MUSIC_ONLY_SMOKE_FAILED: " + str(failures))
	quit(0 if failures.is_empty() else 1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)
