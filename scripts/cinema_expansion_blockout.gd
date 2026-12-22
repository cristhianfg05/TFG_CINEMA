class_name CinemaExpansionBlockout
extends Node3D

# World plan from the user's marked-up sketch: Manager -- right corridor --
# narrow vestibule -- left corridor -- future final room. Rooms 2/3 are north
# of the corridor strip; Rooms 1/4 are south. The final opening holds family memories.
const DoorCatalog := preload("res://resources/doors/cinema_door_catalog.gd")
const ROLLER_SHUTTER_SCENE := preload("res://scenes/gameplay/roller_shutter_door.tscn")
const RoomZoneScript := preload("res://scripts/room_zone.gd")
const FLOOR := preload("res://resources/materials/corridor_worn_floor.tres")
const CREAM := preload("res://resources/materials/corridor_aged_plaster.tres")
const WINE := preload("res://resources/materials/cinema_panel_wine.tres")
const DARK := preload("res://resources/materials/cinema_charcoal.tres")
const TRASH := preload("res://scenes/gameplay/trash_item.tscn")
const ARCADE := preload("res://assets/models/source/decoration/MaquinaRecreativa.glb")
const ARMCHAIR := preload("res://assets/models/source/decoration/Sillón.glb")
const PLANTER := preload("res://assets/pipeline/environment/palace_street/street_planter.glb")
const VENDING := preload("res://assets/models/source/decoration/MaquinaExpendedora.glb")
const TICKET_MACHINE := preload("res://assets/models/source/decoration/MaquinaTiketsEntrada.glb")
const SNACKS := preload("res://assets/models/source/decoration/ExpositorPatatas.glb")
const POPCORN_CABINET := preload("res://assets/models/source/decoration/Palomitero.glb")
const POPCORN_COUNTER := preload("res://assets/models/source/decoration/MostradorPalomitas.glb")
const PalaceDecor := preload("res://scripts/palace_public_areas.gd")
const CeilingPlafonGrid := preload("res://scripts/cinema_ceiling_plafon_grid.gd")
const BIN := preload("res://scenes/gameplay/trash_bin.tscn")
const FINAL_BRICK_BARRIER := preload("res://assets/pipeline/props/final_room_brick_barrier.glb")
const FinalWallBreakScript := preload("res://scripts/final_wall_break.gd")
const ArcadeMachineScript := preload("res://scripts/arcade_machine.gd")
const SHUTTER_OPEN_SOUND := preload("res://assets/audio/sfx/doors/lobby_shutter_open_01.wav")
const SMALL := [preload("res://resources/trash/ticket.tres"), preload("res://resources/trash/napkin.tres"), preload("res://resources/trash/cup.tres"), preload("res://resources/trash/can.tres"), preload("res://resources/trash/straw.tres"), preload("res://resources/trash/popcorn.tres")]
const LARGE := [preload("res://resources/trash/bottle.tres"), preload("res://resources/trash/bucket.tres")]
const REQUIRED_FOR_LOBBY: Array[StringName] = [&"room_01", &"left_corridor", &"manager_office", &"room_02", &"room_03"]
# Entrance, ticket area, vestibule and popcorn share the same built zone.
# Its 555 objects are slightly denser than the proposed 510-object vestibule,
# without incorrectly adding both rows of the planning table together.
const LOBBY_SMALL := 520
const LOBBY_LARGE := 35
# Save ID right_corridor belongs to the visibly LEFT corridor.
const RIGHT_SMALL := 80
const RIGHT_LARGE := 10
const WALL_RED_TOP := 2.55
const InteriorFloor := preload("res://scripts/cinema_interior_floor.gd")

var _manager: GameplayManager
var _lobby_shutter: RollerShutterDoor
var _right_shutter: RollerShutterDoor
var _room_three_shutter: RollerShutterDoor
var _room_four_shutter: RollerShutterDoor
var _lobby_gate_audio: AudioStreamPlayer3D
var _right_gate_audio: AudioStreamPlayer3D
var _lobby_trash: Array[Node3D] = []
var _visibility_elapsed := 0.0


