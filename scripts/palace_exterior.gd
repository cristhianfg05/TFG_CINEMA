extends Node3D

const EXTERIOR_LAYER := 1 << 10
const SURFACE := preload("res://shaders/palace_exterior_surface.gdshader")
const WET_STREET := preload("res://shaders/palace_wet_street.gdshader")
const RAIN := preload("res://shaders/palace_rain.gdshader")
const RAIN_LOOP := preload("res://assets/audio/ambience/palace_night_rain.wav")
const WINDOWS := preload("res://shaders/palace_windows.gdshader")
const MASONRY := preload("res://shaders/palace_masonry.gdshader")
const STORM_SKY := preload("res://shaders/palace_storm_sky.gdshader")
const LAMP_HAZE := preload("res://shaders/palace_lamp_haze.gdshader")
const SIGN := preload("res://assets/pipeline/props/palace_exterior_sign.glb")
const SignScript := preload("res://scripts/palace_exterior_sign.gd")
const Zone := preload("res://scripts/room_zone.gd")
const FACADES := [
	preload("res://assets/pipeline/environment/palace_street/street_facade_sage.glb"),
	preload("res://assets/pipeline/environment/palace_street/street_facade_ochre.glb"),
	preload("res://assets/pipeline/environment/palace_street/street_facade_rose.glb"),
]
const RAILING := preload("res://assets/pipeline/environment/palace_street/street_railing.glb")
const LANTERN := preload("res://assets/pipeline/environment/palace_street/street_lantern.glb")
const PLANTER := preload("res://assets/pipeline/environment/palace_street/street_planter.glb")
const BENCH := preload("res://assets/models/source/general/Banco.glb")
const PosterMaterial := preload("res://scripts/cinema_poster_material.gd")
var palace_sign: Node3D
var _materials: Dictionary = {}
var _wet_materials: Array[ShaderMaterial] = []
var _windows := ShaderMaterial.new()
var _weather := Node3D.new()
var _rain_material := ShaderMaterial.new()
var _rain_time := 0.0
var rain_audio := AudioStreamPlayer.new()
var rain_mix := 1.0
var _rain_presence := 0.0
@onready var _listener := get_parent().get_node("Player") as PlayerController
var _patina := NoiseTexture2D.new()

func _ready() -> void:
	_weather.name = "NightWeather"
	_weather.visible = false
	add_child(_weather)
	rain_audio.name = "StreetRainAudio"
	rain_audio.bus = &"Ambience"
	rain_audio.volume_linear = 0.0
	rain_audio.stream = RAIN_LOOP
	_weather.add_child(rain_audio)
	set_process(false)
	# One small seamless texture supplies the plaster, stone and cloud layers.
	var noise := FastNoiseLite.new()
	noise.seed = 1812
	noise.frequency = 0.038
	noise.fractal_octaves = 4
	_patina.width = 256
	_patina.height = 256
	_patina.seamless = true
	_patina.noise = noise
	_windows.shader = WINDOWS
	_build_street()
	_build_palace()
	_build_neighbours()
	_build_forecourt()
	_build_street_details()
	_build_night()
	_build_zone()
	var shutter := get_parent().get_node("CinemaExpansionBlockout/LobbyMainEntranceShutter") as RollerShutterDoor
	shutter.openness_changed.connect(_set_weather)
	_set_weather(shutter.openness)


func _set_weather(openness: float) -> void:
	_weather.visible = openness > 0.0
	set_process(_weather.visible)
	if not _weather.visible:
		rain_audio.stop()
		_rain_presence = 0.0


func _process(delta: float) -> void:
	var outdoors := _listener.get_current_room_id() == &"palace_exterior"
	_rain_presence = move_toward(_rain_presence, 1.0 if outdoors else 0.0, delta / 1.1)
	rain_audio.volume_linear = db_to_linear(-8.0) * smoothstep(0.0, 1.0, _rain_presence) * rain_mix
	if outdoors and not rain_audio.playing:
		rain_audio.play()
	elif not outdoors and _rain_presence == 0.0 and rain_audio.playing:
		rain_audio.stop()
	_rain_time += delta
	_rain_material.set_shader_parameter("elapsed", _rain_time)
	for material in _wet_materials:
		material.set_shader_parameter("elapsed", _rain_time)
		material.set_shader_parameter("marquee", 1.0 if palace_sign.is_lit else 0.0)

