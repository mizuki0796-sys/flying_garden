extends SceneTree
func _init(): call_deferred("run")
func run():
	for slot in range(6):
		var g = load("res://main.tscn").instantiate()
		root.add_child(g)
		g.set_process(false)
		g.set_physics_process(false)
		g._start_demo()
		if slot:
			g.saves.directory = OS.get_environment("PROBE_SAVES")
			if not g.saves.load_slot(slot):
				print("slot ", slot, " failed ",g.saves.feedback)
				g.free()
				continue
		var pos: Vector2 = g.island_pos
		var vel: Vector2 = g.island_velocity
		var h = null
		for t in g.hazards:
			if t.active and (h == null or pos.distance_to(t.pos) < pos.distance_to(h.pos)): h=t
		var nearpos: Vector2 = h.pos if h != null else Vector2.ZERO
		print("slot ",slot," initial ",pos," velocity ",vel," nearest ",nearpos," hook ",g.hook_state," engine ",g._engine_thrust()," modal ",g.development.modal.visible)
		for i in range(600):
			g._physics_process(1.0/60)
			if i in [0,59,299,599]: print("tick ",i+1," island delta ",g.island_pos-pos," v ",g.island_velocity," neighbor delta ",h.pos-nearpos if h != null else Vector2.ZERO," mins ",g.day_minutes)
		g.free()
	quit()
