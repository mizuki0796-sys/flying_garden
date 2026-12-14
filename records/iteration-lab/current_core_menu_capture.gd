extends SceneTree

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_demo()
	game.set_process(false)
	game.set_physics_process(false)
	var core = preload("res://scripts/island_tiles.gd").core_cell(game.island_tiles)
	game.development.tile_menu.open_at(core)
	for i in 4:
		await process_frame
	game.development.tile_menu.update()
	game.queue_redraw()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png("res://../artifacts/game/energy-rooms/core-tile-menu.png")
	quit(result)
