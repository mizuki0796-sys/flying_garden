extends SceneTree

const Weather = preload("res://scripts/weather_system.gd")

func _init() -> void:
	var early := 0
	var normal := 0
	for i in range(10000):
		var roll := (i+0.5)/10000.0
		if Weather.precipitation(roll,true) != "rain": early += 1
		if Weather.precipitation(roll,false) != "rain": normal += 1
	assert(early == 50 and normal == 5200)
	var crossed_two_cells := false
	for zone in Weather.regions(Vector2.ZERO,Vector2.ZERO,80,6):
		var radius := 8200.0 if zone.kind == "cloud" else (4800.0 if zone.kind == "sun" else 4400.0)
		assert(zone.radius == radius)
		if zone.kind == "cloud":
			var edge: Vector2 = zone.pos + Vector2.LEFT * (radius - 1.0)
			var source_x := int(str(zone.id).get_slice(":",0))
			if source_x - floori(edge.x / Weather.CELL) == 2:
				assert(Weather.regions(edge,Vector2.ZERO,80,6).any(func(z): return z.id == zone.id))
				crossed_two_cells = true
	assert(crossed_two_cells)
	for x in range(-50,51):
		var p := Vector2(x*Weather.CELL,0)
		var zones := Weather.regions(p,Vector2.ZERO,80,6)
		for zone in zones:
			if zone.kind not in ["storm","snow","cyclone"] or p.distance_to(zone.pos)>Weather.RAIN_RADIUS: continue
			var wet := Weather.regions(p,Vector2.ZERO,80,5).filter(func(z): return z.get("parent_id","") == zone.parent_id)
			assert(wet.size() == 1)
			if wet[0].kind != "rain": continue
			assert(Weather.regions(p,Vector2.ZERO,80,1) == Weather.regions(p,Vector2.ZERO,80,5))
			var remote := Weather.regions(zone.pos+Vector2.RIGHT*(Weather.RAIN_RADIUS+Weather.NEARBY_MARGIN+1),Vector2.ZERO,80,5)
			assert(remote.any(func(z): return z.id == zone.id))
			print("EARLY_WEATHER_OK early=50/10000 normal=5200/10000 nearby/remote day 5/6 verified")
			quit()
			return
	push_error("Missing deterministic storm fixture")
	quit(1)
