extends Control

const WEATHER = preload("res://assets/ui/mosaic_weather.png")
const RAIL = preload("res://assets/ui/mosaic_rail.png")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = preload("res://assets/ui/mosaic_palette.tres")

func _draw() -> void:
	draw_texture(WEATHER, Vector2.ZERO)
	draw_texture(RAIL, Vector2(size.x - RAIL.get_width(), 4))
