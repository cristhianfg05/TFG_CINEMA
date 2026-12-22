extends SceneTree

const SAVE := "res://.godot/palace_exterior_smoke_save.json"
var failures: Array[String] = []

func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", "res://.godot/palace_exterior_smoke_settings.cfg")
	call_deferred("_run")

func _run() -> void:
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(main)
	await process_frame
	await physics_frame
	main.get_node("GameIntro").complete_immediately()
	var player := main.get_node("Player") as PlayerController
	player.set_physics_process(false)
	player.global_position = Vector3(14.75,0.03,-12.2)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var manager := main.get_node("GameplayManager") as GameplayManager
	var entrance := main.get_node("CinemaExpansionBlockout/LobbyMainEntranceShutter") as RollerShutterDoor
	var access := main.get_node("CinemaExpansionBlockout/PalaceManualExit")
	var weather := main.get_node("PalaceExterior/NightWeather") as Node3D
	_check(not weather.visible and not weather.get_parent().is_processing(), "Rain was active behind a closed shutter")
	_check(not entrance.is_open and not access.is_available(), "Entrance starts unlocked or open")
	access.interact(player)
	_check(not entrance.is_open, "Manual exit bypassed ending requirements")
	manager.discover_recording("18")
	access.interact(player)
	_check(not entrance.is_open and not access.is_available(), "Discovering 18 prematurely unlocks the door")
	manager.mark_recording_heard("18")
	_check(access.is_available() and not entrance.is_open, "Finishing 18 must unlock but not open the door")
	player.reset_camera_interpolation()
	await physics_frame
	await physics_frame
	player.interaction_raycast.force_raycast_update()
	print("EXIT_RAY from=",player.camera.global_position," collider=",player.interaction_raycast.get_collider()," resolved=",player.get_interaction_target())
	_check(player.get_interaction_target() == access, "Player ray does not resolve the manual exit")
	_check(access.get_interaction_prompt().contains("[E]"), "Exit is missing its E prompt")
	# The ray resolves this same handler in PlayerController's E action. The
	# interactive Godot MCP playtest also exercises the actual input route.
	access.interact(player)
	_check(entrance.is_open and entrance.is_animating(), "E did not animate the shutter")
	await create_timer(1.4).timeout
	await physics_frame
	_check(not entrance.is_animating() and entrance.collision_shape.disabled, "Shutter collision remains after opening")
	_check(not player.test_move(player.global_transform,Vector3(0,0,-5.2)), "Facade blocks the open passage")
	var world := main.get_world_3d().direct_space_state
	for z in [-15.2,-17.0,-21.0,-22.4,-24.0,-27.0,-32.0]:
		var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(14.75,2.5,z),Vector3(14.75,-1,z),1))
		_check(not hit.is_empty(), "No walkable ground at z=" + str(z))
	var outside_ray := PhysicsRayQueryParameters3D.create(Vector3(16.85,1.45,-17.2),Vector3(16.85,1.45,-14.8),11)
	outside_ray.collide_with_areas = true
	var document_hit := world.intersect_ray(outside_ray)
	_check(not document_hit.is_empty() and document_hit.collider is DocumentPickup and document_hit.collider.document_id == "Doc12", "Clara's note is blocked by the exterior facade")
	var inside_ray := PhysicsRayQueryParameters3D.create(Vector3(16.85,1.45,-14),Vector3(16.85,1.45,-17.2),11)
	inside_ray.collide_with_areas = true
	var inside_hit := world.intersect_ray(inside_ray)
	_check(not inside_hit.is_empty() and inside_hit.collider is not DocumentPickup, "Clara's note is reachable through the wall")
	for end in [Vector3(-35,1,-26),Vector3(25,1,-26),Vector3(0,1,-48)]:
		_check(not world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,1,-26),end,1)).is_empty(), "Street boundary is open")
	var exterior := main.get_node("PalaceExterior")
	for point in [Vector3(14.25,2,-33),Vector3(14.25,2,-39),Vector3(14.25,2,-44.5),Vector3(27,2,-44.5),Vector3(37,2,-44.5)]:
		var road := world.intersect_ray(PhysicsRayQueryParameters3D.create(point,point-Vector3.UP*3,1))
		_check(not road.is_empty() and road.position.y < -0.1, "Street bend is missing its connected road surface at " + str(point))
	_check(world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(14.25,2,-33),Vector3(14.25,2,-49),1)).is_empty(), "Former house/pavement still seals the street opening")
	_check(world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(14.25,2,-44.5),Vector3(37,2,-44.5),1)).is_empty(), "Right turn is blocked by the cinema or a house")
	_check(exterior.find_children("PalaceWingNotice*", "MeshInstance3D", false, false).size()==3, "Right-hand Palace wall lacks matching framed notices")
	player.global_position = Vector3(14.75,0.03,-19.0)
	_check(player.test_move(player.global_transform,Vector3(0,0,-5)), "Forecourt allows walking into the street")
	_check(player.test_move(player.global_transform,Vector3(-10,0,0)), "Forecourt allows wandering around the cinema's left side")
	player.global_position.y = 1.6
	_check(player.test_move(player.global_transform,Vector3(0,0,-5)), "Jumping bypasses the forecourt railing")
	player.global_position = Vector3(16.85,0.03,-17.2)
	_check(not player.test_move(player.global_transform,Vector3(14.75,0.03,-20)-player.global_position), "Street furniture obstructs the final two-step walk")
	_check(exterior.find_children("NeighbourFacade*", "Node3D", false, false).size()==5, "Missing authored facades along the street")
	_check(exterior.find_children("StreetLantern*", "Node3D", false, false).size()==3, "Missing street lamps")
	_check(exterior.find_children("ForecourtRail*", "Node3D", false, false).size()==6, "Forecourt lacks its visible boundary")
	_check(not exterior.palace_sign.is_lit, "PALACE lights must start off")
	_check(exterior.palace_sign._illuminated_materials.size() > 0, "PALACE sign has no independent lightable materials")
	exterior.palace_sign.set_lit(true)
	_check(exterior.palace_sign.is_lit, "PALACE sign cannot light up")
	exterior.palace_sign.set_lit(false)
	_check(weather.visible and weather.get_node("Rain").multimesh.instance_count > 0, "Opening the shutter did not start rain")
	for lamp in weather.find_children("*", "Light3D", true, false):
		_check(lamp.light_cull_mask == exterior.EXTERIOR_LAYER, "Outdoor light leaks into indoor render layers")
	_check(is_equal_approx(main.get_node("KeyLight").light_energy,0.08), "Indoor key light was altered")
	_check(is_equal_approx(main.get_node("WorldEnvironment").environment.ambient_light_energy,0.22), "Indoor ambient light was altered")
	manager._save_progress()
	main.queue_free()
	await process_frame
	var restored := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(restored)
	await process_frame
	_check(restored.get_node("CinemaExpansionBlockout/PalaceManualExit").is_available(), "Exit unlock did not survive save reload")
	_check(not restored.get_node("CinemaExpansionBlockout/LobbyMainEntranceShutter").is_open, "Continue automatically opened the entrance")
	_check(not restored.get_node("PalaceExterior/NightWeather").visible, "Continue left the rain active")
	restored.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	if failures.is_empty():
		print("PALACE_EXTERIOR_SMOKE_OK")
		quit()
	else:
		for failure in failures: push_error(failure)
		quit(1)

func _check(condition: bool,message: String) -> void:
	if not condition: failures.append(message)
