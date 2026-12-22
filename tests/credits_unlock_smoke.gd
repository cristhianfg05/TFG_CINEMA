extends SceneTree

const SAVE := "res://.godot/credits_unlock_save.json"
const SETTINGS := "res://.godot/credits_unlock_settings.cfg"
var failures: Array[String] = []

func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	OS.set_environment("CINEMA_CLEANER_TEST_SETTINGS_PATH", SETTINGS)
	call_deferred("_run")

func _run() -> void:
	var preferences := root.get_node("UserSettings")
	preferences._game_completed_once = false
	preferences._save_preferences()
	_write_save({"version": 16, "ending_completed": false})
	var scene := _menu()
	_check(not _has_credits(scene), "Credits visible before completing the game")
	scene.queue_free()
	await process_frame
	_write_save({"version": 16, "ending_completed": true})
	scene = _menu()
	_check(_has_credits(scene) and preferences.has_completed_game(), "Completed save did not migrate/unlock credits")
	scene.queue_free()
	await process_frame
	# Starting a new game removes the slot; the lifetime unlock must survive.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	preferences.reset_section("audio")
	preferences._game_completed_once = false
	preferences._load_preferences()
	scene = _menu()
	_check(_has_credits(scene), "Credits unlock was lost after deleting the slot/reloading preferences")
	scene.queue_free()
	await process_frame
	_write_save({"version": 16, "ending_completed": false})
	scene = _menu()
	_check(_has_credits(scene), "A new unfinished game removed the existing credits unlock")
	scene.queue_free()
	await process_frame
	for path in [SAVE, SETTINGS]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if failures.is_empty():
		print("CREDITS_UNLOCK_SMOKE_OK")
		quit()
	else:
		for failure in failures: push_error(failure)
		quit(1)

func _write_save(data: Dictionary) -> void:
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func _menu() -> Control:
	var scene := (load("res://scenes/main/main_menu.tscn") as PackedScene).instantiate() as Control
	root.add_child(scene)
	return scene

func _has_credits(menu: Control) -> bool:
	for button in menu._button_list.get_children():
		if button.text == "Créditos": return button.visible
	return false

func _check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)
