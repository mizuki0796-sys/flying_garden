extends SceneTree

const Bot = preload("res://scripts/island_courier.gd")
const OUT := "res://../artifacts/game/courier-bot-restyled/direct-pickup/"
const SHELTER_OUT := "res://../artifacts/game/courier-shelter/"
var game
var failed := false

func _init() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true

func capture_frame(frame: int, directory := OUT) -> void:
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var center := Vector2i(game._world_to_screen(game.island_pos))
	var view := root.get_texture().get_image().get_region(Rect2i(center - Vector2i(275, 245), Vector2i(550, 425)))
	check(view.save_png(directory + "playback/%03d.png" % frame) == OK, "Capture failed")

func check_corner_flight() -> void:
	var bot := Bot.new()
	var pickup := Vector2i(2, 0)
	var land := {Vector2i.ZERO: true, Vector2i.DOWN: true, Vector2i.ONE: true, Vector2i(2, 1): true, pickup: true}
	bot.core = Vector2i.ZERO
	bot.rng.seed = 2
	bot.collect(pickup)
	for i in 240:
		bot.update(1.0 / 120.0, land)
		check(is_zero_approx(bot.position.y), "Pickup should fly directly to the interaction")
		if bot.state == Bot.State.LIFT: break
	check(bot.state == Bot.State.LIFT and bot.position == Vector2(pickup) * bot.Tiles.CELL_SIZE, "Missed pickup point")
	while bot.state == Bot.State.LIFT: bot.update(0.1, land)
	var departed := bot.position
	bot.collect(Vector2i.DOWN)
	check(bot.position == departed and bot.carrying and bot.goal == Vector2i.DOWN, "Loaded courier must divert with its crate")

func check_weather_transitions(bot: Bot, pickup: Vector2i) -> void:
	var home := Vector2(bot.core) * Bot.Tiles.CELL_SIZE
	game.weather_refresh = 60.0
	game.zones.clear()
	game._update_zones(0.0)
	for kind in ["storm", "snow", "cyclone"]:
		bot.collect(pickup)
		for tick in 30: game._physics_process(1.0 / 60.0)
		game.zones = [game.WeatherSystem.region("courier-test", kind, game.island_pos, 4400.0, Vector2.ZERO, 60.0)]
		for tick in 190: game._physics_process(1.0 / 60.0)
		check(bot.state == Bot.State.INSIDE and bot.position == home and bot.passage == 0.0, "%s must shelter the courier" % kind)
		bot.collect(pickup)
		check(bot.state == Bot.State.INSIDE, "Shelter takes priority over a new pickup")
		game.zones.clear()
		game._update_zones(0.0)
		game._physics_process(1.0 / 60.0)
		check(bot.state == Bot.State.ROAM and bot.position != home, "Patrol resumes as %s clears" % kind)

func run() -> void:
	check_corner_flight()
	var capture := "--courier-preview" in OS.get_cmdline_user_args()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_demo()
	game.set_physics_process(false)
	game.set_process(false)
	var bot: Bot = game.courier
	bot.rng.seed = 11
	var start := bot.position
	var dev = game.development
	check(not dev.gather(bot.core) and bot.state == Bot.State.INSIDE and bot.emergence == 0.0, "Courier should start inside the core")
	var pickup := Vector2i(2, 0)
	game.camera_world = game.island_pos
	game.camera_zoom = 1.25
	game.get_node("HUD").hide()
	game.day_minutes = 640
	if "--shelter-preview" in OS.get_cmdline_user_args():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHELTER_OUT + "playback"))
		game.zones.clear()
		game.weather_refresh = 10.0
		game._update_zones(0.0)
		for tick in 60:
			game.animation_time = tick / 12.0
			if tick == 18: bot.collect(pickup)
			if tick == 36:
				game.zones.append(game.WeatherSystem.region("preview", "storm", game.island_pos, 4400.0, Vector2.ZERO, 60.0))
			game._physics_process(1.0 / 12.0)
			await capture_frame(tick, SHELTER_OUT)
		check(bot.state == Bot.State.INSIDE, "Preview must end inside the core")
		quit(1 if failed else 0)
		return
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "playback"))
	for tick in 48:
		game.animation_time = tick / 12.0
		bot.update(1.0 / 12.0, game.tile_index)
		if capture: await capture_frame(tick)
	check(bot.position != start, "Idle courier stayed at core")
	var departed := bot.position
	check(dev.gather(pickup) and bot.position == departed and bot.state == Bot.State.FETCH, "Pickup must begin in place")
	pickup = Vector2i(2, -1)
	check(dev.gather(pickup) and bot.goal == pickup, "Courier must follow the latest interaction")
	var credited: Dictionary = dev.materials.duplicate()
	var lifted := false
	var carried := false
	var delivered := false
	for tick in 200:
		game.animation_time = (48 + tick) / 12.0
		bot.update(1.0 / 12, game.tile_index)
		var cell := Vector2i((bot.position / game.IslandTiles.CELL_SIZE).round())
		check(game.tile_index.has(cell), "Courier left the island")
		if bot.state == Bot.State.LIFT:
			lifted = true
			check(cell == pickup, "Crate lifted away from pickup")
		if bot.state == Bot.State.DELIVER: carried = true
		if capture: await capture_frame(48 + tick)
		if carried and bot.state == Bot.State.INSIDE:
			delivered = cell == bot.core
			break
	check(lifted and carried and delivered, "Incomplete pickup and delivery")
	bot.update(1.0 / 60.0, game.tile_index)
	check(bot.state == Bot.State.ROAM and bot.position != Vector2(bot.core) * bot.Tiles.CELL_SIZE, "Resume patrol on the first tick after delivery")
	check(dev.materials == credited and game.gathered == 2, "Delivery changed the credited harvest")
	var plot: Dictionary = game.plots[0]
	plot.state = 2
	check(game._work_plot(0, game.CROP_RICE, true) and bot.goal == plot.cell, "Automated harvest must dispatch courier")
	var port: Dictionary = dev.tile_at(Vector2i(0, -2))
	port.facility = "harbor"
	game.explorer.built = true
	game.explorer.home_cell = port.cell
	game.explorer.cargo = {"ore": 1}
	game.explorer.update(0.1)
	check(bot.goal == port.cell and game.explorer.cargo.is_empty(), "Unloading must dispatch courier to the port")
	var home := Vector2(bot.core) * bot.Tiles.CELL_SIZE
	for i in 8: bot.update(0.1, game.tile_index)
	var before_storm := bot.position.distance_to(home)
	bot.update(0.05, game.tile_index, true)
	check(bot.state == Bot.State.RETURN and is_equal_approx(before_storm - bot.position.distance_to(home), 11.0), "Storm should interrupt pickup and hurry home")
	for i in 120:
		bot.collect(port.cell)
		bot.update(0.1, game.tile_index, true)
	check(bot.state == Bot.State.INSIDE and bot.position == home and bot.emergence == 0.0, "Courier must shelter throughout the disaster")
	bot.update(1.0 / 60.0, game.tile_index)
	check(bot.state == Bot.State.ROAM and bot.position != home, "Depart on the first clear tick after sheltering")
	for i in 360:
		var previous := bot.position
		bot.update(0.1, game.tile_index)
		if bot.state != Bot.State.ROAM or bot.position == previous:
			check(false, "Fair-weather patrol must continue across waypoints without a timed break")
			break
	check(bot.emergence == 1.0 and bot.passage == 1.0, "Courier stays visible on patrol")
	check_weather_transitions(bot, pickup)
	print("Courier checks passed" if not failed else "Courier checks failed")
	quit(1 if failed else 0)
