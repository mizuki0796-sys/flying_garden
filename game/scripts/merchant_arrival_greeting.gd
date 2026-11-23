extends Control

const Portrait = preload("res://scripts/merchant_dialogue_portrait.gd")
const FAREWELL_SECONDS := 5.0
const ELDER_POS := Vector2(-179,-168)

var elder := Portrait.new()
var bubble := PanelContainer.new()
var line := Label.new()
var speaker := Label.new()
var choices := GridContainer.new()
var phase := ""
var replying := false
var speech_tween: Tween

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(elder)
	elder.size = Vector2(200,200)
	elder.pivot_offset = Vector2(101,190)
	var wave := ShaderMaterial.new()
	wave.shader = preload("res://shaders/merchant_greeting_wave.gdshader")
	elder.material = wave

	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.texture_filter = Control.TEXTURE_FILTER_NEAREST
	bubble.material = preload("res://assets/ui/mosaic_palette.tres")
	var style := StyleBoxTexture.new()
	style.texture = preload("res://assets/ui/mosaic_weather.png")
	style.texture_margin_left = 34
	style.texture_margin_right = 14
	style.texture_margin_top = 14
	style.texture_margin_bottom = 32
	style.content_margin_left = 27
	style.content_margin_right = 18
	style.content_margin_top = 15
	style.content_margin_bottom = 23
	bubble.add_theme_stylebox_override("panel",style)
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Noto Sans CJK SC"])
	bubble.theme = Theme.new()
	bubble.theme.default_font = font
	add_child(bubble)
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation",12)
	bubble.add_child(content)
	speaker.text = "风车帽爷爷"
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(lines)
	lines.add_theme_constant_override("separation",5)
	for label: Label in [speaker,line]:
		lines.add_child(label)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speaker.add_theme_font_size_override("font_size",12)
	speaker.add_theme_color_override("font_color",Color("#537051"))
	line.add_theme_color_override("font_color",Color("#443b31"))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size",15)
	line.add_theme_constant_override("line_spacing",4)
	choices.columns = 3
	choices.add_theme_constant_override("h_separation",8)
	choices.add_theme_constant_override("v_separation",7)
	choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(choices)
	choices.hide()
	bubble.minimum_size_changed.connect(_layout_bubble)
	_layout_bubble()
	bubble.hide()

func _layout_bubble() -> void:
	bubble.custom_minimum_size.x = 508 if choices.visible else (338 if replying else 230)
	bubble.reset_size()
	bubble.position = Vector2(-286,-14) - bubble.size

func respond(action: String, words: String) -> void:
	replying = true
	elder.material.set_shader_parameter("swing",0.0)
	elder.react(action)
	line.text = words
	bubble.show()
	bubble.modulate.a = 1.0
	if speech_tween: speech_tween.kill()
	line.modulate.a = 0.45
	speech_tween = line.create_tween()
	speech_tween.tween_property(line,"modulate:a",1.0,0.14)

func set_chat(open: bool) -> void:
	speaker.text = "风车帽爷爷"
	choices.visible = open
	if not open:
		replying = false
		phase = ""
		bubble.hide()
	_layout_bubble()

func update_visit(elapsed: float, remaining: float, plots: Array, guiding := false) -> void:
	var progress := smoothstep(0,0.85,elapsed)*smoothstep(0,0.8,remaining)
	elder.position = (ELDER_POS + Vector2(91,180)*(1.0-progress)).round()
	elder.rotation = deg_to_rad(lerpf(4,-9,progress))
	var next := "idle"
	if remaining > 0:
		if elapsed < 4.85: next = "hello"
		if remaining <= FAREWELL_SECONDS: next = "bye"
	if replying:
		if next != "bye" or phase == "bye": return
		replying = false
	if phase == "idle" and next == phase: return
	if next != phase:
		phase = next
		elder.react("idle" if phase == "idle" else "greet")
		elder.set_process(false)
		if phase == "hello":
			line.text = "哟，田里都冒芽啦！" if plots.any(func(plot): return plot.state > 0) else "哟，来看看老朋友！"
			if guiding: line.text = "劳驾，接一下缆绳！\n我这飞船坏了，借你的岛停几天，成吗？"
		elif phase == "bye":
			speaker.text = "风车帽爷爷"
			choices.hide()
			_layout_bubble()
			line.text = "我的船修好了，你的岛也能启程了。\n我这就解缆，下趟带货来！" if guiding else "我得赶路啦，下趟见！"
	var gesture_time := FAREWELL_SECONDS-remaining if phase == "bye" else elapsed-0.85
	var wave := clampf(gesture_time/1.30,0,1)
	elder.material.set_shader_parameter("swing",0.32*sin(wave*TAU*2.0)*sin(wave*PI))
	var opacity := smoothstep(1.0,1.24,elapsed)*(1.0-smoothstep(4.57,4.84,elapsed))
	if phase == "bye":
		opacity = smoothstep(0,0.22,gesture_time)*smoothstep(0.8,1.1,remaining)
	bubble.visible = opacity > 0
	bubble.modulate.a = opacity
