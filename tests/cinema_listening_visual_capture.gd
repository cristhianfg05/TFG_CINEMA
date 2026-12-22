extends SceneTree

const SAVE := "res://.godot/pec4_listening_capture.json"


func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/pec4_listening_capture.cfg")
	call_deferred("_run")


func _run() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	root.size = Vector2i(1280, 720)
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for frame in 5: await physics_frame
	main.get_node("GameIntro").complete_immediately()
	main.get_node("GameIntro")._recording_canvas.hide()
	var player := main.get_node("Player") as PlayerController
	var manager := main.get_node("GameplayManager") as GameplayManager
	manager.first_room_exit_seen = true
	var hud := main.get_node("GameplayHUD")
	var listening := main.get_node("CinemaMusicListening")
	listening.set_process(false)
	var registry := manager.get_dense_registry()
	for number in range(1, 5):
		var room := StringName("room_%02d" % number)
		var path := "Room%02dBlockout/" % number + ("Room02Screen" if number == 2 else "Screen")
		var screen := main.get_node(path) as Node3D
		var seat: CinemaSeatInteractable
		var nearest := INF
		for item in get_nodes_in_group("cinema_seat"):
			if item.room_id != room: continue
			var offset: Vector3 = item.seat_body.global_position - screen.global_position
			var distance := absf(offset.x) + absf(absf(offset.z) - (23.0 if number == 4 else 13.0))
			if distance < nearest:
				nearest = distance
				seat = item
		player.global_position = seat.seat_body.global_position + Vector3.FORWARD.rotated(Vector3.UP, seat.facing_y) * 1.05
		player.rotation.y = seat.facing_y
		player.velocity = Vector3.ZERO
		player.reset_camera_interpolation()
		if number == 1: await _capture("idle")
		for i in registry.entries.size():
			if registry.entries[i].room == room:
				registry.remove_entry(i)
		manager.remaining_trash = 0
		manager.room_trash_remaining[String(room)] = 0
		hud._initialize_objective_states()
		if not manager.activate_room(room) or not player.sit_in_cinema_seat(seat):
			push_error("Cannot sit in " + String(room))
			quit(1)
			return
		await create_timer(0.9).timeout
		var audio := main.get_node("CinemaRoomAudioSystem/Room%02dAudio" % number)
		if number == 1:
			listening.set_process(true)
			await create_timer(8.0).timeout
		else:
			if number == 4:
				# Wait for the delayed ceiling lights to reach all rows.
				await create_timer(26.0).timeout
			listening._process(audio.get_music_loop_duration() * (0.18 * number))
		var panel := hud._music_panel as Panel
		if not panel.is_visible_in_tree() or absf(panel.get_rect().get_center().x - panel.get_parent().size.x * 0.5) > 1.0:
			push_error("Missing listening HUD in " + String(room))
			quit(1)
			return
		await _capture(String(room))
		if number == 1:
			var before := manager.coins
			await create_timer(audio.get_music_loop_duration() - 8.0 + 1.4).timeout
			print("LIVE_LISTENING ", hud._objective_title.text, " ", hud._objective_description.text, " reward=", manager.coins - before)
			if not manager.is_movie_watched(room) or panel.visible or manager.coins - before != 25 or not hud._objective_panel.visible or hud._objective_title.text != "Disfruta de la música":
				push_error("Live seated loop did not finish")
				quit(1)
				return
			await _capture("complete")
			listening.set_process(false)
		player.stand_up_from_cinema_seat()
		await create_timer(0.75).timeout
		if number == 4:
			await _capture_seating(main.get_node("Room04Blockout"))
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	quit(0)


func _capture_seating(room: Node3D) -> void:
	var rows := {}
	var seats := get_nodes_in_group("room_04_seat")
	var visible := 0
	for seat in seats:
		rows[seat.position.z] = int(rows.get(seat.position.z, 0)) + 1
		var visual := seat.get_node(String(seat.get_meta("seat_variant"))) as Node3D
		if visual.is_visible_in_tree() and not visual.find_children("*", "MeshInstance3D", true, false).is_empty():
			visible += 1
	print("FEAR_ROOM seats=", seats.size(), " visible_models=", visible, " rows=", rows.values())
	var camera := Camera3D.new()
	room.add_child(camera)
	camera.make_current()
	camera.position = Vector3(-44, 1.7, -10.5)
	camera.look_at(room.to_global(Vector3(-44, 2.8, -40)))
	await _capture("entrance")
	camera.position = Vector3(-44, 3.45, -16.3)
	camera.look_at(room.to_global(Vector3(-44, 1.3, -34)))
	await _capture("rear")
	camera.position = Vector3(-44, 4.65, -14)
	camera.look_at(room.to_global(Vector3(-44, 0.6, -29)))
	await _capture("overview")


func _capture(label: String) -> void:
	for frame in 4: await process_frame
	await RenderingServer.frame_post_draw
	var path := "res://.godot/pec4_listening_%s.png" % label
	print("LISTENING_CAPTURE ", label, " ", root.get_texture().get_image().save_png(path))
