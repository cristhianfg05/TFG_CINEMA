extends Control

const SAVE_PATH := "user://cinema_cleaner_save.json"
const UI := preload("res://scripts/menu_ui.gd")
const SettingsPanel := preload("res://scripts/settings_panel.gd")
const Pointer := preload("res://scripts/pointer_theme.gd")
const TITLE_HEADER := preload("res://assets/pipeline/ui/main_menu/la_ultima_sesion_header_v1.png")
const PROJECTION_SHADER := preload("res://assets/pipeline/ui/main_menu/palace_projection.gdshader")
const ROOM_STILL := preload("res://assets/pipeline/ui/main_menu/room_01_rear.png")
const ROOM_PROJECTION_SHADER := preload("res://assets/pipeline/ui/main_menu/room_01_projection.gdshader")
const PROJECTOR_BEAM_SHADER := preload("res://assets/pipeline/ui/main_menu/palace_projector_beam.gdshader")
const GAME_SCENE_PATH := "res://scenes/main/main.tscn"

@export var preview_image: Texture2D

var _content: VBoxContainer
var _menu_column: CenterContainer
var _header: TextureRect
var _button_list: VBoxContainer
var _settings: Control
var _overwrite_dialog: ConfirmationDialog
var _settings_button: Button
var _continue_button: Button
var _new_button: Button
var _loading_label: Label
var _opening_game := false
var _settings_return_focus: Button
var _projection: ShaderMaterial
var _preview: TextureRect
var _projector_beam: ShaderMaterial
var _preview_corners: Control
var _version: Label
var _menu_scale := 1.0


func _ready() -> void:
	Pointer.apply_menu_cursors()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	theme = UI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	resized.connect(_layout_menu)
	_layout_menu()
	if not _continue_button.disabled:
		_continue_button.grab_focus.call_deferred()
	else:
		_new_button.grab_focus.call_deferred()


func save_path() -> String:
	var override := OS.get_environment("CINEMA_CLEANER_TEST_SAVE_PATH")
	return override if not override.is_empty() else SAVE_PATH


func _has_completed_game() -> bool:
	var settings := get_node("/root/UserSettings")
	if settings.has_completed_game():
		return true
	# Migrate completed games saved before the permanent credits unlock existed.
	if FileAccess.file_exists(save_path()):
		var parser := JSON.new()
		var valid := parser.parse(FileAccess.get_file_as_string(save_path())) == OK
		if valid and parser.data is Dictionary and parser.data.get("ending_completed", false) == true:
			settings.mark_game_completed()
			return true
	return false


