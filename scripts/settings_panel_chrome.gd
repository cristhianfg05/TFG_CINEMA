extends Control
## Decorative 2D surround for the Palace settings console. It never takes input.
## Drawn at the panel's design resolution, then scaled with the real controls.

const UI := preload("res://scripts/menu_ui.gd")
var _warm_glow: GradientTexture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.24, 0.62, 1.0])
	gradient.colors = PackedColorArray([Color(1.0, 0.60, 0.22, 0.30), Color(0.9, 0.42, 0.09, 0.13), Color(0.7, 0.29, 0.07, 0.04), Color.TRANSPARENT])
	_warm_glow = GradientTexture2D.new()
	_warm_glow.gradient = gradient
	_warm_glow.width = 256
	_warm_glow.height = 256
	_warm_glow.fill = GradientTexture2D.FILL_RADIAL
	_warm_glow.fill_from = Vector2(0.5, 0.5)
	_warm_glow.fill_to = Vector2(1.0, 0.5)
	resized.connect(queue_redraw)


func _draw() -> void:
	if _warm_glow == null:
		return
	var outer := Rect2(Vector2.ZERO, size)
	var surround := UI.style(Color("100e10"), Color("b6873e"), 2)
	surround.set_corner_radius_all(22)
	surround.shadow_color = Color(0, 0, 0, 0.65)
	surround.shadow_size = 22
	surround.shadow_offset = Vector2(0, 12)
	draw_style_box(surround, outer)
	var plate_rect := Rect2(136, 60, size.x - 272, size.y - 84)
	var plate := UI.style(Color("221a18"), Color("473223"), 2)
	plate.set_corner_radius_all(22)
	plate.shadow_color = Color(0, 0, 0, 0.6)
	plate.shadow_size = 10
	plate.shadow_offset = Vector2(0, 6)
	draw_style_box(plate, plate_rect)
	var inset := UI.style(Color("191516"), Color("63452b"), 1)
	inset.set_corner_radius_all(17)
	draw_style_box(inset, plate_rect.grow(-9))
	# Broad, stylized reflected light, rather than a costly live 3D fixture.
	draw_texture_rect(_warm_glow, Rect2(size.x * 0.5 - 390, -130, 780, 450), false)
	for x in [72.0, size.x - 64.0]:
		draw_line(Vector2(x + 3, 18), Vector2(x + 3, size.y - 20), Color("070709"), 10)
		draw_line(Vector2(x, 18), Vector2(x, size.y - 20), Color("39291e"), 6)
		draw_line(Vector2(x - 2, 18), Vector2(x - 2, size.y - 20), Color("5d3e24"), 1)
	_draw_vent(Rect2(18, 112, 104, 208))
	_draw_switches(Rect2(size.x - 108, 112, 88, 284))
	for point in [plate_rect.position + Vector2(24, 18), Vector2(plate_rect.end.x - 24, plate_rect.position.y + 18), plate_rect.end - Vector2(24, 18), Vector2(plate_rect.position.x + 24, plate_rect.end.y - 18)]:
		draw_bolt(self, point, 4.5)
	var lamp := Rect2(size.x * 0.5 - 124, -7, 248, 29)
	var lamp_style := UI.style(Color("29201b"), Color("65462c"), 2)
	lamp_style.set_corner_radius_all(9)
	lamp_style.shadow_color = Color(0, 0, 0, 0.75)
	lamp_style.shadow_size = 6
	draw_style_box(lamp_style, lamp)
	draw_style_box(UI.style(Color("171417"), Color("171417"), 0), lamp.grow_individual(-9, -4, -9, -10))
	var diffuser := UI.style(Color("ffd789"), Color("c58c38"), 1)
	diffuser.set_corner_radius_all(6)
	draw_style_box(diffuser, Rect2(lamp.position.x + 12, 14, lamp.size.x - 24, 8))


