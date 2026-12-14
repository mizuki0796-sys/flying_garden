extends SceneTree

const FPS := 30
const FRAMES := 234
const OUT := "res://../.codex_tmp/core-door-pixel-frames/"
const MASTER := "res://../artifacts/game/core-courier-door-preview/walnut-master.png"

class IslandPreview extends "res://scripts/main.gd":
	const Bot = preload("res://scripts/island_courier.gd")
	const DOOR := Rect2i(38,53,14,16)
	# Hand-timed pixel poses: face width and how far the latch drops.
	const WIDTHS := [14,13,11,9,7,5,3,2]
	const DROPS := [0,0,1,1,2,2,3,3]
	var walnut: ImageTexture
	var show_core := false
	var preview_bot := Bot.new()

	func _draw_player_tile(tile: Dictionary, plot_index: int) -> void:
		show_core = tile.get("core", false) and tile.facility == "water"
		super._draw_player_tile(tile,plot_index)
		show_core = false

	func phase(a: float,b: float) -> float:
		return smoothstep(a,b,animation_time)

	func _draw_building(texture: Texture2D, bottom: Vector2, width: float, kind := "water", canvas: Node2D = self) -> void:
		if not show_core or kind != "water" or walnut == null:
			super._draw_building(texture,bottom,width,kind,canvas)
			return
		var origin := (bottom - Vector2(44,76)).round()
		draw_texture(walnut, origin)
		var door := origin + Vector2(DOOR.position)
		var opening := phase(0.50,1.14) - phase(2.35,3.00) + phase(4.35,4.99) - phase(6.55,7.20)
		var pose := clampi(roundi(opening * 7),0,7)
		if pose > 0:
			draw_rect(Rect2(door,DOOR.size),Color("#32251d"))
			draw_rect(Rect2(door + Vector2(13,1),Vector2(1,14)),Color("#533923"))
			draw_rect(Rect2(door + Vector2(1,15),Vector2(13,1)),Color("#765034"))
		var seen := phase(1.08,1.65) - phase(5.97,6.54)
		var crossed := phase(1.42,2.16) - phase(5.58,6.18)
		var travel := phase(1.93,3.48) - phase(4.92,5.95)
		if seen > 0:
			var center := door + Vector2(9 + 35 * travel, 9 + 14 * crossed + 11 * travel - 3 * sin(PI * travel))
			preview_bot.state = Bot.State.ROAM
			preview_bot.core = Vector2i.ZERO
			preview_bot.emergence = seen * (0.34 + 0.22 * crossed + 0.44 * travel)
			preview_bot.position = center.round() - Vector2(0,lerpf(4,-26,preview_bot.emergence))
			preview_bot.draw(self,Vector2.ZERO,animation_time)
		if pose > 0:
			# Each column is one logical pixel wide. The left board stays on its pin.
			var w: int = WIDTHS[pose]
			var drop: int = DROPS[pose]
			for x in w:
				var source_x := mini(13,floori((x+0.5)*14.0/w))
				var y := roundi(float(x*drop)/maxi(1,w-1))
				var target := Rect2(door + Vector2(x,y), Vector2(1,16))
				draw_texture_rect_region(walnut,target,Rect2(DOOR.position + Vector2i(source_x,0),Vector2i(1,16)))
			if pose >= 4:
				draw_rect(Rect2(door + Vector2(w-1,drop),Vector2(1,16)),Color("#664025"))
		var smoke_phase := bottom.x * 0.03 + bottom.y * 0.02
		_draw_chimney_smoke(origin + Vector2(46,4),smoke_phase,false,self)
		var glow := 0.20 + (sin(animation_time * 2.5 + smoke_phase) + 1.0) * 0.12
		draw_rect(Rect2(origin + Vector2(72,51),Vector2(8,10)),Color(0.86,1.0,0.43,glow))

func _init() -> void:
	call_deferred("capture")

func cut_sprite() -> Image:
	var source := Image.load_from_file(ProjectSettings.globalize_path(MASTER))
	var sprite := source.get_region(Rect2i(40,199,762,655))
	sprite.convert(Image.FORMAT_RGBA8)
	# Clear only the neutral exterior connected to the margin; solid dark outline stops the fill.
	var work := PackedVector2Array([Vector2.ZERO])
	while not work.is_empty():
		var pos := Vector2i(work[work.size()-1])
		work.resize(work.size()-1)
		if pos.x < 0 or pos.y < 0 or pos.x >= sprite.get_width() or pos.y >= sprite.get_height(): continue
		var c := sprite.get_pixelv(pos)
		if c.a < 0.5 or c.r < 0.48 or c.r-c.b > 0.24: continue
		sprite.set_pixelv(pos,Color.TRANSPARENT)
		for d: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			work.append(pos+d)
	sprite.resize(88,76,Image.INTERPOLATE_NEAREST)
	return sprite

func capture() -> void:
	var game := IslandPreview.new()
	game.walnut = ImageTexture.create_from_image(cut_sprite())
	root.add_child(game)
	await process_frame
	game._start_demo()
	game.set_process(false)
	game.set_physics_process(false)
	game.get_node("HUD").hide()
	game.camera_zoom = 1.0
	game.camera_world = game.island_pos + Vector2(game.courier.core) * game.IslandTiles.CELL_SIZE + Vector2(7,-11)
	game.day_minutes = 620
	game.courier.rest_at_core()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for frame in FRAMES:
		game.animation_time = float(frame)/FPS
		game.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(OUT + "%04d.png" % frame) != OK:
			quit(1)
			return
	quit()
