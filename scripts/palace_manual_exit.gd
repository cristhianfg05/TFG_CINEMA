extends Area3D

signal exit_opened
@export var shutter_path: NodePath
var shutter: RollerShutterDoor
var _manager: GameplayManager
var _audio: AudioStreamPlayer3D

func _ready() -> void:
	add_to_group("palace_manual_exit")
	shutter = get_node(shutter_path) as RollerShutterDoor
	_manager = get_tree().get_first_node_in_group("gameplay_manager") as GameplayManager
	_audio = AudioStreamPlayer3D.new()
	_audio.stream = preload("res://assets/audio/sfx/doors/lobby_shutter_open_01.wav")
	_audio.bus = &"World"
	_audio.volume_db = -12.0
	_audio.max_distance = 18.0
	add_child(_audio)

func is_available() -> bool:
	return _manager != null and _manager.is_recording_heard("18")

func get_interaction_prompt() -> String:
	if shutter == null or shutter.is_open or shutter.is_animating(): return ""
	if is_available(): return "[E] Abrir la persiana de entrada"
	if _manager != null and _manager.is_recording_found("18"):
		return "Escucha la última grabación antes de salir"
	return "La persiana de entrada sigue cerrada"

func interact(player: Node) -> void:
	if shutter == null or shutter.is_open or not is_available(): return
	if player is not Node3D or (player as Node3D).global_position.distance_to(global_position) > 3.5: return
	if get_tree().paused: return
	_manager.prepare_ending_checkpoint()
	shutter.open_door()
	_audio.play()
	collision_layer = 0
	exit_opened.emit()

func set_focused(_focused: bool) -> void:
	pass