func _build_ui() -> void:
	var background := ColorRect.new()
	background.name = "PalaceProjection"
	_projection = ShaderMaterial.new()
	_projection.shader = PROJECTION_SHADER
	background.material = _projection
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	# The captured rear view of Room 1 stays within the quiet projection corners.
	_preview = TextureRect.new()
	_preview.name = "ScreenshotArea"
	_preview.texture = preview_image if preview_image != null else ROOM_STILL
	var room_projection := ShaderMaterial.new()
	room_projection.shader = ROOM_PROJECTION_SHADER
	_preview.material = room_projection
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_preview.clip_contents = true
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_preview)
	var beam := ColorRect.new()
	beam.name = "ProjectorBeamOverStill"
	_projector_beam = ShaderMaterial.new()
	_projector_beam.shader = PROJECTOR_BEAM_SHADER
	beam.material = _projector_beam
	beam.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(beam)
	_preview_corners = Control.new()
	_preview_corners.name = "ProjectionCorners"
	_preview_corners.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_corners.draw.connect(_draw_projection_corners)
	add_child(_preview_corners)
	_menu_column = CenterContainer.new()
	_menu_column.name = "MenuColumn"
	_menu_column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_column.anchor_right = 0.44
	_menu_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_column)
	_content = VBoxContainer.new()
	_content.name = "TitleAndOptions"
	_menu_column.add_child(_content)
	_header = TextureRect.new()
	_header.name = "TitleHeader"
	_header.texture = TITLE_HEADER
	_header.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_header.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_header)
	var button_center := CenterContainer.new()
	button_center.name = "Options"
	_content.add_child(button_center)
	_button_list = VBoxContainer.new()
	_button_list.name = "MenuButtons"
	_button_list.item_rect_changed.connect(_sync_projection.call_deferred)
	button_center.add_child(_button_list)
	_continue_button = UI.button("Continuar", _continue_game)
	_continue_button.disabled = not FileAccess.file_exists(save_path())
	Pointer.set_button_cursor(_continue_button)
	_button_list.add_child(_continue_button)
	_new_button = UI.button("Nueva partida", _start_new_game)
	_button_list.add_child(_new_button)
	_settings_button = UI.button("Ajustes", _open_settings.bind("audio"))
	_button_list.add_child(_settings_button)
	_button_list.add_child(UI.button("Controles", _open_settings.bind("controls")))
	if _has_completed_game():
		_button_list.add_child(UI.button("Créditos", func(): get_tree().change_scene_to_file("res://scenes/ui/ending_credits.tscn")))
	_button_list.add_child(UI.button("Salir del juego", func(): get_tree().quit()))
	for button: Button in _button_list.get_children():
		button.add_theme_color_override("font_color", Color("eed5a4"))
		button.add_theme_color_override("font_hover_color", Color("ffebbc"))
		button.add_theme_color_override("font_focus_color", Color("ffebbc"))
		button.add_theme_color_override("font_pressed_color", Color("ffe2a0"))
		button.add_theme_color_override("font_disabled_color", Color("686360"))
	_wire_menu_focus()
	_version = Label.new()
	_version.name = "BuildVersion"
	_version.text = "v%s" % ProjectSettings.get_setting("application/config/version")
	_version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_version.add_theme_color_override("font_color", Color("bca681"))
	_content.add_child(_version)
	_loading_label = Label.new()
	_loading_label.text = "Preparando el cine..."
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_label.add_theme_font_size_override("font_size", 22)
	_loading_label.add_theme_color_override("font_color", Color("f3c64e"))
	_loading_label.visible = false
	_content.add_child(_loading_label)
	_settings = SettingsPanel.new()
	add_child(_settings)
	_settings.closed.connect(func():
		_content.show()
		if is_instance_valid(_settings_return_focus):
			_settings_return_focus.grab_focus()
		else:
			_settings_button.grab_focus()
	)
	_overwrite_dialog = ConfirmationDialog.new()
	_overwrite_dialog.theme = UI.theme()
	_overwrite_dialog.borderless = true
	_overwrite_dialog.unresizable = true
	_overwrite_dialog.title = "Empezar una nueva partida"
	_overwrite_dialog.dialog_text = "Ya tienes una partida guardada.\nEmpezar de nuevo sustituirá todo su progreso.\n¿Quieres continuar?"
	_overwrite_dialog.ok_button_text = "Empezar de nuevo"
	_overwrite_dialog.cancel_button_text = "Conservar mi partida"
	_overwrite_dialog.confirmed.connect(_confirm_new_game)
	_overwrite_dialog.canceled.connect(func(): _new_button.grab_focus())
	add_child(_overwrite_dialog)


func _layout_menu() -> void:
	_menu_scale = minf(size.y / 1080.0, size.x / 1600.0)
	var width := 540.0 * _menu_scale
	_content.custom_minimum_size.x = width
	_content.add_theme_constant_override("separation", roundi(30.0 * _menu_scale))
	_menu_column.offset_top = -18.0 * _menu_scale
	_menu_column.offset_bottom = -18.0 * _menu_scale
	_header.custom_minimum_size.y = width * float(TITLE_HEADER.get_height()) / float(TITLE_HEADER.get_width())
	_button_list.custom_minimum_size.x = width * 0.86
	_button_list.add_theme_constant_override("separation", roundi(18.0 * _menu_scale))
	_version.add_theme_font_size_override("font_size", maxi(12, roundi(22.0 * _menu_scale)))
	_loading_label.add_theme_font_size_override("font_size", maxi(12, roundi(22.0 * _menu_scale)))
	for button: Button in _button_list.get_children():
		button.custom_minimum_size.y = 64.0 * _menu_scale
		button.add_theme_font_size_override("font_size", maxi(14, roundi(28.0 * _menu_scale)))
		_style_menu_button(button)
	_preview.position = Vector2(size.x * 0.42, size.y * 0.15)
	_preview.size = Vector2(size.x * 0.535, size.y * 0.67)
	_preview_corners.position = _preview.position
	_preview_corners.size = _preview.size
	_preview_corners.queue_redraw()
	_projection.set_shader_parameter("canvas_size", size)
	_projector_beam.set_shader_parameter("canvas_size", size)
	_projector_beam.set_shader_parameter("image_rect", Vector4(_preview.position.x / size.x, _preview.position.y / size.y, _preview.size.x / size.x, _preview.size.y / size.y))
	_sync_projection.call_deferred()


