extends SceneTree

const OUTPUT := "res://../artifacts/game/grapple-flight/"

class Preview extends "res://tests/engine_wheel_preview_canvas.gd":
	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0, Vector2(820, 400) / VIEW_SIZE)
		_draw_sky()
		draw_set_transform(Vector2(145, 284), 0, Vector2.ONE * 3)
		var state := hook_state
		if baseline_mode:
			hook_state = HOOK_READY
		_draw_building(grapple_hut_texture, GRAPPLE_BUILDING_OFFSET, GRAPPLE_WIDTH, "grapple")
		if hook_state != HOOK_READY:
			var layers := {}
			_queue_flying_hook(layers, grapple_hut_texture, _hook_origin())
			_draw_depth_layers(layers)
		hook_state = state

	func _hook_sway_angle() -> float:
		return 0.0 if baseline_mode else super._hook_sway_angle()

func _init() -> void:
	call_deferred("run")

func capture(preview: Preview) -> Image:
	preview.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func run() -> void:
	root.size = Vector2i(820, 400)
	root.content_scale_size = root.size
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT + "frames"))
	var preview := Preview.new()
	root.add_child(preview)
	preview.island_pos = Vector2.ZERO
	preview.island_tiles = [{"facility": "grapple", "cell": Vector2i.ZERO}]
	preview.explorer = preload("res://scripts/exploration_ship.gd").new(preview)
	preview.hook_dir = Vector2(1, -0.22).normalized()
	for frame in range(96):
		preview.animation_time = frame / 20.0
		if frame == 44:
			preview.hook_state = preview.HOOK_EXTEND
		if frame == 59:
			preview._cancel_hook()
		preview._update_hook(1.0 / 40.0)
		preview.baseline_mode = true
		var original := await capture(preview)
		preview.baseline_mode = false
		var current := await capture(preview)
		if current.save_png(OUTPUT + "frames/frame-%03d.png" % frame) != OK:
			quit(1)
			return
		if frame == 58:
			var tip := Vector2i(Vector2(145, 284) + 3 * preview.hook_pos)
			var head := Rect2i(tip - Vector2i(23, 28), Vector2i(30, 54))
			if current.get_region(head).get_data() == original.get_region(head).get_data():
				push_error("Flying hook missing at full extension or duplicated on the hut")
				quit(1)
				return
		var motion_area := Rect2i(248, 65, 572, 230) if preview.hook_state != preview.HOOK_READY else Rect2i(238, 177, 128, 107)
		if frame in [12, 36, 84] and current.get_region(motion_area).get_data() == original.get_region(motion_area).get_data():
			push_error("Docked hook is static at frame %d" % frame)
			quit(1)
			return
		original.fill_rect(motion_area, Color.BLACK)
		current.fill_rect(motion_area, Color.BLACK)
		if current.get_data() != original.get_data():
			push_error("Unexpected pixels at frame %d" % frame)
			quit(1)
			return
	if preview.hook_state != preview.HOOK_READY:
		push_error("Hook did not return")
		quit(1)
		return
	print("96 frames verified: docked swing, full extension, return and resumed swing")
	quit()