func _masonry(key: String, tint: Color, cinema: bool, stone: bool) -> ShaderMaterial:
	if not _materials.has(key):
		var finish := ShaderMaterial.new()
		finish.shader = MASONRY
		finish.set_shader_parameter("paint", tint)
		finish.set_shader_parameter("cinema", cinema)
		finish.set_shader_parameter("stone", stone)
		finish.set_shader_parameter("patina", _patina)
		_materials[key] = finish
	return _materials[key]

func _material(color: String, wear := 0.035) -> ShaderMaterial:
	if _materials.has(color): return _materials[color]
	if color in ["c7b297", "baa58e", "78685f", "927263", "a68f77", "c0ae96"]:
		return _masonry(color, Color(color), true, color in ["78685f", "927263", "a68f77"])
	var material := ShaderMaterial.new()
	if color in ["55565a", "a89c85"]:
		material.shader = WET_STREET
		_wet_materials.append(material)
	else:
		material.shader = SURFACE
		material.set_shader_parameter("wear", wear)
	material.set_shader_parameter("base_color", Color(color))
	_materials[color] = material
	return material

func _box(label: String, at: Vector3, dimensions: Vector3, color: String, collide := true) -> Node3D:
	var body: Node3D = StaticBody3D.new() if collide else Node3D.new()
	body.name = label
	body.position = at
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh.material = _material(color)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.layers = EXTERIOR_LAYER
	if not collide: visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(visual)
	if collide:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		(shape.shape as BoxShape3D).size = dimensions
		body.add_child(shape)
	add_child(body)
	return body

func _build_street() -> void:
	# The right-hand cinema wing already reaches z=-39. The street ends against
	# its exterior wall and extends west; none of the existing rooms are moved.
	_box("FrontPavement", Vector3(-4.5, -0.15, -18.66), Vector3(46, 0.30, 6.94), "a89c85")
	_box("EntranceThreshold", Vector3(14.75, -0.105, -15.04), Vector3(3.0, 0.2, 0.8), "a89c85")
	_box("Road", Vector3(-4.5, -0.30, -26.5), Vector3(46, 0.32, 8.75), "55565a")
	# Leave an actual gap in the opposite pavement for the scenic street bend.
	_box("OppositePavement", Vector3(-8.81, -0.15, -32.85), Vector3(37.38, 0.30, 3.95), "a89c85")
	_box("NearCurbWest", Vector3(-7.125, -0.045, -22.05), Vector3(40.75, 0.19, 0.22), "b9ac92")
	_box("NearCurbEast", Vector3(17.375, -0.045, -22.05), Vector3(2.25, 0.19, 0.22), "b9ac92")
	_build_curb_ramp()
	_box("FarCurb", Vector3(-8.81, -0.045, -30.95), Vector3(37.38, 0.19, 0.22), "b9ac92")
	_build_street_bend()
	for i in 23:
		_box("PavingJoint%02d" % i, Vector3(-27.45+i*2.0, 0.002, -18.65), Vector3(0.014, 0.003, 6.6), "8e8574", false)
	for i in 3:
		_box("PavingRow%02d" % i, Vector3(-4.5, 0.003, -16.55-i*1.9), Vector3(45.9, 0.003, 0.012), "8e8574", false)
	for i in 7:
		_box("RoadDash%02d" % i, Vector3(-25.2+i*5, -0.137, -26.5), Vector3(2.1, 0.004, 0.10), "c9bfa2", false)

