extends SceneTree

const Original = preload("res://../artifacts/wall-world-preview/wood_mix_12.gd")
const OUT := "res://../artifacts/wall-world-preview/"

class Joined extends Original.Wall:
	var plain: Array[Texture2D] = []
	var patches: Array[Rect2] = []
	var protected: Array[Rect2] = []
	var enabled := true

	func _ready() -> void:
		super._ready()
		for i in range(1,7):
			plain.append(ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://../asset-library/01_islands_sky/flying_garden_wall_tiles_v1/wood_variants_a/a%d.png" % i))))

	func _draw() -> void:
		super._draw()
		patches.clear()
		protected.clear()
		if not enabled: return
		var cell := TOP.size*SCALE
		var pending: Array = []
		# Match the existing terrain join: copy interior artwork across shared bevels.
		for y in range(2):
			for x in range(4):
				var p := Vector2(60,115)+Vector2(x,y+1)*cell
				var index: int = LAYOUT[y][x][1]-1
				var edges := [118,365,590,815,1040,1288]
				for log_index in range(5):
					var left: float = edges[log_index]
					var right: float = edges[log_index+1]
					if x == 0 and log_index == 0: left += 18
					if x == 3 and log_index == 4: right -= 18
					var depth: float = [130,166,112,148,130][(log_index+x+y)%5]
					var destination := Rect2(p+Vector2((left-TOP.position.x)*SCALE,-38*SCALE),Vector2((right-left)*SCALE,(38+depth)*SCALE))
					var source := Rect2(left,690,right-left,38+depth)
					pending.append([plain[index],destination,source])
		# Preserve decoration pixels even where a shared border crosses them.
		var guards := {
			1:[Rect2(850,800,220,160)],
			2:[Rect2(270,160,170,180),Rect2(1110,100,178,210)],
			3:[],
			4:[Rect2(118,820,1170,92)],
			5:[],
			6:[Rect2(550,100,210,120),Rect2(118,800,1170,112)],
		}
		for y in range(3):
			for x in range(4):
				if not LAYOUT[y][x][0]: continue
				for source in guards[LAYOUT[y][x][1]]:
					var destination := Rect2(Vector2(60,115)+Vector2(x,y)*cell+(source.position-TOP.position)*SCALE,source.size*SCALE)
					protected.append(destination)
		for patch in pending:
			var parts: Array[Rect2] = [patch[1]]
			for guard in protected:
				var next: Array[Rect2] = []
				for part in parts:
					var cut := part.intersection(guard)
					if not cut.has_area():
						next.append(part)
						continue
					for remainder in [Rect2(part.position,Vector2(part.size.x,cut.position.y-part.position.y)),Rect2(Vector2(part.position.x,cut.end.y),Vector2(part.size.x,part.end.y-cut.end.y)),Rect2(Vector2(part.position.x,cut.position.y),Vector2(cut.position.x-part.position.x,cut.size.y)),Rect2(Vector2(cut.end.x,cut.position.y),Vector2(part.end.x-cut.end.x,cut.size.y))]:
						if remainder.has_area(): next.append(remainder)
				parts = next
			for part in parts:
				var source := Rect2(patch[2].position+(part.position-patch[1].position)/SCALE,part.size/SCALE)
				draw_texture_rect_region(patch[0],part,source)
				patches.append(part)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1524,950)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var view := Joined.new()
	view.enabled = false
	viewport.add_child(view)
	await process_frame
	await RenderingServer.frame_post_draw
	var before := viewport.get_texture().get_image()
	view.enabled = true
	view.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var after := viewport.get_texture().get_image()
	var mask := Image.create(1524,950,false,Image.FORMAT_RGBA8)
	var changes := 0
	var outside := 0
	var protected_changes := 0
	for y in range(950):
		for x in range(1524):
			var p := Vector2(x+0.5,y+0.5)
			var allowed := false
			for rect in view.patches:
				if rect.has_point(p): allowed = true; break
			var guarded := false
			for rect in view.protected:
				if rect.has_point(p): guarded = true; break
			if allowed and not guarded: mask.set_pixel(x,y,Color.WHITE)
			if before.get_pixel(x,y) != after.get_pixel(x,y):
				changes += 1
				if not allowed: outside += 1
				if guarded: protected_changes += 1
	assert(changes > 0)
	assert(outside == 0, "Pixels outside seam changed: %d" % outside)
	assert(protected_changes == 0, "Protected decoration changed: %d" % protected_changes)
	assert(after.save_png(ProjectSettings.globalize_path(OUT+"wood-joined-candidate.png")) == OK)
	assert(mask.save_png(ProjectSettings.globalize_path(OUT+"wood-joined-mask.png")) == OK)
	var comparison := Image.create(3048,950,false,Image.FORMAT_RGBA8)
	comparison.blit_rect(before,Rect2i(0,0,1524,950),Vector2i.ZERO)
	comparison.blit_rect(after,Rect2i(0,0,1524,950),Vector2i(1524,0))
	assert(comparison.save_png(ProjectSettings.globalize_path(OUT+"wood-joined-before-after.png")) == OK)
	var hashes := {}
	for folder in ["wood_variants_a","wood_variants_aged_v1"]:
		for i in range(1,7):
			var path := "res://../asset-library/01_islands_sky/flying_garden_wall_tiles_v1/%s/a%d.png" % [folder,i]
			hashes[folder+"/a%d.png" % i] = FileAccess.get_sha256(path)
	var report := FileAccess.open(OUT+"wood-joined-verification.json",FileAccess.WRITE)
	report.store_string(JSON.stringify({"status":"candidate_pending_user_approval","changed_pixels":changes,"outside_seams_changed":outside,"protected_decoration_changed":protected_changes,"source_sha256":hashes,"game_integrated":false},"\t"))
	print("WOOD_JOIN_OK changed=",changes," outside=",outside," protected=",protected_changes)
	quit()
