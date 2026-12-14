extends SceneTree
var g
var controls: Array
var data := []
var out := ProjectSettings.globalize_path("res://../.codex_tmp/drive_long/")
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
	g.merchant_arrival_left = 7.0
	g.energy = 50
	for i in 840:
		if i == 6: Input.action_press("move_right")
		if i == 230: Input.action_press("move_down")
		if i == 390: Input.action_release("move_right")
		if i == 730: Input.action_release("move_down")
		await process_frame
		await RenderingServer.frame_post_draw
		snap("drive",i,i%6==0)
	var f := FileAccess.open(out+"data.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	print("CAPTURE ",data.size()," OK")
	quit()