func _ready() -> void:
	_manager = get_tree().get_first_node_in_group("gameplay_manager") as GameplayManager
	_build_lobby()
	_build_concession_stand()
	_build_lobby_props()
	add_child(PalaceDecor.new())
	_build_left_corridor()
	_build_left_corridor_bin()
	_build_zones()
	_build_lights()
	_build_shutters()
	if _manager:
		_manager.state_changed.connect(_refresh_unlocks)
	call_deferred("_spawn_trash_and_refresh")


func _process(delta: float) -> void:
	_visibility_elapsed += delta
	if _visibility_elapsed < 0.25 or _lobby_trash.is_empty():
		return
	_visibility_elapsed = 0.0
	_update_lobby_trash_visibility()


func _update_lobby_trash_visibility() -> void:
	var player := get_tree().get_first_node_in_group("player") as PlayerController
	if player == null:
		return
	var center := player.global_position
	var visible_distance_squared := GameplayManager.TRASH_VISIBLE_DISTANCE_SQUARED
	for item in _lobby_trash:
		if is_instance_valid(item):
			item.visible = item.global_position.distance_squared_to(center) <= visible_distance_squared


func _build_lobby() -> void:
	# Straight, narrow rectangle between the two corridor doors. Its southern
	# wall stays 0.5 m clear of Room 1, avoiding intersecting room shells.
	# Pull the west edge 0.4 m clear of Room 1's side shell.
	_solid("LobbyFloor", Vector3(14.95, -0.1, 5.0), Vector3(7.1, 0.2, 40.0), FLOOR)
	InteriorFloor.seal(get_node("LobbyFloor"), 4.4)
	_solid("LobbyCeiling", Vector3(14.95, 4.5, 5.0), Vector3(7.1, 0.2, 40.0), DARK)
	# The corridor wall borders the entire northern stretch, not just its door.
	# Fill the 40 cm strip without extending the lobby into Room 1.
	_solid("LobbyRightGateThreshold", Vector3(11.2, -0.1, 20.0), Vector3(0.4, 0.2, 10.0), FLOOR)
	InteriorFloor.seal(get_node("LobbyRightGateThreshold"), 4.4)
	# Stop the end wall flush with Room 2's existing cap, not inside its door.
	_wall_z("LobbyNorth", 11.12, 18.5, 24.75)
	_wall_z("LobbySouthWest", 11.8, 13.25, -15.0)
	_wall_z("LobbySouthEast", 16.25, 18.5, -15.0)
	_solid("LobbyEntranceHeader", Vector3(14.75, 3.6, -15.0), Vector3(3.0, 1.6, 0.24), CREAM)
	_wall_x("LobbyRoom01Side", -15.0, 15.0, 11.8)
	_wall_z("LobbyRoom01Corner", 11.0, 11.8, 15.0)
	# The right corridor owns the opposite wall at x=11 and its 3 m opening.
	_wall_x("LobbyLeftSouth", -15.0, 17.0, 18.5)
	_wall_x("LobbyLeftNorth", 20.0, 25.0, 18.5)
	_solid("LeftGateHeader", Vector3(18.5, 3.6, 18.5), Vector3(0.24, 1.6, 3.0), CREAM)
	_solid("LobbyCeilingBeamA", Vector3(14.95, 4.22, -4.0), Vector3(7.1, 0.25, 0.3), DARK, false)
	_solid("LobbyCeilingBeamB", Vector3(14.95, 4.22, 12.0), Vector3(7.1, 0.25, 0.3), DARK, false)
	_door_trim_x("LobbyRightGate", 11.16, 18.5)
	_door_trim_x("LobbyLeftGate", 18.34, 18.5)
	_door_trim_z("LobbyEntrance", 14.75, -14.84)


