extends RefCounted

# Minimum-error hard cut through overlapping source pixels, adapted from wood_join_v2.
# No painted pixels, opacity blending, or spatial blur.
static func wrap_axis(source: Image, overlap: int, horizontal: bool) -> Image:
	var length := source.get_width() if horizontal else source.get_height()
	var lanes := source.get_height() if horizontal else source.get_width()
	assert(overlap > 1 and length > overlap*2)
	var costs: Array[float] = []
	var history: Array = []
	for lane in range(lanes):
		var next: Array[float] = []
		var parents: Array[int] = []
		for i in range(overlap):
			var a := source.get_pixel(i,lane) if horizontal else source.get_pixel(lane,i)
			var b := source.get_pixel(length-overlap+i,lane) if horizontal else source.get_pixel(lane,length-overlap+i)
			var error := absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)
			var parent := i
			var best := 0.0 if lane == 0 else INF
			if lane > 0:
				for previous in range(maxi(1,i-1),mini(overlap-1,i+2)):
					if costs[previous] < best: best = costs[previous]; parent = previous
			if i == 0 or i == overlap-1: error += 1000.0
			next.append(error+best)
			parents.append(parent)
		costs = next
		history.append(parents)
	var cut: Array[int] = []
	cut.resize(lanes)
	var at := costs.find(costs.min())
	for lane in range(lanes-1,-1,-1):
		cut[lane] = at
		at = history[lane][at]
	var size := source.get_size() - (Vector2i(overlap,0) if horizontal else Vector2i(0,overlap))
	var result := Image.create(size.x,size.y,false,Image.FORMAT_RGBA8)
	for y in range(size.y):
		for x in range(size.x):
			var i := x if horizontal else y
			var lane := y if horizontal else x
			var pos := Vector2i(x,y)
			if i < cut[lane]: pos += Vector2i(length-overlap,0) if horizontal else Vector2i(0,length-overlap)
			result.set_pixel(x,y,source.get_pixelv(pos))
	# Wrap boundary continues neighboring source pixels on both sides.
	for lane in range(lanes):
		var first := result.get_pixel(0,lane) if horizontal else result.get_pixel(lane,0)
		var expected := source.get_pixel(length-overlap,lane) if horizontal else source.get_pixel(lane,length-overlap)
		assert(first == expected)
	return result

static func prepare() -> Array[Texture2D]:
	var files := ["wood-joined-v2.png","stone-mix-wall-unified.png","concrete-joined-v2.png","reinforced-continuous-wall.png"]
	# Exclude silhouette, log ends, presentation background and masonry bottom face.
	var crops := [Rect2i(80,220,1360,590),Rect2i(60,110,1368,668),Rect2i(68,112,1268,632),Rect2i(60,70,1650,715)]
	var sizes := [Vector2i(320,160),Vector2i(240,128),Vector2i(240,128),Vector2i(240,128)]
	var textures: Array[Texture2D] = []
	for i in range(4):
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://../wall-world-preview/"+files[i]))
		assert(not img.is_empty())
		img = img.get_region(crops[i])
		img.convert(Image.FORMAT_RGBA8)
		if i == 0 or i == 2:
			img.resize(sizes[i].x,sizes[i].y,Image.INTERPOLATE_NEAREST)
			img = wrap_axis(img,32,true)
			img = wrap_axis(img,32,false)
		assert(img.save_png("res://continuous-%d.png" % i) == OK)
		textures.append(ImageTexture.create_from_image(img))
	return textures

static func render(tree: SceneTree, textures: Array[Texture2D], mode: int, shadow := false, missing: Array[Vector2i] = []) -> Texture2D:
	var cell := Vector2(64,51.2) if mode == 0 else (Vector2(32,25.6) if mode == 1 else Vector2(40,32))
	var start := Vector2(9996,-7) if mode == 0 else (Vector2(9974,-12) if mode == 1 else Vector2(7065,7059))
	var grid := Vector2(23,14) if mode == 0 else (Vector2(46,28) if mode == 1 else Vector2(37,22))
	if shadow and mode == 2:
		start = Vector2(7052,7052)
		grid = Vector2(46,28)
		cell = Vector2(32,25.6)
	var viewport := SubViewport.new()
	viewport.size = Vector2i((grid*cell).round())
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(viewport)
	var rect := ColorRect.new()
	rect.size = Vector2(viewport.size)
	var shader := ShaderMaterial.new()
	shader.shader = load("res://surface.gdshader")
	for i in range(4):
		var name: String = ["wood","rubble","brick","concrete"][i]
		shader.set_shader_parameter(name,textures[i])
		shader.set_shader_parameter(name+"_size",textures[i].get_size())
	for i in range(6):
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://../../asset-library/01_islands_sky/flying_garden_wall_tiles_v1/alloy_rust_variants_v1/a%d.png" % (i+1)))
		assert(img.get_size() == Vector2i(1402,1122))
		shader.set_shader_parameter("alloy%d" % i,ImageTexture.create_from_image(img))
	shader.set_shader_parameter("world_start",start)
	shader.set_shader_parameter("world_size",grid)
	shader.set_shader_parameter("shadow_enabled",shadow)
	var remaining := Image.create(int(grid.x),int(grid.y),false,Image.FORMAT_RGBA8)
	remaining.fill(Color.WHITE)
	for cell_pos in missing:
		var local := cell_pos-Vector2i(start)
		assert(Rect2i(Vector2i.ZERO,Vector2i(grid)).has_point(local))
		remaining.set_pixelv(local,Color.BLACK)
	shader.set_shader_parameter("remaining_cells",ImageTexture.create_from_image(remaining))
	rect.material = shader
	viewport.add_child(rect)
	await tree.process_frame
	await RenderingServer.frame_post_draw
	var img := viewport.get_texture().get_image()
	assert(not img.is_empty())
	var texture := ImageTexture.create_from_image(img)
	viewport.queue_free()
	return texture
