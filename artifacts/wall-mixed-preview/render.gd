extends SceneTree

const Continuous = preload("res://continuous.gd")

const SIZE := Vector2i(1600,1000)
const EDGES := [10000.0,10005.0,10009.0,10012.0,10014.0,10015.0]
const WIDTHS := [5,4,3,2,1]
const COLORS := [Color("#78563e"),Color("#938899"),Color("#626d62"),Color("#929497"),Color("#4c3943")]

static func layer_at(p: Vector2) -> int:
	var radius := p.length()
	for k in range(5):
		if radius >= EDGES[k] and radius < EDGES[k+1]: return k
	return -1

class View extends Node2D:
	var plot: Texture2D
	var grass: Texture2D
	var font := SystemFont.new()
	var mode := 0
	var classifier: Callable
	var counts := [0,0,0,0,0]
	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		font.font_names = PackedStringArray(["Microsoft YaHei"])
		grass = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://../wall-world-preview/island-100-comparison.png")))
	func label(value: String, p: Vector2, size: int = 24) -> void:
		draw_string(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("#203742"))
	func _draw() -> void:
		counts = [0,0,0,0,0]
		draw_rect(Rect2(Vector2.ZERO,Vector2(SIZE)),Color("#eaf2ed"))
		var titles := ["五材质厚墙 / 东侧近景", "五材质厚墙 / 100格浮岛尺度对照", "五材质厚墙 / 东北45°局部"]
		label(titles[mode],Vector2(60,52),34)
		label("内 → 原木5 · 碎石4 · 混凝土3 · 整体水泥2 · 合金1 → 外   |   总厚15格",Vector2(60,94),23)
		var cell := Vector2(64,51.2) if mode == 0 else (Vector2(32,25.6) if mode == 1 else Vector2(40,32))
		var start := Vector2i(9996,-7) if mode == 0 else (Vector2i(9974,-12) if mode == 1 else Vector2i(7065,7059))
		var cols := 23 if mode == 0 else (46 if mode == 1 else 37)
		var rows := 14 if mode == 0 else (28 if mode == 1 else 22)
		var origin := Vector2(60,160)
		draw_rect(Rect2(origin,Vector2(cols,rows)*cell),Color("#a5d7e8"))
		draw_texture_rect(plot,Rect2(origin,Vector2(cols,rows)*cell),false)
		for y in range(rows):
			for x in range(cols):
				var coord := start+Vector2i(x,y)
				var layer: int = classifier.call(Vector2(coord)+Vector2(0.5,0.5))
				if layer < 0: continue
				counts[layer] += 1

		if mode != 2:
			for k in range(5):
				var left: float = origin.x+(EDGES[k]-start.x)*cell.x
				var right: float = left+WIDTHS[k]*cell.x
				draw_line(Vector2(left,145),Vector2(right,145),COLORS[k],4)
				label(str(WIDTHS[k]),Vector2((left+right)*0.5-6,135),20)
			label("世界内侧",origin+Vector2(10,30),20)
			label("外侧",origin+Vector2((cols-2)*cell.x,30),20)
		if mode == 1:
			var island := origin+Vector2(6,7)*cell
			draw_texture_rect_region(grass,Rect2(island,cell*10),Rect2(272,339.2,320,256))
			label("10×10 = 100格浮岛",island+Vector2(0,-20),24)
			label("岛宽10格；距墙10格",island+Vector2(0,10*cell.y+35),22)
			label("墙厚15格 = 岛宽1.5倍",Vector2(880,925),24)
		if mode == 2:
			label("左上：世界内侧   ↘   右下：世界外侧",Vector2(60,925),24)
		else:
			label("格心半径判定 · 内径20000格 · 连续材质面 · 锈蚀分散选图",Vector2(60,925),22)
		label("独立预览，未接入游戏；保留原阶梯格子排列，仅优化表面连接与锈斑分布。",Vector2(60,975),20)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	assert(layer_at(Vector2.ZERO) == -1 and layer_at(Vector2(10015,0)) == -1)
	var widths := [0,0,0,0,0]
	for x in range(10000,10015): widths[layer_at(Vector2(x+0.5,0.5))] += 1
	assert(widths == WIDTHS)
	for k in range(5):
		assert(layer_at(Vector2(EDGES[k],0)) == k)
		assert(layer_at(Vector2(0,-EDGES[k])) == k)
	var reports := []
	var continuous := Continuous.prepare()
	for mode in range(3):
		var plot := await Continuous.render(self,continuous,mode)
		var viewport := SubViewport.new()
		viewport.size = SIZE
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		var view := View.new()
		view.mode = mode
		view.plot = plot
		view.classifier = layer_at
		viewport.add_child(view)
		await process_frame
		await RenderingServer.frame_post_draw
		for n in view.counts: assert(n > 0)
		var name: String = ["01-closeup.png","02-island-scale.png","03-diagonal.png"][mode]
		var after := viewport.get_texture().get_image()
		assert(after.save_png(ProjectSettings.globalize_path("res://"+name)) == OK)
		var before := Image.load_from_file(ProjectSettings.globalize_path("res://before-v2/"+name))
		assert(before.get_size() == SIZE)
		before.convert(Image.FORMAT_RGBA8)
		after.convert(Image.FORMAT_RGBA8)
		var comparison := Image.create(SIZE.x*2,SIZE.y,false,Image.FORMAT_RGBA8)
		comparison.blit_rect(before,Rect2i(Vector2i.ZERO,SIZE),Vector2i.ZERO)
		comparison.blit_rect(after,Rect2i(Vector2i.ZERO,SIZE),Vector2i(SIZE.x,0))
		assert(comparison.save_png("res://compare-"+name) == OK)
		reports.append({"image":name,"visible_counts":view.counts.duplicate()})
		viewport.queue_free()
		await process_frame
	var report := FileAccess.open("res://verification.json",FileAccess.WRITE)
	assert(report != null)
	report.store_string(JSON.stringify({"widths":widths,"edges":EDGES,"screenshots":reports,"game_integrated":false,"pattern_mode":"continuous_wood_brick_local_rust_field","contour_subdivisions":1,"general_seams_verified":false},"\t"))
	print("MIXED_WALL_OK widths=",widths," screenshots=3")
	quit()


