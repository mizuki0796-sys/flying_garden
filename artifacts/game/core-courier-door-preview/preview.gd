extends SceneTree

const OUT := "res://../.codex_tmp/core-courier-frames/"
const FPS := 24
const FRAME_COUNT := 204

class DoorStudy extends Node2D:
	const Courier = preload("res://scripts/island_courier.gd")
	const DOOR := Rect2(369, 654, 116, 138)
	var bot := Courier.new()
	var master: ImageTexture
	var time := 0.0

	func ramp(start: float, finish: float) -> float:
		return smoothstep(start, finish, time)

	func _draw() -> void:
		# A fixed crop of the approved board, in master-image coordinates.
		draw_set_transform(Vector2(0, -145))
		draw_texture(master, Vector2.ZERO)
		var open := ramp(0.45, 1.23) - ramp(2.65, 3.35) + ramp(4.72, 5.50) - ramp(7.10, 7.88)
		var emerge := ramp(1.24, 2.27) - ramp(6.10, 7.06)
		var travel := ramp(1.7, 3.55) - ramp(5.35, 6.65)
		if open > 0.0:
			draw_rect(DOOR, Color("#291c16"))
		if emerge > 0.0:
			var center := Vector2(434 + 169 * travel, 728 + 109 * emerge + 57 * travel + sin(travel * PI) * 23)
			var scale_factor := 2.9 + 4.4 * travel
			# The runtime renderer supplies the sprite, emergence size and wing cycle.
			bot.state = Courier.State.ROAM
			bot.core = Vector2i.ZERO
			bot.emergence = emerge
			draw_set_transform(center - Vector2(0,145) - Vector2(0, lerpf(4.0,-26.0,emerge)) * scale_factor, 0, Vector2.ONE * scale_factor)
			bot.draw(self, Vector2.ZERO, time)
		if open > 0.0:
			draw_set_transform(Vector2(0,-145))
			var angle := deg_to_rad(81.0) * open
			var left := DOOR.position
			var right := left + Vector2(DOOR.size.x * cos(angle), 28.0 * sin(angle))
			var down := Vector2(0, DOOR.size.y)
			var corners := PackedVector2Array([left, right, right + down, left + down])
			var uv := PackedVector2Array()
			for point: Vector2 in [DOOR.position, DOOR.position + Vector2(DOOR.size.x,0), DOOR.end, DOOR.position + down]:
				uv.append(point / master.get_size())
			draw_polygon(corners, PackedColorArray([Color.WHITE]), uv, master)

func _init() -> void:
	call_deferred("render_movie")

func render_movie() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(808, 832)
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage := DoorStudy.new()
	var master_image := Image.load_from_file(ProjectSettings.globalize_path("res://../artifacts/game/core-courier-door-preview/walnut-master.png"))
	if master_image == null or master_image.is_empty():
		quit(1)
		return
	stage.master = ImageTexture.create_from_image(master_image)
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	viewport.add_child(stage)
	for index in FRAME_COUNT:
		stage.time = index / float(FPS)
		stage.queue_redraw()
		await RenderingServer.frame_post_draw
		var frame := viewport.get_texture().get_image()
		if frame.save_png(OUT + "%04d.png" % index) != OK:
			quit(1)
			return
	quit()

