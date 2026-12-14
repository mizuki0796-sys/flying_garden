extends SceneTree

class SkyPreview extends "res://tests/engine_wheel_preview_canvas.gd":
	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		_draw_sky()

func _init() -> void:
	call_deferred("run")

func capture(sky: SkyPreview) -> Image:
	sky.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func cloud_corner(img: Image, area: Rect2i) -> Vector2i:
	var corner := area.end
	for y in range(area.position.y, area.end.y):
		var clear_sky := img.get_pixel(650, y)
		for x in range(area.position.x, area.end.x):
			if img.get_pixel(x, y) != clear_sky:
				corner = corner.min(Vector2i(x, y))
	return corner

func run() -> void:
	root.size = Vector2i(1152, 648)
	root.content_scale_size = root.size
	var sky := SkyPreview.new()
	root.add_child(sky)
	sky.camera_world = sky.world_origin
	var before := await capture(sky)
	sky.island_pos += Vector2(100, 50)
	var fixed_camera := await capture(sky)
	if fixed_camera.get_data() != before.get_data():
		push_error("Moving only the island dragged the sky")
		quit(1)
		return
	sky.camera_world += Vector2(100, 50)
	var after := await capture(sky)
	var near_area := Rect2i(0, 110, 380, 180)
	var far_area := Rect2i(420, 60, 150, 55)
	if cloud_corner(after, near_area) - cloud_corner(before, near_area) != Vector2i(-50, -25) or cloud_corner(after, far_area) - cloud_corner(before, far_area) != Vector2i(-20, -10):
		push_error("Cloud layers did not scroll opposite the camera at their respective depths")
		quit(1)
		return
	print("Cloud parallax verified against rendered pixels on both axes")
	quit()
