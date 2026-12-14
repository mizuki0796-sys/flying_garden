extends SceneTree
func _init(): call_deferred("run")
func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_demo()
	game.set_physics_process(false)
	var start: Vector2 = game.island_pos
	for i in range(601):
		game._physics_process(1.0/60)
		if i in [0,10,60,180,600]: print(i," idle offset ", game.island_pos-start," v ",game.island_velocity," cam ",game.camera_world-start," mode ",game.view_mode)
	quit()
