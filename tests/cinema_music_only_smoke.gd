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
	manager.first_room_exit_seen = true
	var player := main.get_node("Player") as PlayerController
	var listening := main.get_node("CinemaMusicListening")
	var hud := main.get_node("GameplayHUD")
	var projection := main.get_node("CinemaScreenProjection")
	var global := main.get_node("CinemaGlobalMusic") as CinemaGlobalMusic
	_check(not hud._music_panel.visible, "Listening HUD appeared before sitting")
	_check(global.stream.resource_path.ends_with("music_room1_03.wav"), "Ambient theme changed")
	listening.set_process(false)
	_check(main.find_children("*", "VideoStreamPlayer", true, false).is_empty(), "Video decoders still exist in the game")
	_check(not main.has_node("CinemaMovieSystem"), "The old projection system is still active")
	for number in range(1, 5):
		var room := StringName("room_%02d" % number)
		var audio := main.get_node("CinemaRoomAudioSystem/Room%02dAudio" % number)
		_check(audio.enabled_music != global.stream, "Room %d duplicates the ambient theme" % number)
		_check(projection._screens[room].get_shader_parameter("power") == 0.0, "Screen active before lever")
		_check(audio.has_enabled_music() and not audio.is_music_playing(), "Room %d music is missing or starts before its lever" % number)
		manager.room_trash_remaining[String(room)] = 0
		_check(manager.activate_room(room), "Clean room %d could not activate" % number)
		_check(audio.is_music_playing() and audio._side_music_players[0].playing, "Room %d front/side music did not start" % number)
		var loop_duration: float = audio.get_music_loop_duration()
		# Let any cleaning and lever rewards settle before measuring the song.
		await create_timer(0.35).timeout
		var before := manager.coins
		var reward_id := "movie_watched_%s" % room
		_check(loop_duration > 1.0 and absf(loop_duration - audio._music_players[0].stream.get_length()) < 0.05, "Room %d loop duration does not match its music" % number)
		print("ROOM_%02d_MUSIC_LOOP_SECONDS=%.3f" % [number, loop_duration])
		player.sat_in_cinema_seat.emit(room, &"test_seat")
		listening._process(loop_duration * 0.6)
		_check(hud._music_panel.visible and is_equal_approx(hud._music_ratio, 0.6), "Note and listening time diverged")
		_check(hud._music_time.text == "00:%02d" % ceili(loop_duration * 0.4), "Wrong time remaining")
		paused = true
		listening.set_process(true)
		await process_frame
		await process_frame
		_check(is_equal_approx(hud._music_ratio, 0.6), "Listening advanced while paused")
		listening.set_process(false)
		paused = false
		_check(not manager.is_movie_watched(room), "Listening completed too early")
		player.stood_from_cinema_seat.emit(room, &"test_seat")
		_check(not hud._music_panel.visible, "Music progress stayed on screen after standing")
		player.sat_in_cinema_seat.emit(room, &"test_seat")
		listening._process(loop_duration - 0.01)
		_check(not manager.is_movie_watched(room), "Standing did not reset continuous listening")
		listening._process(0.02)
		_check(hud._music_time.text == "00:00" and hud._music_ratio == 1.0, "Missing final note position")
		_check(manager.is_movie_watched(room), "Room %d listening objective did not complete" % number)
		await create_timer(1.1).timeout
		_check(manager.claimed_objective_rewards.has(reward_id) and manager.coins == before + 25, "Song did not pay 0.25 in " + String(room))
		print(reward_id, " cents=", manager.coins - before)
		_check(not hud._music_panel.visible, "Completed bar did not fade out")
		_check(projection._screens[room].get_shader_parameter("power") == 1.0, "Screen did not activate")
		player.stood_from_cinema_seat.emit(room, &"test_seat")
		player.sat_in_cinema_seat.emit(room, &"test_seat")
		listening._process(60.0)
		await create_timer(0.35).timeout
		_check(manager.coins == before + 25, "Listening paid a reward twice")
		_check(not hud._music_panel.visible, "Completed song requested another listen")
		player.stood_from_cinema_seat.emit(room, &"test_seat")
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
	var saved_coins := manager.coins
	main.queue_free()
	await process_frame
	var restored := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(restored)
	await create_timer(0.5).timeout
	var loaded := restored.get_node("GameplayManager") as GameplayManager
	for number in range(1, 5):
		_check(loaded.is_movie_watched(StringName("room_%02d" % number)), "Listening objective lost on load")
	_check(loaded.coins == saved_coins, "Song rewards changed on reload")
	restored.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("CINEMA_MUSIC_ONLY_SMOKE_OK" if failures.is_empty() else "CINEMA_MUSIC_ONLY_SMOKE_FAILED: " + str(failures))
	quit(0 if failures.is_empty() else 1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)
