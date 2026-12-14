extends SceneTree

const OUT := "res://../artifacts/game/mosaic-hud/"
func _init() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_demo()
	game.set_process(false)
	game.set_physics_process(false)
	game._update_context_card()
	game.merchant_arrival_left = 0.01
	game._update_merchant(0.02)
	game._update_hud()
	await process_frame
	await RenderingServer.frame_post_draw
	var badge: Button = game.development.market_ui.badge
	assert(badge.visible and badge.text.is_empty())
	var before := root.get_texture().get_image()
	assert(before.save_png(OUT + "merchant-gap-before.png") == OK)
	# Include the painted stone lip and the shadow outside both control rects.
	var frame: StyleBoxTexture = game.tool_sidebar.get_theme_stylebox("panel")
	var style: StyleBoxFlat = badge.get_theme_stylebox("normal")
	var frame_bottom: float = game.tool_sidebar.get_rect().end.y + frame.expand_margin_bottom
	badge.position.y = frame_bottom + 5 + style.shadow_size - style.shadow_offset.y
	assert(badge.get_rect().end.y <= game.notice_label.position.y)
	await process_frame
	await RenderingServer.frame_post_draw
	var after := root.get_texture().get_image()
	assert(after.save_png(OUT + "merchant-gap-preview.png") == OK)
	print("MERCHANT GAP preview: frame bottom=", frame_bottom, " button top=", badge.position.y, " shadow=", style.shadow_size)
	quit()
