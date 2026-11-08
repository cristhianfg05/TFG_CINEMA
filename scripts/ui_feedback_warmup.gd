extends RefCounted

# Compile/draw notification styles and font sizes during the opening, without
# showing a discovery, changing objective state or playing its sound.
static func prepare(owner: Node, panel: Control) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var viewport := SubViewport.new()
	viewport.name = "FeedbackWarmup"
	viewport.size = Vector2i(640, 240)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	owner.add_child(viewport)
	var copy := panel.duplicate(0) as Control
	viewport.add_child(copy)
	copy.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	copy.position = Vector2(8, 8)
	copy.size = Vector2(600, 160)
	copy.show()
	copy.modulate = Color.WHITE
	for child in copy.find_children("*", "Control", true, false):
		child.show()
		child.modulate = Color.WHITE
		if child is Label and child.text.is_empty():
			child.text = "Documento encontrado"
		if child.name == "FallingStamp":
			child.position = Vector2(5, 5)
	await RenderingServer.frame_post_draw
	viewport.queue_free()
