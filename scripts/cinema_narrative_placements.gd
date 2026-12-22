extends Node3D

# Authored placements use existing document/collectible interactions and save IDs.
const DOCUMENT := preload("res://scenes/gameplay/document_pickup.tscn")
const COLLECTIBLE := preload("res://scenes/gameplay/collectible_pickup.tscn")

func _ready() -> void:
	call_deferred("_place")


func _place() -> void:
	_document("Doc3", Vector3(24.6, 0.035, 55.0), Vector3(0, 17, 0))
	_document("Doc4", Vector3(21.76, 0.91, 38.35), Vector3(0, -25, 0))
	_document("Doc5", Vector3(-14.9, 0.83, 16.3), Vector3(0, 12, 0))
	_document("Doc6", Vector3(13.1, 0.035, 16.8), Vector3(0, -13, 0))
	_document("Doc7", Vector3(24.1, 0.035, 13.7), Vector3(0, 23, 0))
	_document("Doc8", Vector3(-16.1, 0.035, 54.9), Vector3(0, -35, 0))
	_document("Doc9", Vector3(-10.035, 0.767, 39.7), Vector3(0, 9, 0))
	_document("Doc10", Vector3(23.1, 1.785, 7.6), Vector3(0, 31, 0))
	# Face the opening, clear of the figurine's interaction capsule.
	_document("Doc11", Vector3(37.50, 0.63, 20.0), Vector3(90, -90, 0))
	# Affixed to the exterior skin, clear of its outer face at z=-15.31.
	_document("Doc12", Vector3(17.00, 1.45, -15.35), Vector3(90, 180, 0))
	_collectible("dama_de_la_linterna", Vector3(37.27, 0.005, 20.65), Vector3(0, -30, 0))
	for i in 3:
		var ids := ["foto_primer_dia", "foto_despacho", "foto_sesion_familiar"]
		_collectible(ids[i], Vector3(37.36, 1.265, 19.10 + i * 0.90), Vector3(0, -90, 0))


func _document(id: String, at: Vector3, angles: Vector3) -> void:
	var document := DOCUMENT.instantiate() as Node3D
	document.name = "Document" + id
	document.set("document_id", id)
	document.position = at
	document.rotation_degrees = angles
	add_child(document)
	if id == "Doc12":
		for mesh in document.find_children("*", "MeshInstance3D", true, false):
			mesh.layers = 1 << 10


func _collectible(id: String, at: Vector3, angles: Vector3) -> void:
	var collectible := COLLECTIBLE.instantiate() as Node3D
	collectible.name = id.to_pascal_case()
	collectible.set("collectible_id", id)
	collectible.position = at
	collectible.rotation_degrees = angles
	add_child(collectible)
