extends SceneTree
class RoomCanvas extends "res://tests/engine_wheel_preview_canvas.gd":
	var room_kind := "water"
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 360, 520), Color("#a9d9d8"))
		draw_set_transform(Vector2(180, 480), 0.0, Vector2(3, 3))
		_draw_building(water_grain_hut_texture, Vector2.ZERO, 88.0, room_kind)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
func _init() -> void:
	call_deferred("run")
func run() -> void:
	root.size = Vector2i(360, 520)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(360, 520)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var canvas := RoomCanvas.new()
	viewport.add_child(canvas)
	canvas.animation_time = 1.2
	for kind in ["water", "energy"]:
		canvas.room_kind = kind
		canvas.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var filename := "storage-room.png" if kind == "water" else "conversion-room.png"
		assert(viewport.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../artifacts/game/energy-rooms/" + filename)) == OK)
	quit()
