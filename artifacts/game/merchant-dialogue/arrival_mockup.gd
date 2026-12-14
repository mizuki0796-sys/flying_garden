extends SceneTree

const Portrait = preload("res://scripts/merchant_dialogue_portrait.gd")
const DIR := "res://../artifacts/game/"

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var backdrop := Image.load_from_file(ProjectSettings.globalize_path(DIR+"merchant-departed-preview.png"))
	assert(backdrop.get_size() == Vector2i(1152,648))
	var board := SubViewport.new()
	board.size = backdrop.get_size()
	board.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(board)
	var scene := Sprite2D.new()
	scene.centered = false
	scene.texture = ImageTexture.create_from_image(backdrop)
	board.add_child(scene)
	var elder := Portrait.new()
	elder.size = Vector2(200,200)
	elder.position = Vector2(973,480)
	elder.pivot_offset = Vector2(101,190)
	elder.rotation = deg_to_rad(-9)
	board.add_child(elder)
	elder.react("greet")
	elder.set_process(false)
	var bubble := Panel.new()
	bubble.position = Vector2(722,549)
	bubble.size = Vector2(270,73)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#fff5da")
	style.border_color = Color("#7a6950")
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	style.shadow_size = 3
	style.shadow_offset = Vector2(0,2)
	bubble.add_theme_stylebox_override("panel",style)
	board.add_child(bubble)
	for inset in [0,2]:
		var tail := Polygon2D.new()
		tail.color = style.border_color if inset == 0 else style.bg_color
		tail.polygon = PackedVector2Array([Vector2(268-inset,25+inset),Vector2(285-inset*2,35),Vector2(268-inset,42-inset)])
		bubble.add_child(tail)
	for entry in [["风车帽爷爷",14,Vector2(17,8),"#537051"],["哟，田里都冒芽啦！",22,Vector2(16,29),"#443b31"]]:
		var label := Label.new()
		label.text = entry[0]
		label.position = entry[2]
		label.add_theme_font_size_override("font_size",entry[1])
		label.add_theme_color_override("font_color",Color(entry[3]))
		bubble.add_child(label)
	if "--animate" in OS.get_cmdline_user_args():
		await capture_greeting(board,elder,bubble)
		quit()
		return
	await RenderingServer.frame_post_draw
	var shot := board.get_texture().get_image()
	assert(shot.save_png(ProjectSettings.globalize_path(DIR+"merchant-dialogue/arrival-peek.png")) == OK)
	quit()

func capture_greeting(board: SubViewport, elder: Control, bubble: Control) -> void:
	var dir := ProjectSettings.globalize_path("res://../.codex_tmp/merchant-peek-frames/")
	assert(DirAccess.make_dir_recursive_absolute(dir) == OK)
	# Work in source-atlas pixels. The cuff anchors the wave; face and coat stay still.
	var wave := ShaderMaterial.new()
	wave.shader = Shader.new()
	wave.shader.code = """
		shader_type canvas_item;
		uniform float swing = 0.0;
		void fragment() {
			vec2 p = UV / TEXTURE_PIXEL_SIZE;
			float palm = (1.0 - smoothstep(110.0, 145.0, p.x))
				* smoothstep(1045.0, 1061.0, p.y)
				* (1.0 - smoothstep(1128.0, 1150.0, p.y));
			float a = swing * palm;
			vec2 wrist = vec2(89.0,1141.0);
			vec2 q = p - wrist;
			vec2 sample_pos = wrist + vec2(q.x*cos(a)+q.y*sin(a), -q.x*sin(a)+q.y*cos(a));
			COLOR = texture(TEXTURE, sample_pos * TEXTURE_PIXEL_SIZE);
		}
	"""
	elder.material = wave
	var rest := elder.position
	var rest_tilt := elder.rotation
	var speech_pos := bubble.position
	for frame in 144:
		var t := frame / 24.0
		var enter := smoothstep(0.25,1.10,t)
		var leave := smoothstep(4.85,5.65,t)
		var progress := enter*(1.0-leave)
		elder.visible = progress > 0.0
		elder.position = (rest + Vector2(91,180)*(1.0-progress)).round()
		elder.rotation = lerpf(deg_to_rad(4),rest_tilt,progress)
		var phase := clampf((t-1.10)/1.30,0,1)
		wave.set_shader_parameter("swing",0.32*sin(phase*TAU*2.0)*sin(phase*PI))
		var speech := smoothstep(1.12,1.36,t)*(1.0-smoothstep(4.57,4.84,t))
		bubble.visible = speech > 0
		bubble.modulate.a = speech
		bubble.position = (speech_pos + Vector2(8,1)*(1-speech)).round()
		await RenderingServer.frame_post_draw
		assert(board.get_texture().get_image().save_png(dir+"frame-%03d.png"%frame) == OK)
