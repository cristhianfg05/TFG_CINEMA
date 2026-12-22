extends Node3D

# A private mesh/material copy keeps this worn fixture independent of room lights.
const Plafons := preload("res://scripts/cinema_ceiling_plafon_grid.gd")
var _light: OmniLight3D
var _diffuser: StandardMaterial3D
var _rng := RandomNumberGenerator.new()
var _remaining := 0.0
var _pulses := 0
var _dimmed := false

func _ready() -> void:
	_rng.randomize()
	var fixture := MeshInstance3D.new()
	fixture.name = "CeilingFixture"
	fixture.mesh = Plafons.get_lit_mesh().duplicate() as ArrayMesh
	fixture.scale = Vector3.ONE * 0.62
	fixture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for surface in fixture.mesh.get_surface_count():
		var material := fixture.mesh.surface_get_material(surface) as StandardMaterial3D
		if material != null and material.resource_name.contains("Diffuser"):
			_diffuser = material.duplicate() as StandardMaterial3D
			fixture.mesh.surface_set_material(surface, _diffuser)
	add_child(fixture)
	_light = OmniLight3D.new()
	_light.name = "FlickeringLight"
	_light.position.y = -0.18
	_light.light_color = Color("ffe0b4")
	_light.omni_range = 3.8
	_light.shadow_enabled = false
	add_child(_light)
	_apply_strength(1.0)
	_remaining = _rng.randf_range(2.0, 5.5)


func _process(delta: float) -> void:
	_remaining -= delta
	if _remaining > 0.0:
		return
	if _pulses == 0:
		_pulses = _rng.randi_range(2, 5)
		_dimmed = false
	_dimmed = not _dimmed
	_apply_strength(_rng.randf_range(0.12, 0.48) if _dimmed else _rng.randf_range(0.82, 1.0))
	if not _dimmed:
		_pulses -= 1
	_remaining = _rng.randf_range(0.045, 0.16)
	if _pulses == 0:
		_apply_strength(1.0)
		_remaining = _rng.randf_range(2.0, 6.5)


func _apply_strength(strength: float) -> void:
	_light.light_energy = 0.85 * strength
	if _diffuser:
		_diffuser.emission_energy_multiplier = 0.65 * strength
