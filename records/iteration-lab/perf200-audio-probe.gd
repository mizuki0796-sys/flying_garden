extends "res://scripts/nature_audio.gd"

var cold_events := []

func _player(cue: StringName) -> AudioStreamPlayer:
	var cold := not players.has(cue)
	var start := Time.get_ticks_usec()
	var result := super._player(cue)
	if cold:
		var took := Time.get_ticks_usec() - start
		cold_events.append([String(cue),took])
		print("AUDIO FIRST ",cue," ",took," us")
	return result

func warm() -> void:
	for cue: StringName in LEVELS: _player(cue)
	_player(&"thunder")
	_player(&"rain_drops")
