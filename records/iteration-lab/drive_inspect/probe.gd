extends SceneTree
var g
var controls: Array
var data := []
var out := ProjectSettings.globalize_path("res://../.codex_tmp/drive_inspect/")
func _init(): call_deferred("run")
func snap(stage: String, tick: int, pic: bool):
	var rects := {}
	var buttons := {}
	for n in g.find_children("*","Control",true,false):
		if not n.is_visible_in_tree(): continue
		var r: Rect2 = n.get_global_rect()
		var path := str(g.get_path_to(n))
		rects[path] = [r.position.x,r.position.y,r.size.x,r.size.y]
		if n is BaseButton:
			var clipped := r
			var parent = n.get_parent()
			while parent:
				if parent is Control and parent.clip_contents: clipped = clipped.intersection(parent.get_global_rect())
				parent = parent.get_parent()
			if clipped.has_area(): buttons[path] = [str(n.text),clipped.position.x,clipped.position.y,clipped.size.x,clipped.size.y]
	data.append([stage,tick,g.island_pos.x,g.island_pos.y,g.camera_world.x,g.camera_world.y,g.camera_zoom,rects,buttons])
	if pic:
		root.get_texture().get_image().save_png(out + "%s_%03d.png" % [stage,tick])
func panel(stage):
	for i in 6:
		await process_frame
		await RenderingServer.frame_post_draw
		if i >= 3: snap(stage,i,i==5)
func run():
	root.size = Vector2i(1152,648)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g._start_demo()
	var d = g.development
	g.coins = 800
	d.materials.wood = 50
	d.materials.ore = 50
	d.materials.stone = 50
	d.research("engine")
	var built = false
	for t in g.island_tiles:
		if str(t.facility)=="" and str(t.kind) in ["sand","grass"]:
			if d.build(t.cell,"power"):
				built = true
				break
	if not built:
		print("ENGINE SETUP FAILED")
		quit(1)
		return
	g.merchant_arrival_left = 1.0
	for i in 205:
		if i==10: Input.action_press("move_right")
		if i==60: Input.action_press("move_up")
		if i==90: Input.action_release("move_up")
		if i==100: Input.action_release("move_right")
		if i==115: Input.action_press("move_left")
		if i==145: Input.action_press("move_down")
		if i==180:
			Input.action_release("move_left")
			Input.action_release("move_down")
		await process_frame
		await RenderingServer.frame_post_draw
		snap("drive",i,i%3==0)
	Input.action_press("move_right")
	g.guide_panel.show()
	await panel("guide")
	g.guide_panel.hide()
	for island in g.hazards:
		if g._radar_visible(island.pos) and island.active:
			g.inspected_island = island
			break
	await panel("details")
	g.inspected_island = {}
	g.merchant_guiding = false
	g.merchant_available = true
	g.merchant_stay_left = 75
	d.market_ui.update()
	d.market_ui.chat_button.button_pressed = true
	await panel("chat")
	d.market_ui.chat_button.button_pressed = false
	d.open_trade("流浪商人")
	await panel("shop")
	d.close_menu()
	d.toggle(false)
	await panel("develop")
	d.close_menu()
	d.toggle(true)
	await panel("tech")
	d.close_menu()
	d.toggle_energy()
	await panel("energy")
	d.close_menu()
	d.tech.layout=1
	d.layout.open()
	await panel("layout")
	d.close_menu()
	d.tile_menu.open_at(Vector2i(1,0))
	await panel("tile")
	d.tile_menu.close()
	g.navigation_view.toggle_map()
	await panel("map")
	g.navigation_view.toggle_map()
	g.saves.open_menu()
	await panel("save")
	Input.action_release("move_right")
	var f := FileAccess.open(out+"data.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	print("CAPTURE ",data.size()," OK")
	quit()

