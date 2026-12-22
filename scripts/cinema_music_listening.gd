extends Node

signal listening_progress(elapsed: float, duration: float)

var _manager: GameplayManager
var _room: StringName = &""
var _elapsed := 0.0


func _ready() -> void:
	_manager = get_tree().get_first_node_in_group("gameplay_manager") as GameplayManager
	var player := get_tree().get_first_node_in_group("player") as PlayerController
	player.sat_in_cinema_seat.connect(_on_sat)
	player.stood_from_cinema_seat.connect(_on_stood)


func _process(delta: float) -> void:
	if _room.is_empty() or _manager.is_movie_watched(_room):
		return
	if not _manager.is_room_activated(_room) or not _manager.is_room_fully_clean(_room):
		return
	var audio := get_parent().get_node("CinemaRoomAudioSystem/Room%02dAudio" % int(String(_room).get_slice("_", 1)))
	if not audio.is_music_playing():
		return
	var loop_duration: float = audio.get_music_loop_duration()
	if loop_duration <= 0.0:
		return
	_elapsed = minf(_elapsed + delta, loop_duration)
	listening_progress.emit(_elapsed, loop_duration)
	if _elapsed >= loop_duration:
		# Keep the existing objective/save IDs so completed rewards survive the update.
		_manager.mark_movie_watched(_room)


func _on_sat(room_id: StringName, _seat_id: StringName) -> void:
	_room = room_id
	_elapsed = 0.0


func _on_stood(_room_id: StringName, _seat_id: StringName) -> void:
	_room = &""
	_elapsed = 0.0
	listening_progress.emit(0.0, 0.0)