func _build_left_corridor() -> void:
	# One rectangular strip. Room 2 supplies the north wall and Room 4 supplies
	# the south wall; only short end caps avoid duplicated wall meshes.
	_solid("LeftCorridorFloor", Vector3(27.7, -0.1, 20.0), Vector3(18.4, 0.2, 10.0), FLOOR)
	InteriorFloor.seal(get_node("LeftCorridorFloor"), 4.4)
	_solid("LeftCorridorCeiling", Vector3(27.7, 4.5, 20.0), Vector3(18.4, 0.2, 10.0), DARK)
	_build_final_memories()
	_wall_z("LeftCorridorNorthCap", 34.7, 36.9, 25.0)
	_wall_z("LeftCorridorSouthCap", 18.5, 18.9, 15.0)
	# The vestibule's east wall reaches Room 2; Sala 4 owns its own header.
	_door_trim_x("LeftCorridorGate", 18.66, 18.5)
	_wall_x("FinalWallSouth", 15.0, 17.0, 36.9)
	_wall_x("FinalWallNorth", 23.0, 25.0, 36.9)
	# The brick piece is 2.8 m high; continue every part of the end wall
	# to the auditorium wall height instead of ending at corridor-ceiling level.
	_solid("FinalWallSouthUpper", Vector3(36.9, 5.7, 16.0), Vector3(0.24, 2.6, 2.0), CREAM)
	_solid("FinalWallNorthUpper", Vector3(36.9, 5.7, 24.0), Vector3(0.24, 2.6, 2.0), CREAM)
	_solid("FinalBarrierHeader", Vector3(36.9, 3.65, 20.0), Vector3(0.24, 1.5, 6.0), CREAM)
	_solid("FinalBarrierUpper", Vector3(36.9, 5.7, 20.0), Vector3(0.24, 2.6, 6.0), CREAM)
	var barrier := StaticBody3D.new()
	barrier.name = "FutureFinalRoomBrickBarrier"
	barrier.position = Vector3(36.85, 0.0, 20.0)
	barrier.set_script(FinalWallBreakScript)
	var brick_visual := FINAL_BRICK_BARRIER.instantiate() as Node3D
	brick_visual.name = "BrickVisual"
	brick_visual.rotation_degrees.y = 90.0
	barrier.add_child(brick_visual)
	var barrier_shape := BoxShape3D.new()
	barrier_shape.size = Vector3(0.35, 2.9, 6.0)
	var barrier_collision := CollisionShape3D.new()
	barrier_collision.name = "CollisionShape3D"
	barrier_collision.position.y = 1.45
	barrier_collision.shape = barrier_shape
	barrier.add_child(barrier_collision)
	add_child(barrier)
	# Reuse the first cabinet's interaction/collision model and discovery sensor.
	var arcade := StaticBody3D.new()
	arcade.name = "LeftCorridorArcade"
	arcade.set_script(ArcadeMachineScript)
	arcade.set("model_scene", ARCADE)
	arcade.set("model_scale", Vector3.ONE * 1.9)
	arcade.set("model_rotation_degrees", Vector3(0.0, 180.0, 0.0))
	arcade.set("interaction_size", Vector3(1.04, 1.9, 1.16))
	arcade.set("arcade_index", 2)
	arcade.position = Vector3(21.5, 0.0, 24.05)
	add_child(arcade)


func _build_final_memories() -> void:
	# The inside face of the rear wall is x=37.53, 0.50 m behind the entrance.
	# The six-metre width follows the existing brick opening; no extra cleaning zone.
	_solid("FinalRoomThresholdFloor", Vector3(37.17, -0.1, 20.0), Vector3(1.2, 0.2, 6.0), FLOOR)
	InteriorFloor.seal(get_node("FinalRoomThresholdFloor"), 2.9)
	_solid("MemoryBackWall", Vector3(37.65, 1.45, 20.0), Vector3(0.24, 2.9, 6.0), CREAM)
	_solid("MemorySouthWall", Vector3(37.28, 1.45, 16.94), Vector3(0.74, 2.9, 0.12), CREAM)
	_solid("MemoryNorthWall", Vector3(37.28, 1.45, 23.06), Vector3(0.74, 2.9, 0.12), CREAM)
	_solid("MemoryCeiling", Vector3(37.28, 2.95, 20.0), Vector3(0.74, 0.1, 6.0), DARK)
	_solid("MemoryFrameSouth", Vector3(37.01, 1.4, 17.0), Vector3(0.12, 2.8, 0.15), DARK, false)
	_solid("MemoryFrameNorth", Vector3(37.01, 1.4, 23.0), Vector3(0.12, 2.8, 0.15), DARK, false)
	_solid("MemoryFrameTop", Vector3(37.01, 2.85, 20.0), Vector3(0.12, 0.18, 6.15), DARK, false)
	var shelf := (preload("res://assets/pipeline/collectibles/family_photos/memory_shelf.glb") as PackedScene).instantiate() as Node3D
	shelf.name = "FamilyMemoryShelf"
	shelf.position = Vector3(37.50, 1.25, 20.0)
	shelf.rotation_degrees.y = -90.0
	add_child(shelf)
	_solid("MemoryShelfCollider", Vector3(37.37, 1.225, 20.0), Vector3(0.26, 0.05, 2.75), DARK)
	(get_node("MemoryShelfCollider").get_child(0) as MeshInstance3D).visible = false
	var ceiling_light := Node3D.new()
	ceiling_light.name = "MemoryCeilingLight"
	ceiling_light.set_script(preload("res://scripts/memory_niche_light.gd"))
	ceiling_light.position = Vector3(37.28, 2.9, 20.0)
	add_child(ceiling_light)


