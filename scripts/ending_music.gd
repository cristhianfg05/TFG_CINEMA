class_name EndingMusicTrack
extends AudioStreamPlayer

const TRACK := preload("res://assets/audio/music/ending_piano_02.wav")
const NODE_NAME := "PalaceEndingMusic"
var _fade: Tween

# Owned by the root so changing from the exterior to credits preserves playback.
# Repeated calls never restart an already playing cue.
static func ensure_started(tree: SceneTree) -> EndingMusicTrack:
	var existing := tree.root.get_node_or_null(NODE_NAME) as EndingMusicTrack
	if existing != null:
		return existing
	var player := EndingMusicTrack.new()
	player.name = NODE_NAME
	tree.root.add_child(player)
	return player

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	bus = &"Music"
	var loop := TRACK.duplicate() as AudioStreamWAV
	loop.loop_begin = 0
	loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream = loop
	volume_db = -60.0
	play()
	_fade = create_tween()
	_fade.tween_property(self, "volume_db", -5.0, 1.8)

func fade_out(seconds := 1.6) -> void:
	if _fade and _fade.is_valid(): _fade.kill()
	_fade = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade.tween_property(self, "volume_db", -60.0, seconds)
	_fade.tween_callback(queue_free)
