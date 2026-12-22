extends SceneTree

const SAVE := "res://.godot/incremental_rebalance_smoke.json"
var failures: Array[String] = []


func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	call_deferred("_run")


func _run() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var packed := preload("res://scenes/main/main.tscn")
	var main := packed.instantiate()
	root.add_child(main)
	for i in 5: await physics_frame
	main.get_node("GameIntro").complete_immediately()
	var manager := main.get_node("GameplayManager") as GameplayManager
	var player := main.get_node("Player") as PlayerController
	var registry := manager.get_dense_registry()
	var menu := main.get_node("UpgradeMenu") as UpgradeMenu
	var bin := main.get_node("TrashBin") as Node3D
	player.set_physics_process(false)
	manager.set_physics_process(false)
	_check(manager.coins == 0 and manager.bag_capacity == 25 and is_equal_approx(manager.pickup_cooldown, 0.75) and manager.recycle_multiplier == 1, "The starting pace changed")
	_check(not manager.can_purchase_upgrade(&"recycle_value") and not manager.purchase_upgrade(&"recycle_value"), "Recycling is still purchasable")
	_check(manager.room_trash_unit_totals.room_01 == 700, "Unexpected Room 1 economy")
	var all_costs := int(UpgradeCatalog.TOOL_DEFINITIONS.vacuum.cost)
	for branch in UpgradeCatalog.BRANCHES:
		for cost in branch.costs:
			all_costs += int(cost)
	_check(all_costs == 15725, "Price total differs from the proposed economy")
	var rewards := preload("res://resources/upgrades/incremental_rules.gd").OBJECTIVE_REWARDS
	var income_before_office := int(manager.room_trash_unit_totals.room_01) + int(rewards.room_01_clean) + 2 * (int(manager.room_trash_unit_totals.left_corridor) + int(manager.room_trash_unit_totals.manager_office))
	var early_spending := 20 + 25 + 50 + 95 + 35 + 45 + 50
	_check(income_before_office - early_spending >= 900, "Recommended early purchases make the vacuum unaffordable in the office")
	var projected_income := income_before_office - int(rewards.room_01_clean) + 2 * int(manager.room_trash_unit_totals.room_02) + 3 * int(manager.room_trash_unit_totals.room_03) + 4 * (int(manager.room_trash_unit_totals.lobby) + int(manager.room_trash_unit_totals.right_corridor) + int(manager.room_trash_unit_totals.room_04)) + int(rewards.values().reduce(func(total, amount): return total + amount, 0))
	_check(projected_income > all_costs and projected_income - 4 * (int(manager.room_trash_unit_totals.room_04) + int(manager.room_trash_unit_totals.lobby)) < all_costs, "Economy no longer supports a late-game upgrade curve")
	print("REBALANCE_ECONOMY cents_before_office=", income_before_office, " early_spending=", early_spending, " projected_income=", projected_income, " all_costs=", all_costs)

	# The first purchase is earned at the normal unupgraded rate.
	_fill(manager, 25, 0)
	for i in 25:
		_check(manager.deposit_one(), "Base deposit failed")
	_check(manager.coins == 25 and manager.purchase_upgrade(&"quick_hands") and manager.coins == 5, "Early affordability changed")
	_check(is_equal_approx(manager.get_deposit_interval(), 0.40) and is_equal_approx(manager.pickup_animation_scale, 0.90), "Quick Hands I was not applied to both systems")
	var room_one_total := int(manager.room_trash_totals.room_01)
	_mark_room(manager, registry, &"room_01", floori(room_one_total * 0.05))
	manager._sync_recycling_progression(true)
	_check(manager.recycle_multiplier == 1, "95% awarded a recycling level")
	_mark_room(manager, registry, &"room_01", 0)
	manager._sync_recycling_progression(true)
	manager._sync_recycling_progression(true)
	_check(manager.recycle_multiplier == 2 and manager.get_upgrade_level(&"recycle_value") == 1, "Room completion did not grant exactly one recycling level")
	# Completing Room 1 unlocks real progression; recycling must not enter the
	# draw for a free purchased upgrade even though it has one level.
	manager.record_arcade_victory(manager.ARCADE_REEL_RESCUE, 1)
	_check(manager.get_upgrade_level(&"quick_hands") == 2 and manager.get_upgrade_level(&"recycle_value") == 1 and manager.max_active_sacks == 1, "Arcade and automatic rewards interfered")
	manager.coins = 22000
	player.global_position = Vector3(0, 0.1, -11.2)
	player.rotation_degrees.y = 0.0
	player.head.rotation.x = 0.0
	player.reset_camera_interpolation()
	await physics_frame
	_fill(manager, 5, 1)
	_check(not manager.try_seal_full_bag(), "Sacks I can seal a partial bag")
	_check(manager.purchase_upgrade(&"sealed_bags") and manager.try_seal_full_bag(), "Sacks II did not seal a partial bag")
	var sack := manager.sealed_bags.get_child(0) as SealedBag
	_check(sack.contained_units == 7 and sack.contained_base_value == 7 and manager.bag_volume == 0, "Partial sack lost or invented units")
	_check(manager.purchase_upgrade(&"sealed_bags"), "Could not purchase bulk delivery")
	_fill(manager, 6, 2)
	var before := manager.coins
	manager._deposit_timer = 0.0
	bin.interact(player)
	_check(manager.bag_volume == 0 and manager.coins == before + 20 and manager.bag_contents.is_empty(), "A single interaction did not deliver the complete mixed bag at ×2")
	bin.interact(player)
	_check(manager.coins == before + 20, "Repeated bulk delivery duplicated coins")
	manager.stop_deposit()
	_check(manager.purchase_upgrade(&"sealed_bags") and is_equal_approx(manager.get_sack_absorption_radius(), 1.8), "Sacks IV did not extend the absorption radius")
	sack.freeze = true
	var bin_forward := bin.global_basis.z
	var target: Vector3 = bin.get_absorption_point() + bin_forward * 1.9
	sack.global_position += target - sack.get_absorption_probe_position()
	await physics_frame
	_check(not sack.is_within_absorption_radius(bin.get_absorption_point(), 1.0), "Extended-radius test is still within the base radius")
	before = manager.coins
	_check(sack.is_absorbing() or manager.request_sack_absorption(sack), "Level IV could not deliver a sack from the extended radius")
	var snapshot: Dictionary = JSON.parse_string(manager._serialize_progress())
	_check(snapshot.sealed_sacks.size() == 1 and not snapshot.sealed_sacks[0].delivered, "An unpaid absorbing sack disappeared from a save snapshot")
	await create_timer(0.55).timeout
	_check(manager.coins == before + 14 and not is_instance_valid(sack), "Partial sack did not pay exactly its contained value")
	_check(manager.purchase_upgrade(&"sealed_bags") and manager.max_active_sacks == 5, "Sacks V was not applied")
	menu.open_menu(&"abilities")
	menu._select_level(&"sealed_bags", 5)
	_check(not menu._buy_button.disabled, "Automatic sealing cannot be toggled in the journal")
	menu._purchase_selected()
	_check(manager.auto_seal_enabled, "Automatic sealing did not enable")
	if DisplayServer.get_name() != "headless":
		await create_timer(0.35, true).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/rebalance_sacks.png")
		menu._select_level(&"recycle_value", 2)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/rebalance_recycling.png")
	menu.close_menu()
	_fill(manager, manager.bag_capacity, 0)
	before = manager.coins
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		manager._update_auto_seal(1.0)
		_check(manager.bag_volume == 0 and manager.get_active_sack_count() == 1, "Automatic sealing did not create a full sack")
	else:
		_check(manager.try_seal_full_bag(), "A full bag could not be sealed")
	_check(manager.coins == before, "Sealing paid before delivery")

	# Both upgrades and tool purchases keep their exact new prices and
	# affect the actual gameplay values.
	manager.record_arcade_victory(manager.ARCADE_LAST_USHER, 1)
	for id in ["quick_hands", "reinforced_bag", "sprint", "manual_reach", "multi_pickup"]:
		_max_branch(manager, id)
	_check(manager.bag_capacity == 240 and manager.manual_pickup_count == 5 and is_equal_approx(manager.manual_pickup_radius, 1.60), "Maximum collection upgrades are inconsistent")
	_check(is_equal_approx(manager.manual_reach, 3.10) and is_equal_approx(manager.get_deposit_interval(), 11.0 / 75.0), "Reach/delivery progression is wrong")
	_check(is_equal_approx(float(player.get_sprint_state().duration), 12.0) and is_equal_approx(player.sprint_speed, 7.5), "Sprint progression was not applied")
	manager.purchase_tool(&"broom")
	_max_branch(manager, "broom_speed")
	_max_branch(manager, "broom_width")
	_check(is_equal_approx(manager.broom_interval, 0.45) and is_equal_approx(manager.broom_width, 1.90), "Broom upgrades did not combine")
	before = manager.coins
	_check(manager.purchase_tool(&"vacuum") and manager.coins == before - 900 and manager.vacuum_battery == 12.0 and manager.vacuum_reach == 2.0, "Vacuum price/base effects are wrong")
	for id in ["vacuum_reach", "vacuum_battery", "vacuum_recharge"]:
		_max_branch(manager, id)
	_check(manager.vacuum_battery == 55.0 and manager.vacuum_reach == 4.5 and manager.vacuum_recharge == 4.5, "Vacuum max effects are wrong")
	_check(is_equal_approx(manager.vacuum_cone_dot, cos(deg_to_rad(65.0))) and is_equal_approx(manager.pickup_animation_scale, 0.50), "Manual upgrades stopped benefiting the vacuum")
	manager.set_vacuum_trigger_held(true)
	var charge := float(manager.get_vacuum_state().charge)
	manager._update_vacuum(0.50)
	_check(is_equal_approx(float(manager.get_vacuum_state().charge), charge - 0.50), "Upgraded vacuum did not drain normally")
	manager.set_vacuum_trigger_held(false)
	manager._update_vacuum(0.10)
	_check(is_equal_approx(float(manager.get_vacuum_state().charge), charge - 0.05), "Upgraded vacuum did not recharge at ×4.5")

	# The Eye's second charge must not retarget an ongoing effect, and both
	# recharge independently. Level III keeps the selected 95% room revealed.
	player.set_current_room_id(&"room_02")
	_check(manager.try_use_active_ability(1) and manager._all_seeing_active_remaining == 8.0, "Eye I was not activated")
	_check(manager.purchase_upgrade(&"all_seeing_eye"), "Could not purchase Eye II")
	_check(not manager.try_use_active_ability(1), "A second charge retargeted the current activation")
	manager._update_eye_effect(8.1)
	_check(manager.try_use_active_ability(1) and manager._all_seeing_active_remaining == 15.0, "Eye II did not have a second independent charge")
	_check(float(manager.ability_ready_at_unix.all_seeing_eye) > float(manager.ability_ready_at_unix.all_seeing_eye_2), "The two independent recharge durations were overwritten")
	manager._update_eye_effect(15.1)
	_check(not manager.try_use_active_ability(1), "Both cooling charges were reusable")
	if manager.get_upgrade_level(&"all_seeing_eye") < 3:
		_check(manager.purchase_upgrade(&"all_seeing_eye"), "Could not purchase Eye III")
	manager.ability_ready_at_unix["all_seeing_eye"] = 0.0
	_mark_room(manager, registry, &"room_02", 4)
	player.set_current_room_id(&"room_02")
	_check(manager.try_use_active_ability(1) and manager._all_seeing_persistent, "Eye III did not persist at 95%")
	player.set_current_room_id(&"room_03")
	manager._update_eye_effect(100.0)
	_check(manager._all_seeing_room_id == &"room_02" and manager._all_seeing_persistent, "Persistent Eye expired or followed the player")
	if DisplayServer.get_name() != "headless":
		main.get_node("GameplayHUD")._update_active_ability_hud()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/rebalance_eye.png")
	manager._save_progress()
	var final_balance := manager.coins
	main.queue_free()
	await process_frame
	main = packed.instantiate()
	root.add_child(main)
	for i in 6: await physics_frame
	manager = main.get_node("GameplayManager")
	registry = manager.get_dense_registry()
	_check(manager.loaded_save and manager.coins == final_balance and manager.auto_seal_enabled and manager.max_active_sacks == 5, "Rebalance state did not survive Continue")
	_check(manager.recycle_multiplier == 2 and manager._all_seeing_persistent and manager._all_seeing_room_id == &"room_02" and registry._revealed_room == "room_02", "The persistent reveal or recycling reward was lost on Continue")
	_mark_room(manager, registry, &"room_02", 0)
	manager._sync_recycling_progression(true)
	manager._update_eye_effect(0.1)
	_check(not manager._all_seeing_persistent and registry._revealed_room.is_empty() and manager.recycle_multiplier == 3, "Completing the persistent room did not end the reveal and award recycling")
	_mark_room(manager, registry, &"lobby", 0)
	manager._sync_recycling_progression(true)
	_check(manager.recycle_multiplier == 3, "Cleaning the vestibule incorrectly gave a cinema-room multiplier")
	_mark_room(manager, registry, &"room_03", 0)
	manager._sync_recycling_progression(true)
	_check(manager.recycle_multiplier == 4, "Third room did not unlock ×4")
	_mark_room(manager, registry, &"room_04", 0)
	manager._sync_recycling_progression(true)
	_check(manager.recycle_multiplier == 5, "Fourth room did not unlock ×5")
	main.queue_free()
	for i in 4: await process_frame
	var legacy := FileAccess.open(SAVE, FileAccess.WRITE)
	legacy.store_string(JSON.stringify({"version": GameplayManager.SAVE_VERSION, "coins": 200, "upgrade_levels": {"recycle_value": 3, "sealed_bags": 2}}))
	legacy.close()
	main = packed.instantiate()
	root.add_child(main)
	for i in 5: await physics_frame
	manager = main.get_node("GameplayManager")
	_check(manager.loaded_save and manager.recycle_multiplier == 4 and manager.get_upgrade_level(&"recycle_value") == 3 and manager.max_active_sacks == 2, "Existing purchased upgrade levels were lost during migration")
	main.queue_free()
	for i in 4: await process_frame
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
	PointerTheme._default_cursor = null
	PointerTheme._clickable_cursor = null
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("INCREMENTAL_REBALANCE_SMOKE_OK" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)


func _fill(manager: GameplayManager, small: int, large: int) -> void:
	manager.bag_contents.clear()
	if small > 0: manager.bag_contents["ticket"] = small
	if large > 0: manager.bag_contents["bottle"] = large
	manager.bag_volume = small + 2 * large
	manager._pending_base_value = manager.bag_volume
	manager.legacy_bag_units = 0


func _max_branch(manager: GameplayManager, id: String) -> void:
	var branch := UpgradeCatalog.get_branch(StringName(id))
	while manager.get_upgrade_level(StringName(id)) < branch.costs.size():
		if not manager.purchase_upgrade(StringName(id)):
			_check(false, "Cannot max " + id)
			return


func _mark_room(manager: GameplayManager, registry: Node, room_id: StringName, remaining: int) -> void:
	var left := remaining
	for entry in registry.entries:
		if entry.room != room_id:
			continue
		if left > 0:
			left -= 1
		else:
			manager._collected_world_trash_ids[String(entry.id)] = true
	manager.room_trash_remaining[String(room_id)] = remaining
	if room_id == &"room_01":
		manager.remaining_trash = remaining


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)
