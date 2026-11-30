extends SceneTree

const Tiles = preload("res://scripts/island_tiles.gd")
const Bot = preload("res://scripts/island_courier.gd")
const OUT := "res://../artifacts/game/core-courier-integrated/"
class Probe extends "res://scripts/main.gd":
	var order := PackedStringArray()
	func _draw_islands() -> void:
		order.clear()
		super._draw_islands()
	func _draw_player_tile(tile: Dictionary, plot_index: int) -> void:
		if tile.get("core", false): order.append("core")
		super._draw_player_tile(tile, plot_index)
	func _draw_wild_tile(origin: Vector2, tile: Dictionary) -> void:
		order.append("tree")
		super._draw_wild_tile(origin, tile)

var game := Probe.new()
var failed := false

func _init() -> void:
	call_deferred("run")

func check(value: bool, message: String) -> void:
	if not value:
		failed = true
		push_error(message)

func frame() -> Image:
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func visible_pixels(base: Image, foot: Vector2) -> int:
	var bot := game.courier
	bot.position = foot
	bot.passage = 1.0
	var current := await frame()
	var center := Vector2i(game._world_to_screen(game.island_pos + foot - Vector2(0,26)))
	var changes := 0
	for y in range(center.y-16,center.y+16):
		for x in range(center.x-16,center.x+16):
			if base.get_pixel(x,y) != current.get_pixel(x,y): changes += 1
	return changes

func check_departure_and_return() -> void:
	var bot := game.courier
	bot.rest_at_core()
	var passed_door := false
	var outside := false
	for tick in 150:
		bot.update(1.0/60.0, game.tile_index)
		if bot.in_doorway(): passed_door = true
		if bot.passage > 0.0 and not outside:
			check(bot.door_open >= 0.85, "Door opens before the courier emerges")
		outside = outside or bot.passage == 1.0
		if outside: break
	check(passed_door and outside, "Departure crosses the sill")
	for tick in 220:
		bot.update(1.0/60.0, game.tile_index, true)
	check(bot.state == Bot.State.INSIDE and bot.passage == 0.0 and bot.door_open == 0.0, "Sheltered courier finishes entering and door closes")
	bot.rest_at_core()

func check_relocated_menu() -> void:
	var core := game.courier.core
	var destination := core + Vector2i.RIGHT
	var dev = game.development
	check(dev.relocate(core, destination), "Relocate the core by its normal action")
	check(game.courier.core == destination, "Courier uses the relocated core")
	var menu = dev.tile_menu
	menu.open_at(destination)
	check(menu.panel.get_theme_stylebox("panel") == menu.walnut_frame, "Relocated core uses the walnut panel")
	dev.tile_at(core).facility = "water"
	menu.open_at(core)
	check(menu.panel.get_theme_stylebox("panel") == menu.default_frame, "Ordinary storage uses its own panel after visiting core")
	menu.close()

func run() -> void:
	root.add_child(game)
	await process_frame
	game._start_demo()
	game.set_process(false)
	game.set_physics_process(false)
	game.get_node("HUD").hide()
	game.hazards = []
	game.zones = []
	game.weather_tint = 0
	game.current_weather = -1
	game.day_minutes = 620
	game.camera_zoom = 1.0
	var bot := game.courier
	var core := bot.core
	var home := Vector2(core) * Tiles.CELL_SIZE
	game.camera_world = game.island_pos + home
	game.animation_time = 2.0
	check_departure_and_return()
	if DisplayServer.get_name() == "headless":
		check_relocated_menu()
		quit(1 if failed else 0)
		return
	for cached in [false,true]:
		game.optimized_rendering = cached
		bot.rest_at_core()
		var base := await frame()
		bot.state = Bot.State.ROAM
		bot.exit_lane = false
		var behind := await visible_pixels(base, home + Vector2(6,12))
		var front := await visible_pixels(base, home + Vector2(6,25))
		check(behind == 0 and front > 70, "Core hides rear courier, foreground courier visible: %d/%d" % [behind,front])
		var tree := home - Vector2(80,0)
		behind = await visible_pixels(base, tree - Vector2(0,4))
		front = await visible_pixels(base, tree + Vector2(0,4))
		check(front > behind and front > 70, "Tree occludes rear courier before own ground row: %d/%d" % [behind,front])
		var open_ground := await visible_pixels(base, home + Vector2(80,-6))
		check(open_ground >= front, "Own ground must not cover a flying courier")
		bot.rest_at_core()
		game.development.tech.radar = 3
		var wild := {"pos":game.island_pos + home + Vector2(25,15), "active":true, "biome":0, "world_key":Vector2i.ZERO, "world_index":0, "tiles":[{"cell":Vector2i.ZERO,"kind":"tree","facility":"","hp":100.0}]}
		game.hazards = [wild]
		var rear_tree := await frame()
		check(game.order == PackedStringArray(["tree","core"]), "Core overlaps the tree behind its base")
		wild.pos.y += 10
		var front_tree := await frame()
		if cached and "--capture" in OS.get_cmdline_user_args():
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
			var center := Vector2i(game._world_to_screen(game.island_pos + home))
			var closeup := Rect2i(center-Vector2i(95,105),Vector2i(220,155))
			var pair := Image.create_empty(440,155,false,rear_tree.get_format())
			pair.blit_rect(rear_tree,closeup,Vector2i.ZERO)
			pair.blit_rect(front_tree,closeup,Vector2i(220,0))
			pair.resize(880,310,Image.INTERPOLATE_NEAREST)
			check(pair.save_png(OUT+"tree-depth.png") == OK, "Capture near and far canopy")
		check(game.order == PackedStringArray(["core","tree"]), "Foreground tree overlaps core")
		game.hazards = []
	if "--capture" in OS.get_cmdline_user_args():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		var scratch := "res://../.codex_tmp/core-courier-integrated-frames/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(scratch))
		bot.rest_at_core()
		bot.rng.seed = 11
		for i in 168:
			game.animation_time = i / 24.0
			if i == 44: bot.collect(core + Vector2i.RIGHT)
			bot.update(1.0/24.0,game.tile_index)
			var image := await frame()
			var center := Vector2i(game._world_to_screen(game.island_pos + home))
			var crop := image.get_region(Rect2i(center-Vector2i(125,92),Vector2i(288,162)))
			check(crop.save_png(scratch + "%04d.png" % i) == OK, "Capture frame")
		game.get_node("HUD").show()
		game.development.tile_menu.open_at(core)
		await process_frame
		game.development.tile_menu.update()
		var menu := await frame()
		check(menu.save_png(OUT+"core-menu.png") == OK, "Capture core menu")
	check_relocated_menu()
	print("Core and courier graphical depth tests: ", "FAILED" if failed else "passed")
	quit(1 if failed else 0)
