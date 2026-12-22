class_name PalaceEndingCredits
extends Control

const Music := preload("res://scripts/ending_music.gd")
const UI := preload("res://scripts/menu_ui.gd")
const HEADER := preload("res://assets/pipeline/ui/main_menu/la_ultima_sesion_header_v1.png")
const BACKGROUND := preload("res://assets/pipeline/ui/main_menu/palace_projection.gdshader")
const MENU := "res://scenes/main/main_menu.tscn"
const CARDS: Array[Dictionary] = [
	{"heading": "UN VIDEOJUEGO DE", "names": "Cristhian Fajardo Gil", "body": "", "seconds": 8.0, "logo": true},
	{"heading": "MOTOR Y MODELADO", "names": "Godot Engine\nBlender", "body": "Motor de juego\nModelado y preparación de recursos 3D", "seconds": 6.5},
	{"heading": "ASISTENCIA EN EL DESARROLLO", "names": "OpenAI Codex", "body": "Asistencia en programación y producción", "seconds": 7.0},
	{"heading": "IMÁGENES Y MODELOS", "names": "OpenAI\nMeshy", "body": "Generación de imágenes\nGeneración de parte de los modelos 3D", "seconds": 7.0},
	{"heading": "MÚSICA Y EFECTOS", "names": "Stable Audio 3", "body": "Stability AI\nGeneración local de música y efectos de sonido", "seconds": 7.0},
	{"heading": "GRACIAS POR JUGAR", "names": "Hasta la próxima sesión", "body": "", "seconds": 8.0, "logo": true},
]
const DECORATIONS: Array[Dictionary] = [
	{"scene": preload("res://assets/models/source/tools/aspiradora.glb"), "size": 1.45, "side": -1},
	{"scene": preload("res://assets/pipeline/props/cinema_broom.glb"), "size": 1.65, "side": 1},
	{"scene": preload("res://assets/models/source/tools/BolsaBasura.glb"), "size": 1.1, "side": -1},
	{"scene": preload("res://resources/trash/cup.tres").model, "size": 0.68, "side": 1},
	{"scene": preload("res://resources/trash/bucket.tres").model, "size": 0.8, "side": -1},
	{"scene": preload("res://resources/trash/bottle.tres").model, "size": 0.8, "side": 1},
	{"scene": preload("res://resources/trash/can.tres").model, "size": 0.55, "side": -1},
	{"scene": preload("res://resources/trash/napkin.tres").model, "size": 0.62, "side": 1},
	{"scene": preload("res://assets/models/source/collectibles/1.glb"), "size": 0.95, "side": -1},
	{"scene": preload("res://assets/models/source/collectibles/4.glb"), "size": 0.85, "side": 1},
	{"scene": preload("res://assets/models/source/collectibles/5.glb"), "size": 0.85, "side": -1},
	{"scene": preload("res://assets/models/source/collectibles/6.glb"), "size": 0.8, "side": 1},
	{"scene": preload("res://assets/models/source/collectibles/10.glb"), "size": 0.9, "side": -1},
	{"scene": preload("res://assets/pipeline/collectibles/family_photos/family_photo_01.glb"), "size": 0.9, "side": 1},
	{"scene": preload("res://assets/pipeline/collectibles/family_photos/family_photo_02.glb"), "size": 0.9, "side": -1},
	{"scene": preload("res://assets/pipeline/collectibles/family_photos/family_photo_03.glb"), "size": 0.9, "side": 1},
]

var _canvas: Control
var _stage: Control
var _logo: TextureRect
var _heading: Label
var _names: Label
var _body: Label
var _footer: Label
var _fade: ColorRect
var _world: SubViewport
var _actors: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _card := 0
var _card_time := 0.0
var _total_time := 0.0
var _leaving := false
var _music: EndingMusicTrack

func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_rng.seed = 11112026
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.theme()
	_build_background()
	_build_falling_props()
	_build_type()
	resized.connect(_layout)
	_layout()
	_show_card(0)
	_music = Music.ensure_started(get_tree())

func _build_background() -> void:
	var base := ColorRect.new()
	base.color = Color("0c090b")
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	var glow := ColorRect.new()
	var material := ShaderMaterial.new()
	material.shader = BACKGROUND
	material.set_shader_parameter("source_uv", Vector2(0.5, 0.04))
	glow.material = material
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)

func _build_falling_props() -> void:
	var surface := SubViewportContainer.new()
	surface.name = "FallingKeepsakes"
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.stretch = true
	surface.stretch_shrink = 2
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(surface)
	_world = SubViewport.new()
	_world.name = "CreditsPropWorld"
	_world.size = Vector2i(960, 540)
	_world.transparent_bg = true
	_world.own_world_3d = true
	_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_world.msaa_3d = Viewport.MSAA_2X
	surface.add_child(_world)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 10.8
	_world.add_child(camera)
	camera.position = Vector3(0, 0, 20)
	camera.current = true
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-25, -25, 0)
	key.light_color = Color("ffe5bc")
	key.light_energy = 1.5
	key.shadow_enabled = false
	_world.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(15, 155, 0)
	fill.light_color = Color("9f8ab0")
	fill.light_energy = 0.65
	fill.shadow_enabled = false
	_world.add_child(fill)
	for i in DECORATIONS.size():
		var definition := DECORATIONS[i]
		var pivot := Node3D.new()
		pivot.name = "FallingProp%02d" % i
		_world.add_child(pivot)
		var model := (definition.scene as PackedScene).instantiate() as Node3D
		pivot.add_child(model)
		# Use only visuals. No gameplay scripts, rigid bodies, collisions or sounds.
		var bounds := _bounds(model)
		var longest := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
		model.scale = Vector3.ONE * float(definition.size) / maxf(longest, 0.001)
		model.position = -bounds.get_center() * model.scale.x
		for mesh in model.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var actor := {"pivot": pivot, "side": float(definition.side), "phase": _rng.randf() * TAU, "speed": _rng.randf_range(0.55, 0.95), "spin": Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.45, 0.45), _rng.randf_range(-0.45, 0.45))}
		_reset_actor(actor, _rng.randf_range(-4.1, 5.5))
		_actors.append(actor)

