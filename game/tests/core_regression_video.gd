extends SceneTree

const Tiles = preload("res://scripts/island_tiles.gd")
const Physics = preload("res://scripts/island_physics.gd")
const FPS := 15
const OUT := "res://../.codex_tmp/core-video/"
var game
var clip := ""
var frame := 0
var caption := ""
var captions := {}
var camera := Vector2.ZERO
var zoom := 1.5

func _init() -> void: call_deferred("run")

func tile(x: int, y: int, kind: String, facility := "") -> Dictionary:
	return {"cell": Vector2i(x,y), "kind": kind, "facility": facility, "hp": 100.0, "level": 1, "depleted": false}

func terrain(position: Vector2, tiles: Array, index: int) -> Dictionary:
	return {"active": true, "tethered": false, "pos": position, "velocity": Vector2.ZERO, "biome": 1,
		"tiles": tiles, "radius": Tiles.bounds(tiles).size.length() * 0.5, "world_key": Vector2i.ZERO, "world_index": index}

func require(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		quit(1)

func start_clip(name_: String) -> void:
	clip = name_
	frame = 0
	captions.clear()
	require(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + clip)) == OK, "Frame directory")
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_demo()
	game.set_process(false)
	game.set_physics_process(false)
	game.wall.enabled = false
	game.hazards = []
	game.targets = []
	game.zones = []
	game.current_weather = -1
	game.day_minutes = 600
	game.selected_plot = -1
	game.hovered_plot = -1
	game.notice_label.text = ""
	game.development.tech.radar = 3
	camera = game.island_pos
	zoom = 1.5

func shot() -> void:
	if not game.game_over:
		game.animation_time = frame / float(FPS)
		game.camera_world = camera
		game.camera_zoom = zoom
		game._update_hud()
		game.development.tile_menu.update()
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path(OUT + clip + "/%04d.jpg" % frame)
	require(root.get_texture().get_image().save_jpg(path, 0.97) == OK, "Write frame")
	frame += 1

func say(line: String) -> void:
	captions[str(frame)] = line

func hold(seconds: float) -> void:
	for i in range(roundi(seconds * FPS)): await shot()

