extends SceneTree

const OUT := "res://../artifacts/wall-world-preview/"
const SIZE := Vector2i(1404,870)
# Whole masonry spans bounded by mortar, never a stripe cutting through a face.
const SPANS := [[314,748,748,1250],[376,606,798,1042],[314,748,748,1250],[68,1336],[68,1336],[376,606,824,1200],[314,792,792,1190],[376,606,824,1200]]
const DETAILS := [Rect2i(1000,445,85,48),Rect2i(1140,540,90,43),Rect2i(980,608,100,46),Rect2i(1250,695,78,42),Rect2i(120,548,65,34),Rect2i(385,620,70,37)]

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var base := Image.load_from_file(ProjectSettings.globalize_path(OUT+"concrete-green-wall.png"))
	base.convert(Image.FORMAT_RGBA8)
	var repair := Image.load_from_file(ProjectSettings.globalize_path(OUT+"concrete-joined-v2-raw.png"))
	repair.resize(SIZE.x,SIZE.y,Image.INTERPOLATE_NEAREST)
	var patch := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	var mask := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	for row in range(8):
		for index in range(0,SPANS[row].size(),2):
			for y in range(112+row*79,112+(row+1)*79):
				for x in range(SPANS[row][index],SPANS[row][index+1]):
					var c := base.get_pixel(x,y)
					var n := repair.get_pixel(x,y)
					# Keep existing vegetation; reject any newly moved green from the repair.
					if c.g > c.r+0.015 and c.g > c.b+0.015: continue
					if n.g > n.r+0.015 and n.g > n.b+0.015: continue
					var protected := false
					for detail in DETAILS:
						if detail.has_point(Vector2i(x,y)): protected = true; break
					if protected: continue
					patch.set_pixel(x,y,n)
					mask.set_pixel(x,y,Color.WHITE)
	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	for layer in [base,patch]:
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.texture = ImageTexture.create_from_image(layer)
		viewport.add_child(sprite)
	await process_frame
	await RenderingServer.frame_post_draw
	var after := viewport.get_texture().get_image()
	var outside := 0
	var changed := 0
	for y in range(SIZE.y):
		for x in range(SIZE.x):
			if base.get_pixel(x,y) != after.get_pixel(x,y):
				changed += 1
				if mask.get_pixel(x,y).a == 0.0: outside += 1
	assert(changed > 0 and outside == 0)
	assert(after.save_png(ProjectSettings.globalize_path(OUT+"concrete-joined-v2.png")) == OK)
	assert(patch.save_png(ProjectSettings.globalize_path(OUT+"concrete-joined-v2-patch.png")) == OK)
	assert(mask.save_png(ProjectSettings.globalize_path(OUT+"concrete-joined-v2-mask.png")) == OK)
	var report := FileAccess.open(OUT+"concrete-joined-v2-verification.json",FileAccess.WRITE)
	report.store_string(JSON.stringify({"changed_pixels":changed,"outside_mask_changed":outside,"plants_preserved":true,"game_integrated":false,"status":"candidate_pending_review"},"\t"))
	print("CONCRETE_JOIN_V2_OK changed=",changed," outside=",outside)
	quit()
