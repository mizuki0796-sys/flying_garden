extends RefCounted

# Original artwork is the master. Only the flywheel footprint is replaced.
# Coordinates are measured on the original 1536 x 1024 source canvas.
const ROOT := "res://assets/pixel_v2/facilities/engine_room_layers_v1/"
const ORIGINAL_REGION := Rect2(295, 91, 958, 845)
const WHEEL_CENTER := Vector2(1025, 684)
const WHEEL_RADIUS := Vector2(176, 194)
const WHEEL_SOURCE := Rect2(795, 406, 460, 500)
const OLD_WHEEL_CENTER := Vector2(1024, 660)
const OLD_WHEEL_RADIUS := Vector2(188, 211)
# Original foreground: coupling/bearing, short shaft, and axle cap.
const CONNECTIONS := [Rect2(817, 648, 145, 110), Rect2(962, 666, 37, 38), Rect2(999, 648, 55, 76)]
var wheel: Texture2D
var master: Texture2D
var backing: Array[Dictionary] = []
var backing_mesh := ArrayMesh.new()
var wheel_mesh: Array[PackedVector2Array] = []

func load_assets() -> void:
	wheel = load(ROOT + "flywheel.png")
	master = load("res://assets/pixel_v2/facilities/engine_room_v2.png")
	_build_backing(master.get_image())
	_build_backing_mesh()
	_build_wheel_mesh()

func _build_backing_mesh() -> void:
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for patch in backing:
		var region: Rect2 = patch.rect
		var base := vertices.size()
		for point in [region.position, Vector2(region.end.x, region.position.y), region.end, Vector2(region.position.x, region.end.y)]:
			vertices.append(Vector3(point.x, point.y, 0))
			colors.append(patch.color)
		for index in [0, 1, 2, 0, 2, 3]: indices.append(base + index)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	backing_mesh.clear_surfaces()
	backing_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

func _build_wheel_mesh() -> void:
	var outline := PackedVector2Array()
	for index in range(64):
		outline.append(WHEEL_CENTER + Vector2.from_angle(index * TAU / 64.0) * WHEEL_RADIUS)
	wheel_mesh = [outline]
	# The connected bearing/shaft/cap cutout reaches the outer edge, so these
	# remain simple polygons rather than unsupported polygons with inner holes.
	for region in CONNECTIONS:
		var cutout := PackedVector2Array([region.position, Vector2(region.end.x, region.position.y), region.end, Vector2(region.position.x, region.end.y)])
		var next: Array[PackedVector2Array] = []
		for polygon in wheel_mesh:
			next.append_array(Geometry2D.clip_polygons(polygon, cutout))
		wheel_mesh = next

func _wheel_material(color: Color) -> bool:
	return color.a > 0.8 and color.r > color.g * 1.3 and color.r > color.b * 1.3

func _protected(point: Vector2) -> bool:
	for region in CONNECTIONS:
		if region.has_point(point): return true
	return false

func _wall_sample(source: Image, point: Vector2i) -> Color:
	# Sample the original recess beside a copper pixel. Never import the brighter
	# generated wall, and never touch the original visible green wall itself.
	for distance in range(6, 181, 6):
		for offset in [Vector2i(-distance, 0), Vector2i(distance, 0), Vector2i(0, -distance), Vector2i(0, distance)]:
			var candidate: Vector2i = point + offset
			if candidate.x < 835 or candidate.x > 1175 or candidate.y < 450 or candidate.y > 850 or _protected(Vector2(candidate)): continue
			var color := source.get_pixelv(candidate)
			if color.a > 0.8 and not _wheel_material(color) and maxf(color.r, maxf(color.g, color.b)) < 0.3:
				color.a = 1.0
				return color
	var fallback := source.get_pixel(962, 572)
	fallback.a = 1.0
	return fallback

func _build_backing(source: Image) -> void:
	backing.clear()
	# Mask only the old copper wheel pixels. Background gaps stay original.
	for y in range(450, 870, 6):
		for x in range(834, 1212, 6):
			var region := Rect2(x, y, 6, 6)
			var intersects_connector := false
			for connection in CONNECTIONS:
				if region.intersects(connection): intersects_connector = true
			if intersects_connector: continue
			var point := Vector2(x + 3, y + 3)
			if ((point - OLD_WHEEL_CENTER) / OLD_WHEEL_RADIUS).length_squared() > 1.0 or _protected(point): continue
			if _wheel_material(source.get_pixelv(Vector2i(point))):
				backing.append({"rect": region, "color": _wall_sample(source, Vector2i(point))})

func draw(canvas: CanvasItem, original: Texture2D, destination: Rect2, angle: float) -> void:
	canvas.draw_texture_rect(original, destination, false)
	var scale_value := destination.size.x / ORIGINAL_REGION.size.x
	var origin := destination.position - ORIGINAL_REGION.position * scale_value
	canvas.draw_mesh(backing_mesh, null, Transform2D(Vector2(scale_value, 0), Vector2(0, scale_value), origin))
	# A fixed ellipse clips the rotating layer, including transparent edge noise.
	# Rotate texture coordinates, not the projected silhouette or building.
	var texture_size := wheel.get_size()
	for polygon in wheel_mesh:
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		for point in polygon:
			var unit := (point - WHEEL_CENTER) / WHEEL_RADIUS
			points.append(origin + point * scale_value)
			uvs.append((WHEEL_SOURCE.position + (unit.rotated(-angle) + Vector2.ONE) * 0.5 * WHEEL_SOURCE.size) / texture_size)
		canvas.draw_polygon(points, PackedColorArray([Color.WHITE]), uvs, wheel)
