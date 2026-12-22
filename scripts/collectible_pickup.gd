class_name CollectiblePickup
extends Area3D

const CollectibleCatalog := preload("res://resources/collectibles/collectible_catalog.gd")
const FIGURINE_LENGTH_METERS := 0.24

@export var collectible_id := ""

@onready var visual_root: Node3D = $VisualRoot

var _collected := false


func _ready() -> void:
	add_to_group("collectible_pickup")
	var manager = get_tree().get_first_node_in_group("gameplay_manager")
	if manager == null:
		push_error("CollectiblePickup '%s' requiere GameplayManager." % name)
		_disable_invalid_pickup()
		return
	manager.collectible_found.connect(_on_collectible_found)
	if not manager.has_collectible_definition(collectible_id):
		push_error("CollectiblePickup '%s' usa un collectible_id desconocido: '%s'." % [name, collectible_id])
		_disable_invalid_pickup()
		return
	if manager.is_collectible_found(collectible_id):
		_collected = true
		queue_free()
		return
	var definition: Dictionary = manager.get_collectible_definition(collectible_id)
	var model_scene := definition.get("model_scene") as PackedScene
	if model_scene == null:
		push_error("La figura '%s' no tiene model_scene." % collectible_id)
		_disable_invalid_pickup()
		return
	var model := model_scene.instantiate() as Node3D
	model.name = "CollectibleModel"
	visual_root.add_child(model)
	# Only the world pickup is scaled. The collection preview keeps its own framing.
	# The imported figures have different silhouettes, so normalise their longest
	# edge instead of applying one scale to every GLB.
	var is_photo := String(definition.get("display_type", "")) == "photo"
	model.rotation_degrees.x = 0.0 if is_photo else -90.0
	var size := _visual_bounds(model).size
	var longest_edge := maxf(size.x, maxf(size.y, size.z))
	if longest_edge > 0.001:
		model.scale = Vector3.ONE * ((0.42 if is_photo else FIGURINE_LENGTH_METERS) / longest_edge)
	model.position.y = -_visual_bounds(model).position.y + 0.012
	if is_photo:
		var interaction_shape := $InteractionShape as CollisionShape3D
		var photo_shape := BoxShape3D.new()
		photo_shape.size = Vector3(0.45, 0.34, 0.06)
		interaction_shape.shape = photo_shape
		interaction_shape.position = Vector3(0, 0.17, 0)
	if not manager.has_meta("figure_material_warmup"):
		manager.set_meta("figure_material_warmup", true)
		call_deferred("_prewarm_figures")


func _prewarm_figures() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var viewport := SubViewport.new()
	viewport.name = "FigureMaterialWarmup"
	viewport.size = Vector2i(320, 128)
	viewport.own_world_3d = true
	viewport.msaa_3d = get_viewport().msaa_3d
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.0
	camera.position = Vector3(0, 0, 8)
	viewport.add_child(camera)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, -25, 0)
	viewport.add_child(light)
	for index in 10:
		var definition := CollectibleCatalog.get_definition_by_number(index + 1)
		var scene := definition.get("model_scene") as PackedScene
		if scene == null:
			continue
		var copy := scene.instantiate() as Node3D
		viewport.add_child(copy)
		var bounds := _visual_bounds(copy)
		copy.scale = Vector3.ONE * (0.55 / maxf(bounds.size.length(), 0.01))
		copy.position = Vector3(float(index % 5) - 2.0, 0.5 - float(index / 5), 0) - bounds.get_center() * copy.scale.x
	await RenderingServer.frame_post_draw
	viewport.queue_free()


func _visual_bounds(model: Node3D) -> AABB:
	var bounds := AABB()
	var first := true
	for mesh_node in model.find_children("*", "MeshInstance3D", true, false):
		var instance := mesh_node as MeshInstance3D
		if instance.mesh == null:
			continue
		var mesh_bounds := instance.mesh.get_aabb()
		for corner in 8:
			var local_point := visual_root.to_local(instance.to_global(mesh_bounds.get_endpoint(corner)))
			if first:
				bounds = AABB(local_point, Vector3.ZERO)
				first = false
			else:
				bounds = bounds.expand(local_point)
	return bounds


func get_interaction_prompt() -> String:
	var manager = get_tree().get_first_node_in_group("gameplay_manager")
	var is_photo: bool = manager != null and String(manager.get_collectible_definition(collectible_id).get("display_type", "")) == "photo"
	return "" if _collected else ("E — Recoger fotografía" if is_photo else "E — Recoger figura")


func interact(_player: Node) -> void:
	if _collected:
		return
	var manager = get_tree().get_first_node_in_group("gameplay_manager")
	var is_photo: bool = manager != null and String(manager.get_collectible_definition(collectible_id).get("display_type", "")) == "photo"
	if manager and manager.collect_collectible(collectible_id, self, "Fotografía encontrada" if is_photo else "Figura encontrada"):
		_collected = true


func set_focused(_focused: bool) -> void:
	# The floor prop stays visually unchanged, even when it can be picked up.
	pass


func collect() -> void:
	_collected = true
	set_focused(false)
	collision_layer = 0
	collision_mask = 0
	hide()
	process_mode = Node.PROCESS_MODE_DISABLED
	remove_from_group("collectible_pickup")
	# Freeing an imported figure during interaction stalls the renderer on
	# first use. Keep this small inert node until the scene is unloaded.


func _on_collectible_found(found_collectible_id: String) -> void:
	if found_collectible_id == collectible_id and not _collected:
		collect()


func _disable_invalid_pickup() -> void:
	visible = false
	collision_layer = 0
	collision_mask = 0
