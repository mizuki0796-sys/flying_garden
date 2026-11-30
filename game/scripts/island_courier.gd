extends RefCounted

const Tiles = preload("res://scripts/island_tiles.gd")
const Core = preload("res://scripts/core_walnut.gd")
const Sheet = preload("res://assets/pixel_v2/vehicles/courier_bot.png")
const DIRECTIONS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
enum State { ROAM, FETCH, LIFT, DELIVER, INSIDE, RETURN }

var state := State.INSIDE
var position := Vector2.ZERO # Ground projection, relative to the moving island.
var goal := Vector2i.ZERO
var core := Vector2i.MAX
var flight := Curve2D.new()
var distance_flown := 0.0
var heading := Vector2.ZERO
var carrying := false
var lift_left := 0.0
var sheltering := false
var emergence := 0.0
var rng := RandomNumberGenerator.new()

# Door timing is visual. Collection, shelter and route timing still use the flight state.
var door_open := 0.0
var passage := 0.0 # 0 inside, 1 clear of the sill
var finishing_entry := false
var exit_lane := true
var visible_cargo := false

func rest_at_core() -> void:
	door_open = 0.0
	passage = 0.0
	exit_lane = true
	visible_cargo = false
	_arrive()

func _arrive() -> void:
	finishing_entry = passage > 0.0
	state = State.INSIDE
	emergence = 0.0
	carrying = false
	flight.clear_points()
	heading = Vector2.ZERO
	if core != Vector2i.MAX:
		goal = core
		position = Vector2(core) * Tiles.CELL_SIZE
	lift_left = 0.0

func collect(cell: Vector2i) -> void:
	if sheltering or core == Vector2i.MAX: return
	if state == State.INSIDE: position = Vector2(core) * Tiles.CELL_SIZE
	if cell == goal and state in [State.FETCH, State.LIFT]: return
	goal = cell
	state = State.FETCH
	lift_left = 0.0
	flight.clear_points()

func update(delta: float, occupied: Dictionary, severe_weather := false) -> void:
	_advance_flight(delta, occupied, severe_weather)
	if core != Vector2i.MAX:
		_update_door(delta)

func _advance_flight(delta: float, occupied: Dictionary, severe_weather: bool) -> void:
	sheltering = severe_weather
	if core == Vector2i.MAX: return
	var home := Vector2(core) * Tiles.CELL_SIZE
	if state == State.INSIDE:
		position = home
		if sheltering: return
		state = State.ROAM
		goal = core
	if sheltering:
		state = State.RETURN
	if state == State.RETURN:
		goal = core
		position = position.move_toward(home, (220.0 if sheltering else 120.0) * delta)
		emergence = minf(emergence, position.distance_to(home) / 24.0)
		if position == home: _arrive()
		return
	emergence = minf(1.0, emergence + delta * 2.5)
	if state == State.FETCH and occupied.has(goal):
		var pickup := Vector2(goal) * Tiles.CELL_SIZE
		position = position.move_toward(pickup, 120.0 * delta)
		if position == pickup:
			state = State.LIFT
			heading = Vector2.ZERO
			lift_left = 0.28
		return
	var cell := Vector2i((position / Tiles.CELL_SIZE).round())
	if not occupied.has(cell):
		rest_at_core()
		return
	if state == State.LIFT and lift_left > 0.0:
		lift_left -= delta
		return
	if state == State.LIFT or (state == State.DELIVER and goal != core):
		state = State.DELIVER
		carrying = true
		goal = core
		flight.clear_points()
	if not occupied.has(goal):
		state = State.DELIVER if carrying else State.ROAM
		goal = core if carrying else cell
		flight.clear_points()
	if flight.point_count == 0:
		if state == State.ROAM and position == Vector2(goal) * Tiles.CELL_SIZE:
			var neighbors: Array[Vector2i] = []
			for offset: Vector2i in DIRECTIONS:
				if occupied.has(cell + offset): neighbors.append(cell + offset)
			if neighbors.is_empty(): return
			goal = neighbors[rng.randi_range(0, neighbors.size() - 1)]
		_plot_flight(cell, occupied)
		if flight.point_count == 0: return
	var speed := 41.0 if state == State.ROAM else 120.0
	var length := flight.get_baked_length()
	distance_flown = minf(distance_flown + speed * delta, length)
	var next := flight.sample_baked(distance_flown) if distance_flown < length else Vector2(goal) * Tiles.CELL_SIZE
	if not occupied.has(Vector2i((next / Tiles.CELL_SIZE).round())):
		flight.clear_points()
		return
	if not position.is_equal_approx(next): heading = position.direction_to(next)
	position = next
	if state == State.DELIVER:
		emergence = minf(emergence, position.distance_to(home) / 24.0)
	if distance_flown < length: return
	flight.clear_points()
	heading = Vector2.ZERO
	if state == State.DELIVER:
		_arrive()

