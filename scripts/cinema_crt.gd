extends CanvasLayer
## Fixed CRT over gameplay and the Tab archive, with matching mouse coordinates.

const WORLD_LAYER := 1
const HUD_LAYER := 60
var _menus: Array[Node] = []
var _archive: Node
var _forwarding_input := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_archive = get_parent().get_node("UpgradeMenu")
	for child in get_parent().get_children():
		if child.has_method("is_open"):
			_menus.append(child)
	_update_layer()

func _process(_delta: float) -> void:
	_update_layer()

func _update_layer() -> void:
	var archive_open: bool = _archive.is_open()
	var menu_open := get_tree().paused and not archive_open
	for menu in _menus:
		if menu != _archive and is_instance_valid(menu) and menu.is_open():
			menu_open = true
	layer = WORLD_LAYER if menu_open else HUD_LAYER
	($Glass.material as ShaderMaterial).set_shader_parameter("screen_inset", 0.04 if layer == HUD_LAYER else 0.0)

func screen_to_content(position: Vector2) -> Vector2:
	var size := get_viewport().get_visible_rect().size
	var p := position / size * 2.0 - Vector2.ONE
	var material := $Glass.material as ShaderMaterial
	var curvature: float = material.get_shader_parameter("curvature")
	var inset: float = material.get_shader_parameter("screen_inset")
	var warped := Vector2(p.x * (1.0 + curvature * p.y * p.y), p.y * (1.0 + curvature * p.x * p.x))
	return (warped * (0.5 / (1.0 - 2.0 * inset)) + Vector2.ONE * 0.5) * size

func _input(event: InputEvent) -> void:
	if _forwarding_input or event is not InputEventMouse or not _archive.is_open():
		return
	_update_layer()
	if layer != HUD_LAYER:
		return
	var mapped := event.duplicate() as InputEventMouse
	mapped.position = screen_to_content(event.position)
	mapped.global_position = mapped.position
	if mapped is InputEventMouseMotion:
		mapped.relative = mapped.position - screen_to_content(event.position - event.relative)
	_forwarding_input = true
	get_viewport().push_input(mapped, true)
	_forwarding_input = false
	get_viewport().set_input_as_handled()
