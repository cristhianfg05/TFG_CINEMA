extends Node

signal changed
signal controls_changed
signal display_confirmation_requested
signal display_preview_finished

const Catalog := preload("res://resources/settings/settings_catalog.gd")
var controls := preload("res://resources/settings/control_bindings.gd").new()
var values: Dictionary = Catalog.DEFAULTS.duplicate()
var _display_backup: Dictionary = {}
var _confirmation_timer: Timer
var _save_timer: Timer
var _game_completed_once := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.gui_embed_subwindows = true
	_confirmation_timer = Timer.new()
	_confirmation_timer.one_shot = true
	_confirmation_timer.timeout.connect(revert_display)
	add_child(_confirmation_timer)
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.timeout.connect(_save_preferences)
	add_child(_save_timer)
	_load_preferences()
	values.resolution = _sanitize("resolution", values.resolution)
	_apply_audio()
	_apply_display()
	_apply_performance()
	get_tree().node_added.connect(_on_node_added)


func settings_path() -> String:
	var override := OS.get_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH")
	return override if not override.is_empty() else "user://cinema_cleaner_settings.cfg"


func bind_control_hint(target: Label, action: String, pattern: String) -> void:
	var refresh := func(): target.text = pattern % controls.label(action)
	refresh.call()
	controls_changed.connect(refresh)
	target.tree_exited.connect(func(): controls_changed.disconnect(refresh), CONNECT_ONE_SHOT)


func get_value(key: String) -> Variant:
	return values.get(key, Catalog.DEFAULTS.get(key))


func has_completed_game() -> bool:
	return _game_completed_once


func mark_game_completed() -> void:
	if _game_completed_once:
		return
	_game_completed_once = true
	_save_preferences()


func set_value(key: String, value: Variant) -> void:
	if not Catalog.DEFAULTS.has(key) or key in ["window_mode", "resolution"]:
		return
	var sanitized: Variant = _sanitize(key, value)
	if values[key] == sanitized:
		return
	values[key] = sanitized
	if Catalog.AUDIO_BUSES.has(key):
		_apply_audio_bus(key)
	elif key == "fps_limit":
		Engine.max_fps = int(values.fps_limit)
	elif key == "vsync":
		_apply_performance()
	elif key == "brightness":
		_apply_brightness()
	# Keep feedback immediate, but avoid disk writes on every pointer motion.
	_save_timer.start(Catalog.SAVE_DEBOUNCE_SECONDS)
	changed.emit()


func flush_pending() -> void:
	if is_instance_valid(_save_timer) and not _save_timer.is_stopped():
		_save_preferences()


func _exit_tree() -> void:
	flush_pending()


func reset_section(section: String) -> void:
	if section == "controls":
		controls.load_from(ConfigFile.new())
		_save_preferences()
		controls_changed.emit()
		return
	if not Catalog.SECTIONS.has(section):
		return
	for key in Catalog.SECTIONS[section]:
		if key not in ["window_mode", "resolution"]:
			values[key] = Catalog.DEFAULTS[key]
	_apply_audio()
	_apply_performance()
	_apply_brightness()
	_save_preferences()
	changed.emit()


func available_resolutions() -> Array[Vector2i]:
	var native := Vector2i(1920, 1080) if DisplayServer.get_name() == "headless" else DisplayServer.screen_get_size()
	var options: Array[Vector2i] = []
	for size in Catalog.RESOLUTIONS:
		if size.x <= native.x and size.y <= native.y:
			options.append(size)
	if not options.has(native):
		options.append(native)
	return options


func preview_display(mode: int, resolution: Vector2i) -> void:
	if display_preview_active():
		revert_display()
	_display_backup = {"window_mode": values.window_mode, "resolution": values.resolution}
	values.window_mode = _sanitize("window_mode", mode)
	values.resolution = _sanitize("resolution", resolution)
	_apply_display()
	_confirmation_timer.start(Catalog.DISPLAY_CONFIRM_SECONDS)
	display_confirmation_requested.emit()


func confirm_display() -> void:
	if not display_preview_active():
		return
	_confirmation_timer.stop()
	_display_backup.clear()
	_save_preferences()
	display_preview_finished.emit()
	changed.emit()


func revert_display() -> void:
	if not display_preview_active():
		return
	_confirmation_timer.stop()
	values.merge(_display_backup, true)
	_display_backup.clear()
	_apply_display()
	display_preview_finished.emit()
	changed.emit()


func display_preview_active() -> bool:
	return not _display_backup.is_empty()


func confirmation_seconds_left() -> int:
	return ceili(_confirmation_timer.time_left)


