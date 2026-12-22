extends SceneTree

# Editable source for the static Palace controls guide. Left-click includes
# the hammer as requested for the upcoming shared-action binding.
class Diagram extends Node2D:
	const FONT := preload("res://assets/fonts/PalaceHUD-Bold.ttf")
	const GOLD := Color("dbab58")
	const CREAM := Color("f0dfba")
	const MUTED := Color("ad9b85")
	func text(at: Vector2, value: String, size := 26, color := CREAM) -> void:
		draw_string(FONT, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	func panel(rect: Rect2, fill: Color, border: Color, radius := 12, thickness := 2) -> void:
		var style := StyleBoxFlat.new()
		style.bg_color = fill
		style.border_color = border
		style.set_border_width_all(thickness)
		style.set_corner_radius_all(radius)
		draw_style_box(style, rect)
	func key(label: String, at: Vector2, width := 58.0, active := false, height := 43.0) -> void:
		panel(Rect2(at + Vector2(0, 5), Vector2(width, height)), Color("37393b"), Color("353032"), 5)
		panel(Rect2(at, Vector2(width, height)), Color("ece4cf") if active else Color("aeb1b1"), GOLD if active else Color("797e80"), 5)
		var font_size := 23 if label.length() < 4 else 17
		var measured := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		text(at + Vector2((width - measured.x) * 0.5, height * 0.5 + font_size * 0.34), label, font_size, Color("29282b"))
	func shortcut(at: Vector2, label: String, action: String, width := 100.0) -> void:
		panel(Rect2(at, Vector2(width, 40)), Color("33272b"), Color("82633c"), 5, 1)
		var measured := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
		text(at + Vector2((width - measured.x) * 0.5, 28), label, 24, GOLD)
		text(at + Vector2(width + 20, 28), action, 26)
	func arrow(points: Array[Vector2]) -> void:
		draw_polyline(PackedVector2Array(points), GOLD, 2.0, true)
		var d := (points[-1] - points[-2]).normalized()
		var side := Vector2(-d.y, d.x)
		draw_colored_polygon(PackedVector2Array([points[-1], points[-1] - d * 10 + side * 5, points[-1] - d * 10 - side * 5]), GOLD)
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1920, 1080), Color("151214"))
		# Quiet burgundy side folds and a fine frame match the Palace menus.
		for i in 12:
			draw_rect(Rect2(i * 7, 0, 5, 1080), Color(0.23, 0.055, 0.08, 0.18 * (1.0 - float(i) / 12.0)))
		panel(Rect2(36, 30, 1848, 1020), Color.TRANSPARENT, Color("584534"), 16, 1)
		text(Vector2(76, 82), "PALACE  /  GUÍA DE LA SESIÓN", 22, GOLD)
		text(Vector2(76, 140), "CONTROLES", 46)
		text(Vector2(1125, 129), "TODO LO NECESARIO PARA VOLVER A ABRIR", 23, MUTED)
		panel(Rect2(64, 174, 1190, 440), Color("211c20"), Color("695039"))
		panel(Rect2(1278, 174, 578, 440), Color("211c20"), Color("695039"))
		text(Vector2(92, 215), "01  TECLADO", 25, GOLD)
		text(Vector2(738, 215), "LAS TECLAS ACTIVAS ESTÁN EN DORADO", 19, MUTED)
		# Compact keyboard with staggered rows, raised keycaps and subtle bevels.
		panel(Rect2(92, 239, 1134, 344), Color("4a4b4e"), Color("6d6d6c"), 14, 3)
		key("ESC", Vector2(110, 254), 68, true, 34)
		for i in 12:
			key("F%d" % (i + 1), Vector2(216 + i * 65, 254), 56, false, 34)
		var numbers := ["º", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "'", "¡"]
		for i in numbers.size(): key(numbers[i], Vector2(110 + i * 65, 303), 58, i in [1, 2])
		key("BORRAR", Vector2(955, 303), 142)
		key("TAB", Vector2(110, 355), 94, true)
		for i in 12:
			var label: String = ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P", "[", "]"][i]
			key(label, Vector2(211 + i * 65, 355), 58, label in ["Q", "W", "E"])
		key("BLOQ", Vector2(110, 407), 114)
		for i in 11:
			var label: String = ["A", "S", "D", "F", "G", "H", "J", "K", "L", "Ñ", ";"][i]
			key(label, Vector2(231 + i * 65, 407), 58, label in ["A", "S", "D"])
		key("INTRO", Vector2(946, 407), 151)
		key("SHIFT", Vector2(110, 459), 145, true)
		for i in 10:
			var label: String = ["Z", "X", "C", "V", "B", "N", "M", ",", ".", "-"][i]
			key(label, Vector2(262 + i * 65, 459), 58, label == "B")
		key("SHIFT", Vector2(912, 459), 185)
		key("CTRL", Vector2(110, 511), 100, true)
		key("WIN", Vector2(217, 511), 70)
		key("ALT", Vector2(294, 511), 70)
		key("ESPACIO", Vector2(371, 511), 430, true)
		key("ALT GR", Vector2(808, 511), 100)
		key("FN", Vector2(915, 511), 70)
		key("CTRL", Vector2(992, 511), 105)
		# Mouse: left button has the same active-key accent as the keyboard.
		text(Vector2(1306, 215), "02  RATÓN", 25, GOLD)
		panel(Rect2(1322, 266, 160, 244), Color("888c90"), Color("535457"), 67, 3)
		panel(Rect2(1326, 262, 152, 238), Color("c3c5c3"), Color("929594"), 65, 2)
		panel(Rect2(1333, 275, 65, 98), Color("eadab6"), GOLD, 27, 2)
		draw_line(Vector2(1402, 266), Vector2(1402, 376), Color("777d80"), 3)
		panel(Rect2(1394, 291, 16, 38), Color("62666a"), Color("4e5357"), 7, 1)
		draw_line(Vector2(1332, 379), Vector2(1472, 379), Color("969b9c"), 2)
		text(Vector2(1514, 286), "CLIC IZQUIERDO", 26, GOLD)
		text(Vector2(1514, 333), "RECOGER", 28)
		text(Vector2(1514, 371), "BARRER", 28)
		text(Vector2(1514, 409), "ASPIRAR", 28)
		text(Vector2(1514, 447), "GOLPEAR CON LA MAZA", 22)
		arrow([Vector2(1503, 299), Vector2(1488, 299), Vector2(1488, 246), Vector2(1365, 246), Vector2(1365, 288)])
		text(Vector2(1320, 552), "MOVER EL RATÓN  →  MIRAR", 26)
		text(Vector2(1320, 586), "La acción depende de la herramienta equipada.", 20, MUTED)
		# Three short, aligned groups replace long crossed leader lines.
		for x in [64, 666, 1268]: panel(Rect2(x, 638, 588, 324), Color("1c181b"), Color("493d32"), 10, 1)
		text(Vector2(92, 681), "MOVIMIENTO", 26, GOLD)
		shortcut(Vector2(92, 705), "WASD", "Moverse")
		shortcut(Vector2(92, 759), "SHIFT", "Correr")
		shortcut(Vector2(92, 813), "CTRL", "Agacharse")
		shortcut(Vector2(92, 867), "ESPACIO", "Saltar", 130)
		text(Vector2(694, 681), "INTERACCIÓN", 26, GOLD)
		shortcut(Vector2(694, 705), "E", "Interactuar / entregar", 54)
		text(Vector2(768, 770), "Con bolsa: pulsar para soltar", 20, MUTED)
		text(Vector2(768, 798), "o mantener para lanzar.", 20, MUTED)
		shortcut(Vector2(694, 821), "Q", "Cambiar herramienta", 54)
		shortcut(Vector2(694, 875), "B", "Cerrar bolsa", 54)
		text(Vector2(768, 940), "Requiere la mejora de bolsas.", 19, MUTED)
		text(Vector2(1296, 681), "DIARIO Y HABILIDADES", 26, GOLD)
		shortcut(Vector2(1296, 705), "TAB", "Abrir el diario", 90)
		text(Vector2(1406, 770), "Objetivos, mejoras y archivo", 20, MUTED)
		shortcut(Vector2(1296, 798), "ESC", "Pausa / volver", 90)
		shortcut(Vector2(1296, 852), "1 / 2", "Usar habilidades", 90)
		text(Vector2(1406, 917), "Cuando estén desbloqueadas.", 19, MUTED)
		text(Vector2(76, 1007), "RECREATIVAS · Cada máquina muestra sus propios controles antes de jugar.", 22, MUTED)

func _initialize() -> void:
	call_deferred("_render")
func _render() -> void:
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = Vector2i(1920, 1080)
	var diagram := Diagram.new()
	root.add_child(diagram)
	for frame in 3: await process_frame
	await RenderingServer.frame_post_draw
	var path := "res://assets/pipeline/ui/controls_keyboard_mouse_v2.png"
	var error := root.get_texture().get_image().save_png(path)
	print("CONTROLS_V2_SAVED ", error_string(error))
	quit(0 if error == OK else 1)