func finish_clip() -> void:
	var file := FileAccess.open(OUT + clip + "/captions.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"frames":frame, "fps":FPS, "captions":captions}))
	file.close()
	print(clip, " verified, frames=", frame)
	game.queue_free()
	await process_frame

func collapse() -> void:
	await start_clip("01-collapse")
	var core := tile(-1,0,"grass","water")
	core.core = true
	game.island_tiles = [core, tile(0,0,"grass","farm_hut"), tile(1,0,"farm"), tile(2,0,"tree")]
	game.plots = [{"cell":Vector2i.RIGHT,"state":1,"progress":0.65,"crop_type":0}]
	game.development.sync()
	camera = game.island_pos + Vector2(40,-36)
	zoom = 1.85
	var rock := terrain(game.island_pos + Vector2(0,-138), [tile(0,0,"rock")], 0)
	game.hazards = [rock]
	say("左侧储能站是核心。中间的小屋地块是右侧农田和树木的唯一连接。")
	await hold(2.4)
	rock.velocity = Vector2.DOWN * 48.0
	say("矿石岛从上方撞向农耕小屋。")
	for i in range(26):
		rock.pos += rock.velocity / FPS
		game._check_collisions()
		await shot()
		if game.island_tiles.size() == 1: break
	require(game.island_tiles == [core] and game.plots.is_empty(), "Bridge and detached plots removed")
	say("小屋随地块毁坏，右侧两格同时消失。左侧核心保留。")
	await hold(2.5)
	await finish_clip()

func wild_damage() -> void:
	await start_clip("02-wild")
	camera = game.island_pos + Vector2(510,0)
	zoom = 1.55
	var target := terrain(camera - Vector2(60,0), [tile(0,0,"rock"), tile(1,0,"rock")], 0)
	for t in target.tiles: t.hp = 18.0
	var striker := terrain(camera + Vector2(183,0), [tile(0,0,"rock")], 1)
	game.hazards = [target, striker]
	say("左侧野外矿岛有两格，各剩 18 点耐久。右侧矿石岛将连续撞击。")
	await hold(2)
	for expected in [1,0]:
		striker.velocity = Vector2.LEFT * 62.0
		target.velocity = Vector2.ZERO
		say("第一次撞击，观察右边这一格。" if expected == 1 else "第二次撞击，观察最后一格。")
		for i in range(65):
			Physics.move_wild(game.hazards, 1.0 / FPS, 0.0)
			await shot()
			if target.tiles.size() == expected: break
		require(target.tiles.size() == expected, "Wild collision removed exactly one tile")
		say("右格耐久归零后消失，左格仍在原位。" if expected == 1 else "最后一格耐久归零，整座受击矿岛消失。")
		await hold(2)
	require(not target.active and striker.active, "Last tile retires the struck island")
	await finish_clip()

func wild_bridge() -> void:
	await start_clip("05-wild-bridge")
	camera = game.island_pos + Vector2(650,-45)
	zoom = 1.75
	var center := camera + Vector2(0,45)
	var bridge := tile(1,0,"rock")
	bridge.hp = 12.0
	var island := terrain(center, [tile(-2,0,"tree"),tile(-1,0,"grass"),tile(0,0,"grass"),bridge,tile(2,0,"tree")], 0)
	var striker := terrain(center + Vector2(80,-160), [tile(0,0,"rock")], 1)
	game.hazards = [island,striker]
	say("五格野岛中，右侧树木只靠旁边的石格连接。石格剩余 12 点耐久。")
	await hold(2.4)
	striker.velocity = Vector2.DOWN * 50.0
	say("上方矿岛撞向连接处。观察右侧满耐久的树木地块。")
	for i in range(60):
		Physics.move_wild(game.hazards, 1.0 / FPS, 0.0)
		await shot()
		if island.tiles.size() < 5: break
	require(island.tiles.map(func(t): return t.cell.x) == [-2,-1,0], "Wild bridge and severed tree must disappear")
	say("连接处被撞毁，右侧孤立地块同时消失。左侧三格保留在同一座野岛上。")
	for i in range(34):
		Physics.move_wild(game.hazards, 1.0 / FPS, 0.22)
		await shot()
	await hold(1)
	await finish_clip()

func core_loss() -> void:
	await start_clip("03-core")
	var cell := Tiles.core_cell(game.island_tiles)
	var point: Vector2 = game.island_pos + Vector2(cell) * Tiles.CELL_SIZE
	camera = point + Vector2(35,-8)
	var rock := terrain(point + Vector2(0,-149), [tile(0,0,"rock")], 0)
	game.hazards = [rock]
	say("这里是初始储能站。矿石岛从上方接近核心地块。")
	await hold(2)
	rock.velocity = Vector2.DOWN * 47.0
	for i in range(40):
		rock.pos += rock.velocity / FPS
		game._check_collisions()
		await shot()
		if game.game_over: break
	require(game.game_over and not game.demo_started, "Core impact ends the game")
	say("核心被毁，游戏立即结束，可以返回主菜单。")
	await hold(2.5)
	await finish_clip()

func management() -> void:
	await start_clip("04-management")
	var dev = game.development
	var menu = dev.tile_menu
	var cell := Vector2i(0,-2)
	var field := Vector2i(0,-1)
	dev.tech.agri_automation = 1
	dev.tech.recycling = 1
	dev.tech.terraform = 1
	game.coins = 200
	dev.materials = {"wood":50,"stone":50,"ore":50,"magma":0}
	require(dev.build(cell, "farm_hut"), "Build cottage")
	var plot: Dictionary = game.plots[dev.plot_at(field)]
	plot.state = 1
	plot.progress = 0.64
	plot.crop_type = 0
	camera = game.island_pos + Vector2(100,-76)
	zoom = 1.65
	game.notice_label.text = ""
	say("小屋下方有一块正在生长的稻田，先回收小屋。")
	await hold(1.7)
	require(menu.open_at(cell), "Open cottage menu")
	await process_frame
	menu.scroll.ensure_control_visible(menu.buttons.recycle)
	menu.buttons.recycle.grab_focus()
	say("在小屋的地块菜单中选择「回收建筑为平地」。")
	await hold(2.1)
	require(menu.activate("recycle"), "Request recycling")
	menu.buttons.confirm_recycle.grab_focus()
	say("再次确认，执行建筑回收。")
	await hold(1.6)
	require(menu.activate("confirm_recycle") and dev.tile_at(cell).facility == "", "Cottage recycled")
	say("小屋已移除，原地块仍在；顶栏地块数仍为 25。")
	await hold(2)
	require(menu.open_at(field), "Open crop menu")
	await process_frame
	menu.scroll.ensure_control_visible(menu.buttons.restore)
	menu.buttons.restore.grab_focus()
	say("打开生长中稻田的菜单，选择「整平为土地」。")
	await hold(2.1)
	require(menu.activate("restore") and dev.plot_at(field) < 0 and dev.tile_at(field).kind == "grass", "Clear growing crop")
	say("稻田和作物已清除，恢复为可用平地。")
	await hold(2)
	await finish_clip()

func run() -> void:
	root.size = Vector2i(1152,648)
	await collapse()
	await wild_damage()
	await core_loss()
	await management()
	await wild_bridge()
	quit()
