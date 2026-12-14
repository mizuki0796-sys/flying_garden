extends SceneTree

func _init() -> void:
	call_deferred("show_island")

func show_island() -> void:
	root.size = Vector2i(1152, 648)
	root.content_scale_size = root.size
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var game = current_scene
	game._start_demo()
	var dev = game.development
	dev.tech.engine = 1
	dev.tech.hook = 1
	dev.tile_at(Vector2i(0, -2)).facility = "power"
	dev.tile_at(Vector2i(2, 0)).facility = "grapple"
	dev.sync()
	game._set_view_mode(game.VIEW_FOCUS)
	game.camera_zoom_target = 1.05
	game.camera_zoom = 1.05
	game.notice_time = 0
	game.notice_label.hide()
	game._update_hud()
	await create_timer(0.8).timeout
	var start := Time.get_ticks_usec()
	for frame in range(60):
		while Time.get_ticks_usec() < start + frame * 100000:
			await process_frame
		await RenderingServer.frame_post_draw
		var screen := root.get_texture().get_image()
		if screen.save_png("res://../artifacts/game/cloud-preview-v2/in-game/frames/frame-%03d.png" % frame) != OK:
			push_error("Capture failed at frame %d" % frame)
			return
	print("60 in-game frames captured")
