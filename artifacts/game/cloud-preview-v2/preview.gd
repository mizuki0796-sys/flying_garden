extends SceneTree

class CloudPreview extends "res://tests/engine_wheel_preview_canvas.gd":
	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	func _draw() -> void:
		_draw_sky()

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(1152, 648)
	root.content_scale_size = root.size
	var sky := CloudPreview.new()
	root.add_child(sky)
	for i in range(60):
		sky.animation_time = i / 10.0
		sky.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if img.save_png("res://../artifacts/game/cloud-preview-v2/frames/frame-%03d.png" % i) != OK:
			quit(1)
			return
	print("Captured 60 sky-only frames")
	quit()


