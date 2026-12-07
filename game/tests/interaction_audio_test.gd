extends SceneTree

var failed := false
var game

func _init() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func latest() -> String:
	if game.sfx.voices.is_empty(): return ""
	return game.sfx.voices.back().stream.resource_path.get_file().get_basename()

func run() -> void:
	game = load("res://main.tscn").instantiate()
	game.sfx.playback_enabled = true
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game._update_island_audio(31.0)
	check(game.sfx.music_player == null, "The title screen does not start the island theme")
	game._start_demo()
	game._select_crop_tool(game.CROP_RICE)
	check(latest() == "tool", "Picking a different tool has feedback")
	var count: int = game.sfx.voices.size()
	game._select_crop_tool(game.CROP_RICE)
	check(game.sfx.voices.size() == count, "Re-selecting the same crop stays quiet")
	game._process(0.0)

	var menu = game.development.tile_menu
	menu.open_at(game.plots[0].cell)
	game._process(0.0)
	check(latest() == "panel_open", "Opening the tile menu plays the panel cue")
	var previous_voices: Array = game.sfx.voices.duplicate()
	check(menu.activate("plant_tomato"), "Plant a tomato from the right-click menu")
	game._process(0.0)
	check(latest() == "sow", "Planting plays soil, including when its menu closes")
	check(game.sfx.voices.size() == previous_voices.size() + 1, "Planting from a menu produces one cue")
	game.plots[0].state = 2
	check(game._work_plot(0, game.CROP_RICE), "Harvest the ripe tomato")
	check(latest() == "harvest_tomato", "Harvest follows the actual crop")
	previous_voices = game.sfx.voices.duplicate()
	game._work_plot(0, game.CROP_RICE, true)
	game.plots[0].state = 2
	game._work_plot(0, game.CROP_RICE, true)
	check(game.sfx.voices == previous_voices, "Automatic sowing and harvesting stay quiet")

	game.sfx.play_cue(&"denied")
	previous_voices = game.sfx.voices.duplicate()
	game.sfx.play_cue(&"denied")
	check(latest() == "denied" and game.sfx.voices == previous_voices, "Repeated rejected commands are rate-limited")
	for cue: StringName in [&"engine_loop", &"winch_loop"]:
		game.sfx.set_loop(cue, true)
		game.sfx.set_loop(cue, true)
		var stream: AudioStreamWAV = game.sfx.loops[cue].stream
		check(game.sfx.loops[cue].playing and stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.loop_end > 0, "Loop plays: " + cue)
	check(game.sfx.loops.size() == 2, "Repeated physics updates reuse loop players")
	game.navigation_view.toggle_map()
	game._physics_process(0.0)
	await create_timer(0.25).timeout
	for player in game.sfx.loops.values():
		check(not player.playing, "Opening the map fades out active machinery")
	game._update_island_audio(14.0)
	check(game.sfx.music_player == null, "A short stop stays quiet")
	game.island_pos += Vector2.RIGHT
	game._update_island_audio(1.0)
	check(game.sfx.pending_theme == null, "A displacement resets the wait even at zero velocity")
	game.island_velocity = Vector2.RIGHT
	game._update_island_audio(31.0)
	check(game.sfx.music_player == null, "A moving island paused by the map cannot start the theme")
	game.island_velocity = Vector2.ZERO
	game._update_island_audio(14.0)
	check(game.sfx.music_player == null, "The idle theme waits the full 15 seconds")
	game._update_island_audio(1.0)
	var theme: AudioStreamPlayer = game.sfx.music_player
	check(theme != null and theme.playing and not theme.stream.loop and absf(theme.stream.get_length() - 69.0) < 0.1, "A parked island plays the full fourth arrangement")
	if theme != null:
		for replay in 2:
			theme.seek(theme.stream.get_length() - 0.2)
			await create_timer(0.7).timeout
			game._update_island_audio(9.0)
			check(not theme.playing, "The idle theme leaves a gap after each natural ending")
			game._update_island_audio(1.0)
			check(theme.playing and theme.get_playback_position() < 1.0, "After 10 seconds the idle theme restarts from the beginning")
		theme.seek(theme.stream.get_length() - 0.2)
		await create_timer(0.7).timeout
		game._update_island_audio(9.0)
		game.navigation_view.toggle_map()
		game.island_velocity = Vector2(8.0, 0.0)
		game._update_island_audio(0.1)
		game.island_velocity = Vector2.ZERO
		game._update_island_audio(14.0)
		check(not theme.playing, "Movement cancels a pending idle replay")
		game._update_island_audio(1.0)
		check(theme.playing, "A fresh stop can start the theme again")
		game.island_velocity = Vector2(3.0, 0.0)
		game._update_island_audio(0.1)
		await create_timer(2.2).timeout
		check(not theme.playing, "The theme fades out when the island moves")
		game.island_tiles[0].facility = "power"
		game.weather_refresh = 90.0
		game.zones.clear()
		game.current_weather = -1
		Input.action_press("move_right")
		game._physics_process(1.0 / 60.0)
		game._physics_process(1.0 / 60.0)
		check(game.sfx.pending_theme == game.sfx.FLIGHT_THEME, "Actual island travel selects the flight theme")
		for tick in 99: game._physics_process(0.1)
		check(not theme.playing, "Short flights stay quiet")
		game._physics_process(0.1)
		Input.action_release("move_right")
		check(theme.playing and theme.stream == game.sfx.FLIGHT_THEME and absf(theme.stream.get_length() - 72.0) < 0.1, "Long flights play the 72-second Shunfeng track")
		for kind in ["storm", "snow", "cyclone"]:
			game.zones = [{"kind": kind}]
			game.current_weather = 0
			game.island_pos += Vector2.RIGHT
			game._update_island_audio(31.0)
			check(game.sfx.pending_theme == null, "Extreme weather suppresses flight music: " + kind)
			game.island_velocity = Vector2.ZERO
			game._update_island_audio(31.0)
			check(game.sfx.pending_theme == null, "Extreme weather suppresses parked music: " + kind)
			game.island_velocity = Vector2.RIGHT
		await create_timer(2.2).timeout
		check(not theme.playing, "Flight music fades when extreme weather begins")
		game.zones[0].kind = "rain"
		game.island_pos += Vector2.RIGHT
		game._update_island_audio(9.0)
		check(not theme.playing, "Leaving extreme weather starts a fresh wait")
		game.island_pos += Vector2.RIGHT
		game._update_island_audio(1.0)
		check(theme.playing and theme.stream == game.sfx.FLIGHT_THEME, "Ordinary rain permits the flight theme")
		theme.seek(theme.stream.get_length() - 0.2)
		await create_timer(0.7).timeout
		game.island_pos += Vector2.RIGHT
		game._update_island_audio(31.0)
		check(not theme.playing, "The flight theme plays once per continuous flight")
	for i in 20: game.sfx.play_cue(&"tool")
	check(game.sfx.voices.size() <= game.sfx.MAX_VOICES, "Rapid input has a bounded voice count")
	game.free()
	await create_timer(0.6).timeout
	print("INTERACTION AUDIO: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
