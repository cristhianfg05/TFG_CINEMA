extends RefCounted

const ACTIONS := {
	"collect_hand_secondary": "Recoger basura a mano",
	"collect_item": "Acción principal / herramienta",
	"interact": "Interactuar",
	"cycle_tool": "Cambiar herramienta",
	"move_forward": "Avanzar",
	"move_backward": "Retroceder",
	"move_left": "Moverse a la izquierda",
	"move_right": "Moverse a la derecha",
	"jump": "Saltar",
	"sprint": "Correr",
	"crouch": "Agacharse",
	"upgrade_menu": "Abrir o cerrar el diario",
	"ability_1": "Activar habilidad 1",
	"ability_2": "Activar habilidad 2",
	"seal_bag": "Cerrar saco",
}

# Positive values are physical keys, negative values are mouse buttons.
const MOUSE_LABELS := {-1: "Ratón izq.", -2: "Ratón der.", -3: "Ratón central", -8: "Ratón lateral 1", -9: "Ratón lateral 2"}
var defaults: Dictionary = {}
var current: Dictionary = {}
var _labels: Dictionary = {}


func _init() -> void:
	for action in ACTIONS:
		var definition: Dictionary = ProjectSettings.get_setting("input/" + action)
		defaults[action] = event_code(definition.events[0])
	current = defaults.duplicate()
	for action in current:
		_labels[action] = _key_name(current[action])


static func event_code(event: InputEvent) -> int:
	if event is InputEventKey:
		return event.physical_keycode if event.physical_keycode else event.keycode
	if event is InputEventMouseButton:
		return -event.button_index
	return 0


static func supported(code: int) -> bool:
	return MOUSE_LABELS.has(code) or (code > 0 and code < KEY_UNKNOWN and code != KEY_ESCAPE and not OS.get_keycode_string(code).is_empty())


func label(action: String) -> String:
	return _labels[action]


func _key_name(code: int) -> String:
	if code < 0:
		return MOUSE_LABELS[code]
	if code == KEY_TAB:
		return "TAB"
	if code == KEY_SPACE:
		return "Espacio"
	var local_key := code
	if DisplayServer.get_name() != "headless":
		local_key = DisplayServer.keyboard_get_keycode_from_physical(code)
	return OS.get_keycode_string(local_key if local_key else code)


func conflict(action: String, code: int) -> String:
	for other in current:
		if other != action and current[other] == code:
			return ACTIONS[other]
	return ""


func assign(action: String, code: int) -> void:
	current[action] = code
	_labels[action] = _key_name(code)
	var event: InputEvent
	if code < 0:
		event = InputEventMouseButton.new()
		event.button_index = -code
	else:
		event = InputEventKey.new()
		event.physical_keycode = code
	# Collecting and using the equipped tool share the primary input by design.
	var targets := [action, "primary_action"] if action == "collect_item" else [action]
	for target in targets:
		Input.action_release(target)
		InputMap.action_erase_events(target)
		if code == defaults[action]:
			for original in ProjectSettings.get_setting("input/" + target).events:
				InputMap.action_add_event(target, original)
		else:
			InputMap.action_add_event(target, event)


func load_from(config: ConfigFile) -> void:
	var bindings := {}
	var used := {}
	for action in ACTIONS:
		var code: Variant = config.get_value("controls", action, defaults[action])
		if typeof(code) != TYPE_INT or not supported(code) or used.has(code):
			bindings = defaults
			break
		used[code] = true
		bindings[action] = code
	for action in bindings:
		assign(action, bindings[action])
