extends SceneTree
func _init():
	var source = load("res://../artifacts/game/core-courier-door-preview/v2/preview.gd").new()
	var err = source.cut_sprite().save_png("res://assets/pixel_v2/facilities/core_walnut.png")
	source.free()
	quit(err)
