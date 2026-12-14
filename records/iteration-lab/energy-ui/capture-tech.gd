extends SceneTree
func _init() -> void:
	call_deferred("_run")
func _run() -> void:
	root.size = Vector2i(1152, 648)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_demo()
	game.set_physics_process(false)
	game.development.toggle(true)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../artifacts/game/tech-tree-current.png"))
	quit()
