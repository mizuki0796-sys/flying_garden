extends SceneTree
## Render the actual Godot SpriteFrames at fixed times for the review GIF.
const FRAMES := "res://assets/pixel_v2/characters/wandering_merchant_actions.tres"
const OUT := "res://../artifacts/game/merchant-actions/"
const NAMES := ["puzzled","shy","laugh","refuse","greet","remind","agree"]
const LABELS := ["疑惑 · 摊手","害羞 · 脸红","高兴 · 大笑","不行 · 摇头","到访 · 挥手","提醒 · 竖指","成交 · 点头"]

func _initialize() -> void:
	call_deferred("render_board")

func render_board() -> void:
	var frames := load(FRAMES) as SpriteFrames
	assert(frames != null)
	var board := SubViewport.new()
	board.size = Vector2i(712,356)
	board.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(board)
	var bg := ColorRect.new()
	bg.size = board.size
	bg.color = Color("#e7e1cc")
	board.add_child(bg)
	var sprites: Array[AnimatedSprite2D] = []
	var reference := frames.get_frame_texture("idle",0).get_image()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC"])
	for i in NAMES.size():
		var kind: String = NAMES[i]
		var n := frames.get_frame_count(kind)
		assert(n >= 8 and not frames.get_animation_loop(kind))
		assert(reference.get_data() == frames.get_frame_texture(kind,0).get_image().get_data())
		assert(reference.get_data() == frames.get_frame_texture(kind,n-1).get_image().get_data())
		assert(reference.get_data() != frames.get_frame_texture(kind,3).get_image().get_data())
		var x := 89 + (i%4)*178 + (89 if i>=4 else 0)
		var y := 72 + floori(i/4.0)*176
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = frames
		sprite.animation = kind
		sprite.position = Vector2(x,y)
		sprite.scale = Vector2(2,2)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		board.add_child(sprite)
		sprites.append(sprite)
		var label := Label.new()
		label.text = LABELS[i]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(x-84,y+65)
		label.size.x = 168
		label.add_theme_font_override("font",font)
		label.add_theme_font_size_override("font_size",17)
		label.add_theme_color_override("font_color",Color("#3c4836"))
		board.add_child(label)
	var dir := ProjectSettings.globalize_path(OUT+"frames/")
	DirAccess.make_dir_recursive_absolute(dir)
	for k in 18:
		for s in sprites:
			s.frame = mini(k,frames.get_frame_count(s.animation)-1)
		await RenderingServer.frame_post_draw
		var img := board.get_texture().get_image()
		assert(img.save_png(dir+"frame-%03d.png"%k) == OK)
	print("Verified and rendered seven portrait actions.")
	quit()
