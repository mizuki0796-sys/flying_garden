extends RefCounted

const Rules = preload("res://scripts/development_rules.gd")
const ArrivalGreeting = preload("res://scripts/merchant_arrival_greeting.gd")
const HELLO := "风不大，正好停一会儿。"
const Story = preload("res://scripts/merchant_story.gd")
var story := Story.new()
const INK := Color("#354957")
const TEAL := Color("#346b65")
const GOLD := Color("#e7b65c")
var game
var mode := "buy"
var badge: Button
var chat_button: Button
var greeting: ArrivalGreeting
var local_chat := preload("res://scripts/elder_local_chat.gd").new()
var status_label: Label
var wallet_label: Label
var offers: Array = []
var products: Array = []

func _init(owner_node) -> void:
	game = owner_node

func create_badge(root: Control) -> void:
	badge = Button.new()
	badge.name = "MerchantArrivalPrompt"
	root.add_child(badge)
	badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	badge.offset_left = -264
	badge.offset_top = -93
	badge.offset_right = -172
	badge.offset_bottom = -59
	badge.text = "商店"
	badge.z_index = 5
	badge.icon = game._hud_icon("coins")
	badge.expand_icon = true
	badge.add_theme_constant_override("icon_max_width", 18)
	badge.add_theme_font_size_override("font_size", 16)
	badge.add_theme_color_override("font_color", Color("#3c3523"))
	badge.add_theme_color_override("font_hover_color", Color.WHITE)
	var arrival_style: StyleBoxFlat = game._button_style(Color("#ffe39a"), Color("#b36d28"))
	arrival_style.set_border_width_all(3)
	arrival_style.shadow_color = Color(0.12, 0.19, 0.19, 0.4)
	arrival_style.shadow_size = 2
	badge.add_theme_stylebox_override("normal", arrival_style)
	badge.add_theme_stylebox_override("hover", game._button_style(TEAL, GOLD))
	badge.add_theme_stylebox_override("pressed",game._button_style(TEAL,GOLD))
	badge.add_theme_color_override("font_pressed_color",Color("#fff4d8"))
	badge.toggle_mode = true
	badge.pressed.connect(_toggle_shop)
	badge.tooltip_text = "商人已到访，点击购买物资或出售库存"
	greeting = ArrivalGreeting.new()
	root.add_child(greeting)
	greeting.choices.get_parent().add_child(local_chat)
	local_chat.setup(game)
	local_chat.hide()
	local_chat.spoken.connect(func(words: String): greeting.respond("remind", words))
	greeting.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	greeting.z_index = 5
	chat_button = game._make_small_button("聊聊")
	greeting.add_child(chat_button)
	chat_button.position = Vector2(-264,-48)
	chat_button.custom_minimum_size = Vector2(92,34)
	chat_button.size = chat_button.custom_minimum_size
	chat_button.add_theme_font_size_override("font_size",16)
	chat_button.add_theme_stylebox_override("pressed",game._button_style(TEAL,Color("#30594f")))
	chat_button.add_theme_color_override("font_pressed_color",Color("#fff4d8"))
	chat_button.toggle_mode = true
	chat_button.toggled.connect(_toggle_chat)
	greeting.hide()
	badge.hide()

func _chat_topics() -> void:
	for child in greeting.choices.get_children():
		greeting.choices.remove_child(child)
		child.queue_free()
	var topics: Array = Story.CHAPTERS[story.chapter].turns[story.turn]
	var order := [0, 1, 2]
	order.erase(story.lane)
	order.push_front(story.lane)
	for index in order:
		var entry: Array = topics[index]
		var topic: Button = game._make_small_button(entry[0])
		topic.custom_minimum_size = Vector2(146,30)
		topic.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		topic.add_theme_font_size_override("font_size",13)
		for state in ["normal","hover"]:
			var style: StyleBoxFlat = topic.get_theme_stylebox(state).duplicate()
			style.set_corner_radius_all(2)
			style.set_border_width_all(1)
			style.anti_aliasing = false
			style.content_margin_left = 6
			style.content_margin_right = 6
			topic.add_theme_stylebox_override(state,style)
		topic.pressed.connect(_reply.bind(index))
		greeting.choices.add_child(topic)