func _reset_actor(actor: Dictionary, y: float = 6.3) -> void:
	var pivot := actor.pivot as Node3D
	actor["lane"] = float(actor.side) * _rng.randf_range(5.3, 8.2)
	actor["vy"] = -float(actor.speed)
	actor["bounced"] = false
	actor["rest"] = 0.0
	pivot.position = Vector3(float(actor.lane), y, _rng.randf_range(-0.5, 0.5))
	pivot.rotation = Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.65, 0.65), _rng.randf_range(-0.6, 0.6))
	pivot.scale = Vector3.ONE

func _build_type() -> void:
	_canvas = Control.new()
	_canvas.name = "CreditsCanvas"
	_canvas.size = Vector2(1920, 1080)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	# A quiet central field keeps every credit readable while props tumble outside.
	var field := ColorRect.new()
	field.color = Color(0.035, 0.018, 0.025, 0.90)
	field.position = Vector2(510, 76)
	field.size = Vector2(900, 920)
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(field)
	for x in [510.0, 1408.0]:
		var rule := ColorRect.new()
		rule.color = Color(0.55, 0.37, 0.15, 0.48)
		rule.position = Vector2(x, 130)
		rule.size = Vector2(2, 760)
		_canvas.add_child(rule)
	_stage = Control.new()
	_stage.name = "CreditCard"
	_stage.size = Vector2(880, 790)
	_stage.position = Vector2(520, 120)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_stage)
	_logo = TextureRect.new()
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.texture = HEADER
	_logo.position = Vector2(110, 10)
	_logo.size = Vector2(660, 310)
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_stage.add_child(_logo)
	_heading = _label(28, Color("d0a152"))
	_heading.position = Vector2(40, 330)
	_heading.size = Vector2(800, 90)
	_names = _label(49, Color("f4e0b6"))
	_names.position = Vector2(30, 420)
	_names.size = Vector2(820, 185)
	_body = _label(27, Color("c0ada0"))
	_body.position = Vector2(60, 615)
	_body.size = Vector2(760, 130)
	_footer = Label.new()
	_footer.text = "[ESC]  Volver al menú"
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer.add_theme_font_size_override("font_size", 21)
	_footer.add_theme_color_override("font_color", Color("b6a28c"))
	_footer.position = Vector2(610, 976)
	_footer.size = Vector2(700, 40)
	_canvas.add_child(_footer)
	_fade = ColorRect.new()
	_fade.name = "ExitFade"
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)

func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", 12)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(label)
	return label

func _layout() -> void:
	if _canvas == null: return
	var ratio := minf(size.x / 1920.0, size.y / 1080.0)
	_canvas.scale = Vector2.ONE * ratio
	_canvas.position = (size - Vector2(1920, 1080) * ratio) * 0.5

func _show_card(index: int) -> void:
	_card = index
	_card_time = 0.0
	var card := CARDS[index]
	_logo.visible = bool(card.get("logo", false))
	_heading.text = String(card.heading)
	_names.text = String(card.names)
	_body.text = String(card.body)
	_heading.position.y = 330 if _logo.visible else 185
	_names.position.y = 420 if _logo.visible else 290
	_body.position.y = 615 if _logo.visible else 500
	_stage.modulate.a = 0.0

func _process(delta: float) -> void:
	_total_time += delta
	for actor in _actors:
		var pivot := actor.pivot as Node3D
		actor["vy"] = float(actor.vy) - delta * 0.12
		pivot.position.y += float(actor.vy) * delta
		pivot.position.x = float(actor.lane) + sin(_total_time * 0.65 + float(actor.phase)) * 0.18
		pivot.rotation += (actor.spin as Vector3) * delta
		if pivot.position.y < -4.55 and not bool(actor.bounced):
			actor["bounced"] = true
			actor["vy"] = absf(float(actor.vy)) * 0.40
		if bool(actor.bounced):
			actor["rest"] = float(actor.rest) + delta
			pivot.scale = Vector3.ONE * clampf(2.0 - float(actor.rest), 0.0, 1.0)
			if float(actor.rest) > 2.0: _reset_actor(actor)
	if _leaving: return
	_card_time += delta
	var duration := float(CARDS[_card].seconds)
	_stage.modulate.a = minf(clampf(_card_time / 0.9, 0, 1), clampf((duration - _card_time) / 0.9, 0, 1))
	if _card_time >= duration:
		if _card + 1 < CARDS.size(): _show_card(_card + 1)
		else: return_to_menu()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		get_viewport().set_input_as_handled()
		return_to_menu()

func return_to_menu() -> void:
	if _leaving: return
	_leaving = true
	if is_instance_valid(_music): _music.fade_out(1.6)
	var fade := create_tween()
	fade.tween_property(_fade, "color:a", 1.0, 1.6)
	fade.tween_callback(func(): get_tree().change_scene_to_file(MENU))

func _bounds(model: Node3D) -> AABB:
	var first := true
	var result := AABB()
	for child in model.find_children("*", "MeshInstance3D", true, false):
		if child.mesh == null: continue
		for corner in 8:
			var at := model.to_local(child.to_global(child.mesh.get_aabb().get_endpoint(corner)))
			if first:
				result = AABB(at, Vector3.ZERO)
				first = false
			else: result = result.expand(at)
	return result
