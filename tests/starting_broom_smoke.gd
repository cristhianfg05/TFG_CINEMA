extends SceneTree

const SAVE := "res://.godot/starting_broom_smoke.json"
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
	for i in 4: await physics_frame
	main.get_node("GameIntro").complete_immediately()
	var manager := main.get_node("GameplayManager") as GameplayManager
	var player := main.get_node("Player") as PlayerController
	var broom := main.get_node_or_null("Room01Blockout/StartingBroom") as ToolDisplay
	_check(broom != null and not manager.owns_tool(&"broom"), "The broom must be in Room 1 at the start of a new game")
	if broom == null:
		quit(1)
		return
	var duplicates := get_nodes_in_group("tool_display").filter(func(display): return display.tool_id == &"broom")
	_check(duplicates.size() == 1, "The manager's office still has another broom")
	_check(broom.global_position.x < -10.0 and broom.global_position.z < -10.0, "The broom is not at the opposite front corner")
	player.set_physics_process(false)
	player.global_position = Vector3(-9.85, 0.1, -9.85)
	player.look_at(Vector3(broom.global_position.x, player.global_position.y, broom.global_position.z))
	var focus := broom.global_position + Vector3(-0.15, 0.85, 0)
	player.head.look_at(focus)
	player.reset_camera_interpolation()
	await physics_frame
	await physics_frame
	player.interaction_raycast.force_raycast_update()
	_check(player.get_interaction_target() == broom, "The broom is obstructed or outside the interaction ray from the aisle")
	player._update_interaction()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/starting_broom.png")
	var balance := manager.coins
	var interact := InputEventKey.new()
	interact.physical_keycode = KEY_E
	interact.keycode = KEY_E
	interact.pressed = true
	Input.parse_input_event(interact)
	Input.flush_buffered_events()
	await physics_frame
	player._update_interaction()
	interact = interact.duplicate()
	interact.pressed = false
	Input.parse_input_event(interact)
	Input.flush_buffered_events()
	await process_frame
	_check(manager.owns_tool(&"broom") and manager.equipped_tool == "broom", "Interact did not acquire and equip the broom")
	_check(manager.coins == balance and not is_instance_valid(broom), "Pickup charged money or left the display in the room")
	_check(not manager.purchase_tool(&"broom"), "The same broom could be acquired twice")
	await physics_frame
	player.interaction_raycast.force_raycast_update()
	player._update_interaction()
	if DisplayServer.get_name() != "headless":
		await create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/starting_broom_equipped.png")
	_check(manager.cycle_hand_vacuum() and manager.equipped_tool.is_empty(), "The broom cannot switch back to the hand")
	_check(manager.cycle_hand_vacuum() and manager.equipped_tool == "broom", "The broom cannot be equipped again")
	main.queue_free()
	await process_frame
	main = packed.instantiate()
	root.add_child(main)
	for i in 4: await physics_frame
	manager = main.get_node("GameplayManager")
	_check(manager.loaded_save and manager.owns_tool(&"broom") and manager.equipped_tool == "broom", "Ownership or equipment was lost on Continue")
	_check(main.get_node_or_null("Room01Blockout/StartingBroom") == null, "Owned broom respawned on Continue")
	_check(manager.coins == balance, "Continue changed the cost of the broom")
	main.queue_free()
	for i in 4: await process_frame
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
	PointerTheme._default_cursor = null
	PointerTheme._clickable_cursor = null
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("STARTING_BROOM_SMOKE_OK" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)