func _sanitize(key: String, value: Variant) -> Variant:
	if Catalog.RANGES.has(key):
		if typeof(value) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(float(value)):
			return Catalog.DEFAULTS[key]
		var bounds: Vector3 = Catalog.RANGES[key]
		return clampf(float(value), bounds.x, bounds.y)
	if key == "window_mode":
		return clampi(int(value), 0, 2) if typeof(value) == TYPE_INT else 0
	if key == "fps_limit":
		return value if typeof(value) == TYPE_INT and value in Catalog.FPS_LIMITS else Catalog.DEFAULTS[key]
	if key == "resolution":
		var available := available_resolutions()
		if typeof(value) == TYPE_VECTOR2I and available.has(value):
			return value
		return Catalog.DEFAULTS[key] if available.has(Catalog.DEFAULTS[key]) else available[-1]
	return value if typeof(value) == typeof(Catalog.DEFAULTS[key]) else Catalog.DEFAULTS[key]


func _load_preferences() -> void:
	var config := ConfigFile.new()
	if config.load(settings_path()) != OK:
		return
	controls.load_from(config)
	_game_completed_once = config.get_value("progress", "game_completed_once", false) == true
	for key in Catalog.DEFAULTS:
		values[key] = _sanitize(key, config.get_value("preferences", key, Catalog.DEFAULTS[key]))


func _save_preferences() -> void:
	_save_timer.stop()
	var config := ConfigFile.new()
	# This unlock belongs to the player, independently of the single save slot.
	config.set_value("progress", "game_completed_once", _game_completed_once)
	for action in controls.current:
		if controls.current[action] != controls.defaults[action]:
			config.set_value("controls", action, controls.current[action])
	for key in Catalog.DEFAULTS:
		# A pending display preview must never replace the last accepted display.
		config.set_value("preferences", key, _display_backup.get(key, values[key]))
	var error := config.save(settings_path())
	if error != OK:
		push_warning("No se pudieron guardar los ajustes: %s" % error_string(error))


func rebind_control(action: String, code: int) -> String:
	if not controls.ACTIONS.has(action) or not controls.supported(code):
		return "Elige una tecla o un botón de ratón."
	var other := controls.conflict(action, code)
	if not other.is_empty():
		return "Ya se usa para «%s». Elige otro control." % other
	controls.assign(action, code)
	_save_preferences()
	controls_changed.emit()
	return ""


func _apply_audio() -> void:
	for key in Catalog.AUDIO_BUSES:
		_apply_audio_bus(key)


func _apply_audio_bus(key: String) -> void:
	var index := AudioServer.get_bus_index(Catalog.AUDIO_BUSES[key])
	if index >= 0:
		var volume := float(values[key])
		AudioServer.set_bus_mute(index, is_zero_approx(volume))
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))


func _apply_performance() -> void:
	Engine.max_fps = int(values.fps_limit)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)


func _apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := int(values.window_mode)
	var size: Vector2i = values.resolution
	var screen := DisplayServer.window_get_current_screen()
	var native := DisplayServer.screen_get_size(screen)
	var window := get_tree().root
	window.mode = Window.MODE_WINDOWED
	window.borderless = mode == 2
	if mode == 1:
		window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
	elif mode == 2:
		window.mode = Window.MODE_FULLSCREEN
	else:
		var usable := DisplayServer.screen_get_usable_rect(screen)
		var window_size := size.min((usable.size - Vector2i(24, 48)).max(Vector2i(640, 360)))
		window.size = window_size
		window.position = usable.position + (usable.size - window_size) / 2
	# Fullscreen uses the monitor's native mode; the selected resolution sets
	# 3D render scale while keeping text and menus sharp at native resolution.
	get_tree().root.scaling_3d_scale = 1.0 if mode == 0 else clampf(minf(float(size.x) / native.x, float(size.y) / native.y), 0.25, 1.0)


func _on_node_added(node: Node) -> void:
	if node is WorldEnvironment:
		node.add_to_group("settings_world_environment")
		_apply_environment.call_deferred(node)


func _apply_brightness() -> void:
	for node in get_tree().get_nodes_in_group("settings_world_environment"):
		_apply_environment(node)


func _apply_environment(node: WorldEnvironment) -> void:
	if not is_instance_valid(node) or node.environment == null:
		return
	if not node.has_meta("settings_environment_copy"):
		node.environment = node.environment.duplicate()
		node.set_meta("settings_environment_copy", true)
	node.environment.adjustment_enabled = true
	node.environment.adjustment_brightness = float(values.brightness)
