extends Node3D

# All trim sits on the public face of the existing walls. Local +Z faces the viewer.
const FONT := preload("res://assets/fonts/PalaceHUD-Bold.ttf")
const PRINT := preload("res://shaders/palace_archive_print.gdshader")
const RUNNER := preload("res://shaders/palace_runner.gdshader")
const DARK := preload("res://resources/materials/cinema_charcoal.tres")
const EAST := PI * 0.5
const WEST := -PI * 0.5
const HONEY := Color("ffba69")
const SEAFOAM := Color("73d6cf")

var _brass := StandardMaterial3D.new()
var _opal := StandardMaterial3D.new()
var _trim := {}
var _prints: Array[ShaderMaterial] = []


func _ready() -> void:
	name = "PalacePublicAreas"
	_brass.albedo_color = Color("d69a4e")
	_brass.roughness = 0.46
	_opal.albedo_color = Color("ffe6af")
	_opal.emission_enabled = true
	_opal.emission = Color("ffc477")
	_opal.emission_energy_multiplier = 1.65
	for art in LeftWingBlockout.OFFICE_POSTERS:
		var paper := ShaderMaterial.new()
		paper.shader = PRINT
		paper.set_shader_parameter("art", art)
		_prints.append(paper)
	_entrance()
	_manager_wing()
	_memory_wing()


func _entrance() -> void:
	_runner(Vector3(15.1, 0, 1.15), 2.82, 29.8, 0.0)
	_marquee("P A L A C E", Vector3(14.86, 3.73, -14.81), 0, 4.0, true)
	_marquee("PALOMITAS", Vector3(14.95, 3.33, 24.55), PI, 4.2, true)
	_marquee("TAQUILLA", Vector3(18.31, 2.99, -9.65), WEST, 2.55)
	_marquee("BAR", Vector3(12.0, 3.0, 12.42), EAST, 1.88)
	_marquee("SALAS  1 · 2 · 3", Vector3(11.22, 3.73, 18.5), EAST, 3.05)
	_marquee("SALA  4", Vector3(18.27, 3.73, 18.5), WEST, 2.6)
	# Recessed poster bays alternate with the waiting areas along the long walls.
	_gallery(Vector3(11.93, 1.44, -8.0), EAST, [1, 2])
	_gallery(Vector3(18.37, 1.44, -1.0), WEST, [3, 4])
	_gallery(Vector3(11.93, 1.44, 6.1), EAST, [4, 3])
	_gallery(Vector3(18.37, 1.78, 11.75), WEST, [2], 0.70)
	_fan(Vector3(11.93, 1.34, -0.57), EAST)
	_fan(Vector3(18.37, 1.12, 6.0), WEST)
	for side in [EAST, WEST]:
		var x := 11.93 if side == EAST else 18.37
		for z in [-12.66, -4.0, 3.0, 9.0, 14.85]:
			_sconce(Vector3(x, 0, z), side, HONEY)
		_box(Vector3(x, 0, 0), side, Vector3(0, 2.55, 0.06), Vector3(29.8, 0.037, 0.04), _brass)
		_box(Vector3(x, 0, 0), side, Vector3(0, 0.13, 0.015), Vector3(29.8, 0.26, 0.05), DARK)
	_light(Vector3(14.85, 3.22, -13.6), HONEY, 4.0)
	_light(Vector3(14.95, 3.08, 22.8), HONEY, 4.3)
	_flush_trim("Foyer")


