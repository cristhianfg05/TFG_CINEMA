extends RefCounted

# Close numerical seams where floors meet each other or the shell walls.
# Only the collision extends; the visible floor keeps its original dimensions.
static func seal(body: Node3D, ceiling_height: float) -> void:
	for child in body.get_children():
		if child is CollisionShape3D and child.shape is BoxShape3D:
			var shape := child.shape as BoxShape3D
			shape.size += Vector3(0.04, 0.0, 0.04)
			child.set_meta("interior_height", ceiling_height)
			child.add_to_group("cinema_interior_floor")
			return
