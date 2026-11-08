extends SceneTree

const SAVE_PATH := "res://.godot/auditorium_hud_visual_save.json"


func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE_PATH)
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.get_node("GameIntro").complete_immediately()
	var player := main.get_node("Player") as PlayerController
	player.global_position = Vector3(21.1, 1.5, 40.0)
	await create_timer(0.3).timeout
	var hud := main.get_node("GameplayHUD")
	hud._update_state()
	player._sprint_unlocked = true
	player._sprint_duration = 5.0
	player._sprint_time_remaining = 2.5
	hud._update_sprint_bar(0.0)
	hud._objective_queue.clear()
	hud._objective_toast_active = false
	hud._objective_queue.append({"id": "movie_watched_room_02", "kind": &"completed", "title": "Disfruta de la música", "description": "Sala 2 - Escucha la música completa sentado  +0,25 monedas"})
	hud._show_next_objective_toast()
	await create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	var path := "res://.godot/auditorium_hud_visual.png"
	print("AUDITORIUM_HUD_VISUAL ", root.get_texture().get_image().save_png(path))
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	quit(0)
