extends SceneTree

const Surface = preload("res://continuous.gd")
const SIZE := Vector2i(1600,1000)

class View extends Node2D:
	var plot: Texture2D
	var damaged := false
	var diagonal := false
	var font := SystemFont.new()
	func _ready() -> void:
		font.font_names = PackedStringArray(["Microsoft YaHei"])
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	func label(value: String, p: Vector2, size := 24) -> void:
		draw_string(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("#203742"))
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,Vector2(SIZE)),Color("#eaf2ed"))
		var title := "斜向墙段" if diagonal else ("模拟撞缺后" if damaged else "完整墙体")
		label("五层厚墙投影 / "+title,Vector2(60,52),34)
		draw_texture(plot,Vector2(60,160))
		label("世界内侧",Vector2(75,140),21)
		label("向内投影 15 格",Vector2(545,140),24)
		label("原木5 / 碎石4 / 砖墙3 / 水泥2 / 合金1",Vector2(890,140),21)
		if damaged: label("缺口露出墙下深灰底面",Vector2(60,925),24)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var textures := Surface.prepare()
	var missing: Array[Vector2i] = []
	for x in range(10000,10015):
		var half_width := 3 if x < 10006 else (2 if x < 10011 else 1)
		for y in range(-half_width,half_width): missing.append(Vector2i(x,y))
	var plots: Array[Image] = []
	for shot in range(3):
		var damaged := shot == 1
		var diagonal := shot == 2
		var cells: Array[Vector2i] = []
		if damaged: cells = missing
		var plot := await Surface.render(self,textures,2 if diagonal else 1,true,cells)
		plots.append(plot.get_image())
		var viewport := SubViewport.new()
		viewport.size = SIZE
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		var view := View.new()
		view.plot = plot
		view.damaged = damaged
		view.diagonal = diagonal
		viewport.add_child(view)
		await process_frame
		await RenderingServer.frame_post_draw
		var file: String = ["04-shadow-intact.png","05-shadow-breached.png","06-shadow-diagonal.png"][shot]
		assert(viewport.get_texture().get_image().save_png("res://"+file) == OK)
		viewport.queue_free()
		await process_frame
	# Every changed pixel must belong to a removed grid cell, and expose neutral grey.
	var changed := 0
	for y in range(plots[0].get_height()):
		for x in range(plots[0].get_width()):
			var coord := Vector2i(9974+floori((x+0.5)/32.0),-12+floori((y+0.5)/25.6))
			var a := plots[0].get_pixel(x,y)
			var b := plots[1].get_pixel(x,y)
			if a == b: continue
			assert(coord in missing)
			assert(is_equal_approx(b.r,b.g) and is_equal_approx(b.g,b.b))
			changed += 1
	assert(changed > 0)
	var previous := 1.0
	var outside_shadow := plots[0].get_pixel((9985-9974)*32-1,100)
	var inside_shadow := plots[0].get_pixel((9985-9974)*32+1,100)
	assert(outside_shadow.r-inside_shadow.r > 0.08)
	for world_x in range(9985,10000):
		var c := plots[0].get_pixel((world_x-9974)*32+16,100)
		assert(c.r <= previous)
		previous = c.r
	var report := FileAccess.open("res://shadow-verification.json",FileAccess.WRITE)
	assert(report != null)
	report.store_string(JSON.stringify({"shadow_width":15,"underlay_radii":[9985,10015],"removed_cells":missing.size(),"changed_pixels":changed,"changes_outside_removed_cells":0,"transition":"defined_edge_smooth_interior_contact_shadow","outer_edge_opacity":0.24,"outer_soft_width_cells":0.45,"contact_width_cells":1.0,"darkens_toward_wall":true,"under_wall_shade":0.23,"game_integrated":false},"\t"))
	print("SHADOW_OK removed=",missing.size()," outside=0 changed=",changed)
	quit()
