extends SceneTree

func _init() -> void:
	call_deferred("record")

func record() -> void:
	root.size = Vector2i(1152, 648)
	root.content_scale_size = root.size
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var game = current_scene
	game._start_demo()
	game.development.tech.engine = 1
	game.development.tech.hook = 1
	game.development.tile_at(Vector2i(0, -2)).facility = "power"
	game.development.tile_at(Vector2i(2, 0)).facility = "grapple"
	game.development.sync()
	game._set_view_mode(game.VIEW_FOCUS)
	game.middle_dragging = true # Keep off-screen capture from triggering edge pan.
	game.camera_zoom_target = 1.05
	game.camera_zoom = 1.05
	game.notice_time = 0
	game.notice_label.hide()
	Input.action_press("move_right")
	await create_timer(3.0).timeout
	var start_x: float = game.island_pos.x
	for frame in range(60):
		for step in range(6):
			await physics_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if image.save_png("res://../artifacts/game/cloud-parallax/frames/frame-%03d.png" % frame) != OK:
			quit(1)
			return
	Input.action_release("move_right")
	var advance: float = game.island_pos.x - start_x
	print("Rightward island travel during capture: ", advance)
	quit(0 if advance > 30.0 else 1)