func _build_street_bend() -> void:
	# The cinema wing occupies x>18.7 as far as z=-39.2. Route the background
	# street through the gap beside it, then right behind it; no room is moved.
	_box("StreetBendApproach",Vector3(14.25,-.30,-35.5),Vector3(8.5,.32,22.0),"55565a")
	_box("StreetBendRight",Vector3(28.0,-.30,-44.5),Vector3(27.5,.32,8.5),"55565a")
	_box("StreetBendLeftPavement",Vector3(8.9,-.15,-40.0),Vector3(2.2,.30,18.0),"a89c85")
	_box("StreetBendFarPavement",Vector3(27.8,-.15,-50.1),Vector3(38.5,.30,2.7),"a89c85")
	_box("StreetBendLeftCurb",Vector3(9.9,-.045,-39.8),Vector3(.20,.19,17.7),"b9ac92")
	_box("StreetBendFarCurb",Vector3(27.8,-.045,-48.85),Vector3(38.5,.19,.20),"b9ac92")
	_box("StreetBendInsideCurb",Vector3(30.9,-.045,-40.15),Vector3(25.0,.19,.20),"b9ac92")
	# Center markings describe two connected curves instead of ending at a wall.
	for i in 4:
		var angle := PI*.5*(1.0-(i+.5)/4.0)
		var point := Vector3(7.75+cos(angle)*6.5,-.137,-33.0+sin(angle)*6.5)
		var mark := _box("ApproachCurveMark%02d"%i,point,Vector3(1.35,.004,.10),"c9bfa2",false)
		mark.rotation.y = PI*.5-angle
	for i in 2:
		_box("BendApproachMark%02d"%i,Vector3(14.25,-.137,-34.2-i*2.5),Vector3(.10,.004,1.4),"c9bfa2",false)
	for i in 4:
		var angle := PI+(i+.5)/4.0*PI*.5
		var point := Vector3(20.75+cos(angle)*6.5,-.137,-38.0+sin(angle)*6.5)
		var mark := _box("RightCurveMark%02d"%i,point,Vector3(1.35,.004,.10),"c9bfa2",false)
		mark.rotation.y = -angle-PI*.5
	for i in 4:
		_box("DistantRoadMark%02d"%i,Vector3(24.0+i*5,-.137,-44.5),Vector3(2.1,.004,.10),"c9bfa2",false)

func _build_curb_ramp() -> void:
	# Two shallow box ramps provide stable simple collisions across the curb.
	var points := [Vector2(-22.85,-0.14),Vector2(-22.13,0.06),Vector2(-21.55,0.0)]
	for i in 2:
		var start: Vector2 = points[i]
		var end: Vector2 = points[i+1]
		var angle := -atan2(end.y-start.y,end.x-start.x)
		var normal := Vector3.UP.rotated(Vector3.RIGHT,angle)
		var center := Vector3(14.75,(start.y+end.y)*0.5,(start.x+end.x)*0.5)-normal*0.125
		var ramp := _box("CurbAccessRamp%02d"%i,center,Vector3(3.0,0.25,start.distance_to(end)),"a89c85")
		ramp.rotation.x = angle

func _build_palace() -> void:
	# Exterior skins stand clear of the auditorium/lobby shells at z=-15.
	_box("PalaceFrontWest", Vector3(0.725, 4.05, -15.23), Vector3(25.05, 8.1, 0.16), "c7b297")
	_box("PalaceFrontEast", Vector3(17.425, 4.05, -15.23), Vector3(2.35, 8.1, 0.16), "c7b297")
	_box("PalaceFrontHeader", Vector3(14.75, 5.45, -15.23), Vector3(3.0, 5.3, 0.16), "c7b297")
	_box("PalaceWingSide", Vector3(18.70, 4.05, -27.1), Vector3(0.14, 8.1, 24.1), "baa58e")
	# Cap the seam between the front and the projecting auditorium wing.
	_box("PalaceCornerTrim", Vector3(18.57, 4.0, -15.36), Vector3(0.32, 8.0, 0.33), "a68f77", false)
	_box("PalaceWingEnd", Vector3(27.9, 4.05, -39.20), Vector3(18.5, 8.1, 0.14), "baa58e")
	_box("PalaceBaseWest", Vector3(0.725, 0.32, -15.35), Vector3(25.05, 0.64, 0.14), "78685f")
	_box("PalaceBaseEast", Vector3(17.425, 0.32, -15.35), Vector3(2.35, 0.64, 0.14), "78685f")
	for x in [12.97, 16.53]:
		_box("EntrancePilaster", Vector3(x, 1.55, -15.42), Vector3(0.30, 3.1, 0.34), "927263")
	_box("EntranceLintel", Vector3(14.75, 2.98, -15.42), Vector3(3.86, 0.25, 0.34), "927263")
	_box("EntranceCanopy", Vector3(14.75, 3.22, -15.76), Vector3(7.0, 0.22, 1.18), "60353b")
	_box("CanopyGoldLip", Vector3(14.75, 3.23, -16.37), Vector3(7.08, 0.10, 0.075), "bc8c48", false)
	_box("PalaceRoofCornice", Vector3(3.40, 8.02, -15.35), Vector3(30.5, 0.28, 0.4), "a68f77")
	# Simple pilasters break the flat side wing without a brick pattern.
	for x in [-10.5, -3.0, 4.5, 10.2]:
		_box("FacadeDivision", Vector3(x, 3.95, -15.34), Vector3(0.18, 7.3, 0.10), "baa58e", false)
	palace_sign = SIGN.instantiate() as Node3D
	palace_sign.name = "PalaceMarquee"
	palace_sign.set_script(SignScript)
	palace_sign.position = Vector3(14.75, 4.30, -15.64)
	palace_sign.rotation_degrees.y = 180.0
	for mesh in palace_sign.find_children("*", "MeshInstance3D", true, false): mesh.layers = EXTERIOR_LAYER
	add_child(palace_sign)
	# One conservative box, no expensive mesh collision on the elevated sign.
	var body := StaticBody3D.new()
	body.name = "MarqueeCollider"
	body.position = Vector3(14.75, 4.73, -15.72)
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	(collision.shape as BoxShape3D).size = Vector3(6.4, 2.31, 0.34)
	body.add_child(collision)
	add_child(body)

