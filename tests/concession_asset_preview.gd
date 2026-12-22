extends Node3D

const MODELS := [
	"res://assets/models/source/decoration/MostradorPalomitas.glb",
	"res://assets/models/source/decoration/Palomitero.glb",
]

func _ready() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("292630")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.65
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40,-30,0)
	sun.light_energy = 1.6
	add_child(sun)
	for i in MODELS.size():
		var model := (load(MODELS[i]) as PackedScene).instantiate() as Node3D
		add_child(model)
		var bounds := AABB()
		var initialized := false
		var triangles := 0
		for mesh in model.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = mesh.global_transform * mesh.get_aabb()
			bounds = bounds.merge(box) if initialized else box
			initialized = true
			for surface in mesh.mesh.get_surface_count():
				triangles += mesh.mesh.surface_get_array_index_len(surface) / 3
		print("CONCESSION_ASSET ", MODELS[i], " bounds=", bounds.size, " triangles=", triangles)
		# Preview instances only: source files, materials and import settings stay intact.
		var factor := 3.4 / maxf(bounds.size.x, maxf(bounds.size.y,bounds.size.z))
		model.scale = Vector3.ONE * factor
		model.position = Vector3(-2.3 if i == 0 else 2.3,0.25,0) - Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z) * factor
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 10.5
	add_child(camera)
	camera.look_at_from_position(Vector3(5,4.2,9),Vector3(0,1.2,0))
	camera.current = true
	var overlay := CanvasLayer.new()
	add_child(overlay)
	var label := Label.new()
	label.text = "MostradorPalomitas.glb (izquierda)     |     Palomitero.glb (derecha)"
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position.y = 35
	label.add_theme_font_size_override("font_size",24)
	overlay.add_child(label)
