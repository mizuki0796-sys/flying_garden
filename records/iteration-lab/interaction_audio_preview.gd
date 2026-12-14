extends SceneTree

var game
var recorder := AudioEffectRecord.new()

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	game.sfx.playback_enabled = true
	root.add_child(game)
	await process_frame
	game._start_demo()
	game.set_physics_process(false)
	game.set_process(false)
	var dev = game.development
	game.coins = 5000
	game.rice_stock = 100
	game.rice_seeds = 3
	dev.materials = {"wood": 200, "stone": 200, "ore": 200, "magma": 5}
	dev.tech.development = 1
	await create_timer(0.45).timeout
	recorder.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(0, recorder)
	recorder.set_recording_active(true)
	await create_timer(0.2).timeout
	var names := ["sow", "harvest_rice", "gather_wood", "gather_rock", "research", "build"]
	for i in range(names.size()):
		var ok := false
		match i:
			0: ok = game._work_plot(0, game.CROP_RICE)
			1:
				game.plots[0].state = 2
				ok = game._work_plot(0, game.CROP_RICE)
			2: ok = dev.gather(Vector2i(-2, -2))
			3: ok = dev.gather(Vector2i(2, -2))
			4: ok = dev.research("engine")
			5: ok = dev.build(Vector2i(0, -2), "power")
		if not ok or game.sfx.voices.back().stream.resource_path.get_file() != names[i] + ".wav":
			push_error("Unexpected interaction " + names[i])
			quit(1)
			return
		print("PREVIEW ", i + 1, " ", names[i])
		await create_timer(0.72).timeout
	recorder.set_recording_active(false)
	var recording := recorder.get_recording()
	var output := ProjectSettings.globalize_path("res://../artifacts/game/interaction-audio-preview.wav")
	if recording == null or recording.get_length() < 4 or recording.save_to_wav(output) != OK:
		push_error("Recording failed")
		quit(2)
		return
	print("PREVIEW_DURATION ", recording.get_length(), " sample rate ", recording.mix_rate)
	quit(0)
