extends MultiMeshInstance3D

signal row_powered(row_index: int)

const SWITCH_SOUND := preload("res://assets/audio/sfx/world/ceiling_light_on_01.wav")
const ACTIVATION_DELAYS := {&"room_01": 8.0, &"room_02": 9.0, &"room_03": 5.0, &"room_04": 14.0}
const HOUSE_COLORS := {&"room_02": Color("ffcfcb"), &"room_03": Color("ffe0b4"), &"room_04": Color("b4dcf6")}

@export var row_interval := 0.65
@export var switch_volume_db := -10.0
@export var activation_delay := 8.0

var room_id: StringName
var active_row_count := 0
var _columns: int
var _rows: int
var _entry_at_max_z: bool
var _positions: Array[Vector3] = []
var _lit_rows: Array[MultiMeshInstance3D] = []
var _row_audio: Array[AudioStreamPlayer3D] = []
var _timer: Timer
var _running := false
var _lit_mesh: Mesh


func configure(id: StringName, columns: int, rows: int, center_x: float, width: float, min_z: float, max_z: float, entry_at_max_z: bool, lit_mesh: Mesh) -> void:
	room_id = id
	_columns = columns
	_rows = rows
	_entry_at_max_z = entry_at_max_z
	_lit_mesh = lit_mesh
	activation_delay = ACTIVATION_DELAYS[id]
	for row in rows:
		for column in columns:
			_positions.append(Vector3(center_x + (float(column) + 0.5 - float(columns) * 0.5) * width / float(columns), 7.0, min_z + (float(row) + 0.5) * (max_z - min_z) / float(rows)))


func _ready() -> void:
	_build_rows()
	_timer = Timer.new()
	_timer.name = "RowActivationTimer"
	_timer.one_shot = true
	_timer.timeout.connect(_power_next_row)
	add_child(_timer)
	call_deferred("_bind_activation")


func _bind_activation() -> void:
	var manager := get_tree().get_first_node_in_group("gameplay_manager") as GameplayManager
	if manager == null:
		push_error("Ceiling lights require GameplayManager.")
		return
	manager.room_activated.connect(_on_room_activated)
	# Saved activation restores the finished state silently, including a save
	# made while the previous session was waiting for the first row.
	if manager.is_room_activated(room_id):
		while active_row_count < _rows:
			_enable_row(active_row_count, false)
			active_row_count += 1


func _build_rows() -> void:
	var sound := AudioStreamRandomizer.new()
	sound.add_stream(0, SWITCH_SOUND)
	sound.random_pitch = 1.01
	sound.random_volume_offset_db = 0.2
	for row in _rows:
		var view := MultiMeshInstance3D.new()
		view.name = "LitRow_%02d" % (row + 1)
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = _lit_mesh
		instances.instance_count = _columns
		view.multimesh = instances
		view.visible = false
		add_child(view)
		for column in _columns:
			var at := _positions[row * _columns + column]
			instances.set_instance_transform(column, Transform3D(Basis.IDENTITY, at))
			var light := SpotLight3D.new()
			light.name = "Plafon_%02d" % (column + 1)
			light.position = at - Vector3.UP * 0.18
			light.rotation.x = -PI * 0.5
			light.light_color = HOUSE_COLORS.get(room_id, Color("ffe0b4"))
			light.light_energy = 2.5
			light.spot_range = 11.0
			light.spot_angle = 32.0
			light.spot_attenuation = 0.8
			light.shadow_enabled = false
			light.distance_fade_enabled = true
			light.distance_fade_begin = 40.0
			light.distance_fade_length = 15.0
			view.add_child(light)
		_lit_rows.append(view)
		var audio := AudioStreamPlayer3D.new()
		audio.name = "RowSwitch_%02d" % (row + 1)
		audio.stream = sound
		audio.bus = &"World"
		audio.volume_db = switch_volume_db
		audio.unit_size = 12.0
		audio.max_db = -8.0
		audio.max_distance = 70.0
		audio.position = (_positions[row * _columns] + _positions[row * _columns + _columns - 1]) * 0.5 - Vector3.UP * 0.4
		add_child(audio)
		_row_audio.append(audio)


func _on_room_activated(id: StringName) -> void:
	if id != room_id or _running or active_row_count == _rows:
		return
	_running = true
	_timer.start(activation_delay)


func _power_next_row() -> void:
	_enable_row(active_row_count, true)
	active_row_count += 1
	if active_row_count < _rows:
		_timer.start(row_interval)
	else:
		_running = false


func _enable_row(order: int, play_sound: bool) -> void:
	var row := _rows - 1 - order if _entry_at_max_z else order
	_lit_rows[row].visible = true
	for column in _columns:
		# The lit batch replaces the same unlit fixtures, avoiding coplanar faces.
		multimesh.set_instance_transform(row * _columns + column, Transform3D(Basis.from_scale(Vector3.ZERO), _positions[row * _columns + column]))
	if play_sound:
		_row_audio[row].volume_db = switch_volume_db
		_row_audio[row].play()
		row_powered.emit(row)