func _reply(index: int) -> void:
	if not chat_button.button_pressed or not game.merchant_available or story.chapter.is_empty() or story.finished(): return
	local_chat.cancel()
	var title: String = Story.CHAPTERS[story.chapter].title
	var words := story.answer(index)
	greeting.respond("shy" if story.chapter == "soil" and index == 2 else "remind", words)
	if not story.finished():
		_chat_topics()
		greeting.speaker.text = "风车帽爷爷 · %s　%d/3" % [title, story.turn + 1]
	else:
		greeting.choices.hide()
		greeting.speaker.text = "风车帽爷爷 · " + title
		greeting._layout_bubble()

func _toggle_shop() -> void:
	if game.development.trade_open:
		game.development.close_menu()
	else:
		game.development.open_trade("流浪商人")
	update()

func _toggle_chat(open: bool) -> void:
	chat_button.text = "收起对话" if open else "聊聊"
	local_chat.visible = open
	greeting.set_chat(open)
	if open:
		story.begin(game)
		_chat_topics()
		var data: Dictionary = Story.CHAPTERS[story.chapter]
		greeting.speaker.text = "风车帽爷爷 · %s　%d/3" % [data.title, story.turn + 1]
		var words := story.opening(game) if story.turn == 0 else str(data.turns[story.turn - 1][story.lane][1])
		if game.merchant_guiding and story.turn == 0:
			var missing := PackedStringArray()
			for kind in game.GUIDE_FACILITIES:
				if kind not in game.merchant_built: missing.append(Rules.FACILITY_NAMES[kind])
			if not missing.is_empty(): words += "\n待建：" + "、".join(missing)
		greeting.respond("greet", words)
	update()

func _label(parent: Control, text: String, font_size := 14, color := INK) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _row(parent: Control, separation := 8) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", separation)
	parent.add_child(row)
	return row

func select_mode(value: String) -> void:
	if value not in ["buy", "sell"] or not game.development.can_trade(): return
	mode = value
	game.development.render_menu()

func _resize() -> void:
	if not is_instance_valid(game) or not game.development.trade_open: return
	var panel_size := Vector2(680, 282 if mode == "sell" else 350)
	game.development.modal.position = Vector2(8, 90)
	game.development.modal.size = panel_size

func _product(parent: Control, key: String, title: String, icons: Array, inventory: String, price: int, unit: String, wide := false) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.name = "Product_" + key
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style: StyleBoxFlat = game._button_style(Color("#fff8e7"), Color("#c7c6ae"))
	style.content_margin_left = 3
	style.content_margin_right = 3
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 7)
	panel.add_child(game._with_margin(body, 7))
	var item_icons: Array = []
	for icon_key in icons:
		var icon: TextureRect = game._hud_texture(icon_key, 22 if icons.size() > 1 else 28)
		icon.tooltip_text = {"rice": "水稻", "tomato": "番茄"}.get(icon_key, Rules.RESOURCE_NAMES.get(icon_key, icon_key))
		body.add_child(icon)
		item_icons.append(icon)
	var caption := VBoxContainer.new()
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.add_theme_constant_override("separation", 0)
	body.add_child(caption)
	var title_row := _row(caption, 5)
	_label(title_row, title, 14)
	var stock_label := _label(title_row, inventory, 10, Color("#71806c"))
	stock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var price_row := _row(caption, 3)
	price_row.add_child(game._hud_texture("coins", 14))
	var price_label := _label(price_row, "%d 金币 / %s" % [price, unit], 11, Color("#855b2e"))
	var actions := _row(body, 4)
	actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if wide and mode == "sell": actions.custom_minimum_size.x = 228
	products.append({"key": key, "icons": item_icons, "price_label": price_label, "stock_label": stock_label, "panel": panel})
	return actions

