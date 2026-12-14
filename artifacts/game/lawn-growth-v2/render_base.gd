extends SceneTree

const Tiles = preload("res://scripts/island_tiles.gd")
const Terrain = preload("res://scripts/pixel_terrain.gd")
const OUT := "res://../artifacts/game/lawn-growth-v2/base.png"
var viewport := SubViewport.new()
var surface := Node2D.new()

func _init() -> void:
	call_deferred("capture")

func capture() -> void:
	viewport.size = Vector2i(176, 164)
	viewport.transparent_bg = true
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(surface)
	surface.draw.connect(draw_ground)
	surface.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var im := viewport.get_texture().get_image()
	quit(im.save_png(ProjectSettings.globalize_path(OUT)))

func draw_ground() -> void:
	var tiles: Array = []
	for y in 2:
		for x in 2:
			tiles.append({"cell": Vector2i(x,y), "kind": "grass"})
	Tiles.draw_ground(surface, Vector2(48,40), tiles, Tiles.CELL_SIZE, Terrain.load_sources())