# Each Bezier span stays in one tile. Matching handles across a shared edge
# let the courier bank through a bend without turning at tile centers.
func _plot_flight(cell: Vector2i, occupied: Dictionary) -> void:
	var path := _route_to(cell, goal, occupied)
	if path.is_empty(): return
	distance_flown = 0.0
	flight.bake_interval = 2.0
	var center := Vector2(cell) * Tiles.CELL_SIZE
	var half := Tiles.CELL_SIZE * 0.5
	var forward := (position + heading * 16.0).clamp(center - half, center + half)
	flight.add_point(position, Vector2.ZERO, forward - position)
	while not path.is_empty():
		var neighbor: Vector2i = path.pop_back()
		if neighbor == cell: continue
		var direction := Vector2(neighbor - cell)
		var side := direction.orthogonal()
		var offset := rng.randf_range(0.30, 0.55) * (1.0 if rng.randf() < 0.5 else -1.0)
		var edge := center + (direction + side * offset) * half
		var handle := direction * 15.0
		flight.add_point(edge, -handle, handle)
		cell = neighbor
		center = Vector2(cell) * Tiles.CELL_SIZE
	flight.add_point(center)

func _route_to(start: Vector2i, end: Vector2i, occupied: Dictionary) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var parents := {start: start}
	var frontier: Array[Vector2i] = [start]
	var index := 0
	while index < frontier.size():
		var current := frontier[index]
		index += 1
		if current == end: break
		for offset: Vector2i in DIRECTIONS:
			var next := current + offset
			if occupied.has(next) and not parents.has(next):
				parents[next] = current
				frontier.append(next)
	if parents.has(end):
		path.append(end)
		while path.back() != start and parents[path.back()] != start:
			path.append(parents[path.back()])
	return path

func _returning() -> bool:
	return state in [State.DELIVER, State.RETURN]

func _update_door(delta: float) -> void:
	var distance := position.distance_to(Vector2(core) * Tiles.CELL_SIZE)
	var inside := state == State.INSIDE or finishing_entry
	var returning := _returning()
	var wants_open := passage < 1.0 and not inside and not returning
	if inside:
		wants_open = passage > 0.0 or not sheltering
	elif returning:
		wants_open = distance < (150.0 if sheltering else 84.0)
	door_open = move_toward(door_open, 1.0 if wants_open else 0.0, delta / 0.64)
	var target := 1.0
	if inside:
		target = 0.0
	elif returning:
		target = minf(passage, smoothstep(0.0, 32.0, distance))
	if target < passage or door_open > 0.85:
		passage = move_toward(passage, target, delta / 0.68)
	if passage == 0.0:
		finishing_entry = false
	if not inside:
		visible_cargo = carrying
	if inside:
		exit_lane = true
	elif distance >= 80.0:
		exit_lane = false

func ground_projection() -> Vector2:
	var home := Vector2(core) * Tiles.CELL_SIZE
	var outside := home if finishing_entry else position
	if exit_lane or _returning() or state == State.INSIDE:
		# Give the doorway a landing point in front. Taper into the actual flight path.
		outside += Vector2(9, 48) * (1.0 - smoothstep(0.0, 80.0, outside.distance_to(home)))
	var sill := home + Vector2(9, 35)
	if in_doorway():
		return (home + Core.MOUTH).lerp(sill, smoothstep(0.0, 0.52, passage))
	return sill.lerp(outside, smoothstep(0.52, 1.0, passage))

func in_doorway() -> bool:
	return passage > 0.0 and passage < 0.52

func draw_in_world(canvas: Node2D, island_origin: Vector2, time: float) -> void:
	if passage <= 0.0 or core == Vector2i.MAX: return
	var center := island_origin + ground_projection() - Vector2(0, 26.0 * passage)
	_draw_sprite(canvas, center, passage, visible_cargo, time)

func draw(canvas: Node2D, island_origin: Vector2, time: float) -> void:
	if state == State.INSIDE or core == Vector2i.MAX or emergence <= 0.0: return
	var center := island_origin + position + Vector2(0, lerpf(4.0, -26.0, emergence))
	_draw_sprite(canvas, center, emergence, carrying, time)

func _draw_sprite(canvas: Node2D, center: Vector2, scale_factor: float, loaded: bool, time: float) -> void:
	var frame := int(time * 8.0) % 6
	var row := 64 if loaded else 0
	var size := Vector2(32, 32) * scale_factor
	var rect := Rect2((center - size * 0.5).round(), size)
	canvas.draw_texture_rect_region(Sheet, rect, Rect2(frame * 64, row, 64, 64))