func _offer(parent: Control, key: String, price: int, price_units := 1) -> void:
	var buying := mode == "buy"
	var quantity := LineEdit.new()
	quantity.name = "Quantity_" + key
	quantity.placeholder_text = "数量"
	quantity.text = "1"
	quantity.alignment = HORIZONTAL_ALIGNMENT_CENTER
	quantity.expand_to_text_length = false
	quantity.custom_minimum_size = Vector2(54, 34)
	quantity.add_theme_constant_override("minimum_character_width", 3)
	quantity.add_theme_font_size_override("font_size", 15)
	quantity.select_all_on_focus = true
	quantity.tooltip_text = "输入购买包数" if key == "bundle" else "输入交易份数"
	var field: StyleBoxFlat = game._button_style(Color("#fffdf3"), Color("#9baf99"))
	field.set_border_width_all(1)
	quantity.add_theme_stylebox_override("normal", field)
	quantity.add_theme_color_override("font_color", INK)
	quantity.add_theme_color_override("caret_color", TEAL)
	parent.add_child(quantity)
	var button: Button = game._make_small_button("")
	button.name = ("Buy_" if buying else "Sell_") + key
	button.clip_text = true
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(72, 34)
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_disabled_color", Color("#8c9387"))
	button.add_theme_stylebox_override("normal", game._button_style(Color("#dfebd6") if buying else Color("#f1dfb5"), Color("#92ab87") if buying else Color("#c4a06a")))
	button.add_theme_stylebox_override("disabled", game._button_style(Color("#e7e7dd"), Color("#c8cbbd")))
	parent.add_child(button)
	var offer := {"key": key, "button": button, "quantity": quantity, "price": price, "units": price_units}
	offers.append(offer)
	quantity.text_changed.connect(func(_value): _quote(offer))
	button.pressed.connect(_trade.bind(offer))

func _quote(offer: Dictionary) -> int:
	var raw: String = offer.quantity.text
	var amount := raw.to_int() if raw.length() <= 16 and raw.is_valid_int() and not raw.begins_with("+") else 0
	var buy := mode == "buy"
	var total := 0
	if amount > 0:
		if not buy and offer.key == "ore":
			total = Rules.ore_sale_income(amount)
		else:
			total = (amount * int(offer.price) + int(offer.units) - 1) / int(offer.units)
	var available: int = game.coins if buy else _stock(offer.key)
	offer.button.disabled = not game.development.can_trade() or total <= 0 or available < (total if buy else amount)
	var caption := "购买" if buy else "出售"
	offer.button.text = caption + ("\n%d 金" % total if total > 0 else "\n—")
	offer.button.tooltip_text = ("请输入正整数" if total == 0 else "%s %d%s，合计 %d 金" % [caption, amount, "包" if offer.key == "bundle" else "份", total])
	return total

func _stock(key: String) -> int:
	return game.energy_crop_stock if key == "tomato" else game.development.stock("food" if key == "rice" else key)

func _trade(offer: Dictionary) -> void:
	if not offers.has(offer) or not game.development.can_trade(): return
	var total := _quote(offer)
	if offer.button.disabled: return
	var amount: int = offer.quantity.text.to_int()
	var key: String = offer.key
	var dev = game.development
	if mode == "sell":
		if key == "ore": dev.trade_sell_ore(amount)
		else: dev.trade_sell_crop(game.CROP_RICE if key == "rice" else game.CROP_TOMATO, amount)
	elif key == "bundle":
		dev.trade_buy(total, {"food": 4 * amount, "rice_seeds": amount, "tomato_seeds": amount}, "旅行补给包 ×%d" % amount)
	else:
		dev.trade_buy(total, {key: amount}, "%s ×%d" % [Rules.RESOURCE_NAMES[key], amount])

func render(content: VBoxContainer) -> void:
	var dev = game.development
	offers.clear()
	products.clear()
	_resize()
	call_deferred("_resize")
	dev.modal.add_theme_stylebox_override("panel", game._button_style(Color("#eef0df"), TEAL))
	var header := _row(content, 12)
	_label(header, dev.trade_source + "商店", 21, TEAL).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label = _label(header, "", 12, TEAL)
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var wallet := _row(header, 4)
	wallet.add_child(game._hud_texture("coins", 20))
	wallet_label = _label(wallet, "", 16, Color("#855b2e"))
	wallet_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var close: Button = game._make_small_button("×")
	close.custom_minimum_size = Vector2(30, 28)
	close.tooltip_text = "关闭 · Esc"
	close.pressed.connect(dev.close_menu)
	header.add_child(close)
	var tabs := _row(content, 8)
	for entry in [["buy", "购买物资"], ["sell", "出售库存"]]:
		var tab: Button = game._make_small_button(entry[1])
		tab.name = "Tab_" + entry[0]
		tab.custom_minimum_size = Vector2(126, 28)
		tab.add_theme_font_size_override("font_size", 13)
		tab.add_theme_stylebox_override("normal", game._button_style(TEAL if mode == entry[0] else Color("#e2e7d5"), TEAL))
		tab.add_theme_color_override("font_color", Color("#fff4d8") if mode == entry[0] else INK)
		tab.pressed.connect(select_mode.bind(entry[0]))
		tabs.add_child(tab)
	_label(tabs, "输入数量，再点击交易", 12, TEAL)
	if mode == "buy": _render_buy(content)
	else: _render_sell(content)
	update()

