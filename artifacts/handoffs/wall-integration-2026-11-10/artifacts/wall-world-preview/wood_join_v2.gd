extends SceneTree

const Original = preload("res://../artifacts/wall-world-preview/wood_mix_12.gd")
const OUT := "res://../artifacts/wall-world-preview/"
# Only these internal bands may change; the outer silhouette stays original.
const BANDS := [Rect2i(66,310,1392,115),Rect2i(66,552,1392,112)]
const GUARDS := [Rect2i(669,335,24,23),Rect2i(308,378,48,45),Rect2i(1009,383,48,55),Rect2i(1120,335,344,23),Rect2i(60,580,100,26),Rect2i(160,578,100,23),Rect2i(260,571,151,23),Rect2i(320,545,47,43),Rect2i(798,566,51,42),Rect2i(1150,619,68,58),Rect2i(1420,615,38,48)]

class Preview extends Original.Wall:
	var patch: Texture2D
	func _draw() -> void:
		super._draw()
		if patch: draw_texture(patch,Vector2.ZERO)

func _init() -> void:
	call_deferred("run")

# Choose hard, stepped cut boundaries where original and repair agree best.
# No opacity feathering: retain the existing pixel-art edges.
func boundary(base: Image, repair: Image, band: Rect2i) -> Array[int]:
	const STEP := 4
	var width := band.size.x / STEP
	var height := band.size.y / STEP
	var history: Array = []
	var costs: Array[float] = []
	for x in range(width):
		var next: Array[float] = []
		var parents: Array[int] = []
		for y in range(height):
			var cost := 0.0
			for dx in range(STEP):
				var p := band.position+Vector2i(x*STEP+dx,y*STEP)
				var a := base.get_pixelv(p)
				var b := repair.get_pixelv(p)
				cost += absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)
			var parent := y
			var best := INF
			if x > 0:
				for previous in range(maxi(0,y-1),mini(height,y+2)):
					var candidate: float = costs[previous]+absf(previous-y)*0.04
					if candidate < best: best = candidate; parent = previous
			else: best = 0.0
			next.append(cost+best)
			parents.append(parent)
		costs = next
		history.append(parents)
	var index := costs.find(costs.min())
	var result: Array[int] = []
	result.resize(width)
	for x in range(width-1,-1,-1):
		result[x] = band.position.y+index*STEP
		index = history[x][index]
	return result

func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1524,950)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var view := Preview.new()
	viewport.add_child(view)
	await process_frame
	await RenderingServer.frame_post_draw
	var before := viewport.get_texture().get_image()
	var repair := Image.load_from_file(ProjectSettings.globalize_path(OUT+"wood-joined-v2-raw.png"))
	var raw_size := repair.get_size()
	repair.resize(1524,950,Image.INTERPOLATE_NEAREST)
	var patch := Image.create(1524,950,false,Image.FORMAT_RGBA8)
	var mask := Image.create(1524,950,false,Image.FORMAT_RGBA8)
	for band in BANDS:
		var top := boundary(before,repair,Rect2i(band.position,Vector2i(band.size.x,32)))
		var bottom := boundary(before,repair,Rect2i(Vector2i(band.position.x,band.end.y-32),Vector2i(band.size.x,32)))
		for x in range(band.position.x,band.end.x):
			var column: int = (x-band.position.x)/4
			for y in range(top[column],bottom[column]):
				var guarded := false
				for guard in GUARDS:
					if guard.has_point(Vector2i(x,y)): guarded = true; break
				if guarded: continue
				patch.set_pixel(x,y,repair.get_pixel(x,y))
				mask.set_pixel(x,y,Color.WHITE)
	assert(patch.save_png(ProjectSettings.globalize_path(OUT+"wood-joined-v2-patch.png")) == OK)
	assert(mask.save_png(ProjectSettings.globalize_path(OUT+"wood-joined-v2-mask.png")) == OK)
	view.patch = ImageTexture.create_from_image(patch)
	view.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var after := viewport.get_texture().get_image()
	var changed := 0
	var outside := 0
	var protected_changes := 0
	for y in range(950):
		for x in range(1524):
			if before.get_pixel(x,y) == after.get_pixel(x,y): continue
			changed += 1
			if mask.get_pixel(x,y).a == 0.0: outside += 1
			for guard in GUARDS:
				if guard.has_point(Vector2i(x,y)): protected_changes += 1
	assert(changed > 0 and outside == 0 and protected_changes == 0)
	assert(after.save_png(ProjectSettings.globalize_path(OUT+"wood-joined-v2.png")) == OK)
	var comparison := Image.create(3048,950,false,Image.FORMAT_RGBA8)
	comparison.blit_rect(before,Rect2i(0,0,1524,950),Vector2i.ZERO)
	comparison.blit_rect(after,Rect2i(0,0,1524,950),Vector2i(1524,0))
	assert(comparison.save_png(ProjectSettings.globalize_path(OUT+"wood-joined-v2-comparison.png")) == OK)
	var closeup := after.get_region(Rect2i(60,285,1404,405))
	assert(closeup.save_png(ProjectSettings.globalize_path(OUT+"wood-joined-v2-detail.png")) == OK)
	var report := FileAccess.open(OUT+"wood-joined-v2-verification.json",FileAccess.WRITE)
	report.store_string(JSON.stringify({"status":"candidate_pending_user_approval","changed_pixels":changed,"outside_mask_changed":outside,"protected_regions_changed":protected_changes,"raw_size":[raw_size.x,raw_size.y],"raw_sha256":FileAccess.get_sha256(OUT+"wood-joined-v2-raw.png"),"mask_sha256":FileAccess.get_sha256(OUT+"wood-joined-v2-mask.png"),"game_integrated":false},"\t"))
	print("WOOD_JOIN_V2_OK changed=",changed," outside=",outside," protected=",protected_changes)
	quit()
