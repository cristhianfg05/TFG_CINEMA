extends SceneTree

const Music := preload("res://scripts/ending_music.gd")
const Credits := preload("res://scenes/ui/ending_credits.tscn")
var failures: Array[String] = []

func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/credits_test_settings.cfg")
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1920, 1080)
	# The same player must survive from a preceding scene into the credits.
	var previous_scene := Node.new()
	root.add_child(previous_scene)
	var music := Music.ensure_started(self)
	await process_frame
	music.seek(7.5)
	var original_id := music.get_instance_id()
	previous_scene.queue_free()
	await process_frame
	var scene := Credits.instantiate() as PalaceEndingCredits
	root.add_child(scene)
	await process_frame
	_check(scene._music.get_instance_id() == original_id, "Credits replaced the preceding music player")
	_check(scene._music.get_playback_position() >= 7.0, "Music restarted at credits transition")
	_check(music.bus == &"Music" and music.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Ending music is not a Music-bus loop")
	_check(scene._actors.size() == 16, "Credits decorations are incomplete")
	_check(scene._world.own_world_3d, "Credits props share the gameplay world")
	_check(scene.find_children("*", "RigidBody3D", true, false).is_empty(), "Credits props must not run rigidbody physics")
	_check(scene._logo.size.x <= 660 and scene._logo.size.y <= 310, "Logo exceeds the credit column")
	for card in range(scene.CARDS.size()):
		scene._show_card(card)
		scene._process(1.0)
		_check(scene._heading.text == scene.CARDS[card].heading and scene._stage.modulate.a > 0.9, "Credit card is not readable")
		_check(scene._names.get_rect().size.x <= 820, "Credits names escape the column")
	scene._show_card(0)
	for frame in 240:
		scene._process(1.0/60.0)
		for actor in scene._actors:
			var pivot := actor.pivot as Node3D
			_check(absf(pivot.position.x) >= 5.1, "Falling prop intrudes on central text")
	root.size = Vector2i(1280,720)
	await process_frame
	await process_frame
	scene._layout()
	# canvas_items stretch keeps logical 1920x1080 coordinates at a 720p window.
	var logical_size := root.get_visible_rect().size
	_check(scene._canvas.size.x * scene._canvas.scale.x <= logical_size.x + 0.5, "Credits exceed logical viewport width")
	_check(scene._canvas.size.y * scene._canvas.scale.y <= logical_size.y + 0.5, "Credits exceed logical viewport height")
	# Simulate the complete roll; finishing must transition instead of changing a save.
	scene._show_card(scene.CARDS.size()-1)
	scene._process(9.0)
	_check(scene._leaving, "Credits do not finish automatically")
	await create_timer(2.0).timeout
	_check(root.get_node_or_null(Music.NODE_NAME) == null, "Ending music leaked into the main menu")
	if is_instance_valid(scene): scene.queue_free()
	await process_frame
	if failures.is_empty():
		print("ENDING_CREDITS_SMOKE_OK")
		quit()
	else:
		for failure in failures: push_error(failure)
		quit(1)

func _check(condition: bool, message: String) -> void:
	if not condition and not failures.has(message): failures.append(message)
