extends SceneTree

const OUT := "res://../artifacts/wall-world-preview/"
const ART := "res://../asset-library/01_islands_sky/flying_garden_wall_tiles_v1/reinforced_concrete_aged_v1/"
const SIZE := Vector2i(1416,880)

class Wall extends Node2D:
	const LAYOUT := [1,3,2,4,6,5]
	var textures: Array[Texture2D] = []
	var font := SystemFont.new()
	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		font.font_names = PackedStringArray(["Microsoft YaHei"])
		for id in LAYOUT:
			var img := Image.load_from_file(ProjectSettings.globalize_path(ART+"a%d-fine-rejected.png" % id))
			assert(not img.is_empty())
			textures.append(ImageTexture.create_from_image(img))
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,Vector2(SIZE)),Color("#eaf2ed"))
		draw_string(font,Vector2(60,48),"钢筋水泥墙 / 写实版六张混排",HORIZONTAL_ALIGNMENT_LEFT,-1,30,Color("#203742"))
		draw_string(font,Vector2(60,83),"龟裂 · 剥落露筋 · 裂缝青苔 · 苔上植被",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color("#203742"))
		for y in range(2):
			for x in range(3):
				var p := Vector2(60+432*x,115+312*y)
				draw_texture_rect_region(textures[y*3+x],Rect2(p,Vector2(432,312)),Rect2(150,105,1080,780))
				if y == 1:
					draw_texture_rect_region(textures[y*3+x],Rect2(p+Vector2(0,312),Vector2(432,52)),Rect2(150,885,1080,130))
		draw_string(font,Vector2(60,851),"整体风格预览 · 保留原素材 · 接缝尚未优化",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("#203742"))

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
	assert(wall.textures.size() == 6)
	assert(viewport.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT+"reinforced-realistic-wall.png")) == OK)
	var sources := []
	for id in Wall.LAYOUT:
		var file := ART+"a%d-fine-rejected.png" % id
		sources.append({"id":id,"sha256":FileAccess.get_sha256(file)})
	var report := FileAccess.open(OUT+"reinforced-realistic-wall-layout.json",FileAccess.WRITE)
	report.store_string(JSON.stringify({"layout":Wall.LAYOUT,"source_face":[150,105,1080,780],"source_side":[150,885,1080,130],"scale":0.4,"sources":sources,"status":"realistic_style_preview_requested","seams_optimized":false,"game_integrated":false},"\t"))
	print("REINFORCED_REALISTIC_WALL_OK six unique sources")
	quit()
