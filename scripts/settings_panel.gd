extends Control

signal closed

const UI := preload("res://scripts/menu_ui.gd")
const Catalog := preload("res://resources/settings/settings_catalog.gd")
const BrightnessPreview := preload("res://scripts/settings_brightness_preview.gd")
const ConsoleChrome := preload("res://scripts/settings_panel_chrome.gd")
const Bindings := preload("res://resources/settings/control_bindings.gd")
const CONTROLS_HINT := "Elige una acción y pulsa una tecla o un botón del ratón."

var _preferences: Node
var _views: Dictionary = {}
var _tabs: Dictionary = {}
var _widgets: Dictionary = {}
var _value_labels: Dictionary = {}
var _section := "audio"
var _body: Control
var _mode: OptionButton
var _resolution: OptionButton
var _resolutions: Array[Vector2i] = []
var _display_dialog: ConfirmationDialog
var _reset_dialog: ConfirmationDialog
var _reset_button: Button
var _calibration: Control
var _frame: PanelContainer
var _shell: VBoxContainer
var _apply_button: Button
var _binding_buttons: Dictionary = {}
var _listening := ""
var _consume_release := 0
var _footer_hint: Label
var _controls_only := false
var _previous_section := "audio"
var _console: Control
var _chrome: Control


func _console_theme() -> Theme:
	var result := UI.theme()
	for kind in ["Button", "OptionButton", "CheckButton"]:
		result.set_stylebox("normal", kind, UI.style(Color("242020"), Color("65503c")))
		result.set_stylebox("hover", kind, UI.style(Color("382a23"), Color("bc8b46"), 2))
		result.set_stylebox("pressed", kind, UI.style(Color("171315"), UI.GOLD, 2))
		result.set_stylebox("focus", kind, UI.style(Color.TRANSPARENT, Color("edbc62"), 2))
		result.set_color("font_focus_color", kind, UI.CREAM)
		result.set_color("font_hover_color", kind, Color("ffe9b7"))
	var track := UI.style(Color("322a29"), Color("59463a"))
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	track.content_margin_left = 0
	track.content_margin_right = 0
	track.set_corner_radius_all(4)
	result.set_stylebox("slider", "HSlider", track)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = Color("d9a44b")
	fill.border_color = Color("f3c969")
	result.set_stylebox("grabber_area", "HSlider", fill)
	var active_fill := fill.duplicate() as StyleBoxFlat
	active_fill.bg_color = Color("f0bf5e")
	result.set_stylebox("grabber_area_highlight", "HSlider", active_fill)
	result.set_stylebox("focus", "HSlider", UI.style(Color.TRANSPARENT, Color("79603a"), 1))
	result.set_icon("checked", "CheckButton", _switch_icon(true))
	result.set_icon("unchecked", "CheckButton", _switch_icon(false))
	return result


func _switch_icon(active: bool) -> Texture2D:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="58" height="30"><rect x="1" y="1" width="56" height="28" rx="14" fill="#%s" stroke="#927044" stroke-width="2"/><circle cx="%d" cy="15" r="10" fill="#%s"/><path d="M%d 10v10" stroke="#624528" stroke-width="2"/></svg>' % ["b58437" if active else "252024", 42 if active else 16, "ffe3a0" if active else "a19480", 42 if active else 16]
	var image := Image.new()
	image.load_svg_from_string(svg)
	return ImageTexture.create_from_image(image)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_preferences = get_node("/root/UserSettings")
	name = "SettingsPanel"
	theme = _console_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	resized.connect(_layout_console)
	_layout_console()
	_preferences.changed.connect(_refresh_values)
	_preferences.controls_changed.connect(_refresh_bindings)
	_preferences.display_confirmation_requested.connect(_confirm_display)
	_preferences.display_preview_finished.connect(_display_finished)
	_refresh_values(true)
	hide()


func open_menu(section := "audio") -> void:
	show()
	_controls_only = section == "controls"
	_refresh_values(true)
	_select_section(section)
	if section == "controls":
		(_binding_buttons.collect_hand_secondary as Button).grab_focus()
	else:
		(_tabs[section] as Button).grab_focus()


