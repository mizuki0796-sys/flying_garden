extends SceneTree

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var expected := "空中旅人"
	var title_ok := root.title == expected
	var has_label := false
	for label in scene.find_children("*", "Label", true, false):
		if label.text == expected: has_label = true
	var legacy := OS.get_environment("APPDATA").path_join("Godot/app_userdata/flying_garden")
	var save_ok := OS.get_user_data_dir().replace("\\","/").to_lower() == legacy.replace("\\","/").to_lower()
	print("window=", title_ok, " intro=", has_label, " old_save_path=", save_ok, " dir=", OS.get_user_data_dir())
	quit(0 if title_ok and has_label and save_ok else 1)