func _build_concession_stand() -> void:
	# The entrance is on z=-15; the opposite end wall faces it at z=24.75.
	# Both legacy GLBs face +Z, so turn their fronts towards the entrance.
	# Leave 1.22 m between them and broad side access from both corridor doors.
	_prop("LobbyPopcornCabinet", POPCORN_CABINET, Vector3(14.95, 0.0, 24.08), 1.0, Vector3(6.68, 2.34, 0.965), 180.0)
	# Broaden the scene instance without increasing depth: preserve the staff
	# passage and the counter position, keeping the source GLB untouched.
	(get_node("LobbyPopcornCabinet").get_child(0) as Node3D).scale = Vector3(2.0, 1.3, 1.0)
	_prop("LobbyConcessionCounter", POPCORN_COUNTER, Vector3(14.95, 0.0, 21.55), 1.6, Vector3(3.327, 1.12, 1.655), 180.0)


func _build_lobby_props() -> void:
	# Leave the middle aisle, the two floor figurines and the exit checkpoint clear.
	_prop("TicketKioskA", TICKET_MACHINE, Vector3(17.99, 0, -10.10), 2.15, Vector3(0.78, 2.15, 0.9), -90)
	_prop("TicketKioskB", TICKET_MACHINE, Vector3(17.99, 0, -9.20), 2.15, Vector3(0.78, 2.15, 0.9), -90)
	_prop("LobbyWaitingSeatA", ARMCHAIR, Vector3(12.43, 0, -1.65), 1.04, Vector3(1.02, 1.04, 2.15), 90)
	_prop("LobbyWaitingSeatB", ARMCHAIR, Vector3(12.43, 0, 0.50), 1.04, Vector3(1.02, 1.04, 2.15), 90)
	_prop("LobbyVending", VENDING, Vector3(12.39, 0, 11.6), 2.05, Vector3(0.94, 2.05, 1.52), 90)
	_prop("LobbySnacks", SNACKS, Vector3(12.39, 0, 13.24), 1.7, Vector3(0.94, 1.7, 1.76), 90)
	_prop("LobbyWaitingSeatC", ARMCHAIR, Vector3(17.87, 0, 11.75), 1.04, Vector3(1.02, 1.04, 2.16), -90)
	_prop("LobbyPlanter", PLANTER, Vector3(17.79, 0, 13.45), 0.93, Vector3(1.18, 1.42, 1.24))

	# Waiting area opposite Sala 4. Keep the arcade, bin and breakable wall accessible.
	_prop("GallerySeatA", ARMCHAIR, Vector3(27.15, 0, 24.34), 1.1, Vector3(2.3, 1.1, 1.08), 180)
	_prop("GallerySeatB", ARMCHAIR, Vector3(29.45, 0, 24.34), 1.1, Vector3(2.3, 1.1, 1.08), 180)
	_prop("GalleryPlanter", PLANTER, Vector3(31.26, 0, 24.24), 1.0, Vector3(1.32, 1.52, 1.28))
	_prop("GalleryVending", VENDING, Vector3(34.15, 0, 15.58), 2.0, Vector3(1.48, 2.0, 0.92))
	_prop("CafePlanter", PLANTER, Vector3(-10.93, 0, 16.0), 0.95, Vector3(1.20, 1.45, 1.24))
	_prop("CafeSeat", ARMCHAIR, Vector3(-0.2, 0, 15.85), 1.08, Vector3(2.16, 1.08, 1.08))


