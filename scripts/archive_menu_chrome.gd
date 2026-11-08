extends Control
## Palace archive surround: folder tabs, bronze edges and film perforations.
## All coordinates use the same 1920 x 1080 design canvas as the controls.

const UI := preload("res://scripts/menu_ui.gd")
var selected_tab := 0:
	set(value):
		selected_tab = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	for index in 5:
		var x := 480.0 + index * 238.0
		var y := 96.0 - (6.0 if index == selected_tab else 0.0)
		var points := PackedVector2Array([Vector2(x + 10, 141), Vector2(x + 25, y + 10), Vector2(x + 37, y), Vector2(x + 196, y), Vector2(x + 210, y + 10), Vector2(x + 228, 141)])
		draw_colored_polygon(points, Color("684126") if index == selected_tab else Color("42291f"))
		draw_polyline(points, Color("ba843b"), 2, true)
	var cover := UI.style(Color("35191c"), Color("be873d"), 2)
	cover.set_corner_radius_all(28)
	cover.shadow_color = Color(0, 0, 0, 0.62)
	cover.shadow_size = 18
	cover.shadow_offset = Vector2(0, 10)
	draw_style_box(cover, Rect2(228, 124, 1464, 828))
	var inset := UI.style(Color("171214"), Color("7b5030"), 2)
	inset.set_corner_radius_all(23)
	draw_style_box(inset, Rect2(237, 132, 1446, 812))
	var spine := UI.style(Color("3b1d20"), Color("734229"), 1)
	spine.set_corner_radius_all(14)
	draw_style_box(spine, Rect2(248, 137, 216, 62))
	var body := UI.style(Color("100f12"), Color("d0a04a"), 2)
	body.set_corner_radius_all(23)
	body.shadow_color = Color(0, 0, 0, 0.55)
	body.shadow_size = 7
	draw_style_box(body, Rect2(244, 208, 1432, 730))
	var inner := UI.style(Color.TRANSPARENT, Color("57402b"), 1)
	inner.set_corner_radius_all(18)
	draw_style_box(inner, Rect2(252, 216, 1416, 714))
	var hole := UI.style(Color("5c371e"), Color("986432"), 1)
	hole.set_corner_radius_all(5)
	hole.shadow_color = Color(0, 0, 0, 0.8)
	hole.shadow_size = 3
	for index in 12:
		var y := 247.0 + index * 58.0
		draw_style_box(hole, Rect2(268, y, 21, 26))
		draw_line(Vector2(272, y + 3), Vector2(284, y + 3), Color("2c1b15"), 2)


static func draw_corner_marks(canvas: Control, rect: Rect2, color: Color) -> void:
	for corner in [rect.position, Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), rect.end]:
		var direction := Vector2(1 if corner.x == rect.position.x else -1, 1 if corner.y == rect.position.y else -1)
		canvas.draw_polyline(PackedVector2Array([corner + Vector2(19, 0) * direction, corner, corner + Vector2(0, 19) * direction]), color, 2, true)
