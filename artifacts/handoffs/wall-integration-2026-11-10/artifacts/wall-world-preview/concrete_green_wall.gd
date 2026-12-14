extends SceneTree

const OUT := "res://../artifacts/wall-world-preview/"
const ART := "res://../asset-library/01_islands_sky/flying_garden_wall_tiles_v1/"
const SIZE := Vector2i(1404,870)
const SEAMS := [Rect2i(464,118,48,616),Rect2i(892,118,48,616),Rect2i(68,406,1268,40)]

static func green(c: Color) -> bool:
	return c.a > 0.5 and c.g > c.r+0.015 and c.g > c.b+0.015

class Wall extends Node2D:
	var textures: Array[Texture2D] = []
	var patch: Texture2D
	var font := SystemFont.new()
	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		font.font_names = PackedStringArray(["Microsoft YaHei"])
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,Vector2(SIZE)),Color("#eaf2ed"))
		draw_string(font,Vector2(60,48),"混凝土墙 / 浅色青苔与缝隙新芽",HORIZONTAL_ALIGNMENT_LEFT,-1,30,Color("#203742"))
		draw_string(font,Vector2(60,82),"六张混排 · 加浓浅苔 · 保留砌块与磨损",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color("#203742"))
		for y in range(2):
			for x in range(3):
				var p := Vector2(60+428*x,110+316*y)
				draw_texture_rect_region(textures[y*3+x],Rect2(p,Vector2(428,316)),Rect2(166,155,1070,790))
				if y == 1: draw_texture_rect_region(textures[y*3+x],Rect2(p+Vector2(0,316),Vector2(428,44)),Rect2(166,945,1070,110))
		if patch: draw_texture(patch,Vector2.ZERO)
		draw_string(font,Vector2(60,840),"整墙效果候选 · 尚未接入游戏",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("#203742"))

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var wall := Wall.new()
	var reports := []
	for id in [1,4,2,5,3,6]:
		var base_path := ART+"concrete_variants_v1/a%d.png" % id
		var base := Image.load_from_file(ProjectSettings.globalize_path(base_path))
		base.convert(Image.FORMAT_RGBA8)
		var edit := Image.load_from_file(ProjectSettings.globalize_path(ART+"concrete_variants_green_v1/a%d-raw.png" % id))
		edit.resize(base.get_width(),base.get_height(),Image.INTERPOLATE_NEAREST)
		var changed := 0
		for y in range(base.get_height()):
			for x in range(base.get_width()):
				var c := edit.get_pixel(x,y)
				if green(c) and base.get_pixel(x,y).a > 0.99:
					base.set_pixel(x,y,c)
					changed += 1
		assert(changed > 0)
		assert(base.save_png(ProjectSettings.globalize_path(ART+"concrete_variants_green_v1/a%d.png" % id)) == OK)
		reports.append({"id":id,"plant_pixels":changed,"source_sha256":FileAccess.get_sha256(base_path)})
		wall.textures.append(ImageTexture.create_from_image(base))
	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(wall)
	await process_frame
	await RenderingServer.frame_post_draw
	var before := viewport.get_texture().get_image()
	assert(before.save_png(ProjectSettings.globalize_path(OUT+"concrete-green-wall-before.png")) == OK)
	if not FileAccess.file_exists(OUT+"concrete-green-wall-raw.png"):
		print("CONCRETE_GREEN_BASE_OK")
		quit()
		return
	var repair := Image.load_from_file(ProjectSettings.globalize_path(OUT+"concrete-green-wall-raw.png"))
	repair.resize(SIZE.x,SIZE.y,Image.INTERPOLATE_NEAREST)
	var patch := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	var mask := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	for y in range(110,786):
		for x in range(60,1344):
			var c := repair.get_pixel(x,y)
			var allowed := green(c) and not green(before.get_pixel(x,y))
			for seam in SEAMS:
				if seam.has_point(Vector2i(x,y)) and not green(before.get_pixel(x,y)): allowed = true
			if allowed:
				patch.set_pixel(x,y,c)
				mask.set_pixel(x,y,Color.WHITE)
	wall.patch = ImageTexture.create_from_image(patch)
	wall.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var after := viewport.get_texture().get_image()
	var outside := 0
	var changed := 0
	for y in range(SIZE.y):
		for x in range(SIZE.x):
			if before.get_pixel(x,y) != after.get_pixel(x,y):
				changed += 1
				if mask.get_pixel(x,y).a == 0.0: outside += 1
	assert(changed > 0 and outside == 0)
	assert(after.save_png(ProjectSettings.globalize_path(OUT+"concrete-green-wall.png")) == OK)
	assert(mask.save_png(ProjectSettings.globalize_path(OUT+"concrete-green-wall-mask.png")) == OK)
	assert(patch.save_png(ProjectSettings.globalize_path(OUT+"concrete-green-wall-patch.png")) == OK)
	var report := FileAccess.open(OUT+"concrete-green-wall-verification.json",FileAccess.WRITE)
	report.store_string(JSON.stringify({"sources":reports,"changed_pixels":changed,"outside_mask_changed":outside,"game_integrated":false,"status":"candidate_pending_review"},"\t"))
	print("CONCRETE_GREEN_WALL_OK changed=",changed," outside=",outside)
	quit()
