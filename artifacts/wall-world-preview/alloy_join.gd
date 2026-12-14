extends SceneTree

const Original = preload("res://../artifacts/wall-world-preview/alloy_rust_wall.gd")
const OUT := "res://../artifacts/wall-world-preview/"
const SIZE := Vector2i(1383,800)
const BANDS := [Rect2i(474,124,17,592),Rect2i(895,124,17,592),Rect2i(70,395,1243,15)]
const CROP := Rect2i(50,105,1283,630)

class Preview extends Original.Wall:
	var patch: Texture2D
	func _draw() -> void:
		super._draw()
		if patch: draw_texture(patch,Vector2.ZERO)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var view := Preview.new()
	viewport.add_child(view)
	await process_frame
	await RenderingServer.frame_post_draw
	var before := viewport.get_texture().get_image()
	var repair := Image.load_from_file(ProjectSettings.globalize_path(OUT+"alloy-joined-raw.png"))
	assert(not repair.is_empty())
	repair.convert(Image.FORMAT_RGBA8)
	var raw_size := repair.get_size()
	repair.resize(SIZE.x,SIZE.y,Image.INTERPOLATE_NEAREST)
	var patch := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	var mask := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	for band in BANDS:
		patch.blit_rect(repair,band,band.position)
		mask.fill_rect(band,Color.WHITE)
	view.patch = ImageTexture.create_from_image(patch)
	view.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var after := viewport.get_texture().get_image()
	var outside := 0
	var changed := 0
	for y in range(SIZE.y):
		for x in range(SIZE.x):
			if before.get_pixel(x,y) == after.get_pixel(x,y): continue
			changed += 1
			if mask.get_pixel(x,y).a == 0.0: outside += 1
	assert(changed > 0 and outside == 0)
	assert(after.get_region(CROP).save_png(ProjectSettings.globalize_path(OUT+"alloy-joined.png")) == OK)
	assert(patch.save_png(ProjectSettings.globalize_path(OUT+"alloy-joined-patch.png")) == OK)
	assert(mask.save_png(ProjectSettings.globalize_path(OUT+"alloy-joined-mask.png")) == OK)
	var comparison := Image.create(CROP.size.x,CROP.size.y*2,false,Image.FORMAT_RGBA8)
	comparison.blit_rect(before,CROP,Vector2i.ZERO)
	comparison.blit_rect(after,CROP,Vector2i(0,CROP.size.y))
	assert(comparison.save_png(ProjectSettings.globalize_path(OUT+"alloy-joined-comparison.png")) == OK)
	var report := FileAccess.open(OUT+"alloy-joined-verification.json",FileAccess.WRITE)
	assert(report != null)
	report.store_string(JSON.stringify({"changed_pixels":changed,"outside_mask_changed":outside,"bands":[[474,124,17,592],[895,124,17,592],[70,395,1243,15]],"crop":[50,105,1283,630],"raw_size":[raw_size.x,raw_size.y],"reference_sha256":FileAccess.get_sha256(OUT+"alloy-rust-wall.png"),"raw_sha256":FileAccess.get_sha256(OUT+"alloy-joined-raw.png"),"game_integrated":false,"arbitrary_tiling_verified":false},"\t"))
	print("ALLOY_JOIN_OK changed=",changed," outside=",outside)
	quit()


