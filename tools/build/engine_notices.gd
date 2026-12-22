extends SceneTree


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Expected a path for the Godot licence notices.")
		quit(1)
		return
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		push_error("Could not write the Godot licence notices.")
		quit(1)
		return
	file.store_string("GODOT ENGINE\n\n")
	file.store_string(Engine.get_license_text())
	file.store_string("\n\nTHIRD-PARTY COMPONENTS\n\n")
	file.store_string(JSON.stringify(Engine.get_copyright_info(), "\t"))
	file.store_string("\n\nTHIRD-PARTY LICENCE TEXTS\n")
	var notices := Engine.get_license_info()
	var names := notices.keys()
	names.sort()
	for licence in names:
		file.store_string("\n\n" + String(licence) + "\n\n" + String(notices[licence]))
	file.close()
	quit(0)
