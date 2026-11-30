extends RefCounted

const TEXTURE := preload("res://assets/pixel_v2/facilities/core_walnut.png")
const BASE := Vector2(6, 20)
const TOP_LEFT := BASE - Vector2(44, 76)
const DOOR := Rect2i(38, 53, 14, 16)
const MOUTH := TOP_LEFT + Vector2(DOOR.position) + Vector2(9, 9)
const WIDTHS := [14, 13, 11, 9, 7, 5, 3, 2]
const DROPS := [0, 0, 1, 1, 2, 2, 3, 3]

static func draw_body(canvas: Node2D, origin: Vector2, pose: int) -> void:
	canvas.draw_texture(TEXTURE, origin)
	if pose == 0: return
	var door := origin + Vector2(DOOR.position)
	canvas.draw_rect(Rect2(door, DOOR.size), Color("#32251d"))
	canvas.draw_rect(Rect2(door + Vector2(13, 1), Vector2(1, 14)), Color("#533923"))
	canvas.draw_rect(Rect2(door + Vector2(1, 15), Vector2(13, 1)), Color("#765034"))

static func draw_leaf(canvas: Node2D, origin: Vector2, pose: int) -> void:
	if pose == 0: return
	var door := origin + Vector2(DOOR.position)
	var width: int = WIDTHS[pose]
	var drop: int = DROPS[pose]
	for x in width:
		var source_x := floori((x + 0.5) * DOOR.size.x / width)
		var y := roundi(float(x * drop) / (width - 1))
		var target := Rect2(door + Vector2(x, y), Vector2(1, DOOR.size.y))
		canvas.draw_texture_rect_region(TEXTURE, target, Rect2(DOOR.position + Vector2i(source_x, 0), Vector2i(1, DOOR.size.y)))
	if pose >= 4:
		canvas.draw_rect(Rect2(door + Vector2(width - 1, drop), Vector2(1, DOOR.size.y)), Color("#664025"))
