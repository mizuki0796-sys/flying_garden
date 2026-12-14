from pathlib import Path
p=Path('game/scripts/island_development.gd')
s=p.read_text(encoding='utf-8')
a=s.index('func render_energy() -> void:')
b=s.index('\nfunc text_row',a)
s=s[:a]+'''# Compact energy controls; all conversion values come from the balance table.
func _energy_label(value: String, font_size := 14) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", game.INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _energy_mark(kind: String) -> Control:
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(20, 20)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.draw.connect(func() -> void:
		var ink: Color = game.INK
		match kind:
			"lock":
				mark.draw_rect(Rect2(4, 9, 12, 9), ink, false, 2)
				mark.draw_arc(Vector2(10, 9), 4, PI, TAU, 12, ink, 2)
			"stop": mark.draw_rect(Rect2(5, 5, 10, 10), ink)
			"close":
				mark.draw_line(Vector2(5, 5), Vector2(15, 15), ink, 2)
				mark.draw_line(Vector2(15, 5), Vector2(5, 15), ink, 2)
			"clock":
				mark.draw_arc(Vector2(10, 10), 7, 0, TAU, 24, ink, 1.5)
				mark.draw_polyline(PackedVector2Array([Vector2(10, 5), Vector2(10, 10), Vector2(14, 10)]), ink, 1.5)
			_:
				mark.draw_arc(Vector2(10, 10), 6, 0, TAU, 24, ink, 1.5)
				if kind == "selected": mark.draw_circle(Vector2(10, 10), 3, ink)
	)
	return mark

func _energy_action(kind: String, hint: String, callback: Callable) -> Button:
	var button: Button = game._make_small_button("")
	button.custom_minimum_size = Vector2(32, 30)
	button.tooltip_text = hint
	button.pressed.connect(callback)
	var mark := _energy_mark(kind)
	button.add_child(mark)
	mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	return button

func render_energy() -> void:
	modal.position = Vector2(8, 90)
	modal.size = Vector2(326, 298)
	var header := HBoxContainer.new()
	content.add_child(header)
	header.add_child(game._hud_texture("energy", 24))
	var title := _energy_label("能源", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_energy_action("close", "关闭 · Esc", close_menu))
	var base_yields := {"rice": Rules.RICE_ENERGY_BY_LEVEL[1], "tomato": Rules.ENERGY_CROP_ENERGY_BY_LEVEL[1], "ore": Rules.ORE_ENERGY_BY_LEVEL[1], "magma": Rules.MAGMA_ENERGY}
	for source in ["rice", "tomato", "ore", "magma"]:
		var unlocked := fuel_unlocked(source)
		var selected := fuel_source == source
		var value: int = fuel_energy(source) if unlocked else int(base_yields[source])
		var button: Button = game._make_small_button("")
		button.name = "EnergySource_" + source
		button.custom_minimum_size = Vector2(0, 42)
		button.disabled = not unlocked
		button.tooltip_text = "%s · 库存 %d 份\\n%s每份转化 %d E\\n每 %.0f 秒消耗 1 份；满能或缺料暂停，不自动换源。" % [Rules.FUEL_NAMES[source], fuel_stock(source), "" if unlocked else "研究对应科技后，基础", value, Rules.FUEL_CYCLE_SECONDS]
		button.add_theme_stylebox_override("normal", game._button_style(Color("#c3d9a6") if selected else Color("#f5e9cb"), Color("#527443") if selected else Color("#baab87")))
		button.add_theme_stylebox_override("disabled", game._button_style(Color("#e4decc"), Color("#b9b29c")))
		button.pressed.connect(select_fuel.bind(source))
		content.add_child(button)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 10
		row.offset_right = -10
		row.add_theme_constant_override("separation", 8)
		var icon: TextureRect = game._hud_texture(source, 28)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var rate := _energy_label("%d E/份" % value, 16)
		rate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(rate)
		row.add_child(_energy_label("×%d" % fuel_stock(source), 13))
		row.add_child(_energy_mark("lock" if not unlocked else ("selected" if selected else "radio")))
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	content.add_child(footer)
	var stop := _energy_action("stop", "停止补能 / 不选择来源", select_fuel.bind(""))
	if fuel_source == "": stop.add_theme_stylebox_override("normal", game._button_style(Color("#c3d9a6"), Color("#527443")))
	footer.add_child(stop)
	energy_status_label = _energy_label(_energy_status(), 12)
	energy_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	energy_status_label.mouse_filter = Control.MOUSE_FILTER_PASS
	energy_status_label.tooltip_text = fuel_status()
	footer.add_child(energy_status_label)
	footer.add_child(_energy_mark("clock"))
	footer.add_child(_energy_label("%.0f s" % Rules.FUEL_CYCLE_SECONDS, 13))

func _energy_status() -> String:
	if fuel_source == "": return "已停止"
	if not has_facility("energy") or int(tech.automatic) == 0: return "需能源工厂"
	if game.energy >= game.energy_capacity - 0.01: return "已满 · 暂停"
	if fuel_stock(fuel_source) == 0: return "缺料 · 暂停"
	return "补能中"
''' +s[b:]
s=s.replace('if energy_open and is_instance_valid(energy_status_label): energy_status_label.text = fuel_status()', 'if energy_open and is_instance_valid(energy_status_label):\n\t\tenergy_status_label.text = _energy_status()\n\t\tenergy_status_label.tooltip_text = fuel_status()')
p.write_text(s,encoding='utf-8')
