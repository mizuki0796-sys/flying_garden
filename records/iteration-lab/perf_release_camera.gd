extends SceneTree

func _init() -> void:
	call_deferred("run")

func distribution(values: Array) -> Array:
	if values.is_empty(): return []
	var sorted := values.duplicate()
	sorted.sort()
	return [snappedf(float(sorted[sorted.size()/2]), 0.001), snappedf(float(sorted[int(sorted.size()*.95)]),0.001),snappedf(float(sorted[int(sorted.size()*.99)]),0.001),snappedf(float(sorted.back()),0.001)]

func run() -> void:
	print("ADAPTER ", RenderingServer.get_video_adapter_name(), " screen_hz=", DisplayServer.screen_get_refresh_rate()," vsync=",DisplayServer.window_get_vsync_mode()," size=",root.size," physics=",Engine.physics_ticks_per_second)
	var cases := ["wide","close","close","wide","boundary_wide"]
	for label in cases:
		await measure(label)
	quit()

func measure(label: String) -> void:
	seed(12345)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g._start_demo()
	g.island_tiles[0].facility="power"
	g.development.sync()
	var boundary := label == "boundary_wide"
	if boundary:
		g.island_pos += Vector2(540,0)
		g.camera_world += Vector2(540,0)
		g._update_world_stream()
	g._adjust_zoom(8.0 if label == "close" else -8.0)
	Input.action_press("move_right")
	var start := Time.get_ticks_usec()
	while Time.get_ticks_usec()-start<2000000:
		await RenderingServer.frame_post_draw
	var pos: Vector2 = g.island_pos
	var prev: Vector2 = g.camera_world
	var prev_island: Vector2 = g.island_pos
	var sector: Vector2i = g.active_sector
	var last:=Time.get_ticks_usec()
	start=last
	var frames := []
	var gaps := []
	var cross := []
	var repeated := 0
	var repeated_island := 0
	var over_25 := 0
	var next_cross := false
	while last-start<6500000:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var ms := float(now-last)/1000.
		frames.append(ms)
		if ms>25.: over_25+=1
		last=now
		if g.camera_world == prev: repeated+=1
		else: gaps.append(prev.distance_to(g.camera_world)*g.camera_zoom)
		if g.island_pos==prev_island: repeated_island+=1
		prev=g.camera_world
		prev_island=g.island_pos
		if sector!=g.active_sector or next_cross:
			cross.append(ms)
			next_cross=sector!=g.active_sector
		sector=g.active_sector
	print("DRIVE ",JSON.stringify({"view":label,"n":frames.size(),"zoom":g.camera_zoom,"ms":distribution(frames),"over25":over_25,"repeatCamera":repeated,"repeatIsland":repeated_island,"distance":pos.distance_to(g.island_pos),"screenPxPerChange":distribution(gaps),"cross_ms":cross}))
	Input.action_release("move_right")
	g.free()
	await process_frame

