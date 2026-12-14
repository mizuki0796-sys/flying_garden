extends SceneTree
const Tiles = preload("res://scripts/island_tiles.gd")
func _init():
	for i in range(8000):
		var origin:=Vector2(575,350.0+i*0.001)
		var row:=3
		var ground:float=origin.y+row*Tiles.CELL_SIZE.y
		var decor:=Tiles.cell_rect(origin,Vector2i(0,row)).get_center().y
		if decor<ground:
			print("origin ",str(origin.y)," ground %.10f decor %.10f difference %.10f" % [ground,decor,decor-ground])
			var next:=Vector2(origin.x,origin.y+0.001)
			print("next ground %.10f decor %.10f" % [next.y+row*Tiles.CELL_SIZE.y,Tiles.cell_rect(next,Vector2i(0,row)).get_center().y])
			break
	quit()
