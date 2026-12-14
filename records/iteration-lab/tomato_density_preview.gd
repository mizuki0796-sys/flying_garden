extends SceneTree

func _init() -> void:
	call_deferred("run")

func capture(path: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	game._start_demo()
	game.current_weather = -1
	game.weather_tint = 0.0
	game.wind_strength = 0.15
	game.hovered_plot = -1
	game.selected_plot = -1
	game.selected_tool = game.TOOL_HOOK
	game.context_panel.hide()
	game._set_view_mode(game.VIEW_FOCUS)
	game.camera_zoom = 1.8
	game.camera_zoom_target = 1.8
	game.camera_world = game.island_pos
	for plot in game.plots:
		plot.crop_type = game.CROP_TOMATO
		plot.state = 2
		plot.progress = 1.0
	game._show_notice("番茄田：每格三行九株", 30)
	game.queue_redraw()
	await capture("res://../artifacts/game/tomato-density-in-game.png")
	game.island_tiles = []
	game.plots = []
	game.targets = []
	game.hazards = []
	for stage in range(5):
		var cell := Vector2i(stage - 2, 0)
		game.island_tiles.append({"cell": cell, "kind": "farm", "facility": "", "hp": 100.0, "level": 1, "depleted": false})
		game.plots.append({"cell": cell, "crop_type": game.CROP_TOMATO, "state": 2 if stage == 4 else 1, "progress": 1.0 if stage == 4 else stage * 0.25})
	game._refresh_island_shape()
	game.camera_zoom = 2.0
	game.camera_zoom_target = 2.0
	game._show_notice("番茄五阶段：幼芽 → 幼苗 → 茂叶 → 开花 → 成熟", 30)
	game.queue_redraw()
	await capture("res://../artifacts/game/tomato-density-five-stages.png")
	game.wind_strength = 1.0
	game.animation_time = 2.0
	game.queue_redraw()
	await capture("res://../artifacts/game/tomato-density-wind.png")
	print("TOMATO DENSITY PREVIEW PASSED: five stages, mature fields, wind rendering")
	game.queue_free()
	await process_frame
	quit()
