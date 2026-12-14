extends SceneTree

const BASE := "res://tests/render_performance_fixture.gd"
var candidate := "F:/the FIRST/flying_garden/.codex_tmp/perf200-probe/fixture.gd"
var tag := "atlas"

func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("fixture="): candidate = arg.trim_prefix("fixture=")
		if arg.begins_with("tag="): tag = arg.trim_prefix("tag=")
	call_deferred("run")

func run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	root.size = Vector2i(1152, 648)
	var out := ProjectSettings.globalize_path("res://../.codex_tmp/perf200-pixels/" + tag + "/")
	DirAccess.make_dir_recursive_absolute(out)
	for source: String in ["baseline","control","candidate"]:
		var g = load(candidate if source == "candidate" else BASE).new()
		root.add_child(g)
		g.set_process(false)
		g.set_physics_process(false)
		g.get_node("HUD").hide()
		g._start_demo()
		g.isolate_island = true
		g.configure(200)
		for plot in g.plots:
			plot.state = 1
			plot.progress = 0.8
		g.island_velocity = Vector2(22.0, 0.0)
		var origin: Vector2 = g.island_pos
		var center: Vector2 = g._island_visual_bounds().get_center()
		for i in range(4):
			var phase := i % 2
			g.island_pos = origin + (Vector2(9.395, -0.812) if phase else Vector2.ZERO)
			g.camera_zoom = g._default_player_zoom() if i < 2 else 2.0
			g.camera_world = g.island_pos + center + (Vector2(7.29, -1.814) if phase else Vector2.ZERO)
			g.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			var err := image.save_png(out + source + "-" + str(i) + ".png")
			if err != OK:
				push_error("save failed")
				quit(2)
				return
		g.free()
		await process_frame
	print("200px captures ready: ", out)
	quit()

