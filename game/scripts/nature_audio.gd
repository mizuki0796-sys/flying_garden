extends Node

const AUDIO_DIR := "res://assets/audio/nature/"
const WEATHER_LOOPS := {
	"sun": &"clear_breeze", "cloud": &"cloud_wind", "rain": &"rain",
	"snow": &"snow", "storm": &"storm_rain", "cyclone": &"cyclone",
}
const LEVELS := {
	&"clear_breeze": 0.46, &"cloud_wind": 0.49, &"rain": 0.62,
	&"snow": 0.44, &"storm_rain": 0.72, &"cyclone": 0.72, &"flight_wind": 0.55,
}
const WEATHER_FADE := 3.0
const WIND_FADE := 0.8
const FULL_WIND_SPEED := 55.0
const THUNDER_DELAY := 1.35

var players: Dictionary[StringName, AudioStreamPlayer] = {}
var weather_loop: StringName = &""
var thunder_wait := -1.0

func _ready() -> void:
	# Load and create the small ambience set before travel can trigger it.
	for cue: StringName in LEVELS: _player(cue)
	_player(&"thunder")
	_player(&"rain_drops")

func _player(cue: StringName) -> AudioStreamPlayer:
	if not players.has(cue):
		var player := AudioStreamPlayer.new()
		player.stream = load(AUDIO_DIR + String(cue) + ".ogg")
		player.volume_linear = 0.0
		add_child(player)
		players[cue] = player
	return players[cue]

func _blend(cue: StringName, target: float, step: float) -> void:
	if target == 0.0 and not players.has(cue): return
	var player := _player(cue)
	if not player.playing:
		if target == 0.0: return
		player.volume_linear = 0.0
		player.play()
	var gain := move_toward(player.volume_linear, target, step)
	player.volume_linear = gain
	if gain == 0.0 and target == 0.0: player.stop()

func _one_shot(cue: StringName, gain: float) -> void:
	var player := _player(cue)
	player.volume_linear = gain
	player.play()

func lightning_flash() -> void:
	thunder_wait = THUNDER_DELAY

func update_ambience(delta: float, weather: String, speed: float) -> void:
	var next_loop: StringName = WEATHER_LOOPS.get(weather, &"clear_breeze")
	if next_loop != weather_loop:
		if next_loop == &"rain" or weather_loop == &"rain":
			var drops := _player(&"rain_drops")
			if not drops.playing: _one_shot(&"rain_drops", 0.60 if next_loop == &"rain" else 0.38)
		weather_loop = next_loop

	var wind := clampf(speed / FULL_WIND_SPEED, 0.0, 1.0)
	if weather in ["storm", "cyclone"]: wind *= 0.55
	for cue: StringName in LEVELS:
		var level: float = LEVELS[cue]
		if cue == &"flight_wind":
			_blend(cue, level * wind, level * delta / WIND_FADE)
		else:
			_blend(cue, level if cue == weather_loop else 0.0, level * delta / WEATHER_FADE)

	if weather != "storm":
		thunder_wait = -1.0
	elif thunder_wait >= 0.0:
		thunder_wait -= delta
		if thunder_wait <= 0.0:
			thunder_wait = -1.0
			_one_shot(&"thunder", 0.76)

func reset() -> void:
	for player in players.values(): player.stop()
	weather_loop = &""
	thunder_wait = -1.0
