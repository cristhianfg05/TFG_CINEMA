extends Node3D

var is_lit := false
var _illuminated_materials: Array[StandardMaterial3D] = []
var _lamps: Array[OmniLight3D] = []

func _ready() -> void:
	for mesh in find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			if material != null and (material.resource_name.contains("Palace_Gold") or material.resource_name.contains("Palace_Letters")):
				var own_material := material.duplicate() as StandardMaterial3D
				own_material.emission = own_material.albedo_color
				mesh.set_surface_override_material(surface, own_material)
				_illuminated_materials.append(own_material)
	for x in [-2.0, 0.0, 2.0]:
		var lamp := OmniLight3D.new()
		lamp.name = "MarqueeGlow"
		lamp.position = Vector3(x, 0.2, 0.55)
		lamp.light_color = Color("ffd68a")
		lamp.light_cull_mask = 1 << 10
		lamp.omni_range = 3.0
		lamp.omni_attenuation = 1.4
		lamp.shadow_enabled = false
		add_child(lamp)
		_lamps.append(lamp)
	_add_canopy_bulbs()
	set_lit(false)

func _add_canopy_bulbs() -> void:
	# In marquee-local coordinates the canopy lip is 73 cm towards the street.
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("ffcf78")
	brass.emission = Color("ffd889")
	_illuminated_materials.append(brass)
	var bulb := SphereMesh.new()
	bulb.radius = 0.044
	bulb.height = 0.088
	bulb.rings = 3
	bulb.radial_segments = 8
	bulb.material = brass
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = bulb
	batch.instance_count = 35
	for i in batch.instance_count:
		batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3((i - 17) * 0.20, -1.07, 0.78)))
	var lights := MultiMeshInstance3D.new()
	lights.name = "CanopyBulbs"
	lights.layers = 1 << 10
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lights.multimesh = batch
	add_child(lights)

func set_lit(enabled: bool) -> void:
	is_lit = enabled
	for material in _illuminated_materials:
		material.emission_enabled = enabled
		material.emission_energy_multiplier = 1.8 if enabled else 0.0
	for lamp in _lamps:
		lamp.light_energy = 0.65 if enabled else 0.0