func respond(action: String, line: String) -> void:
	if not game.development.can_trade() or chat_button.button_pressed: return
	greeting.respond(action,line)

func _render_buy(content: VBoxContainer) -> void:
	var dev = game.development
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	content.add_child(grid)
	for key in Rules.MINERAL_BUY_PRICES:
		var price: int = Rules.MINERAL_BUY_PRICES[key]
		var actions := _product(grid, key, Rules.RESOURCE_NAMES[key], [key], "库存%d" % dev.stock(key), price, "份")
		_offer(actions, key, price)
	for entry in [["rice_seeds", 2, 4], ["tomato_seeds", 2, 8], ["wood", 8, 20]]:
		var key: String = entry[0]
		var amount: int = entry[1]
		var price: int = entry[2]
		var actions := _product(grid, key, Rules.RESOURCE_NAMES[key], [key], "库存%d" % dev.stock(key), price, "%d 份" % amount)
		_offer(actions, key, price, amount)
	var bundle := _product(content, "bundle", "旅行补给包", ["rice", "rice_seeds", "tomato_seeds"], "水稻×4 / 稻种×1 / 番茄种×1", 12, "包", true)
	_offer(bundle, "bundle", 12)

func _render_sell(content: VBoxContainer) -> void:
	var dev = game.development
	for crop in [game.CROP_RICE, game.CROP_TOMATO]:
		var key := "rice" if crop == game.CROP_RICE else "tomato"
		var available: int = game.rice_stock if crop == game.CROP_RICE else game.energy_crop_stock
		var actions := _product(content, key, game._crop_name(crop), [key], "库存%d" % available, Rules.CROP_SELL_COINS[crop], "份", true)
		_offer(actions, key, Rules.CROP_SELL_COINS[crop])
	var ore := _product(content, "ore", "矿物", ["ore"], "库存%d" % dev.materials.ore, 35, "3 份", true)
	_offer(ore, "ore", 35, 3)

func update() -> void:
	var dev = game.development
	var remaining := ceili(maxf(0.0, game.merchant_stay_left))
	if is_instance_valid(badge):
		greeting.visible = game.demo_started and game.merchant_available and not game.sky_map_open and not game.saves.is_open() and not game.guide_panel.visible and (not dev.modal.visible or dev.trade_open) and not dev.tile_menu.is_open() and not game.context_panel.visible
		chat_button.visible = greeting.visible
		chat_button.disabled = remaining <= greeting.FAREWELL_SECONDS
		badge.visible = greeting.visible
		badge.set_pressed_no_signal(dev.trade_open)
		if (not chat_button.visible or chat_button.disabled) and chat_button.button_pressed:
			chat_button.button_pressed = false
		if greeting.replying and not chat_button.button_pressed and not dev.trade_open:
			greeting.set_chat(false)
		if greeting.visible:
			greeting.update_visit(game.MERCHANT_VISIT_SECONDS-game.merchant_stay_left,game.merchant_stay_left,game.plots,game.merchant_guiding)
		elif not game.merchant_available:
			greeting.phase = ""
		badge.tooltip_text = "关闭商店" if dev.trade_open else ("爷爷驻岛中 · 点击交易" if game.merchant_guiding else "商人到访 · 剩余 %d 秒 · 点击交易" % remaining)
	if not dev.trade_open or not is_instance_valid(status_label): return
	status_label.text = "爷爷驻岛中" if game.merchant_guiding else "剩余 %ds" % remaining
	if remaining <= greeting.FAREWELL_SECONDS: status_label.text = "下趟见！ · %ds" % remaining
	wallet_label.text = str(game.coins)
	for offer in offers:
		_quote(offer)
	for product in products:
		if product.key == "bundle": continue
		var available: int = game.energy_crop_stock if product.key == "tomato" else dev.stock("food" if product.key == "rice" else product.key)
		product.stock_label.text = ("库存%d" if mode == "buy" else "库存%d") % available
