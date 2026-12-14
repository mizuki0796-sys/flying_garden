extends SceneTree

const OUT := "res://../artifacts/wall-world-preview/"

class Comparison extends Node2D:
	const Terrain = preload("res://scripts/pixel_terrain.gd")
	const CELL := Vector2(32, 25.6)
	const ORIGIN := Vector2(80, 160)
	const INK := Color("#203742")
	var walls: Array[Texture2D] = []
	var settings: Dictionary
	var font := SystemFont.new()
	var island_count := 0
	var wall_counts := [0, 0, 0, 0, 0]

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		font.font_names = PackedStringArray(["Microsoft YaHei"])
		settings = JSON.parse_string(FileAccess.get_file_as_string(OUT + "verification.json"))
		for source in settings.sources:
			var path := ProjectSettings.globalize_path("res://../asset-library/01_islands_sky/flying_garden_wall_tiles_v1/" + source[0])
			walls.append(ImageTexture.create_from_image(Image.load_from_file(path)))

	func label(value: String, p: Vector2, size: int = 24) -> void:
		draw_string(font, p, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, INK)

	func measure(x: float, y: float, length: float, title: String) -> void:
		draw_line(Vector2(x,y), Vector2(x+length,y), INK, 2)
		for endpoint in [x,x+length]:
			draw_line(Vector2(endpoint,y-6), Vector2(endpoint,y+6), INK, 2)
		label(title,Vector2(x,y+36))

	func _draw() -> void:
		island_count = 0
		wall_counts = [0, 0, 0, 0, 0]
		draw_rect(Rect2(0,0,1600,1000),Color("#eaf2ed"))
		label("拉远视角 / 100 格浮岛与围墙", Vector2(80,60), 34)
		label("同一格子比例 · 浮岛按 10×10 格预估 · 围墙厚 15 格", Vector2(80,105))
		draw_rect(Rect2(ORIGIN,Vector2(1440,640)), Color("#8ed1e8"))
		for row in range(25):
			for col in range(45):
				var radius := Vector2(9974+col+0.5,row-12+0.5).length()
				for k in range(5):
					if radius >= 10000+float(settings.checks.edges[k]) and radius < 10000+float(settings.checks.edges[k+1]):
						var crop: Array = settings.sources[k][1]
						var src := Rect2(crop[0],crop[1],crop[2],crop[3])
						var scale_value := maxf(CELL.x/src.size.x,CELL.y/src.size.y)
						var size := CELL/scale_value
						src = Rect2(src.get_center()-size/2,size)
						draw_texture_rect_region(walls[k],Rect2(ORIGIN+Vector2(col,row)*CELL,CELL),src)
						if row == 12: wall_counts[k] += 1
						break
		var island_origin := ORIGIN+Vector2(6,7)*CELL
		for y in range(10):
			for x in range(10):
				var rect := Rect2(island_origin+Vector2(x,y)*CELL,CELL)
				Terrain.draw_original(self,rect,"grass",{"left":x==0,"right":x==9,"up":y==0,"down":y==9})
				island_count += 1
		for y in range(10):
			for x in range(10):
				var p := island_origin+Vector2(x,y)*CELL
				if x < 9: Terrain.draw_join(self,Rect2(p+Vector2(CELL.x-1.2,0),Vector2(2.4,CELL.y)),"grass","grass",true)
				if y < 9: Terrain.draw_join(self,Rect2(p+Vector2(0,CELL.y-1.2),Vector2(CELL.x,2.4)),"grass","grass",false)
		label("浮岛 · 100 格",island_origin+Vector2(0,-28),28)
		measure(island_origin.x,island_origin.y+CELL.y*10+36,CELL.x*10,"宽 10 格 / 长 10 格")
		var wall_x := ORIGIN.x+26*CELL.x
		for k in range(5):
			var middle := wall_x+(float(settings.checks.edges[k])+float(settings.checks.widths[k])/2)*CELL.x
			label(str(int(settings.order[k])),Vector2(middle-7,146),22)
		measure(wall_x,835,15*CELL.x,"墙厚 15 格 = 浮岛宽度的 1.5 倍")
		label("世界内侧",Vector2(80,835))
		label("内 → 原木 5 · 碎石 4 · 混凝土 3 · 无缝水泥 2 · 合金 1 → 外",Vector2(80,930),23)
		label("比例预览，非游戏实装截图；浮岛使用现有草地绘制逻辑，无新增建筑。",Vector2(80,972),20)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var capture := SubViewport.new()
	capture.size = Vector2i(1600,1000)
	capture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(capture)
	var view := Comparison.new()
	capture.add_child(view)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(view.island_count == 100)
	assert(view.wall_counts == [5,4,3,2,1])
	assert(capture.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT+"island-100-comparison.png")) == OK)
	print("ISLAND_COMPARISON_OK tiles=100 wall_widths=",view.wall_counts," scale=0.4 ratio=1.5")
	quit()