func _build_neighbours() -> void:
	var colors := ["a7ad9c", "bba895", "9ca9ac", "c3b894", "a6a09b"]
	var start := -27.5
	var widths := [9.2, 9.3, 10.0, 9.0, 8.5]
	for i in widths.size():
		var width: float = widths[i]
		var center := start + width*0.5
		var height := 10.4 + float(i%3)*0.8
		# Keep a single simple building collider. The authored facade supplies
		# balconies, shutters, shops, awnings, roofs and gutters without physics.
		var front_z := -34.8
		if i==4:
			# This house now stands beyond the turn, opening a real street-width
			# gap in the former solid row rather than painting an alley on a wall.
			center = 14.25
			front_z = -51.4
		var body := _box("Neighbour%02d"%i, Vector3(center,height*0.5,front_z-3.8),Vector3(width,height,7.6),colors[i])
		(body.get_child(0) as MeshInstance3D).hide()
		_street_model("NeighbourFacade%02d"%i,FACADES[i%FACADES.size()],Vector3(center,0,front_z),Vector3(width/8.0,height/12.0,1.0))
		start += width
	for i in 2:
		_street_model("DistantCornerFacade%02d"%i,FACADES[(i+2)%3],Vector3(24.5+i*10.5,0,-51.4),Vector3(1.3,.92,1))
	# Physical ends of this short street block prevent walking off the set.
	_box("WestStreetEnd",Vector3(-28.2,4.0,-25.0),Vector3(1.4,8.0,20.0),"a7ad9c")
	_box("WestNorthBlock",Vector3(-19.5,3.5,-12.8),Vector3(16.0,7.0,5.0),"c0ae96")
	for i in 2:
		_street_model("StreetEndFacade%02d"%i,FACADES[i],Vector3(-27.42,0,-20.65-i*9.2),Vector3(1.15,.85,1),90)

func _street_model(label: String, source: PackedScene, at: Vector3, dimensions := Vector3.ONE, yaw := 0.0) -> Node3D:
	var model := source.instantiate() as Node3D
	model.name = label
	model.position = at
	model.scale = dimensions
	model.rotation_degrees.y = yaw
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = EXTERIOR_LAYER
		for i in mesh.mesh.get_surface_count():
			var source_material := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if not source_material: continue
			if source_material.resource_name == "Street_Glass":
				mesh.set_surface_override_material(i, _windows)
			elif source in FACADES and source_material.resource_name in ["Street_Sage", "Street_Ochre", "Street_Rose", "Street_Stone", "Street_Cream"]:
				var key := source_material.resource_name
				mesh.set_surface_override_material(i, _masonry(key, source_material.albedo_color, false, key in ["Street_Stone", "Street_Cream"]))
			elif source == LANTERN and source_material.resource_name == "Street_Cream":
				var diffuser := source_material.duplicate() as StandardMaterial3D
				diffuser.emission_enabled = true
				diffuser.emission = Color("ffcb73")
				diffuser.emission_energy_multiplier = 3.2
				mesh.set_surface_override_material(i, diffuser)
	add_child(model)
	return model

