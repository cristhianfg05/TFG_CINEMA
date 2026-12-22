extends RefCounted

# Thin scenic lighting attached to the existing interior. Batch all the little
# bulbs / strips of a room together and keep them out of physics and shadows.
var _poses: Array[Transform3D] = []
var _colors: Array[Color] = []


func strip(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var axis := b - a
	var frame := Basis(Quaternion(Vector3.RIGHT, axis.normalized()))
	_poses.append(Transform3D(frame.scaled_local(Vector3(axis.length(), width, width)), (a + b) * 0.5))
	_colors.append(color)


func suspend(models: Array[Node3D], height: float) -> void:
	for model in models:
		var hook := model.position + Vector3.UP * height
		strip(hook, Vector3(hook.x, 7.0, hook.z), 0.019, Color("7c7162"))


func festoon(a: Vector3, b: Vector3, drop: float) -> void:
	var count := ceili(a.distance_to(b) / 0.42)
	var previous := a
	for i in range(1, count + 1):
		var t := float(i) / count
		var at := a.lerp(b, t) - Vector3.UP * (4.0 * drop * t * (1.0 - t))
		strip(previous, at, 0.024, Color("604035"))
		var color := Color("ff986a") if i % 3 == 0 else Color("ffdb91")
		strip(at, at - Vector3.UP * 0.125, 0.085, color)
		previous = at


func chevrons(center: Vector3, direction: Vector3, scale: float) -> void:
	for i in 3:
		var tip := center + direction * (i - 0.5) * 0.48 * scale
		var color := Color("ff812f") if i == 2 else Color("d54819")
		for side in [-1, 1]:
			strip(tip, tip + (Vector3.UP * side * 0.57 - direction * 0.39) * scale, 0.115 * scale, color)


func attach(room: Node3D, label: String) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	var mesh := BoxMesh.new()
	mesh.material = material
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = _poses.size()
	for i in _poses.size():
		batch.set_instance_transform(i, _poses[i])
		batch.set_instance_color(i, _colors[i])
	var lights := MultiMeshInstance3D.new()
	lights.name = label
	lights.multimesh = batch
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(lights)


# Give the existing painted cutouts just enough bounce to read against the
# ceiling while the main lights are off. Share one override per model.
static func backlight(models: Array[Node3D], color: Color, strength: float) -> void:
	var material: StandardMaterial3D
	for model in models:
		var visual := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		if not material:
			material = visual.get_active_material(0).duplicate() as StandardMaterial3D
			material.emission_enabled = true
			material.emission_texture = material.albedo_texture
			material.emission = color
			material.emission_energy_multiplier = strength
		visual.material_override = material
