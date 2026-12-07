extends Node

const AUDIO_DIR := "res://assets/audio/"
const IDLE_THEME := preload("res://assets/audio/island_idle_theme.ogg")
const FLIGHT_THEME := preload("res://assets/audio/island_flight_theme.ogg")
const FLIGHT_MUSIC_DELAY := 10.0
const IDLE_MUSIC_DELAY := 15.0
const IDLE_REPEAT_DELAY := 10.0
const MAX_VOICES := 8
const COOLDOWN_MS := {&"denied": 280, &"bump": 280, &"impact": 160}
const LOOP_VOLUME_DB := {&"engine_loop": -9.0, &"winch_loop": -7.0}

var playback_enabled := DisplayServer.get_name() != "headless"
var streams: Dictionary[StringName, AudioStreamWAV] = {}
var voices: Array[AudioStreamPlayer] = []
var last_played: Dictionary[StringName, int] = {}
var loops: Dictionary[StringName, AudioStreamPlayer] = {}
var loop_fades: Dictionary[StringName, Tween] = {}
var loop_active: Dictionary[StringName, bool] = {}
var music_player: AudioStreamPlayer
var pending_theme: AudioStream
var music_wait_left := 0.0
var music_fade: Tween
var panel: StringName = &""
var action_since_panel_check := false

func _stream(cue: StringName) -> AudioStreamWAV:
	if not streams.has(cue):
		var sample := load(AUDIO_DIR + String(cue) + ".wav") as AudioStreamWAV
		if sample == null: return null
		streams[cue] = sample
	return streams[cue]

func _player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	add_child(player)
	return player

func play_cue(cue: StringName) -> void:
	if not playback_enabled: return
	if cue not in [&"warning", &"impact", &"bump", &"hook_hit", &"hook_miss", &"merge"]:
		action_since_panel_check = true
	if COOLDOWN_MS.has(cue):
		var now := Time.get_ticks_msec()
		if last_played.has(cue) and now - last_played[cue] < COOLDOWN_MS[cue]: return
		last_played[cue] = now
	var stream := _stream(cue)
	if stream == null: return
	var voice: AudioStreamPlayer
	for player in voices:
		if not player.playing:
			voice = player
			break
	if voice == null:
		voice = voices.front() if voices.size() >= MAX_VOICES else _player()
	# Oldest first, so rapid input never interrupts the newest result.
	voices.erase(voice)
	voices.append(voice)
	voice.stream = stream
	voice.volume_db = -2.0
	voice.play()

func set_loop(cue: StringName, active: bool) -> void:
	if not playback_enabled: return
	if loop_active.get(cue, false) == active: return
	if not loops.has(cue):
		var sample := _stream(cue)
		if sample == null: return
		loops[cue] = _player()
		loops[cue].stream = sample
	loop_active[cue] = active
	var player := loops[cue]
	if loop_fades.has(cue): loop_fades[cue].kill()
	if active and not player.playing:
		player.volume_db = -60.0
		player.play()
	var fade := create_tween()
	loop_fades[cue] = fade
	fade.tween_property(player, "volume_db", LOOP_VOLUME_DB[cue] if active else -60.0, 0.12)
	if not active: fade.tween_callback(player.stop)

func update_music(delta: float, theme: AudioStream) -> void:
	if not playback_enabled: return
	if pending_theme != theme:
		reset_music()
		pending_theme = theme
		if theme != null:
			music_wait_left = IDLE_MUSIC_DELAY if theme == IDLE_THEME else FLIGHT_MUSIC_DELAY
	if music_wait_left <= 0.0: return
	music_wait_left = maxf(0.0, music_wait_left - delta)
	if not is_zero_approx(music_wait_left): return
	music_wait_left = 0.0
	if music_player == null:
		music_player = _player()
		music_player.finished.connect(_on_music_finished)
	if music_fade != null: music_fade.kill()
	music_player.stream = theme
	music_player.volume_db = -6.0
	music_player.play()

func _on_music_finished() -> void:
	if pending_theme == IDLE_THEME and music_player.stream == IDLE_THEME and music_wait_left == 0.0:
		music_wait_left = IDLE_REPEAT_DELAY

func reset_music() -> void:
	if music_player != null and music_player.playing and (music_fade == null or not music_fade.is_running()):
		music_fade = create_tween()
		music_fade.tween_property(music_player, "volume_db", -60.0, 2.0)
		music_fade.tween_callback(music_player.stop)
	pending_theme = null
	music_wait_left = 0.0

func quiet_loops() -> void:
	for cue in loops: set_loop(cue, false)

func update_panel(current: StringName) -> void:
	if current != panel and not action_since_panel_check:
		play_cue(&"panel_close" if current == &"" else &"panel_open")
	panel = current
	action_since_panel_check = false

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var control := get_viewport().gui_get_hovered_control()
		while control != null:
			if control is BaseButton:
				if control.disabled and control.get_global_rect().has_point(event.position):
					play_cue(&"denied")
				return
			control = control.get_parent_control()
