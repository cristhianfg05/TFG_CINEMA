extends RefCounted

# These are the dimensions of the three GLB silhouettes in metres at the
# established 1.55 visual scale: half-width, rear edge and front edge.
const EXTENTS := {
	"ButacaEstandar": Vector3(0.51, -0.438, 0.434),
	"ButacaPlegada": Vector3(0.48, -0.424, 0.419),
	"ButacaRota": Vector3(0.50, -0.453, 0.450),
}
const EDGE_BEVEL := 0.035
static var _shapes: Dictionary = {}


static func add_to_seat(seat: StaticBody3D, visual: Node3D) -> void:
	var variant := String(visual.name)
	if not _shapes.has(variant):
		var extents: Vector3 = EXTENTS[variant]
		_shapes[variant] = [
			_build_shape(extents.x, extents.y + 0.12, extents.z, -0.045, 0.76),
			_build_shape(extents.x, extents.y, -0.09, 0.58, 1.24),
		]
	for part in 2:
		var collision := CollisionShape3D.new()
		collision.name = "SeatBaseCollision" if part == 0 else "SeatBackrestCollision"
		collision.shape = _shapes[variant][part]
		collision.rotation.y = visual.rotation.y
		seat.add_child(collision)


static func _build_shape(half_width: float, back: float, front: float, bottom: float, top: float) -> ConvexPolygonShape3D:
	# Two overlapping, flat-topped convex parts follow the cushion/armrests
	# and the taller backrest. The flat upper surfaces let the capsule land
	# and slide out of adjacent-seat gaps without opposing sloped normals.
	# Bevel only the plan corners, keeping the lateral width at full height.
	var points := PackedVector3Array()
	for side in [-1.0, 1.0]:
		for height in [bottom, top]:
			points.append(Vector3(side * (half_width - EDGE_BEVEL), height, back))
			points.append(Vector3(side * (half_width - EDGE_BEVEL), height, front))
			points.append(Vector3(side * half_width, height, back + EDGE_BEVEL))
			points.append(Vector3(side * half_width, height, front - EDGE_BEVEL))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	shape.margin = 0.025
	return shape
