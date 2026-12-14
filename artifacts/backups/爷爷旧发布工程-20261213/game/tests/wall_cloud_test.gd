extends SceneTree

const OUT := "res://../artifacts/game/wall-clouds/"

class Scene extends "res://scripts/main.gd":
	var clouds_visible := true

	func _draw_cloud(region: Rect2, start: Vector2, magnification: float, speed: float, tint: Color) -> void:
		if clouds_visible:
			super._draw_cloud(region, start, magnification, speed, tint)

func _init() -> void:
	call_deferred("run")

func capture(game: Scene) -> Image:
	game.queue_redraw()
	for i in range(3):
		await process_frame
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func run() -> void:
	root.size = Vector2i(1152, 648)
	root.content_scale_size = root.size
	var game := Scene.new()
	root.add_child(game)
	game._start_demo()
	game.set_process(false)
	game.set_physics_process(false)
	game.camera_world = game.world_origin
	game.camera_zoom = 0.45
	game.animation_time = 0.0
	game.notice_label.hide()
	var with_clouds := await capture(game)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	if with_clouds.save_png(OUT + "after.png") != OK:
		quit(1)
		return
	game.clouds_visible = false
	var without_clouds := await capture(game)
	if without_clouds.save_png(OUT + "without-clouds.png") != OK:
		quit(1)
		return
	# At this zoom the north wall ends at y=196, midway through the near cloud.
	var wall := Rect2i(192, 174, 74, 18)
	var shadow := Rect2i(192, 200, 74, 25)
	if with_clouds.get_region(wall).get_data() != without_clouds.get_region(wall).get_data():
		push_error("Clouds covered the solid wall")
		quit(1)
		return
	var brightest := 0.0
	for y in range(shadow.position.y, shadow.end.y):
		for x in range(shadow.position.x, shadow.end.x):
			brightest = maxf(brightest, with_clouds.get_pixel(x, y).r - without_clouds.get_pixel(x, y).r)
	if brightest < 0.4:
		push_error("Wall shadow obscured the near cloud (peak red difference %s)" % brightest)
		quit(1)
		return
	# Open the wall cell behind the same cloud. Its exposed gray base still occludes it.
	var center := game._screen_to_world(Vector2(215, 185))
	var cell := Vector2i(((center - game.wall.ring_center()) / Scene.IslandTiles.CELL_SIZE).floor())
	game.wall.hp_left[cell] = 0.0
	game.wall.mask_dirty = true
	var breach := await capture(game)
	game.clouds_visible = true
	var cloudy_breach := await capture(game)
	var sample := Rect2i(211, 181, 8, 8)
	if breach.get_region(sample).get_data() == without_clouds.get_region(sample).get_data() or breach.get_region(sample).get_data() != cloudy_breach.get_region(sample).get_data():
		push_error("Breached wall must expose its base and still occlude the cloud")
		quit(1)
		return
	print("Wall/cloud overlap verified at the shadow, solid wall and breached cell")
	quit()
