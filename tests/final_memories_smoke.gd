extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", "res://.godot/final_memories_test_save.json")
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/final_memories_test_settings.cfg")
	call_deferred("_run")

func _run() -> void:
	var save := "res://.godot/final_memories_test_save.json"
	if FileAccess.file_exists(save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(main)
	await process_frame
	main.get_node("GameIntro").complete_immediately()
	await physics_frame
	var manager := main.get_node("GameplayManager") as GameplayManager
	var expansion := main.get_node("CinemaExpansionBlockout")
	var player := main.get_node("Player")
	_check(get_nodes_in_group("document_pickup").size() == 12, "All twelve documents must exist")
	_check(get_nodes_in_group("collectible_pickup").size() == 13, "Ten figures and three photographs must exist")
	_check(manager.get_total_collectible_count() == 13, "Archive must expose 13 items")
	_check(is_equal_approx(expansion.get_node("MemoryBackWall").position.x - 0.12 - 37.03, 0.5), "Niche interior is not 0.5 m deep")
	_check(expansion.get_node_or_null("FinalRoomTemporaryBackstop") == null, "Old backstop remains")
	var lamp := expansion.get_node("MemoryCeilingLight")
	_check(lamp.get_node("FlickeringLight").light_energy > 0.0, "Ceiling lamp is off")
	var strengths: Dictionary = {}
	lamp.set_process(false)
	for i in 1200:
		lamp._process(0.025)
		strengths[snappedf(lamp.get_node("FlickeringLight").light_energy, 0.01)] = true
	_check(strengths.size() > 5, "Ceiling light does not vary irregularly")
	var world := main.get_world_3d().direct_space_state
	var block_ray := PhysicsRayQueryParameters3D.create(Vector3(35.5, 1.45, 19.1), Vector3(37.38, 1.45, 19.1), 1)
	var blocked := world.intersect_ray(block_ray)
	_check(not blocked.is_empty() and blocked.collider.is_in_group("final_brick_barrier"), "Photos are accessible through sealed wall")
	for id in ["foto_primer_dia", "foto_despacho", "foto_sesion_familiar"]:
		var pickup := _pickup(id)
		_check(pickup.get_interaction_prompt().contains("fotografía"), "Wrong photo prompt")
		pickup.interact(player)
	_check(not manager.is_recording_found("09") and not manager.is_recording_found("10") and not manager.is_recording_found("17"), "Photos incorrectly count as figures")
	_check(not manager.is_recording_found("18"), "Goodbye fired without final letter")
	for definition in manager.get_collectible_definitions(false):
		if int(definition.number) < 10:
			_pickup(String(definition.id)).interact(player)
	_check(manager.is_recording_found("09") and manager.is_recording_found("10") and not manager.is_recording_found("17"), "Nine-figure milestone is wrong")
	_pickup("dama_de_la_linterna").interact(player)
	_check(manager.is_recording_found("17"), "Tenth figure does not unlock recording 17")
	_check(manager.get_found_collectible_count() == 13, "Photos or final figure not registered")
	for doc in get_nodes_in_group("document_pickup"):
		if doc.document_id == "Doc11":
			doc.interact(player)
	_check(manager.is_document_found("Doc11"), "Final letter cannot be collected")
	_check(manager.is_recording_found("18"), "Three photos and final letter did not unlock goodbye")
	main.get_node("RecordingDirector")._on_document_closed("Doc11")
	_check(manager.is_recording_found("16"), "Closing final letter does not discover recording 16")
	var director := main.get_node("RecordingDirector")
	_check(director._pending.find("16") < director._pending.find("18"), "Goodbye should follow pending letter recording")
	manager.final_wall_open = true
	expansion.get_node("FutureFinalRoomBrickBarrier")._restore_visual_state()
	await physics_frame
	block_ray.to.x = 37.75
	var open_hit := world.intersect_ray(block_ray)
	_check(not open_hit.is_empty() and open_hit.collider.name == "MemoryBackWall", "Rear wall must stop the open doorway")
	# Inspect support under floor notes, ignoring collectible interaction areas.
	for id in ["Doc3", "Doc4", "Doc6", "Doc7", "Doc8", "Doc9", "Doc10"]:
		var doc := main.get_node("NarrativePlacements/Document" + id) as Node3D
		var at := doc.global_position
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.02, at + Vector3.DOWN * 0.3, 5)
		var hit := world.intersect_ray(ray)
		print("DOCUMENT_SUPPORT ", id, " at=", at, " hit=", hit.get("position"), " collider=", hit.get("collider"))
		_check(not hit.is_empty(), "Unsupported document " + id)
	# Every TAB section freezes captions and both audio streams, including the
	# live abilities/objectives tabs; ESC keeps the same pause behaviour.
	director.set_process(false)
	var intro := main.get_node("GameIntro") as GameIntro
	intro._start_recording("18")
	intro._start_recording_line(0)
	intro._update_recording(0.15)
	var menu := main.get_node("UpgradeMenu") as UpgradeMenu
	for section in [&"abilities", &"objectives", &"documents", &"collectibles", &"recordings"]:
		menu.open_menu(section)
		var elapsed := intro._recording_elapsed
		var characters := intro._recording_text.visible_characters
		intro._update_recording(0.5)
		_check(intro._recording_elapsed == elapsed and intro._recording_text.visible_characters == characters, "TAB did not freeze text: " + String(section))
		_check(intro._typing_player.stream_paused and not intro._recording_panel.visible, "TAB did not pause/hide recording: " + String(section))
		menu.close_menu()
		intro._update_recording(0.1)
		_check(intro._recording_elapsed > elapsed and not intro._typing_player.stream_paused, "Recording did not resume: " + String(section))
	var pause_menu := main.get_node("PauseMenu")
	pause_menu.toggle_pause()
	var before_pause := intro._recording_elapsed
	intro._update_recording(0.5)
	_check(intro._recording_elapsed == before_pause and intro._typing_player.stream_paused, "ESC did not freeze recording")
	pause_menu.toggle_pause()
	intro._update_recording(0.1)
	_check(intro._recording_elapsed > before_pause and not intro._typing_player.stream_paused, "ESC did not resume recording")
	manager._save_progress()
	main.queue_free()
	await process_frame
	var restored := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(restored)
	await process_frame
	var loaded := restored.get_node("GameplayManager") as GameplayManager
	_check(loaded.get_found_collectible_count() == 13 and loaded.is_document_found("Doc11"), "Discoveries did not persist")
	_check(loaded.is_recording_found("18"), "Final recording discovery did not persist")
	_check(get_nodes_in_group("collectible_pickup").is_empty(), "Collected items respawned")
	restored.queue_free()
	await process_frame
	if FileAccess.file_exists(save): DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
	if failures.is_empty():
		print("FINAL_MEMORIES_SMOKE_OK")
		quit(0)
	else:
		for failure in failures: push_error(failure)
		quit(1)

func _pickup(id: String) -> Node:
	for item in get_nodes_in_group("collectible_pickup"):
		if item.collectible_id == id: return item
	return null

func _check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)
