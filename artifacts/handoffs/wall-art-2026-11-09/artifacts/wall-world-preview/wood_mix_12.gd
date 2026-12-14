extends SceneTree

const OUT := "res://../artifacts/wall-world-preview/"

class Wall extends Node2D:
	# False = original; true = aged. Each of the twelve candidates appears once.
	const LAYOUT := [
		[[false,3],[true,1],[false,5],[true,4]],
		[[true,6],[false,2],[true,3],[false,1]],
		[[false,6],[true,5],[false,4],[true,2]],
	]
	const SCALE := 0.3
	const TOP := Rect2(118,100,1170,812)
	const END := Rect2(118,912,1170,178)
	var textures: Array[Texture2D] = []
	var font := SystemFont.new()

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		font.font_names = PackedStringArray(["Microsoft YaHei"])
		var used := {}
		for row in LAYOUT:
			for item in row:
				var folder := "wood_variants_aged_v1" if item[0] else "wood_variants_a"
				var key := folder+"/a"+str(item[1])+".png"
				assert(not used.has(key))
				used[key] = true
				var path := ProjectSettings.globalize_path("res://../asset-library/01_islands_sky/flying_garden_wall_tiles_v1/"+key)
				textures.append(ImageTexture.create_from_image(Image.load_from_file(path)))
		assert(used.size() == 12)

	func _draw() -> void:
		var ink := Color("#203742")
		draw_rect(Rect2(0,0,1524,950),Color("#eaf2ed"))
		draw_string(font,Vector2(60,48),"原木大墙块 / 12 张候选混排",HORIZONTAL_ALIGNMENT_LEFT,-1,30,ink)
		draw_string(font,Vector2(60,85),"4×3 · 原版 6 张 + 旧化版 6 张 · 每张各用一次",HORIZONTAL_ALIGNMENT_LEFT,-1,22,ink)
		var cell := TOP.size*SCALE
		# Dark wood behind internal alpha notches prevents sky-colored gaps in the stack.
		draw_rect(Rect2(Vector2(60,135),Vector2(cell.x*4,cell.y*3-20)),Color("#49291a"))
		for y in range(3):
			for x in range(4):
				var pos := Vector2(60,115)+Vector2(x,y)*cell
				var texture := textures[y*4+x]
				draw_texture_rect_region(texture,Rect2(pos,cell),TOP)
				if y == 2:
					draw_texture_rect_region(texture,Rect2(pos+Vector2(0,cell.y),END.size*SCALE),END)
		draw_string(font,Vector2(60,933),"仅拼接预览，尚未采用；绳结和植物保留原图，未为接缝重新绘制。",HORIZONTAL_ALIGNMENT_LEFT,-1,20,ink)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var capture := SubViewport.new()
	capture.size = Vector2i(1524,950)
	capture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(capture)
	var wall := Wall.new()
	capture.add_child(wall)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(capture.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT+"wood-mix-12.png")) == OK)
	var report := FileAccess.open(OUT+"wood-mix-12-layout.json",FileAccess.WRITE)
	report.store_string(JSON.stringify({"layout":Wall.LAYOUT,"aged_flag":true,"unique_images":12,"source_top": [118,100,1170,812],"source_end":[118,912,1170,178],"scale":0.3,"status":"preview_only_pending_user_approval"},"\t"))
	print("WOOD_MIX_12_OK: all twelve source images used once; source images unchanged")
	quit()
