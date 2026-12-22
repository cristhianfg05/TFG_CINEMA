extends RefCounted

const FONT := preload("res://assets/fonts/PalaceHUD-Bold.ttf")
const CREAM := Color("f3dfb0")
const GOLD := Color("e4ae4f")
const Pointer := preload("res://scripts/pointer_theme.gd")


static func style(color: Color, border := Color("665046"), width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(6)
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	return box


static func theme() -> Theme:
	var result := Theme.new()
	result.default_font = FONT
	result.default_font_size = 24
	for kind in ["Button", "OptionButton", "CheckButton"]:
		result.set_stylebox("normal", kind, style(Color("29252a")))
		result.set_stylebox("hover", kind, style(Color("71303a"), GOLD, 2))
		result.set_stylebox("pressed", kind, style(Color("42141d"), GOLD, 2))
		result.set_stylebox("disabled", kind, style(Color("202126"), Color("3f3b3c")))
		result.set_stylebox("focus", kind, style(Color.TRANSPARENT, Color("f3c64e"), 3))
		result.set_color("font_color", kind, CREAM)
		result.set_color("font_hover_color", kind, Color.WHITE)
		result.set_color("font_focus_color", kind, Color.WHITE)
		result.set_color("font_disabled_color", kind, Color("777477"))
	result.set_color("font_color", "Label", CREAM)
	result.set_stylebox("panel", "PanelContainer", style(Color("17191d"), GOLD, 2))
	result.set_stylebox("panel", "PopupMenu", style(Color("17191d"), GOLD, 2))
	result.set_stylebox("panel", "AcceptDialog", style(Color("17191d"), GOLD, 2))
	result.set_stylebox("embedded_border", "Window", style(Color("42141d"), GOLD, 2))
	result.set_color("title_color", "Window", CREAM)
	result.set_color("font_color", "PopupMenu", CREAM)
	result.set_stylebox("hover", "PopupMenu", style(Color("71303a"), GOLD))
	result.set_stylebox("slider", "HSlider", _slider_track(Color("382f33"), Color("665046")))
	result.set_stylebox("grabber_area", "HSlider", _slider_track(GOLD, GOLD))
	result.set_stylebox("grabber_area_highlight", "HSlider", _slider_track(Color("f3c64e"), CREAM))
	result.set_stylebox("focus", "HSlider", style(Color.TRANSPARENT, GOLD, 2))
	result.set_icon("grabber", "HSlider", _slider_thumb(CREAM))
	result.set_icon("grabber_highlight", "HSlider", _slider_thumb(Color("f3c64e")))
	result.set_icon("grabber_disabled", "HSlider", _slider_thumb(Color("8f8985")))
	return result


static func _slider_track(color: Color, border: Color) -> StyleBoxFlat:
	var box := style(color, border)
	box.content_margin_left = 0
	box.content_margin_right = 0
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	box.set_corner_radius_all(3)
	return box


static func _slider_thumb(color: Color) -> Texture2D:
	# Small vector UI handle; no imported art or external dependency.
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="32"><path d="M6 2 H18 L22 6 V26 L18 30 H6 L2 26 V6 Z" fill="#%s" stroke="#17191d" stroke-width="2"/><path d="M10 11 V21 M14 11 V21" stroke="#71303a" stroke-width="2"/></svg>' % color.to_html(false)
	var image := Image.new()
	image.load_svg_from_string(svg)
	return ImageTexture.create_from_image(image)


static func archive_tab(button_node: Button, selected: bool) -> void:
	# Same palette, border weights and selected paper tab as the Tab archive.
	var normal := style(CREAM if selected else Color("42141d"), GOLD if selected else Color("71303a"), 3 if selected else 2)
	normal.set_corner_radius_all(7)
	button_node.add_theme_stylebox_override("normal", normal)
	button_node.add_theme_stylebox_override("hover", style(Color("f3c64e"), CREAM, 3))
	button_node.add_theme_stylebox_override("pressed", style(GOLD, CREAM, 3))
	button_node.add_theme_stylebox_override("focus", style(Color.TRANSPARENT, Color("f3c64e"), 3))
	button_node.add_theme_color_override("font_color", Color("17191d") if selected else CREAM)
	button_node.add_theme_color_override("font_focus_color", Color("17191d") if selected else CREAM)
	button_node.add_theme_color_override("font_hover_color", Color("17191d"))
	button_node.add_theme_color_override("font_pressed_color", Color("17191d"))


static func wire_focus(control: Control, focus_on_hover := true) -> void:
	control.focus_mode = Control.FOCUS_ALL
	if focus_on_hover:
		control.mouse_entered.connect(func():
			if control.is_visible_in_tree() and not (control is BaseButton and control.disabled):
				control.grab_focus()
		)
	if control is BaseButton:
		Pointer.set_button_cursor(control)


static func button(text: String, action: Callable) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size.y = 56
	result.pressed.connect(action)
	wire_focus(result)
	return result
