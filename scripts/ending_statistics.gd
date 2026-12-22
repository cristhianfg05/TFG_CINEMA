class_name PalaceEndingStatistics
extends Control

const UI := preload("res://scripts/menu_ui.gd")
const Rules := preload("res://resources/upgrades/incremental_rules.gd")
const Music := preload("res://scripts/ending_music.gd")
const BACKGROUND := preload("res://assets/pipeline/ui/main_menu/palace_projection.gdshader")
const CREDITS := "res://scenes/ui/ending_credits.tscn"
const INK := Color("180f14")
const MUTED := Color("bca58b")

var statistics: Dictionary = {}
var _canvas: Control
var _continue: Button
var _enter_fade: ColorRect
var _leaving := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	theme = UI.theme()
	# Direct scene launches may still be attaching the root's children.
	# The normal ending already has a root-owned piano player to reuse.
	Music.ensure_started.call_deferred(get_tree())
	_build_background()
	_build_tally()
	resized.connect(_layout)
	_layout()
	_continue.grab_focus()
	_enter_fade = ColorRect.new()
	_enter_fade.color = Color.BLACK
	_enter_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enter_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_enter_fade)
	create_tween().tween_property(_enter_fade, "color:a", 0.0, 0.65)


func _build_background() -> void:
	var base := ColorRect.new()
	base.color = Color("0d090c")
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(base)
	var projection := ColorRect.new()
	var material := ShaderMaterial.new()
	material.shader = BACKGROUND
	material.set_shader_parameter("source_uv", Vector2(0.5, 0.02))
	projection.material = material
	projection.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(projection)
	_canvas = Control.new()
	_canvas.size = Vector2(1920, 1080)
	add_child(_canvas)


func _layout() -> void:
	var ratio := minf(size.x / 1920.0, size.y / 1080.0)
	_canvas.scale = Vector2.ONE * ratio
	_canvas.position = (size - Vector2(1920, 1080) * ratio) * 0.5