func close_menu() -> void:
	_listening = ""
	_consume_release = 0
	if _preferences.display_preview_active():
		_preferences.revert_display()
	_preferences.flush_pending()
	_reset_dialog.hide()
	hide()
	closed.emit()


func is_open() -> bool:
	return visible


func _input(event: InputEvent) -> void:
	if visible and _section == "controls" and (event is InputEventKey or event is InputEventMouseButton):
		var code := Bindings.event_code(event)
		if _consume_release != 0 and code == _consume_release:
			if not event.is_pressed():
				_consume_release = 0
			get_viewport().set_input_as_handled()
			return
		if not _listening.is_empty():
			get_viewport().set_input_as_handled()
			if event.is_pressed() and not event.is_echo():
				if code == KEY_ESCAPE:
					_listening = ""
					_footer_hint.text = CONTROLS_HINT
				else:
					var message: String = _preferences.rebind_control(_listening, code)
					if message.is_empty():
						_footer_hint.text = "Control guardado."
						_listening = ""
					else:
						_footer_hint.text = message + "  ·  Esc cancela"
				_consume_release = code if Bindings.supported(code) or code == KEY_ESCAPE else 0
				_refresh_bindings()
			return
	if visible and event.is_action_pressed("pause") and not event.is_echo() and not get_viewport().is_input_handled():
		if _preferences.display_preview_active():
			_preferences.revert_display()
		elif _reset_dialog.visible:
			_reset_dialog.hide()
		elif _section == "controls":
			_back_from_controls()
		else:
			close_menu()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if _display_dialog.visible:
		_display_dialog.dialog_text = "¿Se ve correctamente la pantalla?\nSe recuperará la configuración anterior en %d segundos." % _preferences.confirmation_seconds_left()


