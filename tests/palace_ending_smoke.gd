extends SceneTree

const SAVE := "res://.godot/palace_ending_smoke_save.json"
const Music := preload("res://scripts/ending_music.gd")
var failures: Array[String] = []

func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/palace_ending_smoke_settings.cfg")
	call_deferred("_run")

func _run() -> void:
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	await physics_frame
	var manager := main.get_node("GameplayManager") as GameplayManager
	var player := main.get_node("Player") as PlayerController
	var ending := main.get_node("PalaceEnding")
	var menu := main.get_node("UpgradeMenu") as UpgradeMenu
	var hud := main.get_node("GameplayHUD")
	var entrance := main.get_node("CinemaExpansionBlockout/PalaceManualExit")
	var pause := main.get_node("PauseMenu")
	var initial_time := manager.playtime_seconds
	manager._award_sack_value(100)
	var earned := manager.money_earned
	_check(manager.purchase_upgrade(&"quick_hands"), "Could not purchase the first upgrade with earned coins")
	manager.collect_document("Doc12")
	menu.open_menu(&"documents", "Doc12")
	var reading_started := manager.playtime_seconds
	await create_timer(0.35, true).timeout
	_check(manager.playtime_seconds > reading_started + 0.2, "Time spent reading the diary was not recorded")
	menu.close_menu()
	_check(not ending.is_cinematic_active(), "Reading Clara inside or before recording 18 started the ending")
	manager.discover_recording("18")
	manager.mark_recording_heard("18")
	player.global_position = Vector3(14.75, 0.03, -12.1)
	entrance.interact(player)
	_check(manager.ending_checkpoint_ready, "Opening the exit did not arm the pre-door checkpoint")
	await create_timer(1.3).timeout
	_check(manager.playtime_seconds > initial_time + 1.0, "Shift clock did not count gameplay")
	var rain: AudioStreamPlayer = main.get_node("PalaceExterior").rain_audio
	_check(not rain.playing, "Rain audio started while the player was still inside")
	player.global_position = Vector3(16.85, 0.03, -17.2)
	player.rotation.y = PI
	player.reset_camera_interpolation()
	for frame in 5: await physics_frame
	_check(rain.playing and rain.bus == &"Ambience" and rain.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Exterior rain loop is missing")
	_check(not ending.is_cinematic_active(), "Pickup/exit started the ending without closing the reader")
	menu.open_menu(&"documents", "Doc12")
	menu._select_primary_section(&"objectives")
	menu.close_menu()
	_check(not ending.is_cinematic_active(), "Changing archive section started the ending")
	menu.open_menu(&"documents", "Doc12")
	menu.close_menu()
	_check(ending.is_cinematic_active() and player._cinematic_locked, "Closing Clara outdoors did not lock/start the sequence")
	_check(not hud.is_gameplay_hud_visible(), "Gameplay HUD remains visible during ending")
	menu.open_menu()
	_check(not menu.is_open(), "TAB/programmatic archive bypassed the cinematic lock")
	var music := root.get_node_or_null(Music.NODE_NAME) as EndingMusicTrack
	_check(music != null and music.playing, "Final piano did not start")
	var music_id := music.get_instance_id()
	await create_timer(0.25).timeout
	pause.toggle_pause()
	var frozen_position := player.global_position
	var frozen_time: float = ending._sequence.get_total_elapsed_time()
	var weather := main.get_node("PalaceExterior")
	var rain_time: float = weather._rain_time
	var frozen_clock := manager.playtime_seconds
	await create_timer(0.25, true).timeout
	_check(paused and pause.is_open(), "ESC pause unavailable during the ending")
	_check(player.global_position.is_equal_approx(frozen_position) and is_equal_approx(frozen_time, ending._sequence.get_total_elapsed_time()), "Ending advanced while paused")
	_check(rain_time > 0.0 and is_equal_approx(weather._rain_time, rain_time), "Rain did not stop with the cinematic")
	_check(absf(manager.playtime_seconds - frozen_clock) < 0.08, "Shift clock counted pause-menu time")
	pause.toggle_pause()
	ending._sequence.set_speed_scale(4.0)
	await create_timer(1.31).timeout
	_check(is_instance_valid(main) and main.get_node("PalaceExterior").palace_sign.is_lit, "PALACE did not illuminate before the fade")
	_check(is_zero_approx(ending._fade.modulate.a) and weather._rain_time > rain_time, "No clear view of the lit sign in the rain")
	# Only the cinematic tween is accelerated here. The piano's independent
	# 1.8 s fade may still be underway when the marquee reaches full brightness.
	_check(rain.playing and is_equal_approx(rain.volume_linear, db_to_linear(-8.0) * 0.63),
		"Unexpected rain level at the marquee (%s, %.1f dB)" % [rain.playing, rain.volume_db])
	_check(player.global_position.distance_to(Vector3(16.85,0.03,-17.2)) < 4.0, "Final walk exceeds two or three steps from Clara's note")
	await create_timer(0.8).timeout
	_check(current_scene is PalaceEndingStatistics, "Ending did not present its statistics before credits")
	var statistics := current_scene as PalaceEndingStatistics
	if statistics != null:
		_check(statistics.statistics.earned >= earned and statistics.statistics.balance < statistics.statistics.earned, "Earnings were reduced by spending")
		_check(statistics.statistics.upgrades[0] == 1 and statistics.statistics.upgrades[1] > 1, "Upgrade progression was not counted")
		_check(statistics.statistics.objectives[1] == 16, "Final objective total excludes undiscovered objectives")
		_check(statistics.statistics.notes == [1, 12] and statistics.statistics.figures == [0, 10] and statistics.statistics.photos == [0, 3], "Final archive counts are incorrect")
		_check(statistics.statistics.trash == [0, 6270], "Final statistics do not cover the whole cinema")
		_check(statistics.statistics.arcades == [0, 2] and statistics.statistics.recordings[1] == 17, "Final arcade or recording count is incorrect")
		await create_timer(0.7).timeout
		_check(current_scene == statistics, "Statistics advanced without player confirmation")
		statistics._continue.pressed.emit()
		await process_frame
		await process_frame
	_check(current_scene is PalaceEndingCredits, "Continue did not enter the credits")
	_check(root.get_node(Music.NODE_NAME).get_instance_id() == music_id, "Credits replaced/restarted ending music")
	_check(root.get_node(Music.NODE_NAME).get_playback_position() > 1.0, "Music playback reset at the scene boundary")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	_check(saved.get("ending_completed", false) and saved.get("ending_checkpoint_ready", false), "Completed ending/checkpoint not saved")
	_check("Doc12" in saved.documents_found and "18" in saved.recordings_heard, "Ending save lost discoveries")
	_check(float(saved.playtime_seconds) > 2.0 and int(saved.money_earned) >= earned, "Shift statistics were not saved")
	current_scene.queue_free()
	root.get_node(Music.NODE_NAME).queue_free()
	await process_frame
	var restored := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(restored)
	current_scene = restored
	await process_frame
	await physics_frame
	var restored_player := restored.get_node("Player") as PlayerController
	_check(restored_player.global_position.distance_to(Vector3(14.75,0,-12.1)) < 0.15, "Continue did not resume inside the closed entrance")
	_check(not restored.get_node("GameIntro").is_active(), "Continue replayed the opening seat intro")
	_check(not restored.get_node("CinemaExpansionBlockout/PalaceManualExit").shutter.is_open, "Continue left the entrance open")
	_check(restored.get_node("GameplayManager").ending_completed, "Continue lost completed-ending status")
	var restored_manager := restored.get_node("GameplayManager") as GameplayManager
	_check(restored_manager.money_earned == int(saved.money_earned) and restored_manager.playtime_seconds >= float(saved.playtime_seconds), "Continue lost cumulative statistics")
	_check(not restored.get_node("PalaceExterior").palace_sign.is_lit, "Continue restored the cinematic sign state")
	# The collected note remains available: reread it outside to replay the ending.
	var access := restored.get_node("CinemaExpansionBlockout/PalaceManualExit")
	access.interact(restored_player)
	restored_player.global_position = Vector3(16.85,0.03,-17.2)
	var archive := restored.get_node("UpgradeMenu") as UpgradeMenu
	archive.open_menu(&"documents", "Doc12")
	archive.close_menu()
	_check(restored.get_node("PalaceEnding").is_cinematic_active(), "Previously read Clara cannot replay the ending")
	restored.queue_free()
	await process_frame
	await process_frame
	_check(root.get_node_or_null(Music.NODE_NAME) == null, "Leaving gameplay mid-ending leaked music into the menu")
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	if failures.is_empty():
		print("PALACE_ENDING_SMOKE_OK")
		quit()
	else:
		for failure in failures: push_error(failure)
		quit(1)

func _check(condition: bool, message: String) -> void:
	if not condition and not failures.has(message): failures.append(message)
