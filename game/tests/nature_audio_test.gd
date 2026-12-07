extends SceneTree

var failed := false
var game
var ambience

func _init() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func enter_weather(kind: String) -> void:
	game.zones = [game.WeatherSystem.region("test", kind, game.island_pos, 200.0, Vector2.ZERO, 90.0)]
	game._update_zones(0.0)

func playing(cue: StringName) -> bool:
	return ambience.players.has(cue) and ambience.players[cue].playing

func run() -> void:
	game = load("res://main.tscn").instantiate()
	game.sfx.playback_enabled = true
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	ambience = game.nature_audio
	game._physics_process(0.1)
	check(ambience.players.size() == 9, "Ambience is prepared before travel")
	for cue in ambience.players:
		check(not playing(cue), "Title screen stays quiet: " + String(cue))
	game._start_demo()
	game.weather_refresh = 90.0
	enter_weather("sun")
	game._physics_process(0.1)
	game._update_island_audio(3.0)
	check(playing(&"clear_breeze"), "Sun on the island starts the breeze")

	enter_weather("rain")
	game._update_island_audio(0.3)
	check(playing(&"clear_breeze") and playing(&"rain"), "The two weather beds overlap during a transition")
	check(playing(&"rain_drops"), "Separate close drops sound when entering rain")
	game._update_island_audio(4.0)
	check(not playing(&"clear_breeze") and playing(&"rain"), "The previous weather bed stops after fading")
	game.island_pos += Vector2(250.0, 0.0)
	game._update_zones(0.0)
	game._update_island_audio(4.0)
	check(playing(&"clear_breeze") and not playing(&"rain"), "Crossing the rain boundary restores clear air")

	for pair in [["cloud", &"cloud_wind"], ["snow", &"snow"], ["cyclone", &"cyclone"]]:
		enter_weather(pair[0])
		game._update_island_audio(4.0)
		check(playing(pair[1]), "Weather bed plays for " + str(pair[0]))

	enter_weather("cloud")
	game.island_velocity = Vector2.RIGHT * 12.0
	game.island_pos += game.island_velocity
	game._update_island_audio(1.0)
	check(playing(&"flight_wind"), "Coasting without input produces travel wind")
	var slow_gain: float = ambience.players[&"flight_wind"].volume_linear
	game.island_velocity = Vector2.RIGHT * 55.0
	game.island_pos += game.island_velocity
	game._update_island_audio(1.0)
	check(ambience.players[&"flight_wind"].volume_linear > slow_gain, "Faster travel raises the wind")
	game._update_island_audio(1.0)
	check(not playing(&"flight_wind"), "Travel wind falls silent when the island no longer advances")

	game.lightning_next = 8.0
	enter_weather("storm")
	game._update_island_audio(4.0)
	check(playing(&"storm_rain") and not playing(&"thunder"), "Entering a storm starts only its rain")
	game.lightning_next = 0.05
	game._update_zones(0.1)
	game._update_island_audio(0.1)
	check(game.lightning_left > 0.0 and not playing(&"thunder"), "The visible flash precedes thunder")
	enter_weather("sun")
	game._update_island_audio(2.0)
	check(not playing(&"thunder"), "Leaving the storm cancels pending thunder")
	game.lightning_next = 0.05
	enter_weather("storm")
	game._update_zones(0.1)
	game._update_island_audio(2.0)
	check(playing(&"thunder"), "Remaining in the storm produces delayed thunder")
	for cue in ambience.players:
		var stream := ambience.players[cue].stream as AudioStreamOggVorbis
		var should_loop: bool = cue not in [&"thunder", &"rain_drops"]
		check(stream != null and stream.loop == should_loop, "Correct import and loop setting for " + String(cue))

	game.end_game()
	for cue in ambience.players:
		check(not playing(cue), "Game over stops " + String(cue))
	game.free()
	await create_timer(0.25).timeout
	print("NATURE AUDIO: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
