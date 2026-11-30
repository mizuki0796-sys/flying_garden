extends SceneTree
const OUT := "res://../artifacts/game/tree-weather/"
class Preview extends Node2D:
	const Tiles = preload("res://scripts/island_tiles.gd")
	var texture := preload("res://scripts/pixel_terrain.gd").approved_tree()
	var time := 600.0
	var wind := 0.12
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 640, 480), Color("#b2cbd0"))
		var tiles := [{"cell": Vector2i.ZERO, "kind": "tree", "facility": "", "hp": 100.0}]
		Tiles.draw_ground(self, Vector2(320, 370), tiles, Tiles.CELL_SIZE * 2.0)
		Tiles.draw_decor(self, Vector2(320, 370), tiles, Tiles.CELL_SIZE * 2.0, false, texture, true, time, wind)
func _init() -> void: call_deferred("run")
func run() -> void:
	root.size = Vector2i(640, 480)
	root.content_scale_size = Vector2i(640, 480)
	var preview := Preview.new()
	root.add_child(preview)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "frames"))
	var fixed: PackedByteArray
	for frame in range(100):
		preview.time = 600.0 + frame / 20.0
		preview.wind = move_toward(preview.wind, 1.6 if frame < 50 else 0.12, 0.7 / 20.0)
		preview.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var ground := img.get_region(Rect2i(0, 372, 640, 108)).get_data()
		if frame == 0: fixed = ground
		if ground != fixed: push_error("Tree animation changed ground below root"); quit(1); return
		if img.save_png(OUT + "frames/frame-%03d.png" % frame) != OK: quit(1); return
	print("TREE WEATHER PREVIEW: 100 frames, fixed ground unchanged")
	quit()
