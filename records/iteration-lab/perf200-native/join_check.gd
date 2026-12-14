extends SceneTree

class Recorder:
	var draws := []
	func draw_texture_rect_region(texture: Texture2D, destination: Rect2, source: Rect2) -> void:
		draws.append([texture, destination, source])

func _init() -> void:
	var before := load("res://scripts/pixel_terrain.gd")
	var after := load("F:/the FIRST/flying_garden/.codex_tmp/perf200-native/pixel_terrain.gd")
	var checked := 0
	for a in ["grass", "tree", "farm", "rock", "lava", "gold", "sand"]:
		for b in ["grass", "tree", "farm", "rock", "lava", "gold", "sand"]:
			for vertical in [true, false]:
				var rect := Rect2(27.317, 33.875, 8 if vertical else 72, 60 if vertical else 8)
				var source := Recorder.new()
				var candidate := Recorder.new()
				before.draw_join(source, rect, a, b, vertical)
				after.draw_join(candidate, rect, a, b, vertical)
				if source.draws.size() != candidate.draws.size():
					push_error("Draw count differs")
					quit(1)
					return
				for draw in source.draws:
					var at := candidate.draws.find(draw)
					if at < 0:
						push_error("Texture or rectangle differs")
						quit(1)
						return
					candidate.draws.remove_at(at)
				checked += 1
	print("Matched all textures, destinations and source coordinates for ", checked, " seam cases.")
	quit()
