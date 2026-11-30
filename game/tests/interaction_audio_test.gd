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
	for i in 20: game.sfx.play_cue(&"tool")
	check(game.sfx.voices.size() <= game.sfx.MAX_VOICES, "Rapid input has a bounded voice count")
	game.free()
	await create_timer(0.6).timeout
	print("INTERACTION AUDIO: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
