extends "F:/the FIRST/flying_garden/.codex_tmp/perf200-native-exact/fixture.gd"

var parts := {}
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
	var total_start := Time.get_ticks_usec()
	var stamp := total_start
	stamp = Time.get_ticks_usec()
	_update_island_audio(delta)
	parts["_update_island_audio"] = parts.get("_update_island_audio",0) + Time.get_ticks_usec() - stamp
	if (navigation_view != null and navigation_view.paused()) or not demo_started or (saves != null and saves.is_open()):
		sfx.quiet_loops()
		return
	# The visitor's departure clock also runs while browsing the market.
	stamp = Time.get_ticks_usec()
	_update_merchant(delta)
	parts["_update_merchant"] = parts.get("_update_merchant",0) + Time.get_ticks_usec() - stamp
	if development.modal != null and (development.modal.visible or development.tile_menu.is_open()):
		sfx.quiet_loops()
		stamp = Time.get_ticks_usec()
		_tick_hud(delta)
		parts["_tick_hud"] = parts.get("_tick_hud",0) + Time.get_ticks_usec() - stamp
		return

	day_minutes += delta * 5.0
	day_number += int(day_minutes / 1440.0)
	day_minutes = fmod(day_minutes, 1440.0)
	energy_warning_left = maxf(0.0, energy_warning_left - delta)
	stamp = Time.get_ticks_usec()
	development.update(delta)
	parts["development.update"] = parts.get("development.update",0) + Time.get_ticks_usec() - stamp
	stamp = Time.get_ticks_usec()
	land.update_trees(delta)
	parts["land.update_trees"] = parts.get("land.update_trees",0) + Time.get_ticks_usec() - stamp
	stamp = Time.get_ticks_usec()
	explorer.update(delta)
	parts["explorer.update"] = parts.get("explorer.update",0) + Time.get_ticks_usec() - stamp
	if game_over: return
	collision_cooldown = maxf(0.0, collision_cooldown - delta)
	worker_slow_time = maxf(0.0, worker_slow_time - delta)
	control_stun_time = maxf(0.0, control_stun_time - delta)
	screen_shake_time = maxf(0.0, screen_shake_time - delta)
	warning_ping_cooldown = maxf(0.0, warning_ping_cooldown - delta)

	var manual_direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if control_stun_time > 0.0 or development.market_ui.local_chat.question.has_focus():
		manual_direction = Vector2.ZERO

	stamp = Time.get_ticks_usec()
	_update_world_stream()
	parts["_update_world_stream"] = parts.get("_update_world_stream",0) + Time.get_ticks_usec() - stamp
	stamp = Time.get_ticks_usec()
	_update_warning()
	parts["_update_warning"] = parts.get("_update_warning",0) + Time.get_ticks_usec() - stamp
	var drive_direction := Vector2.ZERO if follow_ship and explorer.built else manual_direction
	stamp = Time.get_ticks_usec()
	_apply_movement(delta, drive_direction, drive_direction.length_squared() > 0.01)
	parts["_apply_movement"] = parts.get("_apply_movement",0) + Time.get_ticks_usec() - stamp
	if game_over: return
	stamp = Time.get_ticks_usec()
	_update_focus_pan(delta)
	parts["_update_focus_pan"] = parts.get("_update_focus_pan",0) + Time.get_ticks_usec() - stamp
	stamp = Time.get_ticks_usec()
	_update_camera(delta)
	parts["_update_camera"] = parts.get("_update_camera",0) + Time.get_ticks_usec() - stamp

	stamp = Time.get_ticks_usec()
	_update_zones(delta)
	parts["_update_zones"] = parts.get("_update_zones",0) + Time.get_ticks_usec() - stamp
	stamp = Time.get_ticks_usec()
	courier.update(delta, tile_index, _weather_kind() in ["storm", "snow", "cyclone"])
	parts["courier.update"] = parts.get("courier.update",0) + Time.get_ticks_usec() - stamp
	stamp = Time.get_ticks_usec()
	_update_weather_hazards(delta)
	parts["_update_weather_hazards"] = parts.get("_update_weather_hazards",0) + Time.get_ticks_usec() - stamp
	if game_over: return
	stamp = Time.get_ticks_usec()
	_update_crops(delta)
	parts["_update_crops"] = parts.get("_update_crops",0) + Time.get_ticks_usec() - stamp
	stamp = Time.get_ticks_usec()
	_update_hook(delta)
	parts["_update_hook"] = parts.get("_update_hook",0) + Time.get_ticks_usec() - stamp
	stamp = Time.get_ticks_usec()
	_update_targets(delta)
	parts["_update_targets"] = parts.get("_update_targets",0) + Time.get_ticks_usec() - stamp
	stamp = Time.get_ticks_usec()
	_tick_hud(delta)
	parts["_tick_hud"] = parts.get("_tick_hud",0) + Time.get_ticks_usec() - stamp
	physic_us += Time.get_ticks_usec() - total_start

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
