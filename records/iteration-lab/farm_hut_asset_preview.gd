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
	game.coins = 2000
	game.rice_stock = 20
	game.development.materials = {"wood": 100, "stone": 100, "ore": 100, "magma": 5}
	game.development.tech.agri_automation = 3
	var rice_cell := Vector2i(-1, 0)
	var tomato_cell := Vector2i(1, 0)
	for cell in [rice_cell, tomato_cell]:
		assert(game.development.restore_farmland(cell))
		assert(game.development.build(cell, "farm_hut"))
	var rice: Dictionary = game.development.tile_at(rice_cell)
	var tomato: Dictionary = game.development.tile_at(tomato_cell)
	tomato.farm_crop = game.CROP_TOMATO
	assert(game.farm_hut_texture(rice) != game.farm_hut_texture(tomato))
	for texture in game.farm_hut_textures:
		assert(texture.get_width() > 0 and texture.get_height() > 0)
		print("Hut source crop: ", texture.region)
	for plot in game.plots:
		plot.state = 1
		plot.crop_type = game.CROP_TOMATO if plot.cell.x > 0 else game.CROP_RICE
		plot.progress = 0.85
	game._set_view_mode(game.VIEW_FOCUS)
	game.camera_zoom = 1.2
	game.camera_zoom_target = 1.2
	game.camera_world = game.island_pos + Vector2(0, -16)
	game.current_weather = -1
	game.weather_tint = 0.0
	game.context_panel.hide()
	game._show_notice("管理水稻：金色小屋　·　管理番茄：红色小屋", 30)
	game._update_hud()
	game.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../artifacts/game/farm-huts-integrated.png")
	var menu = game.development.tile_menu
	assert(menu.open_at(tomato_cell))
	await process_frame
	await process_frame
	var portrait: TextureRect = menu.content.find_child("FarmHutPortrait", true, false)
	assert(portrait.texture == game.farm_hut_texture(tomato))
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../artifacts/game/tomato-hut-integrated.png")
	assert(menu.activate("farm_crop"))
	await process_frame
	await process_frame
	portrait = menu.content.find_child("FarmHutPortrait", true, false)
	assert(tomato.farm_crop == game.CROP_RICE and portrait.texture == game.farm_hut_texture(rice))
	assert(menu.activate("farm_crop"))
	assert(tomato.farm_crop == game.CROP_TOMATO)
	print("HUT ART PREVIEW PASSED: distinct buildings, matching portraits, live crop switching")
	game.queue_free()
	await process_frame
	quit()
