extends Control

const POSES := preload("res://assets/pixel_v2/characters/merchant_dialogue_poses.png")
const CELLS := {"idle":0, "puzzled":1, "shy":2, "laugh":3, "refuse":4, "greet":6, "remind":7, "agree":8}
var expression := "idle"
var elapsed := 1.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(elapsed < 1.0)

func react(value: String) -> void:
	expression = value
	elapsed = 0.0
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	elapsed = minf(1.0, elapsed + delta)
	queue_redraw()
	if elapsed >= 1.0: set_process(false)

func _draw() -> void:
	var index: int = CELLS[expression]
	var source := Rect2((index % 3)*418, [0,413,828][floori(index/3.0)], 418,413)
	var side := minf(size.x,size.y)
	var beat := sin(elapsed * PI)
	var shift := Vector2.ZERO
	var tilt := 0.0
	match expression:
		"laugh": shift.y = -0.038 * absf(sin(elapsed*TAU)) * beat
		"refuse": tilt = 0.047 * sin(elapsed*TAU*1.5) * beat
		"agree","shy": shift.y = 0.029 * beat
		"greet","puzzled","remind": tilt = -0.023 * beat
	draw_set_transform(Vector2(size.x/2,size.y) + shift*side,tilt,Vector2.ONE)
	draw_texture_rect_region(POSES,Rect2(-side/2,-side,side,side),source)
