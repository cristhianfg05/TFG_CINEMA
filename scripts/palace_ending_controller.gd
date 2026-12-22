extends Node

const Music := preload("res://scripts/ending_music.gd")
const STATISTICS := preload("res://scenes/ui/ending_statistics.tscn")
const CHECKPOINT := Vector3(14.75, 0.03, -12.1)

var _manager: GameplayManager
var _player: PlayerController
var _active := false
var _handing_to_credits := false
var _sequence: Tween
var _fade: ColorRect
var _walking := false
var _walk_time := 0.0
var _eye_height := 1.65

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("ending_controller")
	_manager = get_tree().get_first_node_in_group("gameplay_manager") as GameplayManager
	_player = get_tree().get_first_node_in_group("player") as PlayerController
	var menu := get_tree().get_first_node_in_group("upgrade_menu") as UpgradeMenu
	menu.document_reader_dismissed.connect(_on_reader_dismissed)
	var canvas := CanvasLayer.new()
	canvas.name = "EndingFade"
	# The final black covers the CRT too; ESC/settings remain above it (layer 80).
	canvas.layer = 70
	add_child(canvas)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(_fade)
	call_deferred("_restore_checkpoint")

func is_cinematic_active() -> bool:
	return _active

func _exit_tree() -> void:
	# Leaving through ESC > Main menu also removes this root-owned soundtrack.
	# Only the deliberate credits transition is allowed to preserve it.
	if _active and not _handing_to_credits:
		var music := get_tree().root.get_node_or_null(Music.NODE_NAME)
		if music != null: music.queue_free()

func _restore_checkpoint() -> void:
	if not _manager.loaded_save or not _manager.ending_checkpoint_ready:
		return
	_player.global_position = CHECKPOINT
	_player.rotation = Vector3.ZERO
	_player.head.rotation = Vector3.ZERO
	_player.head.position.y = _player.standing_eye_height
	_player.velocity = Vector3.ZERO
	_player.set_current_room_id(&"lobby")
	_player.reset_camera_interpolation()

func _on_reader_dismissed(document_id: String) -> void:
	if _active or document_id != "Doc12" or get_tree().paused:
		return
	if not _manager.is_document_found("Doc12") or not _manager.is_document_read("Doc12") or not _manager.is_recording_heard("18"):
		return
	var access := get_tree().get_first_node_in_group("palace_manual_exit")
	# Reading the archive from inside must never teleport the player outside.
	if access == null or not access.shutter.is_open or _player.global_position.z >= -15.5:
		return
	_start_ending()

func _start_ending() -> void:
	_active = true
	_manager.prepare_ending_checkpoint()
	_manager.set_vacuum_trigger_held(false)
	_player.set_cinematic_locked(true)
	_player.rotation.y = wrapf(_player.rotation.y, -PI, PI)
	_player.reset_camera_interpolation()
	get_tree().get_first_node_in_group("gameplay_hud").set_gameplay_hud_visible(false)
	# Discovery toasts belong to the archive layer, outside GameplayHUD.
	(get_tree().get_first_node_in_group("upgrade_menu") as CanvasLayer).hide()
	var intro := get_tree().get_first_node_in_group("game_intro")
	intro.get_node("RecordingCanvas").visible = false
	get_parent().get_node("RecordingDirector").set_process(false)
	_eye_height = _player.standing_eye_height
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_fade_cinema_audio()
	Music.ensure_started(get_tree())
	_sequence = create_tween()
	# Two or three steps away from Clara's note, staying on the front pavement.
	_walk_to(Vector3(14.75, 0.015, -20.0), 2.1)
	var exterior := get_parent().get_node("PalaceExterior")
	_sequence.parallel().tween_property(exterior, "rain_mix", 0.63, 1.8)
	_sequence.tween_callback(func(): _walking = false)
	_sequence.tween_property(_player.head, "position:y", _eye_height, 0.18)
	_sequence.tween_property(_player, "rotation:y", PI, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sequence.parallel().tween_property(_player.head, "rotation:x", deg_to_rad(28.0), 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sequence.tween_interval(0.12)
	# Let the last successful ignition linger in the rain before the fade.
	for flash in [[true, 0.12], [false, 0.20], [true, 0.18], [false, 0.12], [true, 0.35], [false, 0.16]]:
		_sequence.tween_callback(_set_palace_lit.bind(bool(flash[0])))
		_sequence.tween_interval(float(flash[1]))
	_sequence.tween_callback(_set_palace_lit.bind(true))
	_sequence.tween_interval(1.45)
	_sequence.tween_property(_fade, "modulate:a", 1.0, 1.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sequence.parallel().tween_property(exterior, "rain_mix", 0.0, 1.05)
	_sequence.tween_callback(_finish_ending)

func _walk_to(destination: Vector3, seconds: float) -> void:
	_sequence.tween_callback(func(): _walking = true)
	_sequence.tween_property(_player, "global_position", destination, seconds)
	# Turn towards the current leg without changing the camera abruptly.
	_sequence.parallel().tween_method(_face_walk_destination.bind(destination), 0.0, 1.0, minf(seconds, 0.9))
	_sequence.parallel().tween_property(_player.head, "rotation:x", 0.0, minf(seconds, 0.9))

func _face_walk_destination(_weight: float, destination: Vector3) -> void:
	var direction := destination - _player.global_position
	if Vector2(direction.x, direction.z).length() > 0.05:
		_player.rotation.y = lerp_angle(_player.rotation.y, atan2(-direction.x, -direction.z), 0.12)

func _process(delta: float) -> void:
	if not _active or not _walking:
		return
	_walk_time += delta
	_player.head.position.y = _eye_height + sin(_walk_time * 10.0) * 0.012

func _fade_cinema_audio() -> void:
	# Room controllers normally recalculate gain every frame. Freeze their mix
	# before fading their players, leaving the root-owned ending track untouched.
	var room_audio := get_parent().get_node("CinemaRoomAudioSystem")
	for controller in room_audio.get_children():
		controller.set_process(false)
	get_parent().get_node("CinemaGlobalMusic").set_process(false)
	var audio_fade := create_tween().set_parallel(true)
	var fading_players: Array[Node] = []
	var rain_audio: AudioStreamPlayer = get_parent().get_node("PalaceExterior").rain_audio
	for node in get_parent().find_children("*", "", true, false):
		if node == rain_audio:
			continue
		if (node is AudioStreamPlayer or node is AudioStreamPlayer3D) and node.bus in [&"Music", &"Ambience"]:
			fading_players.append(node)
			audio_fade.tween_property(node, "volume_db", -80.0, 1.5)
	audio_fade.chain().tween_callback(func():
		for player in fading_players:
			if is_instance_valid(player): player.stop()
	)

func _set_palace_lit(enabled: bool) -> void:
	get_parent().get_node("PalaceExterior").palace_sign.set_lit(enabled)

func _finish_ending() -> void:
	_manager.complete_palace_ending()
	# Explicit disk boundary while fully black; autosaves remain asynchronous
	# during the walk. Never replace the pre-door checkpoint with a street pose.
	_manager._save_progress()
	_handing_to_credits = true
	var summary := STATISTICS.instantiate() as PalaceEndingStatistics
	summary.statistics = _manager.get_ending_statistics()
	get_tree().change_scene_to_node(summary)
