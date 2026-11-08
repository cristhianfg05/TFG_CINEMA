extends SceneTree

const SAVE := "res://.godot/ceiling_light_sequence_smoke_save.json"
const MAIN := preload("res://scenes/main/main.tscn")
var failures: Array[String] = []


func _initialize() -> void:
	OS.set_environment("CINEMA_CLEANER_TEST_SAVE_PATH", SAVE)
	call_deferred("_run")


func _run() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var main := MAIN.instantiate()
	root.add_child(main)
	for frame in 3:
		await process_frame
	var manager := main.get_node("GameplayManager") as GameplayManager
	var box := main.get_node("LeftWingBlockout/ManagerLeverBox")
	var events := [[], [], [], []]
	var grids: Array[Node] = []
	for index in 4:
		var id := StringName("room_%02d" % (index + 1))
		var grid := main.get_node("Room%02dBlockout/CeilingPlafonGrid" % (index + 1))
		grids.append(grid)
		_check(grid.active_row_count == 0, "New game already has lit rows")
		_check(is_equal_approx(grid.activation_delay, [8.0, 9.0, 5.0, 14.0][index]), "Wrong travel delay")
		grid.activation_delay = 0.2
		grid.row_interval = 0.04
		grid.row_powered.connect(func(row: int): events[index].append(row))
		manager.room_trash_remaining[String(id)] = 0
		box.try_raise_lever(id, index + 1)
	await create_timer(0.5).timeout
	for grid in grids:
		_check(grid.active_row_count == 0, "Rows start before the lever and travel delay finish")
	paused = true
	await create_timer(0.3, true).timeout
	for grid in grids:
		_check(grid.active_row_count == 0, "Paused sequence still advances")
	paused = false
	await create_timer(1.2).timeout
	for index in 4:
		var grid := grids[index]
		var rows: int = grid._rows
		_check(grid.active_row_count == rows, "Not all rows powered")
		_check(events[index].size() == rows, "Expected exactly one sound event per row")
		for order in events[index].size():
			var expected: int = rows - 1 - order if index in [0, 3] else order
			_check(events[index][order] == expected, "Rows did not advance from entry to screen")
		for row in grid._lit_rows:
			_check(row.visible, "Powered row is invisible")
		for audio in grid._row_audio:
			_check(audio.bus == &"World" and is_equal_approx(audio.volume_db, -10.0), "Wrong row SFX bus or level")
		manager.room_activated.emit(grid.room_id)
	await create_timer(0.15).timeout
	for index in 4:
		_check(events[index].size() == grids[index]._rows, "Repeated signal replayed the sequence")
	main.queue_free()
	for frame in 3:
		await process_frame
	main = MAIN.instantiate()
	root.add_child(main)
	for frame in 3:
		await process_frame
	for index in 4:
		var grid := main.get_node("Room%02dBlockout/CeilingPlafonGrid" % (index + 1))
		_check(grid.active_row_count == grid._rows and grid._timer.is_stopped(), "Continue did not silently restore the completed lighting")
		for audio in grid._row_audio:
			_check(not audio.playing, "Continue replayed a row sound")
	main.queue_free()
	for frame in 3:
		await process_frame
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
	PointerTheme._default_cursor = null
	PointerTheme._clickable_cursor = null
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("CEILING_LIGHT_SEQUENCE_OK" if failures.is_empty() else "CEILING_LIGHT_SEQUENCE_FAILED: " + str(failures))
	quit(0 if failures.is_empty() else 1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)