func _manager_wing() -> void:
	_runner(Vector3(-0.49, 0, 21.32), 2.30, 20.25, EAST)
	_marquee("DESPACHO", Vector3(-11.77, 3.48, 18.5), EAST, 2.38)
	_marquee("VESTÍBULO", Vector3(10.77, 3.73, 18.5), WEST, 2.68)
	_marquee("SALA  1", Vector3(9, 3.73, 15.43), 0, 2.50)
	_marquee("SALA  2", Vector3(9, 3.73, 24.77), PI, 2.50)
	_marquee("SALA  3", Vector3(-8, 3.73, 24.77), PI, 2.50)
	_gallery(Vector3(-5.3, 1.44, 15.32), 0, [1, 2, 3])
	_gallery(Vector3(1.69, 1.55, 24.82), PI, [2], 0.84)
	_fan(Vector3(-0.2, 1.32, 15.32), 0)
	_sconce(Vector3(-9.0, 0, 15.32), 0, HONEY)
	_sconce(Vector3(-1.78, 0, 15.32), 0, HONEY)
	_sconce(Vector3(4.91, 0, 15.32), 0, HONEY)
	_sconce(Vector3(10.87, 0, 22.2), WEST, HONEY)
	_sconce(Vector3(-11.87, 0, 21.25), EAST, HONEY)
	_light(Vector3(-10.65, 2.5, 23.29), SEAFOAM, 2.8)
	_flush_trim("Cafe")


func _memory_wing() -> void:
	_runner(Vector3(27.5, 0, 19.13), 2.52, 16.0, EAST)
	_marquee("SALA  4", Vector3(27.9, 3.73, 15.23), 0, 2.56)
	_marquee("VESTÍBULO", Vector3(18.72, 3.73, 18.5), EAST, 2.68)
	_marquee("RECREATIVAS", Vector3(21.54, 3.02, 24.8), PI, 2.77)
	_gallery(Vector3(28.3, 1.82, 24.86), PI, [1, 2, 3, 4], 0.68)
	_fan(Vector3(22.31, 1.15, 15.17), 0)
	_sconce(Vector3(25.02, 0, 24.86), PI, SEAFOAM)
	_sconce(Vector3(32.62, 0, 24.86), PI, SEAFOAM)
	_sconce(Vector3(20.24, 0, 15.17), 0, HONEY)
	_sconce(Vector3(24.03, 0, 15.17), 0, HONEY)
	_sconce(Vector3(32.46, 0, 15.17), 0, HONEY)
	for z in [16.05, 23.95]:
		_sconce(Vector3(36.76, 0, z), WEST, HONEY)
	_light(Vector3(21.54, 2.50, 23.2), SEAFOAM, 3.1)
	_flush_trim("Gallery")


func _marquee(caption: String, at: Vector3, yaw: float, width: float, bulbs := false) -> void:
	var height := 1.02 if bulbs else 0.63
	_box(at, yaw, Vector3.ZERO, Vector3(width, height, 0.13), _brass)
	_box(at, yaw, Vector3(0, 0, 0.07), Vector3(width - 0.09, height - 0.09, 0.06), DARK)
	for side in [-1, 1]:
		for i in range(-1, 2):
			var length := (0.95 if bulbs else 0.48) - 0.13 * absf(i)
			var pos := Vector3(side * (width + length) * 0.5, i * height * 0.21, 0)
			_box(at, yaw, pos, Vector3(length, 0.055, 0.07), _brass)
		if bulbs:
			for i in 19:
				var pos := Vector3((i - 9) * (width - 0.34) / 18, side * 0.39, 0.115)
				_box(at, yaw, pos, Vector3(0.062, 0.062, 0.052), _opal)
	var text := Label3D.new()
	text.text = caption
	text.font = FONT
	text.font_size = 80
	text.pixel_size = minf(height * 0.55 / 80, (width - 0.32) / FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 80).x)
	text.outline_size = 0
	text.modulate = Color("ffdf9a")
	text.rotation.y = yaw
	text.position = at + text.basis.z * 0.11
	add_child(text)


