extends SceneTree

const Tiles = preload("res://scripts/island_tiles.gd")
const Rules = preload("res://scripts/development_rules.gd")
var failures: Array[String] = []
var checks := 0

func _init() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition: failures.append(label)

func _run() -> void:
	var game := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.set_process(false)
	game._start_demo()
	var dev = game.development
	check(game.merchant_guiding and game.merchant_available and dev.market_ui.badge.is_visible_in_tree() and dev.market_ui.chat_button.is_visible_in_tree(), "Starting a game immediately offers the resident's shop and chat")
	dev.market_ui.badge.pressed.emit()
	check(dev.trade_open and dev.can_trade() and dev.market_ui.status_label.text == "爷爷驻岛中", "Resident shop opens without a departure countdown")
	var starting_seeds: int = game.rice_seeds
	_press_offer(dev.market_ui, "Buy_rice_seeds", 1)
	check(game.rice_seeds == starting_seeds + 1 and game.coins == 76, "Resident shop charges for and delivers a seed on the first frame")
	dev.close_menu()
	var initial_ore: int = dev.materials.ore
	check(dev.research("engine") and dev.build(Vector2i(0, -2), "power"), "Starting stock funds the first engine without mining")
	check(initial_ore - dev.materials.ore == 2, "First engine including its research consumes only two ore")
	game.coins = 10000
	dev.materials.wood = 1000
	check(dev.research("hook") and dev.build(Vector2i(2, 0), "grapple"), "Starting mineral stock also funds the first grapple")
	check(dev.materials.ore == initial_ore - 4, "Propulsion and grapple leave minerals for the next branch")
	# Quotes and actual deductions must agree at every upgrade, not just in UI.
	dev.tech.engine = 0
	dev.materials.ore = 100
	for level in range(3):
		var expected := {"coins": [25, 75, 225][level], "wood": [3, 9, 27][level], "ore": [1, 3, 9][level]}
		check(dev.research_cost("engine") == expected, "Engine upgrade %d has exponential resource requirements" % (level + 1))
		var before := {"coins": game.coins, "wood": dev.materials.wood, "ore": dev.materials.ore}
		check(dev.research("engine"), "Affordable engine upgrade succeeds")
		for key in expected: check(before[key] - dev.stock(key) == expected[key], "Research consumes the quoted " + key)
	var coins_before: int = game.coins
	check(not dev.research("engine") and game.coins == coins_before, "Maxed research cannot charge again")
	dev.tech.storage = 2
	dev.materials.stone = 8
	check(not dev.research("storage") and dev.tech.storage == 2 and dev.materials.stone == 8 and game.coins == coins_before, "Third-tier storage rejects insufficient minerals atomically")
	dev.tech.storage = 0
	dev.materials.stone = 100
	dev.tech.terraform = 1
	game.rice_stock = 2
	var restored := Vector2i(0, 2)
	check(not dev.tile_at(restored).has("reserved"), "No island plot is reserved for a merchant")
	check(dev.gather(restored) and dev.build(restored, "farm"), "Former trading plot can be gathered and tilled normally")
	check(dev.restore_farmland(restored) and dev.can_trim(restored), "Former trading plot can be restored and trimmed")
	dev.update()
	var greeting = dev.market_ui.greeting
	game._update_merchant(400.0)
	dev.tech.automatic = 1
	game._update_merchant(400.0)
	check(game.merchant_guiding and game.merchant_built.size() == 2 and game.merchant_stay_left > 5, "Research alone never ends the guided stay")
	dev.market_ui.chat_button.button_pressed = true
	check(dev.market_ui.story.chapter == "soil", "First guided chat opens the soil chapter even after early construction")
	check(greeting.bubble.find_children("*", "LineEdit", true, false).is_empty() and greeting.bubble.find_children("*", "Button", true, false).size() == 3, "Dialogue offers only three topic buttons and no text input")
	if DisplayServer.get_name() != "headless":
		await _save_frame(game, "merchant-first-chapter-preview.png")
		check(dev.market_ui.badge.visible and Rect2(Vector2.ZERO, game.VIEW_SIZE).encloses(greeting.bubble.get_global_rect()), "First chapter fits on screen with shop access")
	for stage in 3:
		check(greeting.choices.get_child_count() == 3, "Every construction guidance turn has three choices")
		greeting.choices.get_child(1).pressed.emit()
	var packet: Dictionary = game.saves.snapshot()
	check(game.saves.validate(packet) and packet.merchant_built.size() == 2 and packet.merchant_guiding, "Guided build milestones survive in the save packet")
	packet.erase("merchant_story")
	check(game.saves.validate(packet), "Older saves without chapter data still validate")
	packet.merchant_story = {"chapter": "soil", "turn": 8, "lane": 0, "read": []}
	check(not game.saves.validate(packet), "Invalid saved turn cannot index past the dialogue")
	game.saves.directory = "res://../.codex_tmp/merchant-guide-test-saves"
	check(game.saves.save_slot(1), "Save a partially completed guided stay")
	game.merchant_available = false
	game.merchant_stay_left = 0.0
	game.merchant_arrival_left = 42.0
	check(game.saves.save_slot(3) and game.saves.load_slot(3) and dev.open_trade("流浪商人") and dev.can_trade() and game.merchant_built.size() == 2, "Loading an older pending first visit immediately opens access to trade")
	dev.close_menu()
	game.merchant_guiding = false
	game.merchant_built.clear()
	check(game.saves.load_slot(1) and game.merchant_guiding and game.merchant_available and game.merchant_built.size() == 2, "Reload a guided stay without restarting it")
	check(dev.build(Vector2i(1, -2), "energy"), "Third required facility built successfully")
	game._update_merchant(0.1)
	check(greeting.phase == "bye" and greeting.line.text.contains("解缆") and game.merchant_stay_left == 5, "Final construction triggers a single farewell")
	dev.market_ui.badge.pressed.emit()
	check(dev.can_trade(), "Resident shop remains available during farewell")
	game._update_merchant(5.1)
	check(not game.merchant_available and not game.merchant_guiding and not dev.trade_open, "Guide leaves after all three facilities are built")
	check(game.saves.save_slot(2), "Save between farewell and first trade")
	game.merchant_guiding = true
	check(game.saves.load_slot(2) and not game.merchant_guiding and not game.merchant_available, "Reload after farewell without replaying guidance")
	game._update_merchant(210.1)
	check(game.merchant_available and dev.market_ui.badge.visible and not dev.modal.visible, "Arrival only shows the bottom prompt without interrupting gameplay")
	check(greeting.is_visible_in_tree() and greeting.phase == "hello","Visitor and shop button arrive together")
	var entering: Vector2 = greeting.elder.global_position
	game._update_merchant(8.0)
	dev.update()
	var corner: Vector2 = greeting.elder.global_position
	check(entering.y > corner.y, "Merchant rises into place on arrival")
	check(greeting.is_visible_in_tree() and greeting.phase == "idle" and not greeting.bubble.visible, "Visitor waits quietly beside the shop")
	game.merchant_stay_left = 3
	dev.update()
	check(greeting.phase == "bye" and greeting.bubble.visible and dev.market_ui.badge.visible, "Farewell leaves the shop accessible")
	game.merchant_stay_left = 60
	dev.update()
	dev.market_ui.badge.pressed.emit()
	check(dev.trade_open and dev.modal.visible and dev.market_ui.badge.button_pressed, "Clicking the prompt opens the purchasing page")
	check(greeting.elder.is_visible_in_tree() and greeting.elder.global_position == corner, "Opening the shop preserves the corner portrait")
	game.rice_stock = 20
	game.energy_crop_stock = 20
	check(dev.market_ui.mode == "buy" and dev.market_ui.products.size() == 7, "All seven purchase products are shown")
	dev.market_ui.chat_button.button_pressed = true
	var chat_coins: int = game.coins
	check(dev.market_ui.story.chapter == "trade", "First trade visit offers the shop chapter")
	greeting.choices.get_child(2).pressed.emit()
	var trade_turns: Array = dev.market_ui.Story.CHAPTERS.trade.turns
	check(greeting.line.text == trade_turns[0][2][1] and greeting.choices.get_child(0).text == trade_turns[1][2][0], "Follow-up to the chosen topic comes first")
	dev.market_ui.chat_button.button_pressed = false
	dev.market_ui.chat_button.button_pressed = true
	check(greeting.line.text == trade_turns[0][2][1] and dev.market_ui.story.turn == 1, "Reopening restores the last answer and the next three choices")
	check(game.saves.save_slot(3), "Save with unfinished three-turn chapter")
	dev.market_ui.story.clear_turn()
	check(game.saves.load_slot(3) and dev.market_ui.story.turn == 1 and dev.market_ui.story.lane == 2, "Loading restores the exact branch and turn")
	dev.open_trade("流浪商人")
	dev.market_ui.chat_button.button_pressed = true
	greeting.choices.get_child(1).pressed.emit()
	greeting.choices.get_child(0).pressed.emit()
	check("trade" in dev.market_ui.story.read and not greeting.choices.visible, "Third reply finishes the chapter")
	check(game.coins == chat_coins and dev.market_ui.products.size() == 7, "Chat leaves the active purchasing window intact")
	dev.market_ui.chat_button.button_pressed = false
	dev.market_ui.chat_button.button_pressed = true
	check(dev.market_ui.story.chapter == "trade" and dev.market_ui.story.turn == 0, "A repeat chat on this trade visit revisits the same topic")
	dev.market_ui.chat_button.button_pressed = false
	_check_chapters(dev.market_ui, game)
	_check_product_icons(dev.market_ui)
	for key in ["stone", "ore", "magma"]:
		for amount in [1, 5]:
			coins_before = game.coins
			var stock_before: int = dev.stock(key)
			check(dev.trade_buy_mineral(key, amount), "Merchant sells mineral: %s x%d" % [key, amount])
			check(game.coins == coins_before - Rules.MINERAL_BUY_PRICES[key] * amount and dev.stock(key) == stock_before + amount, "Purchase charges the advertised mineral price")
	game.coins = 1000
	for entry in [["rice_seeds", 2, 4], ["tomato_seeds", 2, 8], ["wood", 8, 20]]:
		var stock_before: int = dev.stock(entry[0])
		coins_before = game.coins
		_press_offer(dev.market_ui, "Buy_" + entry[0], entry[1])
		check(dev.stock(entry[0]) == stock_before + entry[1] and game.coins == coins_before - entry[2], "Supply card buys exactly its displayed item and quantity")
	var rice_before: int = game.rice_stock
	var seed_before: int = game.rice_seeds
	var tomato_seed_before: int = game.tomato_seeds
	_press_offer(dev.market_ui, "Buy_bundle", 1)
	check(greeting.bubble.is_visible_in_tree() and greeting.elder.expression == "agree", "Purchase feedback appears at the corner portrait")
	check(game.rice_stock == rice_before + 4 and game.rice_seeds == seed_before + 1 and game.tomato_seeds == tomato_seed_before + 1, "Bundle delivers each of its three illustrated contents")
	var wood_before: int = dev.stock("wood")
	coins_before = game.coins
	_press_offer(dev.market_ui, "Buy_wood", 3)
	check(dev.stock("wood") == wood_before + 3 and game.coins == coins_before - 8, "Fractional purchase price rounds up once per order")
	game.coins = 34
	var materials: Dictionary = dev.materials.duplicate()
	dev.market_ui.update()
	check(not dev.trade_buy_mineral("ore") and game.coins == 34 and dev.materials == materials, "Insufficient coins cannot buy ore")
	for offer in dev.market_ui.offers:
		if offer.key in ["ore", "magma"]: check(offer.button.disabled, "Unaffordable purchase button is disabled")
		if offer.key == "ore":
			for invalid in ["", "0", "-2", "1.5", "3x", "90000000000000000"]:
				offer.quantity.text = invalid
				dev.market_ui.update()
				check(offer.button.disabled, "Invalid input cannot trade: " + invalid)
	game.coins = 1000
	dev.render_menu()
	var ore_before: int = dev.materials.ore
	_press_offer(dev.market_ui, "Buy_ore", 7)
	check(game.coins == 755 and dev.materials.ore == ore_before + 7, "Custom seven-ore order matches its price and quantity")
	dev.market_ui.select_mode("sell")
	check(dev.market_ui.products.size() == 3, "Sales show rice, tomatoes and ore as individual products")
	_check_product_icons(dev.market_ui)
	for entry in [["rice", 1, 1], ["rice", 10, 10], ["tomato", 1, 2], ["tomato", 7, 14], ["ore", 3, 35], ["ore", 2, 23]]:
		var key: String = entry[0]
		var stock_before: int = game.energy_crop_stock if key == "tomato" else dev.stock("food" if key == "rice" else key)
		coins_before = game.coins
		_press_offer(dev.market_ui, "Sell_" + key, entry[1])
		var after: int = game.energy_crop_stock if key == "tomato" else dev.stock("food" if key == "rice" else key)
		check(after == stock_before - entry[1] and game.coins == coins_before + entry[2], "Sale button consumes displayed stock and pays the displayed total")
		check(dev.market_ui.mode == "sell", "Selling keeps the sales page selected")
	game.energy_crop_stock = 0
	game.coins = 0
	dev.market_ui.update()
	for offer in dev.market_ui.offers:
		if offer.key == "tomato": check(offer.button.disabled, "Empty inventory disables sales")
		if offer.key == "ore": check(not offer.button.disabled, "Selling stocked ore never requires coins")
	coins_before = game.coins
	check(not dev.trade_sell_crop(game.CROP_TOMATO) and game.coins == coins_before, "Empty stock cannot be sold")
	dev.close_menu()
	dev.update()
	check(dev.market_ui.badge.visible and not dev.trade_buy_mineral("ore"), "Closing trading restores the prompt and rejects stale trades")
	dev.open_trade("流浪商人")
	var stale_buy: Callable = dev.trade_buy_mineral.bind("ore", 1)
	materials = dev.materials.duplicate()
	dev.market_ui.chat_button.button_pressed = true
	game.merchant_stay_left = 0.01
	dev.update()
	check(greeting.elder.global_position.y > corner.y, "Merchant moves offscreen even during a conversation")
	game._physics_process(0.02)
	check(not game.merchant_available and not dev.trade_open and not dev.modal.visible and not dev.market_ui.badge.visible, "Departure removes both prompt and trading panel")
	check(not greeting.elder.is_visible_in_tree() and not greeting.bubble.is_visible_in_tree() and not dev.market_ui.chat_button.button_pressed and not dev.market_ui.chat_button.is_visible_in_tree(), "Departure clears the portrait, conversation and both actions")
	check(not stale_buy.call() and not dev.trade_sell_ore() and not dev.trade_sell_crop(game.CROP_RICE), "Departed merchant rejects all stale transactions")
	check(game.coins == coins_before and dev.materials == materials, "Rejected transactions preserve inventory and money")
	dev.tech.docking = 1
	game.coins = 1000
	check(not dev.open_trade("漂流商店岛"), "Retired shop islands cannot open trade")
	dev.close_menu()
	game._update_merchant(210.1)
	check(game.merchant_available and dev.market_ui.badge.visible and greeting.phase == "hello" and not greeting.choices.visible, "Next visit starts with a fresh greeting")
	dev.open_trade("流浪商人")
	dev.toggle(false)
	check(not dev.trade_open and dev.modal.visible, "Development menu replaces trading without keeping an active session")
	await process_frame
	check(dev.modal.size == Vector2(426, 510) and dev.modal.position.x == 8, "Deferred market layout cannot resize the three-column development drawer after switching")
	dev.close_menu()
	if DisplayServer.get_name() != "headless": await _capture(game)
	game.queue_free()
	await process_frame
	# Let the audio thread release the last shop sounds after the capture.
	if DisplayServer.get_name() != "headless": await create_timer(0.2).timeout
	for failure in failures: push_error(failure)
	print("MERCHANT TEST: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)

func _check_chapters(ui, game) -> void:
	var saved: Dictionary = ui.story.snapshot()
	check(ui.Story.CHAPTERS.size() == 10, "All ten chapters are available")
	for id in ui.Story.CHAPTERS:
		var data: Dictionary = ui.Story.CHAPTERS[id]
		check(data.turns.size() == 3, "Three turns in " + id)
		# Rotate the starting lane so all 90 written replies pass through real HUD buttons.
		for lane in 3:
			ui.story.clear_turn()
			ui.story.chapter = id
			ui.chat_button.button_pressed = true
			for turn in 3:
				var choices = ui.greeting.choices
				check(choices.visible and choices.get_child_count() == 3, "Three visible choices at each turn")
				var expected: Array = data.turns[turn][(lane + turn) % 3]
				for button in choices.get_children():
					if button.text == expected[0]:
						button.pressed.emit()
						break
				check(ui.greeting.line.text == expected[1], "Selected reply reaches the bubble in " + id)
			check(ui.story.finished() and id in ui.story.read, "Finished chapter remembered: " + id)
			ui.chat_button.button_pressed = false
	ui.story.restore(saved)
	var tech: Dictionary = game.development.tech.duplicate()
	var weather: int = game.current_weather
	var rumors: int = game.wall.rumors
	ui.story.read = ["trade", "soil", "harvest", "engine", "grapple", "energy"]
	game.development.tech.harbor = 1
	check(ui.story.choose(game) == "ship", "Harbor research opens the ship chapter")
	ui.story.clear_turn()
	game.explorer.built = true
	game.explorer.state = "manual"
	game.explorer.charge = 10.01
	ui.chat_button.button_pressed = true
	check(not ui.greeting.line.text.contains("救援的报价"), "No rescue offer above 10 E")
	ui.chat_button.button_pressed = false
	game.explorer.charge = 10.0
	ui.chat_button.button_pressed = true
	check(ui.story.chapter == "ship" and ui.greeting.line.text.contains("10 点") and ui.greeting.line.text.contains("救援的报价"), "At 10 E grandpa explains where to find the quote")
	ui.chat_button.button_pressed = false
	game.explorer.towed = true
	ui.chat_button.button_pressed = true
	check(ui.greeting.line.text.contains("抓钩已经挂住"), "Opening chat during a tow acknowledges the active rescue")
	ui.chat_button.button_pressed = false
	game.explorer.towed = false
	game.explorer.charge = 0.0
	game.explorer.state = "docked"
	game.explorer.built = false
	game.wall.rumors = 1
	check(ui.story.choose(game) == "wall", "A wall rumor opens the wall chapter before launching a ship")
	game.current_weather = game.zones.size()
	game.zones.append({"kind": "cyclone"})
	check(ui.story.choose(game) == "farming", "A storm at the player's island takes priority")
	game.zones.pop_back()
	game.current_weather = weather
	game.wall.rumors = rumors
	game.development.tech = tech
	ui.story.restore(saved)

func _check_product_icons(ui) -> void:
	for product in ui.products:
		check(not product.icons.is_empty() and "金币 /" in product.price_label.text, "Each product has its own item art and explicit price unit")
		for icon in product.icons:
			check(icon.texture != null, "Each illustrated item has a loaded texture")

func _press_offer(ui, name_value: String, amount: int) -> void:
	for offer in ui.offers:
		if str(offer.button.name) == name_value:
			offer.quantity.text = str(amount)
			offer.quantity.text_changed.emit(offer.quantity.text)
			check(not offer.button.disabled, "Requested offer is enabled: " + name_value)
			offer.button.pressed.emit()
			return
	check(false, "Missing offer: " + name_value)

func _capture(game: Node2D) -> void:
	game.camera_zoom = 1.05
	game.camera_world = game.island_pos + Vector2(0, 12)
	game.targets = []
	game.hazards = []
	game.zones = []
	game.current_weather = -1
	game.weather_tint = 0.0
	game.selected_tool = game.TOOL_HOOK
	game.context_panel.hide()
	game.notice_label.text = ""
	game.island_tiles = Tiles.initial_tiles()
	game.development.tile_at(Vector2i(0,-2)).facility = "power"
	game.development.tile_at(Vector2i(1,-2)).facility = "energy"
	game.development.tile_at(Vector2i(2,0)).facility = "grapple"
	game.plots = []
	for y in range(-1, 2):
		for x in range(-1, 2):
			game.plots.append({"cell": Vector2i(x, y), "state": 2 if x == 1 else 1, "progress": 1.0 if x == 1 else 0.55, "crop_type": posmod(x + y, 2)})
	game.development.materials = {"wood": 24, "stone": 18, "ore": 4, "magma": 1}
	game.rice_stock = 15
	game.energy_crop_stock = 8
	game.rice_seeds = 3
	game.tomato_seeds = 2
	game.coins = 286
	game.development.market_ui.story.restore({"read": ["soil", "harvest", "engine", "energy", "grapple"]})
	game.development.sync()
	game.merchant_available = false
	game.merchant_arrival_left = 0.1
	game._update_merchant(0.2)
	if "--arrival-preview" in OS.get_cmdline_user_args():
		await _capture_visit(game)
		game.merchant_arrival_left = 0
		game._update_merchant(0.1)
	game._update_merchant(1.6)
	await _save_frame(game, "merchant-arrival-preview.png")
	var market = game.development.market_ui
	_click(market.badge)
	for offer in market.offers:
		if offer.key == "ore":
			offer.quantity.grab_focus()
			offer.quantity.select_all()
			var digit := InputEventKey.new()
			digit.keycode = KEY_7
			digit.unicode = 55
			digit.pressed = true
			root.push_input(digit, true)
			await process_frame
			check(offer.quantity.text == "7" and offer.button.text.contains("245"), "Keyboard entry immediately quotes seven ore")
			offer.quantity.release_focus()
	await _save_frame(game, "merchant-buy-preview.png")
	check(game.development.can_trade(), "Shop button accepts a pointer click on the main HUD")
	_check_layout(game)
	_click(market.chat_button)
	await process_frame
	var chapter: String = market.story.chapter
	_click(market.greeting.choices.get_child(0))
	await create_timer(0.2).timeout
	await _save_frame(game, "merchant-dialogue-preview.png")
	check(market.greeting.line.text == market.Story.CHAPTERS[chapter].turns[0][0][1], "Topic accepts a pointer click while shopping")
	_check_layout(game)
	if "--dialogue-preview" in OS.get_cmdline_user_args():
		var path := ProjectSettings.globalize_path("res://../artifacts/game/merchant-dialogue/frames/")
		DirAccess.make_dir_recursive_absolute(path)
		var n := 0
		for topic in [2,0,1,2,0]:
			if market.story.finished():
				market.chat_button.button_pressed = false
				market.chat_button.button_pressed = true
			market.greeting.choices.get_child(topic).pressed.emit()
			for tick in 16:
				await create_timer(0.09).timeout
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				check(img.save_png(path+"frame-%03d.png"%n)==OK,"Saved dialogue animation frame")
				n += 1
	market.chat_button.button_pressed = false
	game.development.market_ui.select_mode("sell")
	for offer in market.offers:
		if offer.key == "tomato":
			offer.quantity.text = "7"
			offer.quantity.text_changed.emit("7")
	await _save_frame(game, "merchant-sell-preview.png")
	_check_layout(game)
	_click(market.badge)
	_click(market.chat_button)
	await process_frame
	var topic: Button = market.greeting.choices.get_child(1)
	var expected_reply := ""
	for pair in market.Story.CHAPTERS[market.story.chapter].turns[market.story.turn]:
		if pair[0] == topic.text: expected_reply = pair[1]
	_click(topic)
	await create_timer(0.2).timeout
	await _save_frame(game, "merchant-chat-only-preview.png")
	check(not game.development.modal.visible and market.greeting.line.text == expected_reply, "Chat works directly from the HUD during a visit")
	game._update_merchant(game.merchant_stay_left - 3.0)
	await _save_frame(game, "merchant-farewell-preview.png")
	check(market.greeting.line.text == "我得赶路啦，下趟见！", "Merchant says farewell during conversation")
	game._update_merchant(3.1)
	game.notice_label.text = ""
	await _save_frame(game, "merchant-departed-preview.png")
	check(not market.greeting.is_visible_in_tree() and not market.badge.visible, "Departed visitor leaves the game view clear")

func _click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = down
		root.push_input(event,true)

func _capture_visit(game: Node2D) -> void:
	var dir := ProjectSettings.globalize_path("res://../.codex_tmp/merchant-shop-frames/")
	assert(DirAccess.make_dir_recursive_absolute(dir) == OK)
	for tick in 264:
		if tick == 138: game._update_merchant(game.merchant_stay_left - 5.0)
		game._update_merchant(1.0/24)
		game._update_hud()
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(dir+"frame-%03d.png"%tick) == OK)

