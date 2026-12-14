extends SceneTree
func _init() -> void:
	call_deferred("_run")
func capture(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../artifacts/game/energy-ui/" + path))
func _run() -> void:
	root.size = Vector2i(1152, 648)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_demo()
	game.set_physics_process(false)
	game.development.toggle_energy()
	await capture("energy-panel-locked.png")
	var dev = game.development
	assert(dev.content.get_node("EnergySource_rice").disabled)
	dev.tech.bioenergy = 2
	dev.tech.mineral_energy = 1
	dev.tech.geothermal = 1
	dev.tech.automatic = 1
	game.rice_stock = 24
	game.energy_crop_stock = 16
	dev.materials.magma = 3
	game.energy = 70
	dev.render_menu()
	dev.content.get_node("EnergySource_tomato").pressed.emit()
	assert(dev.fuel_source == "tomato")
	assert(dev.fuel_energy("tomato") == 35)
	game._update_hud()
	await capture("energy-panel.png")
	dev.content.get_child(dev.content.get_child_count() - 1).get_child(0).pressed.emit()
	assert(dev.fuel_source == "")
	dev.content.get_child(0).get_child(2).pressed.emit()
	assert(not dev.modal.visible)
	print("ENERGY UI: locked source, select, conversion value, stop and close passed")
	quit()
