extends SceneTree
const Tiles = preload("res://scripts/island_tiles.gd")
const Physics = preload("res://scripts/island_physics.gd")
var failures := 0
var checks := 0
var game
func _init() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(label)
func island(x: float) -> Dictionary:
	return {"pos": Vector2(x, 0), "active": true, "tethered": false, "biome": 0, "velocity": Vector2.ZERO, "tiles": [{"cell": Vector2i.ZERO, "kind": "grass", "facility": "", "hp": 100.0}]}
func clear_pairs(bodies: Array) -> bool:
	for i in range(bodies.size()):
		for j in range(i + 1, bodies.size()):
			if not Tiles.contact(bodies[i].tiles, bodies[i].pos - Tiles.bounds(bodies[i].tiles).get_center(), bodies[j].tiles, bodies[j].pos - Tiles.bounds(bodies[j].tiles).get_center()).is_empty(): return false
	return true
func run() -> void:
	for count in [3, 6]:
		var bodies: Array = []
		for i in range(count): bodies.append(island(i * 75.0))
		Physics.move_wild(bodies, 0.0, 0.15)
		check(clear_pairs(bodies), "Stationary overlapping chain separates: %d" % count)
		for body in bodies: check(body.tiles[0].hp == 100.0, "Position correction does not cause damage")
		bodies[0].velocity = Vector2(100, 0)
		for step in range(120):
			Physics.move_wild(bodies, 1.0 / 60.0, 0.15)
			check(clear_pairs(bodies), "Moving chain remains separated")
	for start in [0.0, 600.0, 3600.0]:
		var strength := 0.12
		var previous := Tiles.tree_wind_bend(start, 0.7, strength)
		for step in range(1, 241):
			strength = move_toward(strength, 1.6 if step < 121 else 0.12, 0.7 / 60.0)
			var value := Tiles.tree_wind_bend(start + step / 60.0, 0.7, strength)
			check(absf(value - previous) < 0.07, "Weather transition has bounded tree movement even after long play")
			previous = value
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_demo()
	game.set_process(false)
	game.set_physics_process(false)
	game.wall.enabled = false
	var dev = game.development
	var ship = game.explorer
	game.coins = 1000000
	dev.materials = {"wood": 10000, "stone": 10000, "ore": 10000, "magma": 10000}
	dev.tech.harbor = 1
	dev.tech.exploration = 3
	check(dev.build(Vector2i(2, 0), "harbor") and ship.construct(), "Build harbor and ship")
	var port: Dictionary = ship.harbor()
	port.hp = 50.0
	var menu = dev.tile_menu
	check(menu.open_at(port.cell) and menu.buttons.has("repair"), "Damaged harbor exposes repair button")
	var cost: Dictionary = dev.repair_cost(port.cell)
	var coins: int = game.coins
	check(menu.activate("repair") and port.hp == dev.Rules.tile_max_hp(port), "Actual menu repairs harbor")
	check(game.coins == coins - cost.coins, "Harbor repair charges existing cost")
	port.hp = 50.0
	game.coins = 0
	menu.open_at(port.cell)
	check(not menu.activate("repair") and port.hp == 50.0, "Insufficient resources cannot repair harbor")
	menu.close()
	game.coins = 1000000
	dev.repair(port.cell)
	var terrain := island(1000.0)
	terrain.tiles[0].kind = "rock"
	game.hazards = [terrain]
	ship.charge = 500.0
	ship.state = "manual"
	ship.velocity = Vector2.ZERO
	ship.position = Vector2(896, 0)
	ship.manual_move(0.0, Vector2.ZERO)
	check(ship.can_dock() and is_equal_approx(ship.clearance(terrain), 24.0), "Manual ship can dock with 24px clearance")
	check(ship.dock_island() and ship.mine_once() and ship.load_weight() > 0, "Mining actually works at increased range")
	terrain.tiles[0].kind = "rock"
	terrain.tiles[0].depleted = false
	ship.state = "manual"
	ship.position = Vector2(895, 0)
	ship.manual_move(0.0, Vector2.ZERO)
	check(not ship.can_dock(), "Cannot dock outside 24px range")
	ship.position = Vector2(896, 0)
	ship.velocity = Vector2(30, 0)
	ship.approach_mining_range()
	check(not ship.can_dock(), "Must slow down before mining")
	game.island_tiles = island(0).tiles
	game._refresh_island_shape()
	game.island_pos = Vector2.ZERO
	game.island_velocity = Vector2.ZERO
	game.hazards = [island(75), island(150)]
	game._check_collisions()
	var player := island(game.island_pos.x)
	check(clear_pairs([player] + game.hazards), "Player and wild islands resolve as one chain")
	print("INTERACTION FIXES: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