func _check_layout(game: Node2D) -> void:
	var modal: Rect2 = game.development.modal.get_global_rect()
	check(modal.end.x <= 1152 and modal.end.y <= 648, "Market fits the viewport")
	check(modal.size.x <= 680 and modal.size.y <= 350, "Trading stays in a compact window")
	var greeting = game.development.market_ui.greeting
	check(greeting.elder.is_visible_in_tree() and not modal.intersects(greeting.elder.get_global_rect()), "Shop and portrait have separate screen areas")
	if greeting.bubble.is_visible_in_tree():
		var bubble: Rect2 = greeting.bubble.get_global_rect()
		var shop: Rect2 = game.development.market_ui.badge.get_global_rect()
		var chat: Rect2 = game.development.market_ui.chat_button.get_global_rect()
		check(shop.position.x == chat.position.x and shop.end.y + 10 <= chat.position.y, "Shop and chat form a spaced vertical column")
		check(bubble.end.x + 20 <= shop.position.x, "Conversation keeps a clear gutter before both buttons")
		check(not modal.intersects(bubble) and Rect2(Vector2.ZERO,game.VIEW_SIZE).encloses(bubble), "Speech fits beside the merchant and clears the shop")
		check(bubble.encloses(greeting.line.get_global_rect()), "Reply fits inside the bubble")
		if greeting.choices.visible:
			check(greeting.line.get_line_count() >= 1, "Chapter reply is readable above its choices")
			check(greeting.line.get_global_rect().end.y + 12 <= greeting.choices.global_position.y, "Reply has its own space above the topic choices")
			check(greeting.choices.get_global_rect().end.y + 23 <= bubble.end.y, "Topic buttons clear the lower frame decoration")
			for button in greeting.choices.get_children():
				check(bubble.encloses(button.get_global_rect()), "Topic fits inside the bubble")
	for product in game.development.market_ui.products:
		check(modal.encloses(product.panel.get_global_rect()), "Product card fits inside the market")
	for offer in game.development.market_ui.offers:
		check(modal.encloses(offer.button.get_global_rect()), "Action button fits inside the market")

func _save_frame(game: Node2D, filename: String) -> void:
	game._update_hud()
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../artifacts/game/" + filename)
	check(root.get_texture().get_image().save_png(path) == OK, "Saved preview " + filename)
