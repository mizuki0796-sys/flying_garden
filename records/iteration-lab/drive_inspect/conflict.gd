extends SceneTree
var g
var out := ProjectSettings.globalize_path("res://../.codex_tmp/drive_inspect/")
func _init(): call_deferred("run")
func shot(key):
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+key+".png")
func run():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g._start_demo()
	g.set_physics_process(false)
	g.set_process(false)
	var island = g.hazards[0]
	island.pos = g.island_pos + Vector2(280,0)
	island.tiles = [{"cell":Vector2i.ZERO,"kind":"rock","facility":"","level":1,"hp":100.0,"depleted":false}]
	island.active = true
	island.size_class = 0
	island.home = false
	island.tethered = false
	island.radius = 64.0
	island.velocity = Vector2.ZERO
	g.hazards = [island]
	g.development.tech.radar = 3
	g.island_velocity = Vector2(55,0)
	g.map_destination = island.pos
	g.map_destination_set = true
	g._update_warning()
	g._update_hud()
	print("WARNING ",g.warning_distance," ",g.warning_direction," threshold ",g.movement_settings.warning_radius_tiles*g.movement_settings.tile_size)
	await shot("arrows_both")
	g.map_destination_set = false
	await shot("arrow_warning")
	g.warning_direction = Vector2.ZERO
	g.map_destination_set = true
	await shot("arrow_nav")
	g.map_destination_set = false
	g.development.tech.exploration=1
	var ship = g.explorer
	ship.built = true
	ship.state = "contact"
	ship.target = island
	ship.charge = 500
	ship.velocity = Vector2.ZERO
	ship.position = g._screen_to_world(Vector2(870,578))
	island.pos = ship.position + Vector2(80.1,0)
	g.merchant_available = true
	g.merchant_guiding = false
	g.merchant_stay_left = 52
	g.development.market_ui.update()
	g._update_context_card()
	ship.update_ui()
	var badge=g.development.market_ui.badge
	print("DOCK ",ship.dock_button.visible," SHOP ",badge.visible," INTERSECT ",ship.dock_button.get_global_rect().intersection(badge.get_global_rect()))
	await shot("ship_shop")
	quit()
