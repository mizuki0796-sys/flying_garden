extends SceneTree

const Tiles = preload("res://scripts/island_tiles.gd")
const OUT := "res://../artifacts/game/island-y-sort/"

class Probe extends "res://scripts/main.gd":
	var ship_on_top_baseline := false
	func _draw_islands() -> void:
		if ship_on_top_baseline: explorer.built = false
		super._draw_islands()
		if ship_on_top_baseline:
			explorer.built = true
			explorer.draw_ship()

var game
var failures := 0

func _init() -> void: call_deferred("run")

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func island(offset: Vector2, biome: int, index: int) -> Dictionary:
	return {"pos": game.island_pos + offset, "active": true, "biome": biome,
		"tiles": Tiles.wild_tiles(biome, 1), "world_key": "preview", "world_index": index}

func capture(name: String) -> Image:
	game.queue_redraw()
	await process_frame
	await process_frame
	if DisplayServer.get_name() == "headless": return null
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if name != "": check(frame.save_png(ProjectSettings.globalize_path(OUT + name + ".png")) == OK, "Screenshot saved")
	return frame

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size = Vector2i(1152, 648)
	game = Probe.new()
	root.add_child(game)
	await process_frame
	game._start_demo()
	game.set_process(false)
	game.set_physics_process(false)
	game.targets = []
	game.zones = []
	game.current_weather = -1
	game.weather_tint = 0.0
	game.day_minutes = 600
	game.animation_time = 2.35
	game.wind_strength = 0.14
	game.development.tech.radar = 3
	game.camera_zoom = 1.0
	game.camera_zoom_target = 1.0
	game.camera_world = game.island_pos + Vector2(70, 0)
	game.notice_label.text = ""
	game.selected_plot = -1
	game.hovered_plot = -1
	game._update_hud()
	game.hazards = [island(Vector2(90, 220), 0, 0)]
	check(game._island_draw_order() == [-1, 0], "Lower wild island draws over player")
	await capture("01-foreground-forest")
	game.hazards[0].pos = game.island_pos + Vector2(90, -220)
	game.camera_world = game.island_pos + Vector2(70, -80)
	game.camera_zoom = 0.85
	check(game._island_draw_order() == [0, -1], "Upper wild island draws behind player")
	await capture("02-background-forest")
	game.hazards = [island(Vector2(300, 110), 0, 0), island(Vector2(300, -20), 1, 1), island(Vector2(-90, -220), 0, 2)]
	game.camera_world = game.island_pos + Vector2(70, -40)
	game.camera_zoom = 0.8
	check(game._island_draw_order() == [2, 1, -1, 0], "Wild islands and player share one order")
	for optimized in [false, true]:
		game.optimized_rendering = optimized
		await capture("03-multiple-islands-" + ("cached" if optimized else "original"))
	var original_ids: Array = game.hazards.map(func(h): return h.world_index)
	game._island_draw_order()
	check(game.hazards.map(func(h): return h.world_index) == original_ids, "Sorting never mutates gameplay hazard indices")
	game.hazards[0].active = false
	game.hazards[1].pos = game.island_pos + Vector2(100000, 0)
	check(game._island_draw_order() == [2, -1], "Inactive and invisible islands stay excluded")
	game.view_mode = game.VIEW_FOCUS
	check(game._island_draw_order() == [-1], "Focus mode keeps only player")
	game.view_mode = game.VIEW_GOD
	game.hazards = [island(Vector2(0, 0), 0, 0), island(Vector2(100, 0), 1, 1)]
	check(game._island_draw_order() == [-1, 0, 1], "Equal Y uses deterministic index tie break")
	game.island_bounds.position.y += 100
	check(game._island_draw_order() == [0, 1, -1], "Asymmetric player footprint uses its center")
	game.island_bounds.position.y -= 100
	game.hazards = [island(Vector2(-100, 225), 0, 0)]
	game.camera_world = game.island_pos + Vector2(-30, 45)
	game.camera_zoom = 0.9
	await capture("04-front-left-forest")
	game.hazards = [island(Vector2(-290, -130), 0, 0), island(Vector2(290, -130), 5, 1), island(Vector2(-290, 130), 1, 2), island(Vector2(290, 130), 0, 3)]
	game.camera_world = game.island_pos
	game.camera_zoom = 0.85
	await capture("05-surrounding-islands")
	game.hazards = [island(Vector2(300, 70), 0, 0), island(Vector2(300, -60), 1, 1)]
	game.camera_world = game.island_pos + Vector2(285, 0)
	game.camera_zoom = 1.65
	await capture("06-wild-island-overlap-closeup")
	game.hazards = [island(Vector2(300, 0), 0, 0)]
	game.explorer.built = true
	game.explorer.state = "manual"
	game.explorer.position = game.island_pos + Vector2(300, -130)
	check(game._island_draw_order() == [-2, -1, 0], "Ship behind forest draws before tree canopies")
	game.camera_world = game.island_pos + Vector2(300, -65)
	game.camera_zoom = 2.0
	for optimized in [false, true]:
		game.optimized_rendering = optimized
		await capture("07-ship-behind-forest-" + ("cached" if optimized else "original"))
	game.ship_on_top_baseline = true
	await capture("08-ship-on-top-baseline")
	game.ship_on_top_baseline = false
	game.explorer.position.y = game.island_pos.y
	check(game._island_draw_order() == [-2, -1, 0], "Equal Y keeps trees above ship")
	game.explorer.position.y += 200
	check(game._island_draw_order() == [-1, 0, -2], "Ship in foreground follows Y order")
	game.view_mode = game.VIEW_FOCUS
	check(game._island_draw_order() == [-1, -2], "Focus view preserves ship and excludes wild islands")
	game.explorer.built = false
	check(game._island_draw_order() == [-1], "Unbuilt ship never enters draw order")
	game.island_tiles = Tiles.initial_tiles()
	var cottage: Dictionary = game.island_tiles[0]
	cottage.kind = "grass"
	cottage.facility = "farm_hut"
	var tree: Dictionary = game.island_tiles[1]
	tree.facility = ""
	tree.kind = "tree"
	game._refresh_island_shape()
	check(game.ordered_tiles.find(tree) < game.ordered_tiles.find(cottage), "Same-row tree is drawn before cottage with lower base")
	game.hazards = []
	game.camera_world = game.island_pos + Vector2(-120, -128)
	game.camera_zoom = 2.2
	await capture("09-cottage-tree-depth")
	if DisplayServer.get_name() != "headless":
		await check_contact_pixels()
		await check_fractional_row_pixels()
	print("ISLAND Y SORT: %d failures" % failures)
	quit(1 if failures else 0)

