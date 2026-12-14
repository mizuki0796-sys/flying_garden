extends SceneTree

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game._start_demo()
	var tile: Dictionary = game.development.tile_at(Vector2i(0, -2))
	tile.facility = "power"
	game.animation_time = 0.75
	game.context_panel.hide()
	game._set_view_mode(game.VIEW_FOCUS)
	game.camera_zoom = 1.5
	game.camera_zoom_target = 1.5
	game.camera_world = game.island_pos + Vector2(0, -40)
	game._show_notice("动力室：仅飞轮旋转，保留原建筑与原冒烟效果", 30)
	game.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../artifacts/game/engine-wheel-only/in-game.png")
	game.queue_free()
	await process_frame
	quit()