func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.008, 0.005, 0.008, 0.96)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_console = Control.new()
	_console.name = "PalaceSettingsConsole"
	_console.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_console)
	_chrome = ConsoleChrome.new()
	_chrome.name = "ConsoleSurround"
	_console.add_child(_chrome)
	_shell = VBoxContainer.new()
	_shell.name = "SettingsContent"
	_shell.custom_minimum_size.x = 1120
	_shell.position = Vector2(164, 90)
	_shell.add_theme_constant_override("separation", 18)
	_console.add_child(_shell)
	var header_margin := MarginContainer.new()
	header_margin.add_theme_constant_override("margin_left", 26)
	header_margin.add_theme_constant_override("margin_right", 14)
	_shell.add_child(header_margin)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 24)
	header_margin.add_child(header)
	var title := Label.new()
	title.text = "AJUSTES"
	title.custom_minimum_size.x = 226
	title.add_theme_font_size_override("font_size", 36)
	header.add_child(title)
	var bar := HBoxContainer.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_theme_constant_override("separation", 12)
	header.add_child(bar)
	var names := {"audio": "Audio", "display": "Pantalla", "camera": "Cámara", "controls": "Controles"}
	for key in names:
		var tab := UI.button(names[key], _select_section.bind(key))
		tab.custom_minimum_size.y = 52
		tab.add_theme_font_size_override("font_size", 23)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(tab)
		_tabs[key] = tab
	_frame = PanelContainer.new()
	_frame.name = "SettingsFrame"
	var frame_style := UI.style(Color("100f11"), Color("88613b"), 3)
	frame_style.set_corner_radius_all(14)
	frame_style.content_margin_left = 26
	frame_style.content_margin_right = 26
	frame_style.content_margin_top = 18
	frame_style.content_margin_bottom = 18
	frame_style.shadow_color = Color(0, 0, 0, 0.65)
	frame_style.shadow_size = 8
	frame_style.shadow_offset = Vector2(0, 5)
	_frame.add_theme_stylebox_override("panel", frame_style)
	_frame.draw.connect(_draw_frame_details)
	_shell.add_child(_frame)
	_body = Control.new()
	_frame.add_child(_body)
	for key in names:
		var scroll := ScrollContainer.new()
		scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		_body.add_child(scroll)
		var view := VBoxContainer.new()
		view.name = key.capitalize()
		view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		view.add_theme_constant_override("separation", 4)
		scroll.add_child(view)
		_views[key] = scroll
		match key:
			"audio": _build_audio(view)
			"display": _build_display(view)
			"camera": _build_camera(view)
			"controls": _build_controls(view)
	var footer := HBoxContainer.new()
	footer.name = "SettingsFooter"
	footer.add_theme_constant_override("separation", 18)
	_shell.add_child(footer)
	_reset_button = UI.button("Restablecer", _request_reset)
	_reset_button.custom_minimum_size = Vector2(198, 52)
	_reset_button.add_theme_font_size_override("font_size", 22)
	_reset_button.tooltip_text = "Restablecer solo este apartado"
	footer.add_child(_reset_button)
	var hint := Label.new()
	_footer_hint = hint
	hint.text = "TAB · RECORRER    FLECHAS · AJUSTAR    ENTER · ACEPTAR"
	hint.add_theme_font_size_override("font_size", 17)
	hint.add_theme_color_override("font_color", Color("b0a394"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(hint)
	var back := UI.button("Esc · Volver", func():
		if _section == "controls": _back_from_controls()
		else: close_menu()
	)
	back.custom_minimum_size = Vector2(198, 52)
	back.add_theme_font_size_override("font_size", 22)
	footer.add_child(back)
	_display_dialog = ConfirmationDialog.new()
	_display_dialog.theme = theme
	_display_dialog.borderless = true
	_display_dialog.unresizable = true
	_display_dialog.title = "Confirmar pantalla"
	_display_dialog.ok_button_text = "Conservar cambios"
	_display_dialog.cancel_button_text = "Recuperar anterior"
	_display_dialog.confirmed.connect(_preferences.confirm_display)
	_display_dialog.canceled.connect(_preferences.revert_display)
	add_child(_display_dialog)
	_reset_dialog = ConfirmationDialog.new()
	_reset_dialog.theme = theme
	_reset_dialog.borderless = true
	_reset_dialog.unresizable = true
	_reset_dialog.title = "Restablecer ajustes"
	_reset_dialog.ok_button_text = "Restablecer"
	_reset_dialog.cancel_button_text = "Cancelar"
	_reset_dialog.confirmed.connect(_reset_section)
	add_child(_reset_dialog)
	_select_section("audio")


func _layout_console() -> void:
	if not is_instance_valid(_console):
		return
	# A shared design canvas keeps rows and decoration aligned at every size.
	# The header stays put across tabs, including the taller display page.
	var ui_scale := minf(1.0, minf(size.x / 1600.0, size.y / 1080.0))
	_console.scale = Vector2.ONE * ui_scale
	_console.position = Vector2((size.x - 1440.0 * ui_scale) * 0.5, size.y * 0.185)
	_console.size = Vector2(1440, 812)
	_shell.size = Vector2(1120, 0)
	_chrome.size = Vector2(1440, _body.custom_minimum_size.y + 304)
	_frame.queue_redraw()


func _draw_frame_details() -> void:
	for point in [Vector2(12, 12), Vector2(_frame.size.x - 12, 12), _frame.size - Vector2(12, 12), Vector2(12, _frame.size.y - 12)]:
		ConsoleChrome.draw_bolt(_frame, point, 5.0)


func _build_audio(view: VBoxContainer) -> void:
	var labels := {"master": "Volumen general", "music": "Música", "effects": "Efectos", "ambience": "Ambiente", "interface": "Interfaz"}
	for key in labels:
		_add_slider(view, key, labels[key])


func _build_display(view: VBoxContainer) -> void:
	_mode = _add_option(view, "Modo de pantalla", Catalog.WINDOW_MODES)
	_resolutions = _preferences.available_resolutions()
	var labels: Array[String] = []
	for size in _resolutions:
		labels.append("%d × %d" % [size.x, size.y])
	_resolution = _add_option(view, "Resolución", labels)
	_resolution.tooltip_text = "En ventana cambia su tamaño. En pantalla completa ajusta la resolución de renderizado 3D y mantiene nítida la interfaz."
	_apply_button = UI.button("Aplicar", _apply_display)
	_apply_button.custom_minimum_size.x = 150
	_apply_button.tooltip_text = "Aplicar modo y resolución; podrás confirmar o recuperar el ajuste anterior"
	_resolution.get_parent().add_child(_apply_button)
	_mode.item_selected.connect(func(_index: int): _refresh_apply_button())
	_resolution.item_selected.connect(func(_index: int): _refresh_apply_button())
	_add_check(view, "vsync", "Sincronización vertical")
	var fps := _add_option(view, "Límite de FPS", ["30", "60", "120", "Sin límite"])
	fps.item_selected.connect(func(index: int): _preferences.set_value("fps_limit", Catalog.FPS_LIMITS[index]))
	_widgets.fps_limit = fps
	_add_slider(view, "brightness", "Brillo")
	_calibration = BrightnessPreview.new()
	view.add_child(_calibration)


func _build_camera(view: VBoxContainer) -> void:
	_add_slider(view, "sensitivity", "Sensibilidad del ratón")
	_add_check(view, "invert_y", "Invertir eje vertical")
	_add_slider(view, "fov", "Campo de visión")
	_add_slider(view, "camera_bob", "Balanceo al caminar")
	var note := Label.new()
	note.text = "Balanceo al 0 %: desactivado. Los cambios se aplican al momento."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 20)
	view.add_child(note)


func _row(view: VBoxContainer, text: String) -> HBoxContainer:
	var background := PanelContainer.new()
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row_style := UI.style(Color("1b1718"), Color("3a2c25"), 0)
	row_style.border_width_bottom = 1
	row_style.set_corner_radius_all(4)
	row_style.content_margin_left = 16
	row_style.content_margin_right = 12
	row_style.content_margin_top = 4
	row_style.content_margin_bottom = 4
	background.add_theme_stylebox_override("panel", row_style)
	view.add_child(background)
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 58
	row.add_theme_constant_override("separation", 24)
	background.add_child(row)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = 320
	row.add_child(label)
	return row


func _add_slider(view: VBoxContainer, key: String, text: String) -> void:
	var row := _row(view, text)
	var slider := HSlider.new()
	var bounds: Vector3 = Catalog.RANGES[key]
	slider.min_value = bounds.x
	slider.max_value = bounds.y
	slider.step = bounds.z
	slider.scrollable = false
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(280, 42)
	UI.wire_focus(slider)
	slider.gui_input.connect(_slider_keyboard_input.bind(slider, key))
	slider.value_changed.connect(func(value: float): _preferences.set_value(key, value))
	slider.drag_ended.connect(func(_changed: bool): _preferences.flush_pending())
	row.add_child(slider)
	if key == "brightness":
		slider.tooltip_text = "100 % es el brillo original. Arrastra para comparar tu ajuste."
		slider.draw.connect(func():
			var fraction := (1.0 - slider.min_value) / (slider.max_value - slider.min_value)
			var x := 12.0 + fraction * (slider.size.x - 24.0)
			slider.draw_line(Vector2(x, slider.size.y * 0.5 + 9), Vector2(x, slider.size.y * 0.5 + 16), UI.CREAM, 2)
		)
	var badge := PanelContainer.new()
	badge.custom_minimum_size.x = 112
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style := UI.style(Color("211b1a"), Color("98713a"))
	badge_style.content_margin_left = 10
	badge_style.content_margin_right = 10
	badge_style.content_margin_top = 8
	badge_style.content_margin_bottom = 8
	badge.add_theme_stylebox_override("panel", badge_style)
	row.add_child(badge)
	var value_label := Label.new()
	value_label.add_theme_color_override("font_color", UI.GOLD)
	value_label.add_theme_font_size_override("font_size", 25)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_child(value_label)
	_widgets[key] = slider
	_value_labels[key] = value_label


func _slider_keyboard_input(event: InputEvent, slider: HSlider, key: String) -> void:
	var direction := 0
	if event.is_action_pressed("ui_left", true):
		direction = -1
	elif event.is_action_pressed("ui_right", true):
		direction = 1
	if direction != 0:
		slider.value += direction * float(Catalog.KEYBOARD_STEPS.get(key, 0.01))
		slider.accept_event()


func _add_check(view: VBoxContainer, key: String, text: String) -> void:
	var row := _row(view, text)
	var check := CheckButton.new()
	check.text = "Activado"
	check.custom_minimum_size.x = 250
	UI.wire_focus(check)
	check.toggled.connect(func(active: bool): _preferences.set_value(key, active))
	row.add_child(check)
	_widgets[key] = check


func _add_option(view: VBoxContainer, text: String, items: Array) -> OptionButton:
	var row := _row(view, text)
	var option := OptionButton.new()
	option.custom_minimum_size.x = 360
	for item in items:
		option.add_item(str(item))
	UI.wire_focus(option)
	row.add_child(option)
	return option


func _build_controls(view: VBoxContainer) -> void:
	for action in Bindings.ACTIONS:
		var row := _row(view, Bindings.ACTIONS[action])
		row.get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var button := UI.button("", _listen_for_binding.bind(action))
		if action == "collect_hand_secondary":
			button.tooltip_text = "Con Manos ágiles de nivel 1, mantén este control pulsado para seguir recogiendo."
		button.custom_minimum_size = Vector2(280, 46)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(button)
		_binding_buttons[action] = button
	_refresh_bindings()


func _listen_for_binding(action: String) -> void:
	_listening = action
	_footer_hint.text = "Pulsa el nuevo control  ·  Esc cancela"
	_refresh_bindings()


func _refresh_bindings() -> void:
	for action in _binding_buttons:
		(_binding_buttons[action] as Button).text = "Pulsa un control…" if action == _listening else _preferences.controls.label(action)


func _select_section(key: String) -> void:
	if _section != "controls":
		_previous_section = _section
	_section = key
	_listening = ""
	_consume_release = 0
	_refresh_bindings()
	_footer_hint.text = CONTROLS_HINT if key == "controls" else "TAB · RECORRER    FLECHAS · AJUSTAR    ENTER · ACEPTAR"
	if _shell:
		_body.custom_minimum_size.y = float({"audio": 346, "display": 508, "camera": 326, "controls": 472}.get(key, 0))
		_layout_console()
	for section in _views:
		(_views[section] as Control).visible = section == key
		UI.archive_tab(_tabs[section], section == key)


func _back_from_controls() -> void:
	if _controls_only:
		close_menu()
	else:
		_select_section(_previous_section)
		(_tabs[_section] as Button).grab_focus()


func _refresh_values(update_display := false) -> void:
	for key in _widgets:
		var widget: Control = _widgets[key]
		var value: Variant = _preferences.get_value(key)
		if widget is HSlider:
			widget.set_value_no_signal(float(value))
			(_value_labels[key] as Label).text = ("%.3f" % float(value)).replace(".", ",") if key == "sensitivity" else ("%d°" % roundi(value) if key == "fov" else "%d %%" % roundi(float(value) * 100))
		elif widget is CheckButton:
			widget.set_pressed_no_signal(bool(value))
			widget.text = "Activado" if value else "Desactivado"
		elif widget is OptionButton and key == "fps_limit":
			widget.select(Catalog.FPS_LIMITS.find(int(value)))
	if update_display:
		_mode.select(int(_preferences.get_value("window_mode")))
		_resolution.select(maxi(0, _resolutions.find(_preferences.get_value("resolution"))))
	if _calibration:
		_calibration.brightness = float(_preferences.get_value("brightness"))
	_refresh_apply_button()


func _refresh_apply_button() -> void:
	_apply_button.disabled = _mode.selected == int(_preferences.get_value("window_mode")) and _resolutions[_resolution.selected] == _preferences.get_value("resolution")


func _apply_display() -> void:
	_preferences.preview_display(_mode.selected, _resolutions[_resolution.selected])


func _confirm_display() -> void:
	if not visible:
		return
	_display_dialog.popup_centered(Vector2i(760, 230))
	_display_dialog.get_cancel_button().grab_focus()


func _display_finished() -> void:
	_display_dialog.hide()
	_refresh_values(true)
	if visible:
		(_tabs.display as Button).grab_focus()


func _request_reset() -> void:
	_reset_dialog.dialog_text = "¿Restablecer los ajustes de este apartado?"
	_reset_dialog.popup_centered(Vector2i(700, 200))
	_reset_dialog.get_cancel_button().grab_focus()


func _reset_section() -> void:
	_preferences.reset_section(_section)
	if _section == "controls":
		_footer_hint.text = "Controles originales restablecidos."
	if _section == "display":
		_mode.select(int(Catalog.DEFAULTS.window_mode))
		_resolution.select(maxi(0, _resolutions.find(Catalog.DEFAULTS.resolution)))
		_refresh_apply_button()