func _build_left_corridor_bin() -> void:
	# Place the vestibule's spare bin beside the arcade without blocking its
	# front interaction area or the nearby shutter.
	var bin := BIN.instantiate() as Node3D
	bin.name = "LeftCorridorTrashBin"
	bin.position = Vector3(23.4, 0.0, 23.85)
	bin.rotation.y = PI
	bin.set("room_id", &"right_corridor")
	add_child(bin)


func _build_zones() -> void:
	# Save IDs are intentionally stable: left_corridor is the original physical
	# right corridor, and right_corridor is the new physical left wing.
	_zone("LobbyZone", &"lobby", Vector3(14.75, 1.5, 5.0), Vector3(6.9, 3.0, 39.4))
	_zone("LeftCorridorZone", &"right_corridor", Vector3(27.7, 1.5, 20.0), Vector3(17.8, 3.0, 9.4))


func _build_lights() -> void:
	CeilingPlafonGrid.add_lit_line(self, "LobbyPlafons", Vector3(14.95, 4.4, 5.0), 40.0, false)
	CeilingPlafonGrid.add_lit_line(self, "LeftCorridorPlafons", Vector3(27.7, 4.4, 20.0), 18.4, true)


func _build_shutters() -> void:
	var entrance := ROLLER_SHUTTER_SCENE.instantiate() as RollerShutterDoor
	entrance.name = "LobbyMainEntranceShutter"
	entrance.opening_width = 3.0
	entrance.position = Vector3(14.75, 0.0, -14.64)
	add_child(entrance)
	var manual_exit := Area3D.new()
	manual_exit.name = "PalaceManualExit"
	manual_exit.set_script(preload("res://scripts/palace_manual_exit.gd"))
	manual_exit.set("shutter_path", NodePath("../LobbyMainEntranceShutter"))
	manual_exit.position = Vector3(14.75, 1.4, -14.35)
	manual_exit.collision_layer = 2
	manual_exit.collision_mask = 0
	manual_exit.monitoring = false
	var interaction := CollisionShape3D.new()
	interaction.shape = BoxShape3D.new()
	(interaction.shape as BoxShape3D).size = Vector3(2.9, 2.7, 0.2)
	manual_exit.add_child(interaction)
	add_child(manual_exit)
	_lobby_shutter = DoorCatalog.instantiate_for(&"left_corridor_vestibule")
	_lobby_shutter.name = "LobbyDoubleShutter"
	_lobby_shutter.opening_width = 3.0
	_lobby_shutter.position = Vector3(11.36, 0.0, 18.5)
	_lobby_shutter.rotation_degrees.y = 90.0
	add_child(_lobby_shutter)
	_right_shutter = DoorCatalog.instantiate_for(&"room_04")
	_right_shutter.name = "LeftCorridorDoubleShutter"
	_right_shutter.opening_width = 3.0
	_right_shutter.position = Vector3(18.14, 0.0, 18.5)
	_right_shutter.rotation_degrees.y = 90.0
	add_child(_right_shutter)
	_lobby_gate_audio = _gate_audio("LobbyGateOpeningSound", Vector3(11.0, 1.7, 18.5))
	_right_gate_audio = _gate_audio("LeftGateOpeningSound", Vector3(17.0, 1.7, 18.5))
	_room_three_shutter = DoorCatalog.instantiate_for(&"room_03")
	_room_three_shutter.name = "Room03Door"
	_room_three_shutter.position = Vector3(-8.0, 0.0, 24.64)
	_room_three_shutter.rotation_degrees.y = 180.0
	add_child(_room_three_shutter)
	_room_four_shutter = DoorCatalog.instantiate_for(&"room_04")
	_room_four_shutter.name = "Room04Door"
	_room_four_shutter.position = Vector3(27.9, 0.0, 15.36)
	add_child(_room_four_shutter)