func patch(frame: Image, offset: Vector2, size: Vector2i) -> PackedByteArray:
	var point := Vector2i(game._world_to_screen(game.island_pos + offset))
	return frame.get_region(Rect2i(point, size)).get_data()

func check_fractional_row_pixels() -> void:
	var row := 3
	var tree_cell := Vector2i(0, row)
	var farm_cell := Vector2i(1, row)
	game.hazards = []
	game.island_tiles = [{"cell": tree_cell, "kind": "tree", "facility": ""},
		{"cell": farm_cell, "kind": "farm", "facility": ""}]
	game.plots = [{"cell": farm_cell, "state": 2, "crop_type": game.CROP_RICE, "progress": 1.0}]
	game._refresh_island_shape()
	for zoom in [1.0, 2.0]:
		game.camera_zoom = zoom
		for cached in [false, true]:
			game.optimized_rendering = cached
			var reference := {}
			for step in range(5):
				game.island_pos.y = 350.0 + step * 0.001
				game.camera_world = game.island_pos + Vector2(40, row * Tiles.CELL_SIZE.y)
				var frame := await capture("")
				for cell: Vector2i in [tree_cell, farm_cell]:
					var offset := Vector2(cell) * Tiles.CELL_SIZE - Vector2(8, 12)
					var pixels := patch(frame, offset, Vector2i(16, 10))
					if step == 0:
						reference[cell] = pixels
					else:
						check(pixels == reference[cell], "Fractional motion changed root pixels: cell %s, zoom %s, cached %s, step %d" % [cell, zoom, cached, step])

func patch_delta(a: Image, b: Image, offset: Vector2, size: Vector2i) -> int:
	var first := patch(a, offset, size)
	var second := patch(b, offset, size)
	var delta := 0
	for i in first.size(): delta = maxi(delta, absi(first[i] - second[i]))
	return delta

func check_contact_pixels() -> void:
	game.get_node("HUD").hide()
	game.view_mode = game.VIEW_GOD
	game.plots = []
	game.camera_zoom = 2.0
	game.camera_world = game.island_pos + Vector2(65, 35)
	game.island_tiles = []
	for cell in [Vector2i(0,-2), Vector2i(0,-1), Vector2i.ZERO, Vector2i(0,1), Vector2i(1,1)]:
		game.island_tiles.append({"cell": cell, "facility": "", "kind": "grass"})
	game._refresh_island_shape()
	var stone := island(Vector2(120, 32), 1, 0)
	stone.tiles = [{"cell": Vector2i.ZERO, "kind": "rock"}, {"cell": Vector2i.RIGHT, "kind": "rock"}, {"cell": Vector2i.ONE, "kind": "rock"}]
	for cached in [false, true]:
		game.optimized_rendering = cached
		game.hazards = []
		var grass := await capture("")
		game.hazards = [stone]
		var touching := await capture("10-touching-grass-rock" if cached else "")
		check(patch(touching, Vector2(52, 36), Vector2i(100,18)) == patch(grass, Vector2(52, 36), Vector2i(100,18)), "Foreground grass covers rear cliff at the concave contact")

		game.island_tiles[2].facility = "grapple"
		game._refresh_island_shape()
		game.hazards = [island(Vector2(160, 0), 1, 0)]
		game.hazards[0].tiles = [{"cell": Vector2i.ZERO, "kind": "rock"}]
		game.hook_pos = game.island_pos + Vector2(160, -15)
		game.hook_state = game.HOOK_READY
		var idle := await capture("11-hook-idle" if cached else "")
		game.hook_state = game.HOOK_EXTEND
		var fired := await capture("11-hook-behind-rock" if cached else "")
		# Tiny alpha variations in the original terrain allow a one-level RGB difference.
		check(patch_delta(fired, idle, Vector2(126,-26), Vector2i(74,38)) <= 1, "Front rock hides the hook and cable")
		check(patch_delta(fired, idle, Vector2(70,-38), Vector2i(86,45)) > 32, "Cable remains visible in the gap")
		game.hook_pos.y += 35.0
		game.hook_state = game.HOOK_RETRACT
		var front := await capture("12-hook-in-front-of-rock" if cached else "")
		check(patch_delta(front, idle, Vector2(127,-8), Vector2i(78,65)) > 32, "Retracting foreground hook remains visible over rock")
		game.island_tiles[2].facility = ""
		game.hook_state = game.HOOK_READY
		game._refresh_island_shape()
