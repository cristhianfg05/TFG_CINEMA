extends Node

const PROJECTION := preload("res://shaders/cinema_screen_projection.gdshader")
const TINTS := [Color("ffcc83"), Color("ff9ca6"), Color("ff955b"), Color("89cebb")]
var _screens: Dictionary[StringName, ShaderMaterial] = {}


func _ready() -> void:
	var manager := get_tree().get_first_node_in_group("gameplay_manager") as GameplayManager
	for index in TINTS.size():
		var number := index + 1
		var room := StringName("room_%02d" % number)
		var path := "Room%02dBlockout/" % number + ("Room02Screen" if number == 2 else "Screen")
		var screen := get_parent().get_node(path)
		var surface := screen.find_children("*", "MeshInstance3D", false, false)[0] as MeshInstance3D
		var size := (surface.mesh as BoxMesh).size
		var material := ShaderMaterial.new()
		material.shader = PROJECTION
		material.set_shader_parameter("aspect", size.x / size.y)
		material.set_shader_parameter("screen_height", size.y)
		material.set_shader_parameter("tint", TINTS[index])
		material.set_shader_parameter("power", 1.0 if manager.is_room_activated(room) else 0.0)
		surface.material_override = material
		_screens[room] = material
	manager.room_activated.connect(_on_room_activated)


func _on_room_activated(room: StringName) -> void:
	if _screens.has(room):
		create_tween().tween_property(_screens[room], "shader_parameter/power", 1.0, 0.7)
