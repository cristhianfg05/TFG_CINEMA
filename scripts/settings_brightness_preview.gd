extends Control
## A small calibration illustration, using the menu palette and the same
## brightness multiplier as Environment. Labels remain unaffected for readability.

const UI := preload("res://scripts/menu_ui.gd")
var brightness := 1.0:
	set(value):
		brightness = value
		queue_redraw()


func _ready() -> void:
	custom_minimum_size.y = 148
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var width := (size.x - 16.0) * 0.5
	for index in 2:
		var x := (width + 16.0) * index
		var gain := 1.0 if index == 0 else brightness
		var title := "REFERENCIA · 100 %" if index == 0 else "TU AJUSTE · %d %%" % roundi(brightness * 100)
		draw_string(UI.FONT, Vector2(x, 20), title, HORIZONTAL_ALIGNMENT_LEFT, width, 20, UI.CREAM if index == 0 else UI.GOLD)
		var rect := Rect2(x, 32, width, 108)
		draw_style_box(UI.style(Color("17191d"), Color("554a41") if index == 0 else UI.GOLD), rect)
		# Three depth planes and the seats make changes in both shadows and
		# highlights visible without affecting the rest of the menu's colours.
		var wall := Rect2(x + 8, 40, width - 16, 92)
		draw_rect(wall, _lit(Color("363039"), gain))
		draw_rect(Rect2(x + 8, 92, width - 16, 40), _lit(Color("18151d"), gain))
		draw_rect(Rect2(x + width * 0.29 - 4, 46, width * 0.42 + 8, 43), _lit(Color("17191d"), gain))
		draw_rect(Rect2(x + width * 0.29, 50, width * 0.42, 35), _lit(Color("b2a78d"), gain))
		for side in [0.12, 0.84]:
			draw_rect(Rect2(x + width * side, 44, width * 0.04, 45), _lit(Color("5d2733"), gain))
		for row in 2:
			for seat in 7:
				var sx := x + width * (0.13 + seat * 0.105) + row * width * 0.025
				var sy := 97.0 + row * 18
				draw_rect(Rect2(sx, sy, width * 0.07, 13), _lit(Color("71303a") if row == 0 else Color("401f2b"), gain))
				draw_rect(Rect2(sx, sy, width * 0.07, 2), _lit(Color("91604d") if row == 0 else Color("5d3738"), gain))


func _lit(color: Color, gain: float) -> Color:
	return Color(color.r * gain, color.g * gain, color.b * gain, color.a)
