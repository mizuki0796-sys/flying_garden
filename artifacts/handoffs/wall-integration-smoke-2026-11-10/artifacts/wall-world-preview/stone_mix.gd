extends SceneTree

const OUT := "res://../artifacts/wall-world-preview/"
const SOURCE := "res://../asset-library/01_islands_sky/flying_garden_wall_tiles_v1/rubble_variants_aged_v1/"
const SIZE := Vector2i(1488,890)
const BANDS := [Rect2i(484,118,64,652),Rect2i(940,118,64,652),Rect2i(68,404,1352,80)]

class Wall extends Node2D:
	const LAYOUT := [1,4,2,5,3,6]
	var textures: Array[Texture2D] = []
	var patch: Texture2D
	var font := SystemFont.new()
	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		font.font_names = PackedStringArray(["Microsoft YaHei"])
		for id in LAYOUT:
			textures.append(ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(SOURCE+"a%d.png" % id))))
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,Vector2(SIZE)),Color("#eaf2ed"))
		draw_string(font,Vector2(60,48),"碎石墙 / 六张旧化变体混排",HORIZONTAL_ALIGNMENT_LEFT,-1,30,Color("#203742"))
		draw_string(font,Vector2(60,82),"缺角与磨损 · 疏苔 / 浓苔交错 · 少量矿石亮点",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color("#203742"))
		for y in range(2):
			for x in range(3):
				var pos := Vector2(60+456*x,110+334*y)
				draw_texture_rect_region(textures[y*3+x],Rect2(pos,Vector2(456,334)),Rect2(130,105,1140,835))
				if y == 1:
					draw_texture_rect_region(textures[y*3+x],Rect2(pos+Vector2(0,334),Vector2(456,48)),Rect2(130,940,1140,120))
		if patch: draw_texture(patch,Vector2.ZERO)
		draw_string(font,Vector2(60,865),"整墙效果候选 · 六张各用一次 · 尚未接入游戏",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("#203742"))

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var wall := Wall.new()
	viewport.add_child(wall)
	await process_frame
	await RenderingServer.frame_post_draw
	var before := viewport.get_texture().get_image()
	assert(before.save_png(ProjectSettings.globalize_path(OUT+"stone-mix-before.png")) == OK)
	if not FileAccess.file_exists(OUT+"stone-mix-raw.png"):
		print("STONE_MIX_BASE_OK")
		quit()
		return
	var repair := Image.load_from_file(ProjectSettings.globalize_path(OUT+"stone-mix-raw.png"))
	repair.convert(Image.FORMAT_RGBA8)
	repair.resize(SIZE.x,SIZE.y,Image.INTERPOLATE_NEAREST)
	var patch := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	var mask := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	for band in BANDS:
		patch.blit_rect(repair,band,band.position)
		mask.fill_rect(band,Color.WHITE)
	wall.patch = ImageTexture.create_from_image(patch)
	wall.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var after := viewport.get_texture().get_image()
	var changed := 0
	var outside := 0
	for y in range(SIZE.y):
		for x in range(SIZE.x):
			if before.get_pixel(x,y) != after.get_pixel(x,y):
				changed += 1
				if mask.get_pixel(x,y).a == 0.0: outside += 1
	assert(changed > 0 and outside == 0)
	assert(after.save_png(ProjectSettings.globalize_path(OUT+"stone-mix-wall.png")) == OK)
	assert(mask.save_png(ProjectSettings.globalize_path(OUT+"stone-mix-mask.png")) == OK)
	assert(patch.save_png(ProjectSettings.globalize_path(OUT+"stone-mix-patch.png")) == OK)
	var comparison := Image.create(SIZE.x*2,SIZE.y,false,Image.FORMAT_RGBA8)
	comparison.blit_rect(before,Rect2i(Vector2i.ZERO,SIZE),Vector2i.ZERO)
	comparison.blit_rect(after,Rect2i(Vector2i.ZERO,SIZE),Vector2i(SIZE.x,0))
	assert(comparison.save_png(ProjectSettings.globalize_path(OUT+"stone-mix-comparison.png")) == OK)
	var report := FileAccess.open(OUT+"stone-mix-verification.json",FileAccess.WRITE)
	report.store_string(JSON.stringify({"layout":Wall.LAYOUT,"changed_pixels":changed,"outside_seams_changed":outside,"status":"candidate_pending_user_approval","game_integrated":false},"\t"))
	print("STONE_MIX_OK changed=",changed," outside=",outside)
	quit()