func _spawn_trash_and_refresh() -> void:
	if _manager == null:
		push_error("Expansion requires GameplayManager")
		return
	var small: Array[Vector3] = []
	var large: Array[Vector3] = []
	for i in LOBBY_SMALL:
		var x := 12.1 + float((i * 37) % 55) * 0.1
		var z := -12.0 + float((i * 53) % 350) * 0.1
		small.append(Vector3(x,0.24,z))
	for i in LOBBY_LARGE:
		large.append(Vector3(13.0 if i % 2 == 0 else 16.5, 0.36, -9.0 + float(floori(float(i) / 2.0)) * 1.82))
	_manager.get_dense_registry().populate(&"lobby",small,large,self)
	small = []
	large = []
	for i in RIGHT_SMALL:
		var x := 20.0 + float((i * 37) % 155) * 0.1
		var z := 16.4 + float((i * 17) % 70) * 0.1
		small.append(Vector3(x,0.24,z))
	for i in RIGHT_LARGE:
		large.append(Vector3(20.6 + float((i * 13) % 16), 0.36, 17.2 if i % 2 == 0 else 22.7))
	_manager.get_dense_registry().populate(&"right_corridor",small,large,self)
	_refresh_unlocks()


func _refresh_unlocks() -> void:
	if _manager == null or _lobby_shutter == null or _right_shutter == null or _room_three_shutter == null or _room_four_shutter == null:
		return
	if _manager.are_required_areas_clean([&"room_01", &"left_corridor", &"manager_office"], 95):
		_room_three_shutter.open_door()
	if not _manager.lobby_unlocked and _manager.are_required_areas_clean(REQUIRED_FOR_LOBBY, 95):
		_manager.unlock_lobby()
	if _manager.lobby_unlocked:
		if not _lobby_shutter.is_open:
			_lobby_gate_audio.play()
		_lobby_shutter.open_door()
	if not _manager.right_corridor_unlocked and _manager.lobby_unlocked and _manager.are_required_areas_clean([&"lobby"], 95):
		_manager.unlock_right_corridor()
	if _manager.right_corridor_unlocked:
		if not _right_shutter.is_open:
			_right_gate_audio.play()
		_right_shutter.open_door()
		_room_four_shutter.open_door()


func _gate_audio(label: String, at: Vector3) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.name = label
	player.stream = SHUTTER_OPEN_SOUND
	player.bus = &"World"
	player.volume_db = -12.0
	player.max_distance = 18.0
	player.position = at
	add_child(player)
	return player


func _spawn_item(room_id: StringName, large: bool, index: int, at: Vector3) -> void:
	var stable_id := "%s:%s:%03d" % [room_id, "large" if large else "small", index + 1]
	if _manager.is_world_trash_collected(stable_id):
		return
	var pool := LARGE if large else SMALL
	var item := TRASH.instantiate() as RigidBody3D
	item.name = "ExpansionTrash_%s_%03d" % [room_id, index + 1]
	item.definition = pool[index % pool.size()]
	item.room_id = room_id
	item.world_item_id = stable_id
	item.position = at
	item.rotation.y = deg_to_rad(float((index * 47) % 360))
	add_child(item)
	if room_id == &"lobby":
		# In the long, narrow vestibule, hide distant trash visuals while keeping
		# all items and collisions. Godot's visibility range does not cull these
		# imported multi-mesh items reliably with the Compatibility renderer.
		_lobby_trash.append(item)
	var player := get_tree().get_first_node_in_group("player") as PhysicsBody3D
	if player:
		item.add_collision_exception_with(player)
		player.add_collision_exception_with(item)
	if room_id == &"lobby":
		_update_lobby_trash_visibility()


func _zone(label: String, room_id: StringName, at: Vector3, dimensions: Vector3) -> void:
	var zone := Area3D.new()
	zone.name = label
	zone.set_script(RoomZoneScript)
	zone.set("room_id", room_id)
	zone.position = at
	zone.collision_layer = 0
	zone.collision_mask = 1
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var collision := CollisionShape3D.new()
	collision.shape = shape
	zone.add_child(collision)
	add_child(zone)


