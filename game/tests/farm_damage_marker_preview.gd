extends SceneTree

const OUT := "res://../artifacts/game/farm-damage-marker/"
const EMPTY_FARM := Vector2i(-1, 0)
const PLANTED_FARM := Vector2i(1, -1)
var game

func _init() -> void:
	call_deferred("run")

func capture(zoom := 1.0) -> Image:
	game.camera_world = game.island_pos
	game.camera_zoom = zoom
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var center := Vector2i(game._world_to_screen(game.island_pos))
	return root.get_texture().get_image().get_region(Rect2i(center - Vector2i(225, 200), Vector2i(450, 410)))

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Farm marker preview needs a rendering display")
		quit(1)
		return
	root.size = Vector2i(1152, 648)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_demo()
	game.set_process(false)
	game.set_physics_process(false)
	game.hazards = []
	game.targets = []
	game.day_minutes = 600
	game.animation_time = 2.0
	game.wind_strength = 0.0
	game.selected_plot = -1
	game.hovered_plot = -1
	game.get_node("HUD").hide()
	for plot in game.plots:
		if plot.cell != EMPTY_FARM and plot.cell != Vector2i(1, 1):
			plot.state = 2
			plot.progress = 1.0
	game.coins = 100
	game.development.materials.wood = 20
	var before := await capture()
	game.development.damage_cell(EMPTY_FARM, 1.0)
	game.development.damage_cell(PLANTED_FARM, 65.0, "测试", false)
	var damaged := await capture()
	var driving := await capture(game._default_player_zoom())
	var marker: Image = game.FARM_DAMAGE_MARKER.get_image()
	var checked := damaged.duplicate() as Image
	for cell: Vector2i in [EMPTY_FARM, PLANTED_FARM]:
		var origin := Vector2i(225, 200) + cell * Vector2i(game.IslandTiles.CELL_SIZE)
		var pos := origin - Vector2i(Vector2(marker.get_size()) * 0.5)
		for y in marker.get_height():
			for x in marker.get_width():
				var pixel := marker.get_pixel(x, y)
				if pixel.a == 1.0 and not damaged.get_pixelv(pos + Vector2i(x, y)).is_equal_approx(pixel):
					push_error("Marker missing at %s" % cell)
					quit(1)
					return
		# Existing damage draws the diagonal crack and durability bar beneath the badge.
		for rect in [Rect2i(pos, marker.get_size()), Rect2i(origin - Vector2i(27, 12), Vector2i(46, 30)), Rect2i(origin + Vector2i(-28, 22), Vector2i(56, 5))]:
			checked.blit_rect(before, rect, rect.position)
	if checked.get_data() != before.get_data():
		push_error("Pixels outside the damage indicators changed")
		quit(1)
		return
	if not game.development.repair(EMPTY_FARM) or not game.development.repair(PLANTED_FARM):
		push_error("Preview farms could not be repaired")
		quit(1)
		return
	var repaired := await capture()
	if repaired.get_data() != before.get_data():
		push_error("Repair must restore the healthy view")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	if damaged.save_png(OUT + "in-game.png") != OK or driving.save_png(OUT + "driving.png") != OK or marker.save_png(OUT + "farm_damage_marker.png") != OK:
		quit(1)
		return
	print("Farm damage marker verified on bare soil and mature crops, before damage and after repair.")
	quit()
