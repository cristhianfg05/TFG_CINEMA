extends SceneTree

# Authoring source for the static controls PNG. Uses the game's own HUD font.
class Diagram extends Node2D:
	const FONT := preload("res://assets/fonts/PalaceHUD-Bold.ttf")
	const GOLD := Color("e4ae4f")
	const CREAM := Color("f3dfb0")
	var keys: Dictionary = {}

	func text(at: Vector2, message: String, size := 27, color := CREAM) -> void:
		for line in message.split("\n"):
			draw_string(FONT, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
			at.y += size + 8

	func key(label: String, at: Vector2, width := 52.0, highlighted := false) -> void:
		var face := StyleBoxFlat.new()
		face.bg_color = Color("c7cbd0") if not highlighted else Color("e0ded5")
		face.border_color = GOLD if highlighted else Color("747e88")
		face.set_border_width_all(3 if highlighted else 2)
		face.set_corner_radius_all(4)
		face.shadow_color = Color(0, 0, 0, 0.25)
		face.shadow_size = 3
		var rect := Rect2(at, Vector2(width, 50))
		draw_style_box(face, rect)
		var size := 26 if label.length() < 5 else 20
		var measured := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
		draw_string(FONT, at + Vector2((width - measured.x) * 0.5, 34), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("262b30"))
		keys[label] = rect.get_center()

	func arrow(points: Array[Vector2]) -> void:
		draw_polyline(PackedVector2Array(points), GOLD, 3, true)
		var tip := points[-1]
		var direction := (tip - points[-2]).normalized()
		var side := Vector2(-direction.y, direction.x)
		draw_colored_polygon(PackedVector2Array([tip, tip - direction * 13 + side * 6, tip - direction * 13 - side * 6]), GOLD)

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1920, 1080), Color("17191d"))
		var body := StyleBoxFlat.new()
		body.bg_color = Color("626a73")
		body.border_color = Color("8c959e")
		body.set_border_width_all(3)
		body.set_corner_radius_all(12)
		draw_style_box(body, Rect2(334, 316, 1090, 410))
		key("ESC", Vector2(350, 330), 68, true)
		for index in 12:
			key("F%d" % (index + 1), Vector2(450 + index * 64, 330))
		var number_labels := ["º", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "'", "¡"]
		for index in number_labels.size():
			key(number_labels[index], Vector2(350 + index * 58, 396), 52, index in [1, 2])
		key("Borrar", Vector2(1104, 396), 126)
		key("Tab", Vector2(350, 456), 80, true)
		for index in 12:
			var label: String = ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P", "[", "]"][index]
			key(label, Vector2(436 + index * 58, 456), 52, label in ["Q", "W", "E"])
		key("Bloq", Vector2(350, 516), 96)
		for index in 12:
			var label: String = ["A", "S", "D", "F", "G", "H", "J", "K", "L", "Ñ", ";", "Intro"][index]
			key(label, Vector2(452 + index * 58, 516), 52 if index < 11 else 110, label in ["A", "S", "D"])
		key("Shift", Vector2(350, 576), 124, true)
		for index in 10:
			var label: String = ["Z", "X", "C", "V", "B", "N", "M", ",", ".", "-"][index]
			key(label, Vector2(480 + index * 58, 576), 52, label == "B")
		key("Shift D", Vector2(1060, 576), 112)
		key("Ctrl", Vector2(350, 640), 80, true)
		key("Win", Vector2(436, 640), 60)
		key("Alt", Vector2(502, 640), 60)
		key("Espacio", Vector2(568, 640), 360, true)
		key("Alt Gr", Vector2(934, 640), 88)
		key("Fn", Vector2(1028, 640), 60)
		key("Ctrl D", Vector2(1094, 640), 78)
		key("↑", Vector2(1296, 576))
		key("←", Vector2(1238, 640))
		key("↓", Vector2(1296, 640))
		key("→", Vector2(1354, 640))
		# The mouse is a flat light-gray silhouette with separate button plates.
		var mouse := StyleBoxFlat.new()
		mouse.bg_color = Color("c7cbd0")
		mouse.border_color = Color("747e88")
		mouse.set_border_width_all(4)
		mouse.set_corner_radius_all(80)
		draw_style_box(mouse, Rect2(1560, 385, 210, 305))
		draw_line(Vector2(1665, 390), Vector2(1665, 510), Color("747e88"), 4)
		draw_line(Vector2(1565, 515), Vector2(1765, 515), Color("747e88"), 3)
		draw_style_box(mouse, Rect2(1654, 424, 22, 48))
		text(Vector2(40, 190), "ESC · PAUSA")
		arrow([Vector2(230, 180), Vector2(290, 180), Vector2(290, 355), Vector2(342, 355)])
		text(Vector2(40, 300), "TAB · OBJETIVOS,\nMEJORAS Y ARCHIVO", 25)
		arrow([Vector2(285, 320), Vector2(310, 320), Vector2(310, 481), Vector2(342, 481)])
		text(Vector2(40, 470), "W A S D\nMOVERSE")
		arrow([Vector2(210, 490), Vector2(290, 490), Vector2(290, 510), Vector2(478, 510), Vector2(478, 516)])
		text(Vector2(410, 160), "1 / 2 · HABILIDADES")
		arrow([Vector2(470, 180), Vector2(470, 270), Vector2(434, 270), Vector2(434, 388)])
		arrow([Vector2(520, 180), Vector2(520, 280), Vector2(492, 280), Vector2(492, 388)])
		text(Vector2(740, 75), "Q · CAMBIAR HERRAMIENTA", 25)
		arrow([Vector2(890, 95), Vector2(890, 245), Vector2(462, 245), Vector2(462, 454)])
		text(Vector2(1030, 170), "E · INTERACTUAR / ENTREGAR", 25)
		text(Vector2(1030, 205), "Con bolsa: soltar; mantener para lanzar", 22)
		arrow([Vector2(1080, 225), Vector2(1080, 295), Vector2(578, 295), Vector2(578, 454)])
		text(Vector2(40, 650), "SHIFT · CORRER")
		arrow([Vector2(270, 640), Vector2(310, 640), Vector2(310, 601), Vector2(342, 601)])
		text(Vector2(40, 775), "CTRL · AGACHARSE")
		arrow([Vector2(290, 765), Vector2(310, 765), Vector2(310, 665), Vector2(342, 665)])
		text(Vector2(600, 815), "ESPACIO · SALTAR")
		arrow([Vector2(748, 785), Vector2(748, 698)])
		text(Vector2(1000, 810), "B · CERRAR BOLSA", 25)
		text(Vector2(1000, 842), "Con la mejora desbloqueada", 21)
		arrow([Vector2(1100, 780), Vector2(1210, 780), Vector2(1210, 630), Vector2(738, 630), Vector2(738, 628)])
		text(Vector2(1470, 300), "CLIC IZQUIERDO", 25)
		text(Vector2(1470, 334), "Golpear con la maza", 23)
		arrow([Vector2(1605, 350), Vector2(1605, 415)])
		text(Vector2(1470, 760), "CLIC DERECHO", 25)
		text(Vector2(1470, 796), "Usar mano, escoba\no aspiradora", 23)
		arrow([Vector2(1815, 758), Vector2(1840, 758), Vector2(1840, 455), Vector2(1740, 455)])
		text(Vector2(1788, 570), "MIRAR", 24)
		arrow([Vector2(1830, 588), Vector2(1830, 620), Vector2(1780, 620)])
		draw_line(Vector2(40, 895), Vector2(1880, 895), Color("665046"), 2)
		text(Vector2(40, 945), "RESCATA EL CARRETE", 25, GOLD)
		text(Vector2(40, 985), "A / D · Carril     E / Espacio · Reparar     S · Ralentizar", 24)
		text(Vector2(1040, 945), "EL ÚLTIMO ACOMODADOR", 25, GOLD)
		text(Vector2(1040, 985), "WASD / Flechas · Moverse     Espacio · Dash desbloqueado", 23)
		text(Vector2(40, 1040), "RECREATIVAS: W / S · Elegir     E / Espacio · Confirmar     Esc · Salir", 24)


func _initialize() -> void:
	call_deferred("_render")


func _render() -> void:
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = Vector2i(1920, 1080)
	var diagram := Diagram.new()
	root.add_child(diagram)
	for frame in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := "res://assets/pipeline/ui/controls_keyboard_mouse.png"
	root.get_texture().get_image().save_png(path)
	print("CONTROLS_PNG_SAVED ", path)
	diagram.queue_free()
	await process_frame
	quit()
