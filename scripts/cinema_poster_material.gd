class_name CinemaPosterMaterial
extends RefCounted

const AGED_POSTER_SHADER := preload("res://shaders/cinema_aged_poster.gdshader")
const CLOSED_POSTER := preload("res://assets/pipeline/textures/palace_cine_cerrado_no_hay_peliculas.png")


static func create_for_room(room_number: int) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.resource_name = "Room%02dClosedPoster" % room_number
	material.shader = AGED_POSTER_SHADER
	material.set_shader_parameter("poster_texture", CLOSED_POSTER)
	material.set_shader_parameter("wear_strength", 0.12)
	return material