func _limit(label: String, at: Vector3, dimensions: Vector3) -> void:
	# A clear railing marks this boundary; its tall, invisible collision also
	# prevents jumping out of the final set. Nothing clamps or teleports the player.
	var body := StaticBody3D.new()
	body.name = label
	body.position = at
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = dimensions
	body.add_child(shape)
	add_child(body)

func _build_forecourt() -> void:
	# Reachable forecourt: x~7.5..18.5, z~-21.5..-15.3. Clara and the complete
	# short cinematic route (ending at 14.75,-20) stay inside these limits.
	_limit("ForecourtStreetLimit",Vector3(13.0,2.0,-21.65),Vector3(11.6,4.0,.24))
	_limit("ForecourtWestLimit",Vector3(7.4,2.0,-18.5),Vector3(.24,4.0,6.4))
	for i in 4:
		_street_model("ForecourtRailFront%02d"%i,RAILING,Vector3(8.75+i*2.75,0,-21.65),Vector3(2.75/2.6,1,1))
	for i in 2:
		_street_model("ForecourtRailWest%02d"%i,RAILING,Vector3(7.4,0,-16.925-i*3.05),Vector3(3.05/2.6,1,1),90)
	for i in 2:
		var at := Vector3(8.55,0,-16.4) if i==0 else Vector3(17.8,0,-20.4)
		_street_model("ForecourtPlanter%02d"%i,PLANTER,at)
		_limit("ForecourtPlanterCollider%02d"%i,at+Vector3.UP*.45,Vector3(1.12,.9,1.12))
	# Reuse the existing bench rather than creating a replacement asset.
	var bench := _street_model("PalaceStreetBench",BENCH,Vector3(10.3,0,-16.1),Vector3.ONE,180)
	var bounds := AABB()
	var first := true
	for mesh in bench.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = bench.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	var factor := 2.0/maxf(bounds.size.x,bounds.size.z)
	bench.scale = Vector3.ONE*factor
	bench.position.y = -bounds.position.y*factor
	_limit("PalaceStreetBenchCollider",Vector3(10.3,.45,-16.1),Vector3(2.05,.9,.8))

func _build_street_details() -> void:
	# Background furnishings remain outside the playable forecourt.
	var mist := QuadMesh.new()
	mist.size = Vector2(8.5, 8.5)
	var glow := ShaderMaterial.new()
	glow.shader = LAMP_HAZE
	mist.material = glow
	for i in 3:
		var post := Vector3(-18.0+i*15.1,0,-32.1)
		_street_model("StreetLantern%02d"%i,LANTERN,post)
		_pool_of_light(post + Vector3(0, 4.25, 0.30), 7.8, 4.6, Color("ffb762"))
		var halo := MeshInstance3D.new()
		halo.position = post + Vector3(0, 4.32, 0.34)
		halo.layers = EXTERIOR_LAYER
		halo.mesh = mist
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_weather.add_child(halo)
	for i in 7:
		_box("PedestrianCrossing%02d"%i,Vector3(3.6,-.134,-23.6-i*.88),Vector3(3.2,.006,.40),"bcb39b",false)
	for x in [-8.0,10.5]:
		_box("StreetDrain",Vector3(x,-.133,-22.6),Vector3(.8,.01,.5),"313b39",false)
		for i in 6:
			_box("StreetDrainSlat",Vector3(x-.32+i*.128,-.124,-22.6),Vector3(.035,.01,.43),"6a7268",false)
	# Subtle Art Deco bands tie the long Palace wall to the existing marquee.
	for y in [3.18,7.15]:
		_box("PalaceFacadeBand",Vector3(3.4,y,-15.355),Vector3(30.5,.12,.07),"927263",false)
		_box("PalaceWingBand",Vector3(18.59,y,-27.1),Vector3(.07,.12,24.1),"927263",false)
	_box("PalaceWingCornice",Vector3(18.52,8.02,-27.1),Vector3(.35,.28,24.4),"a68f77",false)
	for z in [-18.5,-23.2,-29.2,-35.2]:
		_box("PalaceWingPilaster",Vector3(18.57,3.95,z),Vector3(.16,7.3,.22),"a68f77",false)
	_box("PalaceWingBase",Vector3(18.57,.32,-27.1),Vector3(.14,.64,24.1),"78685f",false)
	for i in 2:
		_closed_notice("PalaceFrontNotice%02d"%i,Vector3(5.4+i*3.9,1.8,-15.43),180)
	for i in 3:
		_closed_notice("PalaceWingNotice%02d"%i,Vector3(18.53,1.8,-20.2-i*6.0),-90)

