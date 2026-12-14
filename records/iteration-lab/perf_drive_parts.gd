extends SceneTree

class TestWall extends "res://scripts/ring_wall.gd":
	var omit_drawing := false
	func draw_world() -> void:
		if not omit_drawing: super.draw_world()
	func draw_shadow(shake: Vector2) -> void:
		if not omit_drawing: super.draw_shadow(shake)

class TestGame extends "F:/the FIRST/flying_garden/.codex_tmp/perf_diag_fixture.gd":
	var measuring := false
	var omit_islands := false
	var times := {}
	func _draw() -> void:
		var start := Time.get_ticks_usec()
		super._draw()
		if measuring: times["_draw"].append(Time.get_ticks_usec()-start)

	func _draw_islands() -> void:
		if omit_islands: return
		var start := Time.get_ticks_usec()
		super._draw_islands()
		if measuring: times["_draw_islands"].append(Time.get_ticks_usec()-start)

	func _draw_depth_layers(layers: Dictionary) -> void:
		var start := Time.get_ticks_usec()
		super._draw_depth_layers(layers)
		if measuring: times["_draw_depth_layers"].append(Time.get_ticks_usec()-start)

	func _draw_weather_effects() -> void:
		var start := Time.get_ticks_usec()
		super._draw_weather_effects()
		if measuring: times["_draw_weather_effects"].append(Time.get_ticks_usec()-start)

	func _physics_process(delta: float) -> void:
		var start := Time.get_ticks_usec()
		super._physics_process(delta)
		if measuring: times["_physics_process"].append(Time.get_ticks_usec()-start)

	func _apply_movement(delta: float, direction: Vector2, wants_thrust: bool) -> void:
		var start := Time.get_ticks_usec()
		super._apply_movement(delta, direction, wants_thrust)
		if measuring: times["_apply_movement"].append(Time.get_ticks_usec()-start)

	func _check_collisions() -> void:
		var start := Time.get_ticks_usec()
		super._check_collisions()
		if measuring: times["_check_collisions"].append(Time.get_ticks_usec()-start)

	func _update_zones(delta: float) -> void:
		var start := Time.get_ticks_usec()
		super._update_zones(delta)
		if measuring: times["_update_zones"].append(Time.get_ticks_usec()-start)

	func _update_island_audio(delta: float) -> void:
		var start := Time.get_ticks_usec()
		super._update_island_audio(delta)
		if measuring: times["_update_island_audio"].append(Time.get_ticks_usec()-start)

	func _process(delta: float) -> void:
		var start := Time.get_ticks_usec()
		super._process(delta)
		if measuring: times["_process"].append(Time.get_ticks_usec()-start)

	func _update_world_stream() -> void:
		var start := Time.get_ticks_usec()
		super._update_world_stream()
		if measuring: times["_update_world_stream"].append(Time.get_ticks_usec()-start)

	func _update_hud() -> void:
		var start := Time.get_ticks_usec()
		super._update_hud()
		if measuring: times["_update_hud"].append(Time.get_ticks_usec()-start)

	func _queue_player_decor(layers: Dictionary, damaged_farm_markers: PackedVector2Array) -> void:
		var start := Time.get_ticks_usec()
		super._queue_player_decor(layers, damaged_farm_markers)
		if measuring: times["_queue_player_decor"].append(Time.get_ticks_usec()-start)

	func _draw_sky(with_wall_shadow := false, shake := Vector2.ZERO) -> void:
		var start := Time.get_ticks_usec()
		super._draw_sky(with_wall_shadow, shake)
		if measuring: times["_draw_sky"].append(Time.get_ticks_usec()-start)

var cases := ["drive_base","drive_ground","drive_single","drive_base","drive_close","drive_closeground"]
var results := []

func _init() -> void:
	call_deferred("run")

func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	root.size = Vector2i(1152,648)
	print("ENV ",[RenderingServer.get_video_adapter_name(), OS.get_processor_name(), DisplayServer.get_name(), root.size, Engine.physics_ticks_per_second])
	if DisplayServer.get_name() == "headless": quit(2); return
	for label in cases:
		await trial(label)
	var out := FileAccess.open(ProjectSettings.globalize_path("res://../.codex_tmp/perf-drive-parts.json"),FileAccess.WRITE)
	out.store_string(JSON.stringify(results))
	out.close()
	quit()

func stats(series: Array) -> Array:
	if series.is_empty(): return []
	var sorted := series.duplicate()
	sorted.sort()
	return [series.size(),snappedf(float(sorted[int(series.size()*0.50)])/1000.0,0.001),snappedf(float(sorted[int(series.size()*0.95)])/1000.0,0.001),snappedf(float(sorted[int(series.size()*0.99)])/1000.0,0.001),snappedf(float(sorted[-1])/1000.0,0.001)]

func trial(label: String) -> void:
	seed(12345)
	var g := TestGame.new()
	g.experiment = "ground" if label.ends_with("ground") else label.split("_")[1]
	root.add_child(g)
	g._start_demo()
	g.wall.dispose()
	g.wall = TestWall.new(g)
	g.wall.omit_drawing = label.ends_with("skip_wall")
	g.omit_islands = label.ends_with("skip_islands")
	var drive := label.begins_with("drive")
	if label.begins_with("large"):
		g.configure(100)
	if drive:
		g.island_tiles[0].facility = "power"
		g.development.sync()
		Input.action_press("move_right")
		if "close" in label: g._adjust_zoom(8.0)
	if label == "rain_to_storm":
		g.weather_refresh = 9999.0
		g.zones = [g.WeatherSystem.region("wet", "rain", g.island_pos, 2000.0, Vector2.ZERO, 90.0)]
		g._update_zones(0.0)
	for name in ["_draw","_draw_islands","_draw_depth_layers","_draw_weather_effects","_physics_process","_apply_movement","_check_collisions","_update_zones","_update_island_audio","_process","_update_world_stream","_update_hud","_queue_player_decor","_draw_sky"]:
		g.times[name] = []
	var start := Time.get_ticks_usec()
	while Time.get_ticks_usec()-start < 1000000:
		await RenderingServer.frame_post_draw
	var pos := g.island_pos
	g.measuring = true
	start = Time.get_ticks_usec()
	var last := start
	var intervals := []
	var draw_calls := []
	var transitioned := false
	while last-start < 3200000:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		intervals.append(now-last)
		draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		last = now
		if label == "rain_to_storm" and not transitioned and last-start > 1000000:
			g.zones = [g.WeatherSystem.region("storm", "storm", g.island_pos, 2000.0, Vector2.ZERO, 90.0)]
			g.lightning_next = 0.5
			g._update_zones(0.0)
			transitioned = true
	g.measuring = false
	var sums := {}
	for key in g.times: sums[key] = stats(g.times[key])
	draw_calls.sort()
	var result := {"case":label,"frames":stats(intervals),"calls":draw_calls[draw_calls.size()/2],"distance":snappedf(pos.distance_to(g.island_pos),0.1),"tiles":g.island_tiles.size(),"plots":g.plots.size(),"hazards":g.hazards.size(),"camera_zoom":g.camera_zoom,"weather":g._weather_kind(),"wall_surface":g.wall.viewport != null,"shadow_surface":g.wall.shadow_viewport != null,"times":sums,"samples_us":intervals}
	results.append(result)
	print("CASE ",label," frames ",result.frames," calls ",result.calls," distance ",result.distance," terrain ",result.tiles," hazards ",result.hazards," wall ",result.wall_surface,"/",result.shadow_surface," grouped ",sums)
	Input.action_release("move_right")
	g.free()
	await process_frame