func _draw_vent(rect: Rect2) -> void:
	var border := UI.style(Color("2d211a"), Color("73502e"), 1)
	border.shadow_color = Color(0, 0, 0, 0.8)
	border.shadow_size = 6
	draw_style_box(border, rect)
	draw_style_box(UI.style(Color("08090c"), Color("483326"), 2), rect.grow_individual(-14, -22, -14, -22))
	for index in 7:
		var y := rect.position.y + 31 + index * 22
		var warm := 1.0 - absf(float(index) - 4.0) / 5.0
		draw_rect(Rect2(rect.position.x + 16, y + 4, rect.size.x - 32, 9), Color("181515"))
		draw_line(Vector2(rect.position.x + 16, y), Vector2(rect.end.x - 16, y), Color("8d6235") * Color(warm, warm, warm, 1), 3)
		draw_line(Vector2(rect.position.x + 16, y + 12), Vector2(rect.end.x - 16, y + 12), Color("040507"), 3)
	for offset in [Vector2(9, 10), Vector2(rect.size.x - 9, 10), Vector2(9, rect.size.y - 10), rect.size - Vector2(9, 10)]:
		draw_bolt(self, rect.position + offset, 3.0)


func _draw_switches(rect: Rect2) -> void:
	var box := UI.style(Color("271d19"), Color("63432a"), 1)
	box.shadow_color = Color(0, 0, 0, 0.7)
	box.shadow_size = 5
	draw_style_box(box, rect)
	var x := rect.get_center().x
	var off := Vector2(x, rect.position.y + 34)
	draw_circle(off, 22, Color("4a3020"))
	draw_circle(off, 20, Color("110f10"))
	draw_circle(off, 17, Color("241b17"))
	var indicator := Vector2(x, rect.position.y + 98)
	draw_texture_rect(_warm_glow, Rect2(indicator - Vector2(80, 80), Vector2(160, 160)), false)
	draw_circle(indicator, 24, Color("120f10"))
	draw_circle(indicator, 21, Color("916335"))
	draw_circle(indicator, 17, Color("e6ad56"))
	draw_circle(indicator, 12, Color("ffdb8b"))
	draw_arc(indicator, 17, PI, TAU, 24, Color("ffe4a3"), 2, true)
	var dial := Vector2(x, rect.position.y + 209)
	for index in 11:
		var angle := deg_to_rad(140.0 + float(index) * 26.0)
		var direction := Vector2(cos(angle), sin(angle))
		draw_line(dial + direction * 31, dial + direction * 37, Color("9c6b36"), 2, true)
	draw_circle(dial + Vector2(2, 4), 27, Color("09090b"))
	draw_circle(dial, 26, Color("5b3c26"))
	draw_circle(dial, 23, Color("1c1716"))
	draw_arc(dial, 20, deg_to_rad(200), deg_to_rad(330), 24, Color("705035"), 2, true)
	draw_line(dial + Vector2(-8, -19), dial + Vector2(-4, -9), Color("d6a255"), 3, true)
	for y in [rect.position.y + 65, rect.position.y + 150]:
		draw_line(Vector2(rect.position.x + 1, y), Vector2(rect.end.x - 1, y), Color("6e492a"), 1)
	for offset in [Vector2(9, 10), Vector2(rect.size.x - 9, 10), Vector2(9, rect.size.y - 10), rect.size - Vector2(9, 10)]:
		draw_bolt(self, rect.position + offset, 3.0)


static func draw_bolt(canvas: CanvasItem, point: Vector2, radius := 6.0) -> void:
	canvas.draw_circle(point + Vector2(1, 2), radius + 1, Color("09090b"))
	canvas.draw_circle(point, radius, Color("997044"))
	canvas.draw_circle(point + Vector2(0, 1), radius - 1.5, Color("35251a"))
	canvas.draw_line(point + Vector2(-radius * 0.4, radius * 0.4), point + Vector2(radius * 0.4, -radius * 0.4), Color("0b0b0c"), 2, true)
