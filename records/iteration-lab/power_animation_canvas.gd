extends "res://scripts/main.gd"

func _ready() -> void:
	_load_pixel_v2_assets()
	wind_strength = 0.15

func _process(_delta: float) -> void:
	pass

func _physics_process(_delta: float) -> void:
	pass

func _unhandled_input(_event: InputEvent) -> void:
	pass

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 600), Color("#a9d9d8"))
	draw_set_transform(Vector2(240, 552), 0.0, Vector2(3, 3))
	_draw_building(power_hut_texture, Vector2.ZERO, 92.0, "power")
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_string(ThemeDB.fallback_font, Vector2(20, 32), "POWER ROOM   %.2f s" % animation_time, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#244d46"))
