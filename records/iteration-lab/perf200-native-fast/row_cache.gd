extends "res://scripts/terrain_mesh_cache.gd"

class Run:
	var texture := RID()
	var destinations: Array[Rect2] = []
	var regions: Array[Rect2] = []
	var colors := PackedColorArray()

class Row:
	var runs: Array[Run] = []
	var bounds: Rect2

var layouts := {}
var generation := -1

func prepare(origin: Vector2, tiles: Array, textures: Dictionary, tile_drawer: GDScript) -> void:
	super.prepare(origin,tiles,textures,tile_drawer)
	if generation == ground_builds: return
	layouts.clear()
	for y in ground:
		var row := Row.new()
		var run: Run
		for cmd in ground[y]:
			var texture: Texture2D = cmd.texture
			var rid := texture.get_rid() if texture != null else RID()
			var rect: Rect2 = cmd.rect
			if run == null:
				row.bounds = rect
			else:
				row.bounds = row.bounds.merge(rect)
			if run == null or run.texture != rid:
				run = Run.new()
				run.texture = rid
				row.runs.append(run)
			run.destinations.append(rect)
			if texture != null:
				run.regions.append(cmd.region)
			else:
				run.colors.append(cmd.color)
		layouts[y] = row
	generation = ground_builds

func row_visible(visible_world: Rect2, origin: Vector2, y: int) -> bool:
	var bounds: Rect2 = layouts[y].bounds
	bounds.position += origin - ground_origin
	return visible_world.intersects(bounds, true)

func draw_row(canvas: Node2D, origin: Vector2, y: int) -> void:
	var row: Row = layouts[y]
	var item := canvas.get_canvas_item()
	var offset := origin - ground_origin
	var transform_origin: Vector2 = canvas._world_to_screen(Vector2.ZERO) + canvas.terrain_shake
	var zoom := Vector2.ONE * float(canvas.camera_zoom)
	if offset != Vector2.ZERO: canvas.draw_set_transform(transform_origin + offset * zoom, 0.0, zoom)
	for run in row.runs:
		if run.texture.is_valid():
			for i in run.destinations.size():
				RenderingServer.canvas_item_add_texture_rect_region(item,run.destinations[i],run.texture,run.regions[i],Color.WHITE,false,true)
		else:
			for i in run.destinations.size():
				RenderingServer.canvas_item_add_rect(item,run.destinations[i],run.colors[i])
	if offset != Vector2.ZERO: canvas.draw_set_transform(transform_origin, 0.0, zoom)