func _closed_notice(label: String, at: Vector3, yaw: float) -> void:
	var frame := _box(label+"Frame",at,Vector3(1.65,2.4,.16),"493938",false)
	frame.rotation_degrees.y = yaw
	var notice := MeshInstance3D.new()
	notice.name = label
	notice.mesh = QuadMesh.new()
	(notice.mesh as QuadMesh).size = Vector2(1.43,2.17)
	notice.material_override = PosterMaterial.create_for_room(1)
	notice.layers = EXTERIOR_LAYER
	notice.rotation_degrees.y = yaw
	notice.position = at+Vector3.BACK.rotated(Vector3.UP,deg_to_rad(yaw))*.091
	add_child(notice)

func _build_night() -> void:
	# Only the background changes globally; indoor ambient strength is retained.
	var world := get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world != null:
		var environment := world.environment.duplicate() as Environment
		var sky := Sky.new()
		var atmosphere := ShaderMaterial.new()
		atmosphere.shader = STORM_SKY
		atmosphere.set_shader_parameter("clouds", _patina)
		sky.sky_material = atmosphere
		environment.sky = sky
		environment.background_mode = Environment.BG_SKY
		world.environment = environment
	var moon := DirectionalLight3D.new()
	moon.name = "Moonlight"
	moon.rotation_degrees = Vector3(-49, 142, 0)
	moon.light_color = Color("739fff")
	moon.light_energy = 0.34
	moon.light_cull_mask = EXTERIOR_LAYER
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	moon.shadow_enabled = false
	_weather.add_child(moon)
	# The canopy shelters Clara's note. Keep the sign itself dark until the finale.
	_pool_of_light(Vector3(16.74, 2.67, -16.08), 3.5, 1.72, Color("ffcf86"))
	_pool_of_light(Vector3(12.74, 2.67, -16.08), 3.5, 1.22, Color("ffbe70"))
	_build_rain()


func _pool_of_light(at: Vector3, radius: float, power: float, tint: Color) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_cull_mask = EXTERIOR_LAYER
	lamp.light_color = tint
	lamp.light_energy = power
	lamp.omni_range = radius
	lamp.omni_attenuation = 0.82
	lamp.shadow_enabled = false
	_weather.add_child(lamp)


func _build_rain() -> void:
	# A single GPU batch, with more columns in the playable forecourt.
	# Rain falls along X/Y only, so it cannot blow through the open shutter.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1812
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	_rain_material.shader = RAIN
	var streak := QuadMesh.new()
	streak.material = _rain_material
	batch.mesh = streak
	batch.instance_count = 4400
	for i in batch.instance_count:
		var x := rng.randf_range(-15.0 if i < 3000 else 7.5, 18.5)
		var z := rng.randf_range(-34.5 if i < 3000 else -22.0, -15.52)
		batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, 0.0, z)))
		batch.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var drops := MultiMeshInstance3D.new()
	drops.name = "Rain"
	drops.multimesh = batch
	drops.layers = EXTERIOR_LAYER
	drops.custom_aabb = AABB(Vector3(-16.0, -0.5, -35.0), Vector3(36.0, 15.0, 20.0))
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_weather.add_child(drops)

func _build_zone() -> void:
	var zone := Area3D.new()
	zone.name = "PalaceStreetZone"
	zone.set_script(Zone)
	zone.set("room_id", &"palace_exterior")
	zone.position = Vector3(-4.5,1.5,-25.1)
	zone.collision_layer = 0
	zone.collision_mask = 1
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	(collision.shape as BoxShape3D).size = Vector3(46,3,19)
	zone.add_child(collision)
	add_child(zone)
