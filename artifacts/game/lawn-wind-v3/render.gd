extends SceneTree

const Tiles = preload("res://scripts/island_tiles.gd")
const Terrain = preload("res://scripts/pixel_terrain.gd")
const OUT := "res://../artifacts/game/lawn-wind-v3/"
const SIZE := Vector2i(196, 186)
const FPS := 16
const FRAMES := 160
const TAU10 := TAU / 10.0
const BASE := Color("#6bbd3b")
const GREEN := Color("#41993d")
const SHADE := Color("#30843b")
const LIGHT := Color("#9bd641")
const TIP := Color("#b5e44a")

var port := SubViewport.new()
var canvas := Node2D.new()
var terrain_node := Node2D.new()
var tiles: Array = []
var rng := RandomNumberGenerator.new()
var plants: Array[Dictionary] = []
var sheet: Texture2D
var variety := 1
var tick := 0

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	variety = int(args[0])
	var sample := "--sample" in args
	var folder := ProjectSettings.globalize_path("res://../.codex_tmp/lawn-wind-frames/%02d" % variety)
	DirAccess.make_dir_recursive_absolute(folder)
	var im := Image.load_from_file(ProjectSettings.globalize_path(OUT+"leaves/%02d.png" % variety))
	if im == null:
		quit(1)
		return
	sheet = ImageTexture.create_from_image(im)
	port.size = SIZE
	port.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	port.add_child(terrain_node)
	port.add_child(canvas)
	for y in 2:
		for x in 2: tiles.append({"cell":Vector2i(x,y),"kind":"grass"})
	terrain_node.draw.connect(draw_ground)
	canvas.draw.connect(draw_grass)
	scatter()
	for i in FRAMES:
		if sample and i not in [0,20,36,75,145]: continue
		tick = i
		canvas.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var file := folder.path_join("%03d.png" % i)
		if port.get_texture().get_image().save_png(file) != OK:
			quit(1)
			return
	quit()

func draw_ground() -> void:
	terrain_node.draw_rect(Rect2(Vector2.ZERO,SIZE), Color("#71929a"))
	Tiles.draw_ground(terrain_node, Vector2(58,59), tiles, Tiles.CELL_SIZE, Terrain.load_sources())

func scatter() -> void:
	rng.seed = 1407 + variety
	# One continuous planting area. Break up the density across all four cells.
	for i in [0,405,355,420][variety]:
		var p := Vector2(rng.randf_range(19,175), rng.randf_range(30,151))
		var band := sin(p.x*0.054 + sin(p.y*0.084)*1.35 + p.y*0.042 + variety)
		var vigor := rng.randf_range(0.65,1.18) * lerpf(0.67,1.15,(band+1)*0.5)
		var is_head:bool = rng.randf() < [0,0.24,0.30,0.13][variety]
		var h:float = [0,23,18,19][variety] * vigor * (1.38 if is_head else 0.90)
		# Low isolated shoots lead the spreading patches. Mature stands retain gaps.
		var delay := clampf(0.42 - band*0.21 + rng.randf_range(-0.15,0.15),0,0.75)
		plants.append({"p":p, "h":h, "w":rng.randf_range(0.58,1.12)*h, "phase":rng.randf()*TAU,
			"lean":rng.randf_range(-0.45,0.43) + [0,0.31,band*0.39,0.03][variety], "delay":delay,
			"head":is_head, "blade": rng.randf_range(2.3,4.5) * (1.7 if variety==2 else 1.0),
			"bright":rng.randf(), "flip":rng.randf()<0.5})
	plants.sort_custom(func(a,b):return a.p.y<b.p.y)

func growth(t:float,delay:float) -> float:
	if t < 1.94 or t >= 7.8: return 1.0
	if t < 2.24: return 1.0-smoothstep(1.94,2.24,t)
	return smoothstep(2.48+delay*2.7,5.88+delay*2.55,t)

func draw_grass() -> void:
	var t := tick/float(FPS)
	for plant in plants:
		var g := growth(t,plant.delay)
		if g<0.019: continue
		var point:Vector2 = plant.p
		var phi := t*TAU10
		var phase := phi*3.0 - point.x*0.037 - point.y*0.019
		var crest := pow(0.5+0.5*cos(phase),2.5)
		var recoil := sin(phase+0.58)*0.18
		var ripple := sin(phi*7.0-point.x*0.076+plant.phase*0.44)*0.077
		var force:float = (crest*[0,1.25,0.84,0.92][variety] + recoil + ripple)
		var h:float = plant.h*g
		var bend:float = h*(plant.lean + force)
		var rise := h * (1.0-0.30*crest)
		var w := float(plant.w)*sqrt(g)
		if plant.head and g>0.20:
			var region := Rect2(Vector2.ZERO,sheet.get_size())
			if plant.flip:
				region.position.x=region.size.x
				region.size.x = -region.size.x
			var rect := Rect2(point-Vector2(w*0.5,rise),Vector2(w,rise))
			Tiles.draw_wind_sprite(canvas,sheet,rect,region,point.y,bend,Color.WHITE)
			if variety==3 and g>0.70:
				# A loaded stem lags the passing front and unfolds late in regrowth.
				var lifted := smoothstep(0.70,1.0,g)
				var lag := sin(phase-0.5)*2.0
				var ear := point+Vector2(bend*0.76+lag,-rise*(1.0+0.23*lifted))
				var joint := point+Vector2(bend*0.21,-rise*0.63)
				canvas.draw_polyline(PackedVector2Array([point,joint,ear]),GREEN,1.0)
				var axis := joint.direction_to(ear)
				var normal := axis.orthogonal() * 2.0 * lifted
				var end:Vector2 = ear+axis*(4.5+2.0*plant.bright)*lifted
				canvas.draw_colored_polygon(PackedVector2Array([ear,ear.lerp(end,0.38)-normal,end,ear.lerp(end,0.64)+normal]),LIGHT)
		else:
			draw_blade(point,h,rise,bend,plant.blade*sqrt(g),plant.bright,crest)

func draw_blade(p:Vector2,h:float,rise:float,bend:float,w:float,brightness:float,crest:float) -> void:
	var mid := p+Vector2(bend*0.24,-rise*0.55)
	var tip := p+Vector2(bend,-rise)
	var left := p-Vector2(w,0)
	var side := mid-Vector2(w*0.72,0)
	var right := mid+Vector2(w*0.64,0)
	canvas.draw_colored_polygon(PackedVector2Array([left,side,tip,right,p+Vector2(w,0)]),GREEN if brightness>0.42 else SHADE)
	if h>3.5:
		canvas.draw_colored_polygon(PackedVector2Array([p,mid,tip,right]),LIGHT if brightness+crest*0.18>0.73 else BASE)
	if h>9 and brightness>0.89:
		canvas.draw_colored_polygon(PackedVector2Array([mid.lerp(tip,0.45),tip,right.lerp(tip,0.45)]),TIP)