func _build_tally() -> void:
	_panel(Rect2(110, 30, 1700, 1000), Color("140e14"), Color("73513b"), 2)
	_rule(Rect2(160, 49, 1600, 3), UI.GOLD)
	_label("PALACE  /  LA ÚLTIMA SESIÓN", Rect2(160, 60, 1600, 38), 24, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_label("FIN DE TURNO", Rect2(160, 97, 1600, 77), 62, UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_rule(Rect2(160, 179, 1600, 2), Color("856139"))

	var partial := bool(statistics.get("partial", false))
	_headline("TIEMPO JUGADO", _time_text(float(statistics.get("seconds", 0.0))),
		"Desde esta actualización" if partial else "Tiempo total de la partida", 160)
	_headline("MONEDAS OBTENIDAS", Rules.money(int(statistics.get("earned", 0))),
		"Saldo: " + Rules.money(int(statistics.get("balance", 0))), 700)
	var trash := _pair("trash")
	_headline("LIMPIEZA DEL CINE", _percent(trash), "%d / %d residuos recogidos" % trash, 1240)

	var rows: Array[Array] = [
		["NIVELES DE MEJORA", "upgrades", true],
		["OBJETIVOS DEL DIARIO", "objectives", false],
		["SALAS AL 100 %", "rooms", false],
		["NOTAS", "notes", false],
		["FIGURAS", "figures", false],
		["FOTOGRAFÍAS", "photos", false],
		["GRABACIONES ESCUCHADAS", "recordings", false],
		["CANCIONES COMPLETAS", "music", false],
		["HERRAMIENTAS", "tools", false],
	]
	for index in rows.size():
		var row := rows[index]
		_metric(String(row[0]), _pair(String(row[1])), bool(row[2]), Vector2(
			160 + (index % 3) * 540, 369 + floori(index / 3.0) * 117))

	var arcades := _pair("arcades")
	_panel(Rect2(160, 729, 1600, 144), Color("28191e"), Color("805837"), 2)
	_label("RECREATIVAS  %d / %d" % arcades, Rect2(188, 738, 1520, 40), 27, UI.GOLD)
	_arcade("Rescata el carrete", int(statistics.get("arcade_reel", -1)), 188)
	_rule(Rect2(960, 789, 2, 58), Color("795436"))
	_arcade("El último acomodador", int(statistics.get("arcade_usher", -1)), 990)

	if partial:
		_label("Partida anterior: el tiempo y los ingresos se registran desde esta actualización.",
			Rect2(160, 877, 1600, 30), 21, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_label("GRACIAS POR JUGAR", Rect2(160, 900, 520, 67), 26, UI.GOLD)
	_continue = UI.button("CONTINUAR A CRÉDITOS  >", _go_to_credits)
	_continue.position = Vector2(1210, 901)
	_continue.size = Vector2(550, 68)
	_continue.add_theme_font_size_override("font_size", 28)
	UI.archive_tab(_continue, true)
	_canvas.add_child(_continue)
	_rule(Rect2(160, 992, 1600, 2), Color("856139"))


func _headline(title: String, value: String, detail: String, x: float) -> void:
	_panel(Rect2(x, 201, 520, 149), Color("301820"), Color("a37943"), 2)
	_label(title, Rect2(x + 24, 211, 472, 35), 26, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_label(value, Rect2(x + 14, 244, 492, 64), 50, UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_label(detail, Rect2(x + 12, 309, 496, 29), 23, MUTED, HORIZONTAL_ALIGNMENT_CENTER)


func _metric(title: String, pair: Array, show_percent: bool, at: Vector2) -> void:
	var x := at.x
	var y := at.y
	_panel(Rect2(x, y, 520, 103), INK, Color("614837"), 2)
	_label(title, Rect2(x + 18, y + 7, 484, 29), 22, MUTED)
	var value := "%d / %d" % pair
	if show_percent:
		value += "  ·  " + _percent(pair)
	_label(value, Rect2(x + 18, y + 34, 484, 43), 33, UI.CREAM)
	_rule(Rect2(x + 18, y + 86, 484, 5), Color("4b3430"))
	_rule(Rect2(x + 18, y + 86, 484 * _ratio(pair), 5), UI.GOLD)


func _arcade(title: String, best: int, x: float) -> void:
	_label(title, Rect2(x, 781, 728, 36), 31, UI.CREAM)
	var status := "NORMAL + DIFÍCIL" if best >= 1 else "NORMAL SUPERADO" if best == 0 else "PENDIENTE"
	_label(status, Rect2(x, 819, 728, 29), 22, UI.GOLD if best >= 0 else MUTED)


func _pair(key: String) -> Array:
	return statistics.get(key, [0, 0])


func _ratio(pair: Array) -> float:
	return clampf(float(pair[0]) / maxf(1.0, float(pair[1])), 0.0, 1.0)


func _percent(pair: Array) -> String:
	var value := Rules.percent(int(pair[0]), int(pair[1])) if int(pair[1]) > 0 else 0.0
	return ("%.2f %%" % value).replace(".", ",")


func _time_text(seconds: float) -> String:
	var total := maxi(0, floori(seconds))
	return "%02d:%02d:%02d" % [total / 3600, (total / 60) % 60, total % 60]


func _panel(rect: Rect2, color: Color, border: Color, width: int) -> void:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UI.style(color, border, width))
	_canvas.add_child(panel)


func _rule(rect: Rect2, color: Color) -> void:
	var line := ColorRect.new()
	line.position = rect.position
	line.size = rect.size
	line.color = color
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(line)


func _label(text: String, rect: Rect2, font_size: int, color: Color, alignment := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(label)


func _go_to_credits() -> void:
	if _leaving:
		return
	_leaving = true
	_continue.disabled = true
	get_tree().change_scene_to_file(CREDITS)
