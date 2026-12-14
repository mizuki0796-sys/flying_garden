extends SceneTree

var cases := ["wide","close"]
var fixture := "F:/the FIRST/flying_garden/.codex_tmp/perf200-physics-timing.gd"
var variant := "speed-cold"
var warm_audio := false
var experiment := "single"
var seconds := 10.0
var results := []
var window_size := Vector2i(1152,648)
var frame_end_limit := 0
var serial := 0

func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("fixture="): fixture=arg.trim_prefix("fixture=")
		if arg.begins_with("variant="): variant=arg.trim_prefix("variant=")
		if arg.begins_with("experiment="): experiment=arg.trim_prefix("experiment=")
		if arg.begins_with("seconds="): seconds=float(arg.trim_prefix("seconds="))
		if arg.begins_with("cases="): cases=Array(arg.trim_prefix("cases=").split(","))
		if arg=="warm_audio": warm_audio=true
		if arg=="1080p": window_size=Vector2i(1920,1080)
	call_deferred("run")

func run() -> void:
	if DisplayServer.get_name()=="headless": quit(4); return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = window_size
	Engine.max_fps=0
	print("HARDWARE ",[RenderingServer.get_video_adapter_name(),OS.get_processor_name(),DisplayServer.screen_get_refresh_rate(),root.size])
	for label in cases:
		await measure(label)
	quit()

func free_lane(g) -> void:
	var run_length: float = g._max_speed() * (seconds+3.) + 100.
	for y in [576,960,1536,1920,2240]:
		for x in [-1346,-1986,-706,567,1207]:
			g.island_pos=g.world_origin+Vector2(x,y)
			g._update_world_stream()
			var own := Rect2(g.island_pos+g.island_bounds.position,g.island_bounds.size)
			var ahead := own.expand(own.end+Vector2(run_length,0)).grow(10.)
			var occupied := false
			for h in g.hazards:
				var b: Rect2 = g.IslandTiles.bounds(h.tiles)
				if h.active and ahead.intersects(Rect2(h.pos-b.size/2,b.size)): occupied=true; break
			if not occupied:
				print("LANE ",g.island_pos," length ",run_length)
				return
	push_error("No collision-free lane")

func measure(label: String) -> void:
	seed(12345)
	var g = load(fixture).new()
	root.add_child(g)
	var old_audio = g.nature_audio
	g.remove_child(old_audio)
	old_audio.free()
	g.nature_audio=load("F:/the FIRST/flying_garden/.codex_tmp/perf200-audio-probe.gd").new()
	g.add_child(g.nature_audio)
	if warm_audio: g.nature_audio.warm()
	g._start_demo()
	g.configure(200)
	if "experiment" in g: g.experiment = experiment
	for tile in g.island_tiles:
		if tile.facility=="power": tile.level=6
		if tile.facility=="water":
			tile.level=10
			tile.core=true
	g.development.tech.storage=10
	g.movement_settings=g.movement_settings.duplicate()
	g.movement_settings.base_thrust *= 3.0
	g.development.sync()
	g.energy=g.energy_capacity
	free_lane(g)
	g.camera_world=g.island_pos+g._island_visual_bounds().get_center()
	g.camera_zoom=g._default_player_zoom() if label=="wide" else 2.
	g.camera_zoom_target=g.camera_zoom
	g.island_velocity=Vector2.RIGHT*g._max_speed()*.83
	Input.action_press("move_right")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	var warm := Time.get_ticks_usec()
	while Time.get_ticks_usec()-warm<1600000:
		await RenderingServer.frame_post_draw
	var start_pos: Vector2=g.island_pos
	var last := Time.get_ticks_usec()
	var start := last
	var raw := PackedInt32Array()
	var dc := []
	var count16 := 0
	var count8 := 0
	var count25 := 0
	var count33 := 0
	var stages := []
	var lastsector: Vector2i=g.active_sector
	var crosses := []
	while (last-start) < seconds*1000000:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var us := now-last
		raw.append(us)
		if us>1000000./60.: count16+=1
		if us>1000000./120.: count8+=1
		if us>25000: count25+=1
		if us>33333: count33+=1
		if g.active_sector!=lastsector:
			crosses.append([raw.size(),us])
			lastsector=g.active_sector
		if raw.size()>1:
			stages.append([us,g.draw_us,g.physic_us,g.proc_us,g.island_us,g.move_us,g.hud_us,g.worldstream_us,g.weather_us,RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()),RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()),DisplayServer.window_is_focused(),DisplayServer.window_get_vsync_mode(),g.parts.duplicate(),g._weather_kind(),g.nature_audio.cold_events.duplicate()])
		g.nature_audio.cold_events.clear()
		g.parts.clear()
		g.draw_us=0
		g.physic_us=0
		g.proc_us=0
		g.island_us=0
		g.move_us=0
		g.hud_us=0
		g.worldstream_us=0
		g.weather_us=0
		last=now
		dc.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var sorted:=raw.duplicate()
	sorted.sort()
	dc.sort()
	var r := {"variant":variant,"view":label,"zoom":g.camera_zoom,"tiles":g.island_tiles.size(),"farms":g.plots.size(),"speed_limit":g._max_speed(),"distance":g.island_pos.distance_to(start_pos),"frames":raw.size(),"start_pos":str(start_pos),"final_energy":g.energy,"draw_calls":dc[dc.size()/2],"p50_ms":sorted[sorted.size()/2]/1000.,"p95_ms":sorted[int(.95*sorted.size())]/1000.,"p99_ms":sorted[int(.99*sorted.size())]/1000.,"max_ms":sorted[-1]/1000.,"over_16_67":count16,"over_8_33":count8,"over_25":count25,"over_33":count33,"crosses":crosses,"size":str(root.size)}
	print("SAMPLE ",JSON.stringify(r))
	r["samples_us"]=raw
	r["timings"]=stages
	results.append(r)
	var f:=FileAccess.open(ProjectSettings.globalize_path("res://../.codex_tmp/perf200-"+variant+".json"),FileAccess.WRITE)
	f.store_string(JSON.stringify(results))
	f.close()
	Input.action_release("move_right")
	g.free()
	await process_frame

