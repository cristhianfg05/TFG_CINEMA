extends SceneTree

const SAVE := "res://.godot/arcade_upgrade_rewards_smoke.json"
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
	await process_frame
	main.get_node("GameIntro").complete_immediately()
	var manager := main.get_node("GameplayManager") as GameplayManager
	var menu := main.get_node("UpgradeMenu") as UpgradeMenu
	manager.first_room_exit_seen = true
	manager.arcade_discovered = true
	manager.second_arcade_discovered = true
	manager.coins = 10000
	_check(not manager.can_purchase_upgrade(&"sealed_bags") and not manager.purchase_upgrade(&"sealed_bags"), "Sacks must be locked before the first hard victory")
	_check(not manager.can_purchase_upgrade(&"all_seeing_eye") and not manager.purchase_upgrade(&"all_seeing_eye"), "Eye must be locked before the second hard victory")
	menu.open_menu(&"abilities")
	menu._select_level(&"sealed_bags", 1)
	_check(menu._buy_button.disabled and menu._detail_description.text.contains("Rescata el carrete"), "Locked branch does not explain its arcade requirement")
	menu._select_level(&"all_seeing_eye", 1)
	_check(menu._buy_button.disabled and menu._detail_description.text.contains("El último acomodador"), "Eye does not explain its arcade requirement")
	menu.close_menu()
	_check(manager.purchase_upgrade(&"quick_hands"), "Could not purchase the only eligible branch")
	for i in UpgradeCatalog.get_branch(&"manual_reach").costs.size():
		_check(manager.purchase_upgrade(&"manual_reach"), "Could not max the second branch")
	var balance := manager.coins
	var reel := main.get_node("ArcadeReelRescue") as ArcadeReelRescue
	_check(reel.open_arcade(), "Could not open the first arcade")
	reel._difficulty = 0
	reel._finish_victory()
	_check(manager.get_upgrade_level(&"quick_hands") == 2, "Normal reel victory did not grant one level of a purchased branch")
	_check(manager.get_upgrade_level(&"sealed_bags") == 0 and not reel._victory_rewards.is_empty(), "Normal victory incorrectly unlocked sacks or omitted feedback")
	reel._finish_victory()
	_check(manager.get_upgrade_level(&"quick_hands") == 2 and reel._victory_rewards.is_empty(), "Repeated Normal victory granted another reward")
	reel._difficulty = 1
	reel._finish_victory()
	_check(manager.get_upgrade_level(&"sealed_bags") == 1 and manager.max_active_sacks > 0 and manager.can_purchase_upgrade(&"sealed_bags"), "Hard reel victory did not unlock sacks and apply level I")
	_check(manager.get_upgrade_level(&"quick_hands") == 2, "Hard victory repeated the previously granted Normal reward")
	reel.close_arcade()
	var usher := main.get_node("ArcadeLastUsher") as ArcadeLastUsherSurvivor
	_check(usher.open_arcade(), "Could not open the second arcade")
	# Go straight to Difficult: the other Normal level must also be awarded.
	usher._difficulty = 1
	usher._finish_victory()
	_check(manager.get_upgrade_level(&"quick_hands") == 3 and manager.get_upgrade_level(&"sealed_bags") == 1, "Second Normal reward must upgrade a purchased branch, not the free level I")
	_check(manager.get_upgrade_level(&"all_seeing_eye") == 1 and manager.can_purchase_upgrade(&"all_seeing_eye"), "Hard usher victory did not unlock the Eye")
	_check(usher._victory_rewards.size() == 2, "Direct Difficult victory did not show both rewards")
	_check(manager.arcade_upgrade_rewards.size() == 4, "Not all four rewards were recorded")
	var levels := manager.upgrade_levels.duplicate()
	_check(not manager.record_arcade_victory(manager.ARCADE_LAST_USHER, 0) and not manager.record_arcade_victory(manager.ARCADE_LAST_USHER, 1), "Repeated/lower difficulty victory was accepted")
	_check(manager.upgrade_levels == levels and manager.coins == balance, "Arcade rewards changed money or repeated a level")
	usher.close_arcade()
	menu.open_menu(&"objectives")
	_check(menu._objectives_list.has_node("arcade_found") and manager.get_arcade_reward_text("arcade_found").contains("Sacos cerrados"), "Journal is missing the new reward")
	menu.close_menu()
	main.queue_free()
	await process_frame
	main = packed.instantiate()
	root.add_child(main)
	await process_frame
	manager = main.get_node("GameplayManager")
	_check(manager.arcade_upgrade_rewards.size() == 4, "Reload lost redeemed arcade reward records")
	for id in levels:
		_check(manager.get_upgrade_level(StringName(id)) == int(levels[id]), "Reload changed the redeemed level of " + id)
	main.queue_free()
	await process_frame

	# A legacy victory without an eligible purchase must survive reload as pending.
	var old_save := FileAccess.open(SAVE, FileAccess.WRITE)
	old_save.store_string(JSON.stringify({"version": GameplayManager.SAVE_VERSION, "coins": 500, "arcade_best_difficulty": {"reel_rescue": 1}, "arcade_discovered": true, "first_room_exit_seen": true}))
	old_save.close()
	main = packed.instantiate()
	root.add_child(main)
	await process_frame
	manager = main.get_node("GameplayManager")
	_check(manager.get_upgrade_level(&"sealed_bags") == 1 and not manager.arcade_upgrade_rewards.has("arcade_normal"), "Legacy Difficult victory did not migrate safely")
	_check(manager.get_arcade_reward_text("arcade_normal").contains("pendiente"), "Pending Normal reward is not displayed")
	manager._save_progress()
	main.queue_free()
	await process_frame
	main = packed.instantiate()
	root.add_child(main)
	await process_frame
	manager = main.get_node("GameplayManager")
	_check(manager.purchase_upgrade(&"quick_hands"), "Could not make a purchase after a pending prize")
	_check(manager.get_upgrade_level(&"quick_hands") == 2 and manager.arcade_upgrade_rewards.has("arcade_normal"), "Pending Normal reward was lost after reload")
	_check(manager.get_upgrade_level(&"sealed_bags") == 1, "Migration granted the hard reward twice")
	main.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("ARCADE_UPGRADE_REWARDS_SMOKE_OK" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)
