extends SceneTree

const OUT := "res://../artifacts/wall-world-preview/"
const WALL := Rect2(912,160,480,640)

class Candidate extends Node2D:
	var base: Texture2D
	var edited: Texture2D
	var detail := false
	var font := SystemFont.new()

	func _draw() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if not detail:
			draw_texture(base,Vector2.ZERO)
			_draw_wall(Vector2(912,160))
		else:
			font.font_names = PackedStringArray(["Microsoft YaHei"])
			draw_rect(Rect2(0,0,1100,760),Color("#eaf2ed"))
			draw_string(font,Vector2(40,45),"当前 / 每格重复",HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("#203742"))
			draw_string(font,Vector2(580,45),"候选 A / 连续材质（待拍板）",HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("#203742"))
			draw_texture_rect_region(base,Rect2(40,75,480,640),WALL)
			_draw_wall(Vector2(580,75))

	func _draw_wall(origin: Vector2) -> void:
		draw_texture_rect_region(base,Rect2(origin,WALL.size),WALL)
		var edges := [0,160,288,384,448,480]
		var ratio := edited.get_size()/Vector2(1600,1000)
		for k in [0,3]:
			var width: float = edges[k+1]-edges[k]
			var src := Rect2(Vector2(912+edges[k],160)*ratio,Vector2(width,640)*ratio)
			draw_texture_rect_region(edited,Rect2(origin+Vector2(edges[k],0),Vector2(width,640)),src)

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var base := ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(OUT+"island-100-comparison.png")))
	var edited := ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(OUT+"continuity-candidate-a-raw.png")))
	for detail in [false,true]:
		var capture := SubViewport.new()
		capture.size = Vector2i(1100,760) if detail else Vector2i(1600,1000)
		capture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(capture)
		var view := Candidate.new()
		view.base = base
		view.edited = edited
		view.detail = detail
		capture.add_child(view)
		await process_frame
		await RenderingServer.frame_post_draw
		var name := "continuity-candidate-a-before-after.png" if detail else "continuity-candidate-a.png"
		assert(capture.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT+name)) == OK)
		capture.queue_free()
	print("CONTINUITY_CANDIDATE_A rendered; pending user approval")
	quit()