func _style_menu_button(button: Button) -> void:
	# Overrides belong to this screen; pause, settings and Tab keep their theme.
	var states := {
		"normal": [Color("211d1d"), Color("4b3c35")],
		"hover": [Color("30251f"), Color("ba8842")],
		"pressed": [Color("191517"), Color("d5a04b")],
		"disabled": [Color("1b1b1d"), Color("32302f")],
	}
	for state: String in states:
		var box := UI.style(states[state][0], states[state][1], maxi(1, roundi(2.0 * _menu_scale)))
		box.set_corner_radius_all(maxi(3, roundi(8.0 * _menu_scale)))
		box.content_margin_top = 8.0 * _menu_scale
		box.content_margin_bottom = 8.0 * _menu_scale
		box.content_margin_left = 16.0 * _menu_scale
		box.content_margin_right = 16.0 * _menu_scale
		box.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
		box.shadow_size = roundi(4.0 * _menu_scale)
		box.shadow_offset = Vector2(0.0, 3.0 * _menu_scale)
		button.add_theme_stylebox_override(state, box)
	var focus := UI.style(Color.TRANSPARENT, Color("eeb64e"), maxi(2, roundi(3.0 * _menu_scale)))
	focus.set_corner_radius_all(maxi(3, roundi(8.0 * _menu_scale)))
	focus.shadow_color = Color(0.9, 0.53, 0.16, 0.10)
	focus.shadow_size = roundi(5.0 * _menu_scale)
	button.add_theme_stylebox_override("focus", focus)


func _wire_menu_focus() -> void:
	var enabled: Array[Button] = []
	for button: Button in _button_list.get_children():
		if not button.disabled:
			enabled.append(button)
	for index in enabled.size():
		var button := enabled[index]
		var previous := button.get_path_to(enabled[(index - 1 + enabled.size()) % enabled.size()])
		var next := button.get_path_to(enabled[(index + 1) % enabled.size()])
		button.focus_neighbor_top = previous
		button.focus_previous = previous
		button.focus_neighbor_bottom = next
		button.focus_next = next
		button.focus_neighbor_left = button.get_path_to(button)
		button.focus_neighbor_right = button.get_path_to(button)


func _sync_projection() -> void:
	if not is_instance_valid(_continue_button) or size.x <= 0.0 or size.y <= 0.0:
		return
	var button_rect := _continue_button.get_global_rect()
	var source := Vector2(button_rect.end.x + 6.0 * _menu_scale, button_rect.get_center().y)
	source = get_global_transform().affine_inverse() * source
	_projection.set_shader_parameter("source_uv", source / size)
	_projector_beam.set_shader_parameter("source_uv", source / size)


func _draw_projection_corners() -> void:
	var width := _preview_corners.size.x
	var height := _preview_corners.size.y
	var arm := 40.0 * _menu_scale
	var radius := 11.0 * _menu_scale
	var thickness := maxf(2.0, 5.0 * _menu_scale)
	for corner in [Vector2(0, 0), Vector2(width, 0), Vector2(0, height), Vector2(width, height)]:
		var direction := Vector2(1 if corner.x == 0 else -1, 1 if corner.y == 0 else -1)
		var points := PackedVector2Array([corner + Vector2(arm, 0) * direction, corner + Vector2(radius, 0) * direction])
		for step in range(1, 7):
			var angle := -PI / 2.0 - float(step) / 6.0 * PI / 2.0
			points.append(corner + (Vector2.ONE * radius + Vector2(cos(angle), sin(angle)) * radius) * direction)
		points.append(corner + Vector2(0, arm) * direction)
		_preview_corners.draw_polyline(points, Color("3b2e29"), thickness, true)


func _open_settings(section: String) -> void:
	_settings_return_focus = get_viewport().gui_get_focus_owner() as Button
	_content.hide()
	_settings.open_menu(section)


func _start_new_game() -> void:
	if FileAccess.file_exists(save_path()):
		_overwrite_dialog.popup_centered(Vector2i(780, 250))
		_overwrite_dialog.get_cancel_button().grab_focus()
	else:
		_confirm_new_game()


func _confirm_new_game() -> void:
	_open_game(true)


func _open_game(new_game: bool) -> void:
	if _opening_game:
		return
	_opening_game = true
	_loading_label.show()
	for button in _button_list.get_children():
		(button as Button).disabled = true
	# Draw the loading state before the main scene's many dependencies are read.
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	var scene := load(GAME_SCENE_PATH) as PackedScene
	if scene == null:
		_loading_label.text = "No se ha podido cargar el cine."
		_opening_game = false
		_continue_button.disabled = not FileAccess.file_exists(save_path())
		for button in _button_list.get_children():
			if button != _continue_button:
				(button as Button).disabled = false
		return
	_loading_label.text = "Abriendo las puertas..."
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	if not new_game:
		get_tree().change_scene_to_packed(scene)
		return
	if FileAccess.file_exists(save_path()):
		var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path()))
		if error != OK:
			OS.alert("No se ha podido sustituir la partida guardada.", "No se puede iniciar la partida")
			_opening_game = false
			_loading_label.hide()
			for button in _button_list.get_children():
				(button as Button).disabled = false
			return
	get_tree().change_scene_to_packed(scene)


func _continue_game() -> void:
	_open_game(false)
