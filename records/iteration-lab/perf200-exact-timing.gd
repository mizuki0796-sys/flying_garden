extends "F:/the FIRST/flying_garden/.codex_tmp/perf200-native-exact/fixture.gd"

var draw_us := 0
var physic_us := 0
var proc_us := 0
var island_us := 0
var move_us := 0
var hud_us := 0
var worldstream_us := 0
var weather_us := 0

func _draw() -> void:
	var begin := Time.get_ticks_usec()
	super._draw()
	draw_us += Time.get_ticks_usec()-begin

func _physics_process(delta: float) -> void:
	var begin := Time.get_ticks_usec()
	super._physics_process(delta)
	physic_us += Time.get_ticks_usec()-begin

func _process(delta: float) -> void:
	var begin := Time.get_ticks_usec()
	super._process(delta)
	proc_us += Time.get_ticks_usec()-begin

func _draw_islands() -> void:
	var begin := Time.get_ticks_usec()
	super._draw_islands()
	island_us += Time.get_ticks_usec()-begin

func _apply_movement(delta: float, direction: Vector2, wants_thrust: bool) -> void:
	var begin := Time.get_ticks_usec()
	super._apply_movement(delta, direction, wants_thrust)
	move_us += Time.get_ticks_usec()-begin

func _update_hud() -> void:
	var begin := Time.get_ticks_usec()
	super._update_hud()
	hud_us += Time.get_ticks_usec()-begin

func _update_world_stream() -> void:
	var begin := Time.get_ticks_usec()
	super._update_world_stream()
	worldstream_us += Time.get_ticks_usec()-begin

func _update_zones(delta: float) -> void:
	var begin := Time.get_ticks_usec()
	super._update_zones(delta)
	weather_us += Time.get_ticks_usec()-begin
