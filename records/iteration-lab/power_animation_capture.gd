extends SceneTree

func _init() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(480, 600)
	root.content_scale_size = Vector2i(480, 600)
	var canvas = load("res://../.codex_tmp/power_animation_canvas.gd").new()
	root.add_child(canvas)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../artifacts/game/power-animation-frames"))
	for frame in range(80):
		canvas.animation_time = frame / 20.0
		canvas.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var result: int = root.get_texture().get_image().save_png("res://../artifacts/game/power-animation-frames/frame-%03d.png" % frame)
		assert(result == OK)
	print("POWER ANIMATION: captured 80 frames using the current game drawing functions")
	canvas.queue_free()
	await process_frame
	quit()
