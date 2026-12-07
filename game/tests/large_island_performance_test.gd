extends SceneTree

const Fixture = preload("res://tests/render_performance_fixture.gd")
const OUT := "res://../artifacts/game/large-island-performance.json"
var seconds := 20.0
var speed_multiplier := 3.0

func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("seconds="): seconds = maxf(1.0, float(arg.trim_prefix("seconds=")))
		if arg.begins_with("speed="): speed_multiplier = maxf(1.0, float(arg.trim_prefix("speed=")))
	call_deferred("run")

func free_lane(game: Node2D) -> bool:
	var length: float = game._max_speed() * (seconds + 3.0) + 100.0
	for y in [576, 960, 1536, 1920, 2240]:
		for x in [-1346, -1986, -706, 567, 1207]:
			game.island_pos = game.world_origin + Vector2(x, y)
			game._update_world_stream()
			var own := Rect2(game.island_pos + game.island_bounds.position, game.island_bounds.size)
			var ahead := own.expand(own.end + Vector2(length, 0)).grow(10.0)
			var occupied := false
			for hazard in game.hazards:
				var bounds: Rect2 = game.IslandTiles.bounds(hazard.tiles)
				if hazard.active and ahead.intersects(Rect2(hazard.pos - bounds.size / 2, bounds.size)):
					occupied = true
					break
			if not occupied: return true
	return false

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("This test requires actual GPU rendering")
		quit(2)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	root.size = Vector2i(1152, 648)
	seed(12345)
	var game := Fixture.new()
	root.add_child(game)
	game._start_demo()
	game.configure(200)
	for tile in game.island_tiles:
		if tile.facility == "power": tile.level = 6
		if tile.facility == "water":
			tile.level = 10
			tile.core = true
	game.development.tech.storage = 10
	game.movement_settings = game.movement_settings.duplicate()
	game.movement_settings.base_thrust *= speed_multiplier
	game.development.sync()
	game.energy = game.energy_capacity
	if not free_lane(game):
		push_error("No collision-free test route")
		game.free()
		quit(2)
		return
	game.camera_world = game.island_pos + game._island_visual_bounds().get_center()
	game.camera_zoom = game._default_player_zoom()
	game.camera_zoom_target = game.camera_zoom
	game.island_velocity = Vector2.RIGHT * game._max_speed() * 0.83
	Input.action_press("move_right")
	var warm := Time.get_ticks_usec()
	while Time.get_ticks_usec() - warm < 1600000:
		await RenderingServer.frame_post_draw
	var start_pos: Vector2 = game.island_pos
	var last := Time.get_ticks_usec()
	var start := last
	var samples := PackedInt32Array()
	var over_budget := 0
	var tile_loss := false
	var draw_calls := PackedInt32Array()
	var unfocused := 0
	while last - start < seconds * 1000000:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var elapsed := now - last
		samples.append(elapsed)
		if elapsed > 1000000.0 / 60.0: over_budget += 1
		if game.island_tiles.size() != 200: tile_loss = true
		if not DisplayServer.window_is_focused(): unfocused += 1
		draw_calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		last = now
	Input.action_release("move_right")
	var sorted := samples.duplicate()
	sorted.sort()
	draw_calls.sort()
	var distance: float = game.island_pos.distance_to(start_pos)
	var valid := not tile_loss and game.energy > 0.0 and distance > 0.0
	var report := {
		"engine": Engine.get_version_info().string,
		"gpu": RenderingServer.get_video_adapter_name(), "cpu": OS.get_processor_name(),
		"resolution": [root.size.x, root.size.y], "vsync": "disabled",
		"tiles": game.island_tiles.size(), "farms": game.plots.size(),
		"zoom": game.camera_zoom, "speed_multiplier": speed_multiplier,
		"seconds": (last - start) / 1000000.0, "distance": distance,
		"frames": samples.size(), "unfocused_frames": unfocused,
		"p50_ms": sorted[sorted.size() / 2] / 1000.0,
		"p95_ms": sorted[int(sorted.size() * 0.95)] / 1000.0,
		"p99_ms": sorted[int(sorted.size() * 0.99)] / 1000.0,
		"max_ms": sorted[-1] / 1000.0, "over_16_67": over_budget,
		"draw_calls_median": draw_calls[draw_calls.size() / 2],
		"valid_route": valid, "pass": valid and over_budget == 0,
	}
	print("LARGE ISLAND: ", JSON.stringify(report))
	report["samples_us"] = samples
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT).get_base_dir())
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	game.free()
	quit(0 if report["pass"] else 1)
