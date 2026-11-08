extends SceneTree

const SAVE_PATH := "res://.godot/auditorium_hud_regressions_save.json"
var failures: Array[String] = []


func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE_PATH)
	call_deferred("_run")


func _run() -> void:
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var player := main.get_node("Player") as PlayerController
	var hud := main.get_node("GameplayHUD")
	var room2 := main.get_node("CinemaRoomAudioSystem/Room02Audio")
	var room3 := main.get_node("CinemaRoomAudioSystem/Room03Audio")

	player.global_position = Vector3(21.1, 1.5, 40.0)
	await physics_frame
	await physics_frame
	await create_timer(0.3).timeout
	_expect(player.get_current_room_id() == &"room_02", "Entering Room 2 did not select its zone")
	hud._update_state()
	_expect(hud._room_title.text == "SALA 2 — ROMÁNTICA", "Room 2 HUD title is wrong")

	room3._activated = true
	room3._mix = 1.0
	room3._update_mix()
	_expect(room3._music_players[0].volume_db <= -79.0, "Action front speaker leaks into Romance")
	_expect(room3._side_music_players[0].volume_db <= -79.0, "Action wall speaker leaks into Romance")
	room2._activated = true
	room2._mix = 1.0
	room2._update_mix()
	_expect(room2._music_players[0].volume_db > -79.0, "Romance speakers were silenced in their own room")
	player.set_current_room_id(&"left_corridor")
	room3._update_mix()
	_expect(room3._music_players[0].volume_db > -79.0, "Action music is missing from corridor distance mix")
	room3._activated = false
	room3._mix = 0.0
	room2._activated = false
	room2._mix = 0.0

	var seat := Node3D.new()
	main.add_child(seat)
	player._intro_active = false
	player._sitting_seat = seat
	player._sprint_unlocked = true
	player._sprint_duration = 1.0
	player._sprint_recharge_time = 1.0
	player._sprint_time_remaining = 0.2
	player._physics_process(0.2)
	_expect(player._sprint_time_remaining > 0.2, "Sprint did not recharge while seated")
	hud._update_sprint_bar(0.0)
	_expect(hud._sprint_bar.visible and hud._sprint_bar.size.y == 10.0, "Thin sprint bar is missing while recharging")
	_expect(hud._sprint_icon.visible and hud._sprint_icon.texture != null and hud._sprint_icon.size == Vector2(28, 28), "Sprint icon is missing or oversized")
	player._physics_process(1.0)
	hud._update_sprint_bar(0.0)
	_expect(not hud._sprint_bar.visible and not hud._sprint_icon.visible, "Full sprint bar did not hide while seated")
	player._sitting_seat = null

	hud._objective_queue.append({"id": "movie_watched_room_02", "kind": &"completed", "title": "Disfruta de la música", "description": "Sala 2 - Escucha la música completa sentado  +0,25 monedas"})
	hud._show_next_objective_toast()
	await process_frame
	await process_frame
	_expect(hud._objective_description.text == "Sala 2 · +0,25 monedas", "Music toast description did not fit the compact layout")
	_expect(hud._objective_panel.size.y <= 120.0, "Music toast still extends below its frame")

	main.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if failures.is_empty():
		print("AUDITORIUM_HUD_REGRESSIONS_OK")
		quit(0)
	else:
		print("AUDITORIUM_HUD_REGRESSIONS_FAILED: " + ", ".join(failures))
		quit(1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)