func _gallery(center: Vector3, yaw: float, rooms: Array, scale_factor := 1.0) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.17, 1.755) * scale_factor
	var axis := Basis(Vector3.UP, yaw)
	for i in rooms.size():
		var at := center + axis.x * (i - (rooms.size() - 1) * 0.5) * 1.58 * scale_factor
		_box(at, yaw, Vector3.ZERO, Vector3(1.36, 1.96, 0.08) * scale_factor, DARK)
		_box(at, yaw, Vector3(0, 0, 0.048), Vector3(1.25, 1.84, 0.036) * scale_factor, _brass)
		var art := MeshInstance3D.new()
		art.mesh = quad
		art.material_override = _prints[rooms[i] - 1]
		art.transform = Transform3D(axis, at + axis.z * 0.07)
		art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(art)
		_box(at, yaw, Vector3(0, scale_factor, 0.065), Vector3(1.31 * scale_factor, 0.05, 0.13), _brass)
		_box(at, yaw, Vector3(0, scale_factor - 0.042, 0.09), Vector3(1.14 * scale_factor, 0.034, 0.07), _opal)


func _fan(at: Vector3, yaw: float) -> void:
	# A stepped sunburst above the banquettes, in the same brass as the marquees.
	for i in range(-5, 6):
		var ray := Vector3.UP.rotated(Vector3.BACK, i * 0.24)
		var length := 1.03 - 0.11 * (absi(i) % 2)
		_box(at, yaw, ray * length * 0.5 + Vector3.BACK * 0.04, Vector3(0.048, length, 0.03), _brass, i * 0.24)
	for i in 3:
		_box(at, yaw, Vector3(0, i * 0.083, 0.07), Vector3(2.84 - i * 0.32, 0.042, 0.044), _brass)


func _sconce(at: Vector3, yaw: float, tint: Color) -> void:
	_box(at, yaw, Vector3(0, 2.2, 0.04), Vector3(0.29, 4.4, 0.1), DARK)
	_box(at, yaw, Vector3(0, 2.2, 0.10), Vector3(0.063, 4.4, 0.035), _brass)
	for i in range(-1, 2):
		var height := 1.08 - absf(i) * 0.39
		var pos := Vector3(i * 0.145, 2.28, 0.15)
		_box(at, yaw, pos, Vector3(0.13, height + 0.14, 0.085), _brass)
		_box(at, yaw, pos + Vector3.BACK * 0.052, Vector3(0.098, height, 0.069), _opal)
	_light(at + Vector3.UP * 2.34 + Vector3.BACK.rotated(Vector3.UP, yaw) * 0.52, tint, 3.35)


func _light(at: Vector3, tint: Color, radius: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.light_energy = 1.24
	light.omni_range = radius
	light.shadow_enabled = false
	add_child(light)


func _runner(at: Vector3, width: float, length: float, yaw: float) -> void:
	var rug := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, length)
	var textile := ShaderMaterial.new()
	textile.shader = RUNNER
	textile.set_shader_parameter("dimensions", plane.size)
	plane.material = textile
	rug.mesh = plane
	rug.position = at + Vector3.UP * 0.002
	rug.rotation.y = yaw
	rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rug)


# Batch the repeated brass rails, lights and frames by material and area.
func _box(at: Vector3, yaw: float, offset: Vector3, size: Vector3, material: Material, roll := 0.0) -> void:
	var axes := Basis(Vector3.UP, yaw)
	if not _trim.has(material):
		_trim[material] = []
	var orientation := axes * Basis(Vector3.BACK, roll)
	_trim[material].append(Transform3D(orientation * Basis.from_scale(size), at + axes * offset))


func _flush_trim(zone: String) -> void:
	for material in _trim:
		var boxes := MultiMesh.new()
		boxes.transform_format = MultiMesh.TRANSFORM_3D
		boxes.mesh = BoxMesh.new()
		boxes.instance_count = _trim[material].size()
		for i in boxes.instance_count:
			boxes.set_instance_transform(i, _trim[material][i])
		var trim := MultiMeshInstance3D.new()
		trim.name = zone + "Trim"
		trim.multimesh = boxes
		trim.material_override = material
		trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(trim, true)
	_trim.clear()