func _prop(label: String, scene: PackedScene, at: Vector3, model_scale: float, dimensions: Vector3, rotation_y := 0.0) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = at
	var model := scene.instantiate() as Node3D
	model.scale = Vector3.ONE * model_scale
	model.rotation_degrees.y = rotation_y
	body.add_child(model)
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = dimensions.y * 0.5
	body.add_child(collision)
	add_child(body)
	if _manager:
		# Include the inaccessible gaps at both ends of the popcorn cabinet.
		var reserved := dimensions
		if label == "LobbyPopcornCabinet":
			reserved.x = 7.4
		_manager.get_dense_registry().register_placement_blocker(collision.global_transform * AABB(-reserved * 0.5, reserved))


func _wall_z(label: String, x0: float, x1: float, z: float) -> void:
	_wall(label, Vector3((x0 + x1) * 0.5, 0.0, z), Vector3(x1 - x0, 0.0, 0.24))


func _wall_x(label: String, z0: float, z1: float, x: float) -> void:
	_wall(label, Vector3(x, 0.0, (z0 + z1) * 0.5), Vector3(0.24, 0.0, z1 - z0))


func _wall(label: String, at: Vector3, dimensions: Vector3) -> void:
	var along_x := dimensions.x > dimensions.z
	var span := dimensions.x if along_x else dimensions.z
	var bays := maxi(1, ceili(span / 4.6))
	var bay_length := span / float(bays)
	var join_y := WALL_RED_TOP - 0.02
	for i in bays:
		var offset := -span * 0.5 + (i + 0.5) * bay_length
		var bay_center := at + (Vector3(offset, 0.0, 0.0) if along_x else Vector3(0.0, 0.0, offset))
		var bay_size := Vector3(bay_length, 0.0, 0.24) if along_x else Vector3(0.24, 0.0, bay_length)
		_solid("%sLower_%02d" % [label, i], bay_center + Vector3(0.0, join_y * 0.5, 0.0), Vector3(bay_size.x, join_y, bay_size.z), WINE)
		_solid("%sUpper_%02d" % [label, i], bay_center + Vector3(0.0, (join_y + 4.4) * 0.5, 0.0), Vector3(bay_size.x, 4.4 - join_y, bay_size.z), CREAM)
		_solid("%sMoulding_%02d" % [label, i], bay_center + Vector3(0.0, WALL_RED_TOP, 0.0), Vector3(maxf(0.32, bay_size.x), 0.16, maxf(0.32, bay_size.z)), DARK, false)


func _door_trim_x(label: String, x: float, z: float) -> void:
	_solid(label + "SouthJamb", Vector3(x, 1.4, z - 1.5), Vector3(0.08, 2.8, 0.34), DARK, false)
	_solid(label + "NorthJamb", Vector3(x, 1.4, z + 1.5), Vector3(0.08, 2.8, 0.34), DARK, false)
	_solid(label + "Top", Vector3(x, 3.0, z), Vector3(0.08, 0.38, 3.34), DARK, false)


func _door_trim_z(label: String, x: float, z: float) -> void:
	_solid(label + "LeftJamb", Vector3(x - 1.5, 1.4, z), Vector3(0.34, 2.8, 0.08), DARK, false)
	_solid(label + "RightJamb", Vector3(x + 1.5, 1.4, z), Vector3(0.34, 2.8, 0.08), DARK, false)
	_solid(label + "Top", Vector3(x, 3.0, z), Vector3(3.34, 0.38, 0.08), DARK, false)


func _solid(label: String, at: Vector3, dimensions: Vector3, material: Material, collide := true) -> void:
	var root: Node3D = StaticBody3D.new() if collide else Node3D.new()
	root.name = label
	root.position = at
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	root.add_child(visual)
	if collide:
		var shape := BoxShape3D.new()
		shape.size = dimensions
		var collision := CollisionShape3D.new()
		collision.shape = shape
		root.add_child(collision)
	add_child(root)
