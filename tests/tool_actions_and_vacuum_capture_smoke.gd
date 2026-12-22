extends SceneTree

const SAVE := "res://.godot/tool_actions_and_vacuum_capture_smoke.json"
var failures: Array[String] = []
var broom_swings := 0

func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	call_deferred("_run")

func expect(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		push_error(message)

func _run() -> void:
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var main := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for frame in 8: await physics_frame
	main.get_node("GameIntro").complete_immediately()
	var manager := main.get_node("GameplayManager") as GameplayManager
	var player := main.get_node("Player") as PlayerController
	var registry := manager.get_dense_registry()
	manager.set_physics_process(false)
	player.set_physics_process(false)
	player.set_process(false)
	manager.purchased_tools["vacuum"] = true
	manager.purchased_tools["broom"] = true
	manager.equipped_tool = "vacuum"
	_test_tool_controls(manager, player)
	var hud := main.get_node("GameplayHUD")
	var intro := main.get_node("GameIntro")
	expect(hud._tool_view_canvas.layer < intro._recording_canvas.layer, "Tool models cover recording captions")
	hud.set_gameplay_hud_visible(false)
	expect(not hud._tool_view_canvas.visible, "Tool models remained visible with the HUD hidden")
	hud.set_gameplay_hud_visible(true)
	player.global_position = Vector3(100, 0, 100)
	var floor_body := StaticBody3D.new()
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(12, .2, 12)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	main.add_child(floor_body)
	floor_body.global_position = Vector3(100, -.1, 100)
	# This isolated test platform is outside the cinema. Include its volume
	# so the out-of-map recovery does not reset each moving test piece.
	registry._interior_regions.append(AABB(floor_body.global_position - floor_shape.size * 0.5,
		floor_shape.size + Vector3.UP * 7.0))
	player.head.rotation.x = deg_to_rad(-60)
	player.reset_camera_interpolation()
	await physics_frame
	var forward := -player.camera.global_basis.z
	var collection_point := player.camera.global_position + forward * .12 + Vector3.DOWN * .10
	var definition := load("res://resources/trash/ticket.tres")
	# A pulled piece is already inside the capture sphere but behind the old
	# nozzle cone. It must finish entering the bag instead of being dropped.
	var index: int = registry.add_entry(definition, &"room_01", "test:vacuum:arriving", collection_point + forward * .70, Vector3.ZERO)
	registry._refresh_proxies()
	await physics_frame
	var bag_before := manager.bag_volume
	manager._attract_with_vacuum(player, 1.0 / 60.0)
	for frame in 20: await physics_frame
	expect(manager.bag_volume == bag_before + 1 and not registry.entries[index].alive, "Vacuum rejected trash already arriving inside the capture sphere")
	# Exercise the complete physical approach from the floor for both sizes.
	for type_id in ["ticket", "bucket"]:
		definition = load("res://resources/trash/%s.tres" % type_id)
		var info: Dictionary = registry._template(definition)
		var at := Vector3(100, -float(info.bottom) + .01, 98.7)
		index = registry.add_entry(definition, &"room_01", "test:vacuum:" + type_id, at, Vector3.ZERO)
		player.head.look_at(at + (info.bounds as AABB).get_center())
		player.reset_camera_interpolation()
		registry._refresh_proxies()
		await physics_frame
		bag_before = manager.bag_volume
		for frame in 180:
			manager._attract_with_vacuum(player, 1.0 / 60.0)
			await physics_frame
			if not registry.entries[index].alive: break
		expect(manager.bag_volume == bag_before + int(definition.size_units) and not registry.entries[index].alive, "Vacuum did not collect %s from the floor" % type_id)
		if registry.entries[index].alive: registry.remove_entry(index)
	# The eye-based cone must still respect walls and a full bag.
	manager.upgrade_levels["multi_pickup"] = 4
	manager.upgrade_levels["vacuum_reach"] = 4
	manager.upgrade_levels["quick_hands"] = 5
	manager._apply_upgrades()
	definition = load("res://resources/trash/ticket.tres")
	var blocked_at := Vector3(100, .01, 98.7)
	index = registry.add_entry(definition, &"room_01", "test:vacuum:blocked", blocked_at, Vector3.ZERO)
	registry._refresh_proxies()
	var wall := StaticBody3D.new()
	var wall_collision := CollisionShape3D.new()
	var wall_shape := BoxShape3D.new()
	wall_shape.size = Vector3(3, 3, .15)
	wall_collision.shape = wall_shape
	wall.add_child(wall_collision)
	main.add_child(wall)
	wall.global_position = Vector3(100, 1.5, 99.35)
	player.head.look_at(blocked_at)
	player.reset_camera_interpolation()
	await physics_frame
	bag_before = manager.bag_volume
	for frame in 20:
		manager._attract_with_vacuum(player, 1.0 / 60.0)
		await physics_frame
	expect(registry.entries[index].alive and Vector3(registry.entries[index].pos).is_equal_approx(blocked_at) and manager.bag_volume == bag_before, "Vacuum collected or pulled trash through a wall")
	wall.queue_free()
	registry.remove_entry(index)
	await physics_frame
	forward = -player.camera.global_basis.z
	collection_point = player.camera.global_position + forward * .12 + Vector3.DOWN * .10
	index = registry.add_entry(definition, &"room_01", "test:vacuum:full", collection_point + forward * .5, Vector3.ZERO)
	registry._refresh_proxies()
	await physics_frame
	manager.bag_volume = manager.bag_capacity
	manager._attract_with_vacuum(player, 1.0 / 60.0)
	for frame in 20: await physics_frame
	expect(registry.entries[index].alive and manager.bag_volume == manager.bag_capacity, "Vacuum overfilled the bag")
	registry.remove_entry(index)
	manager.bag_volume = 0
	manager._pending_base_value = 0
	manager.bag_contents.clear()
	manager.equipped_tool = ""
	var pile: Array[int] = []
	var pile_center := Vector3(100, 0.02, 98.7)
	for x in [0.0, -0.65, 0.65, -1.30, 1.30]:
		pile.append(registry.add_entry(definition, &"room_01", "test:manual:multi_%d" % pile.size(), pile_center + Vector3.RIGHT * x, Vector3.ZERO))
	player.head.look_at(pile_center)
	player.reset_camera_interpolation()
	registry._refresh_proxies()
	await physics_frame
	var balance := manager.coins
	manager._pickup_cooldown_remaining = 0.0
	expect(manager.request_collect(registry.proxies[pile[0]], player), "Upgraded manual pickup did not start")
	for frame in 20: await physics_frame
	expect(manager.bag_volume == 5 and manager.coins == balance, "Maximum multi pickup did not collect the five nearby pieces into the bag")
	for entry_index in pile:
		expect(not registry.entries[entry_index].alive, "Expanded multi-pickup radius missed a visible piece")
	manager._save_dirty = false
	main.queue_free()
	for frame in 4: await process_frame
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
	PointerTheme._default_cursor = null
	PointerTheme._clickable_cursor = null
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("TOOL_ACTIONS_AND_VACUUM_CAPTURE_SMOKE_OK" if failures.is_empty() else "TOOL_ACTIONS_AND_VACUUM_CAPTURE_SMOKE_FAILED")
	quit(0 if failures.is_empty() else 1)

func _test_tool_controls(manager: GameplayManager, player: PlayerController) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	expect(click.is_action_pressed("collect_item") and click.is_action_pressed("primary_action"), "Cleaning and hammer actions do not share left click")
	player._unhandled_input(click)
	expect(manager.get_vacuum_state().trigger_held, "Hand button did not start the vacuum")
	click.pressed = false
	player._unhandled_input(click)
	expect(not manager.get_vacuum_state().trigger_held, "Releasing the shared button left the vacuum on")
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	player._unhandled_input(click)
	expect(not manager.get_vacuum_state().trigger_held, "Old tool button still starts the vacuum")
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		manager.equipped_tool = "broom"
		manager.broom_swept.connect(func(): broom_swings += 1)
		player._unhandled_input(click)
		expect(broom_swings == 0, "Old tool button still sweeps")
		click.button_index = MOUSE_BUTTON_LEFT
		player._unhandled_input(click)
		expect(broom_swings == 1, "Hand button did not sweep")
		manager._broom_cooldown = 0.0
		Input.action_press("collect_item")
		player._update_interaction()
		Input.action_release("collect_item")
		expect(broom_swings == 2, "Holding the shared button did not repeat the sweep")
		manager.equipped_tool = "vacuum"
