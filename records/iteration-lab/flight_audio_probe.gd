extends SceneTree

class Probe extends "res://scripts/interaction_audio.gd":
	var played: Array[StringName] = []
	func play_cue(cue: StringName) -> void:
		played.append(cue)
	func set_loop(cue: StringName, active: bool) -> void:
		loop_active[cue] = active

var failures := 0
var checks := 0
func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(what)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	var audio := Probe.new()
	game.sfx.free()
	game.sfx = audio
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game._start_demo()
	game.coins = 500
	game.development.materials = {"wood": 100, "stone": 100, "ore": 100, "magma": 2}
	game.development.research("engine")
	game.development.build(Vector2i(0, -2), "power")
	game.development.research("hook")
	game.development.build(Vector2i(2, 0), "grapple")
	game._apply_movement(0.02, Vector2.RIGHT, true)
	check(audio.loop_active.get(&"engine_loop", false), "Real thrust starts engine")
	game._apply_movement(0.02, Vector2.ZERO, false)
	check(not audio.loop_active[&"engine_loop"], "Releasing thrust stops engine")
	game.island_velocity = Vector2.RIGHT * 18
	game._emergency_stop()
	check(audio.played.back() == &"brake", "Emergency stop sounds only upon successful braking")
	game.energy = 200
	var target: Dictionary = {}
	for candidate in game.targets:
		if candidate.pos.distance_to(game.world_origin + Vector2(450, -100)) < 1.0:
			target = candidate
	game._fire_hook(target.pos)
	check(audio.played.back() == &"hook_launch", "Hook launch")
	for i in 100:
		game._update_hook(0.04)
		if game.hooked_target >= 0: break
	check(audio.played.back() == &"hook_hit" and game.hooked_target >= 0, "Hook locks onto starter island")
	game._update_hook(0.04)
	check(audio.loop_active.get(&"winch_loop", false), "Loaded winch starts")
	game.energy = 0
	game._update_hook(0.04)
	check(not audio.loop_active.get(&"winch_loop", false), "Winch pauses without enough energy")
	game.energy = 200
	game._update_hook(0.04)
	check(audio.loop_active.get(&"winch_loop", false), "Replenishment resumes winch")
	for i in 1000:
		game._update_hook(0.04)
		if game.hook_state == game.HOOK_FIXING: break
	check(not audio.loop_active.get(&"winch_loop", false) and game.hook_state == game.HOOK_FIXING, "Fixing stops loaded winch")
	game._update_hook(5.0)
	check(audio.played.back() == &"merge", "Merge confirms once fixed")
	game.targets = []
	game._fire_hook(game._hook_origin() + Vector2.DOWN * 1500)
	for i in 64: game._update_hook(0.1)
	check(audio.played.count(&"hook_miss") == 1 and game.hook_state == game.HOOK_READY, "Empty hook gives one miss")
	game.last_contact_msec.clear()
	game.sound_contact(5.0, false)
	game.sound_contact(5.0, false)
	check(audio.played.count(&"bump") == 1, "Repeated light physical contact stays quiet")
	game.sound_contact(80.0, true)
	check(audio.played.back() == &"impact", "Damaging impact sounds")
	print("FLIGHT SOUND PROBE: %d checks, %d failures" % [checks, failures])
	game.free()
	quit(1 if failures else 0)
