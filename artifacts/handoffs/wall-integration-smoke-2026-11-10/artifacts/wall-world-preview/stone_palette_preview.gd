extends SceneTree

const Mix = preload("res://../artifacts/wall-world-preview/stone_mix.gd")
const OUT := "res://../artifacts/wall-world-preview/"
const GEMS := [Rect2i(398,260,28,32),Rect2i(143,380,31,31),Rect2i(785,197,34,37),Rect2i(657,340,35,38),Rect2i(1094,175,33,35),Rect2i(1314,387,35,36),Rect2i(332,532,37,39),Rect2i(301,721,42,38),Rect2i(625,568,35,34),Rect2i(838,614,35,35),Rect2i(1188,521,27,28),Rect2i(1311,655,28,29),Rect2i(1036,739,27,28)]

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Mix.SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var wall := Mix.Wall.new()
	wall.patch = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(OUT+"stone-mix-patch.png")))
	viewport.add_child(wall)
	await process_frame
	await RenderingServer.frame_post_draw
	var before := viewport.get_texture().get_image()
	var mask := Image.create(Mix.SIZE.x,Mix.SIZE.y,false,Image.FORMAT_RGBA8)
	for y in range(110,826):
		for x in range(60,1428):
			var c := before.get_pixel(x,y)
			# Moss and warm mineral colors are outside the grey/purple stone palette.
			if c.g > c.b*1.12 or c.r > c.b*1.35 or maxf(c.r,maxf(c.g,c.b)) > 0.86: continue
			var protected := false
			for gem in GEMS:
				if gem.has_point(Vector2i(x,y)): protected = true; break
			if not protected: mask.set_pixel(x,y,Color.WHITE)
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.texture = ImageTexture.create_from_image(before)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var material := ShaderMaterial.new()
	material.shader = load("res://art_templates/complex_ui/stone_palette.gdshader")
	material.set_shader_parameter("stone_mask",ImageTexture.create_from_image(mask))
	sprite.material = material
	wall.hide()
	viewport.add_child(sprite)
	await process_frame
	await RenderingServer.frame_post_draw
	var after := viewport.get_texture().get_image()
	var changed := 0
	var outside := 0
	var colors := {}
	for y in range(Mix.SIZE.y):
		for x in range(Mix.SIZE.x):
			if mask.get_pixel(x,y).a > 0.0: colors[after.get_pixel(x,y).to_html()] = true
			if before.get_pixel(x,y) != after.get_pixel(x,y):
				changed += 1
				if mask.get_pixel(x,y).a == 0.0: outside += 1
	assert(changed > 0 and outside == 0)
	assert(colors.size() > 4)
	assert(after.save_png(ProjectSettings.globalize_path(OUT+"stone-mix-wall-unified.png")) == OK)
	assert(mask.save_png(ProjectSettings.globalize_path(OUT+"stone-palette-mask.png")) == OK)
	var report := FileAccess.open(OUT+"stone-palette-verification.json",FileAccess.WRITE)
	report.store_string(JSON.stringify({"changed_pixels":changed,"outside_stone_mask_changed":outside,"stone_color_count":colors.size(),"palette_anchors":["#4b4455","#726c7c","#989498","#bcb5ac"],"source_images_modified":false,"game_integrated":false},"\t"))
	print("STONE_PALETTE_OK changed=",changed," outside=",outside," stone_colors=",colors.size())
	quit()
