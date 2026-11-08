class_name CinemaCeilingPlafonGrid
extends RefCounted

const PLAFON := preload("res://assets/pipeline/props/ceiling_plafon_gray.glb")
const RoomLights := preload("res://scripts/cinema_room_lights.gd")
const TARGET_SPACING := 5.2
const CEILING_UNDERSIDE_Y := 7.0
const CORRIDOR_LIGHT_ENERGY := 1.7
const CORRIDOR_LIGHT_RANGE := 6.5

static var _lit_mesh: ArrayMesh


static func add_to_room(room: Node3D, center_x: float, width: float, min_z: float, max_z: float, room_id: StringName, entry_at_max_z: bool) -> MultiMeshInstance3D:
	var source := PLAFON.instantiate() as Node3D
	var meshes := source.find_children("*", "MeshInstance3D", true, false)
	assert(meshes.size() == 1)
	var plafon_mesh := (meshes[0] as MeshInstance3D).mesh
	source.free()

	var columns := maxi(1, roundi(width / TARGET_SPACING))
	var rows := maxi(1, roundi((max_z - min_z) / TARGET_SPACING))
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = plafon_mesh
	instances.instance_count = columns * rows
	for row in rows:
		var z := min_z + (float(row) + 0.5) * (max_z - min_z) / float(rows)
		for column in columns:
			var x := center_x + (float(column) + 0.5 - float(columns) * 0.5) * width / float(columns)
			instances.set_instance_transform(row * columns + column, Transform3D(Basis.IDENTITY, Vector3(x, CEILING_UNDERSIDE_Y, z)))

	var fixtures := MultiMeshInstance3D.new()
	fixtures.name = "CeilingPlafonGrid"
	fixtures.multimesh = instances
	fixtures.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fixtures.set_script(RoomLights)
	fixtures.configure(room_id, columns, rows, center_x, width, min_z, max_z, entry_at_max_z, get_lit_mesh())
	room.add_child(fixtures)
	return fixtures


static func get_lit_mesh() -> ArrayMesh:
	if _lit_mesh == null:
		var source := PLAFON.instantiate() as Node3D
		var visual := source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		_lit_mesh = visual.mesh.duplicate() as ArrayMesh
		source.free()
		for surface in _lit_mesh.get_surface_count():
			var material := _lit_mesh.surface_get_material(surface) as StandardMaterial3D
			if material.resource_name.contains("Diffuser"):
				var lit_diffuser := material.duplicate() as StandardMaterial3D
				lit_diffuser.emission_enabled = true
				lit_diffuser.emission = Color("ffe8c8")
				lit_diffuser.emission_energy_multiplier = 0.65
				_lit_mesh.surface_set_material(surface, lit_diffuser)
	return _lit_mesh


static func add_lit_line(room: Node3D, label: String, center: Vector3, length: float, along_x: bool) -> MultiMeshInstance3D:
	var count := maxi(1, ceili(length / TARGET_SPACING))
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = get_lit_mesh()
	instances.instance_count = count
	var fixtures := MultiMeshInstance3D.new()
	fixtures.name = label
	fixtures.multimesh = instances
	fixtures.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(fixtures)
	for index in count:
		var offset := (float(index) + 0.5 - float(count) * 0.5) * length / float(count)
		var at := center + (Vector3.RIGHT if along_x else Vector3.FORWARD) * offset
		instances.set_instance_transform(index, Transform3D(Basis.IDENTITY, at))
		var light := OmniLight3D.new()
		light.name = "PlafonLight_%02d" % (index + 1)
		light.position = at - Vector3.UP * 0.18
		light.light_color = Color("ffe0b4")
		light.light_energy = CORRIDOR_LIGHT_ENERGY
		light.omni_range = CORRIDOR_LIGHT_RANGE
		light.shadow_enabled = false
		fixtures.add_child(light)
	return fixtures
