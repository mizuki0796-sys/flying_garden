extends HBoxContainer

signal spoken(words: String)

const Rules = preload("res://scripts/development_rules.gd")
const DevelopmentUI = preload("res://scripts/development_ui.gd")
const VOICE := "你是风车帽爷爷，和玩家说自然的中文。问功能就先答用途、操作或费用。玩家卡住时，用已知岛况说明原因，给一个现在能做的动作。原因还不清楚，就问一个能分清情况的问题。操作会损失作物、地块或资源时，提前点明相关后果。玩家讨主意时，可以按他的目标给建议，说清理由；目标不清楚就问他想做什么。点到眼前这一步，由玩家决定，追问再细讲。闲聊顺着话题。游戏事实只用给定资料，两三句话说清。"
const ENERGY_HELP := "能源工厂把选中的燃料转成岛上的电。按 R 打开能源面板，点选水稻或番茄就会自动补能。研究矿物能源后可选矿物，研究地热转化后可选岩浆晶。储能满了或燃料耗尽时暂停。"
const OPERATION_HELP := {
	"抓钩": "抓钩能把附近的浮岛拖到主岛旁。建好抓钩小屋后，选抓钩工具，对准目标岛点击发射。",
	"播种": "选好要种的作物，再点击空农田播种。",
	"收获": "用种植工具点击成熟的作物就能收获。作物还没熟时，点击可以查看生长进度。",
	"存档": "按 F5 打开存档菜单，选一个槽位保存当前进度。",
	"地图": "按 M 打开天空地图，点击地图设置目的地。",
	"急停": "浮岛移动时按空格急停。急停会消耗电力，还可能损失田里的作物。",
	"燃料": ENERGY_HELP,
}
var question := LineEdit.new()
var send_button := Button.new()
var game
var process_pipe := {}
var output := PackedByteArray()
var history: Array[String] = []
var pending := ""
var started := 0
var prompt_path := ""

func setup(owner_game) -> void:
	game = owner_game
	question.placeholder_text = "想问爷爷什么？"
	question.max_length = 180
	question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(question)
	send_button.text = "问爷爷"
	add_child(send_button)
	question.text_submitted.connect(ask)
	send_button.pressed.connect(func(): ask(question.text))
	visibility_changed.connect(func():
		if not is_visible_in_tree():
			cancel()
			history.clear()
			question.clear()
	)
	set_process(false)

func _runtime_dir() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://../artifacts/elder-windows/offline")
	return OS.get_executable_path().get_base_dir().path_join("offline")

func _turn(role: String, words: String) -> String:
	return "<|im_start|>" + role + "\n" + words.replace("<|", "〈|") + "<|im_end|>\n"

func _island_facts() -> String:
	var dev = game.development
	var facts: Array[String] = []
	facts.append("已安装引擎" if dev.engine_power() > 0 else "没有可用引擎，即使有电也不能驾驶")
	facts.append("岛上有电" if game.energy > 0 else "岛上没电，仍可手动耕作")
	facts.append("能源工厂：" + str(dev.fuel_status()) if dev.has_facility("energy") else "没有能源工厂")
	facts.append("装有抓钩" if game.hook_max_distance > 0 else "没有可用抓钩")
	facts.append("田里有作物" if game.plots.any(func(p): return p.state > 0) else "田里还没有作物")
	return "；".join(facts)

func _public_note(text: String) -> String:
	var notes := FileAccess.get_file_as_string("res://data/elder_public_notes.txt").strip_edges()
	if notes.is_empty(): return ""
	var entries := notes.split("\n\n",false)
	var chosen := entries[randi() % entries.size()]
	var best := 0.0
	for entry in entries:
		var title := entry.get_slice("\n",0)
		var score := text.similarity(title)
		if text.contains(title): score = 1.0
		if score > best:
			chosen = entry
			best = score
	return chosen.left(900)

func _feature_details(text: String, question_text: String) -> Dictionary:
	var details := {}
	var asks_cost := question_text.contains("花费") or question_text.contains("多少钱") or question_text.contains("多少金") or question_text.contains("什么材料")
	var asks_use := question_text.contains("怎么用") or question_text.contains("如何使用") or question_text.contains("选燃料")
	for topic in OPERATION_HELP:
		if text.contains(topic): details[topic] = OPERATION_HELP[topic]
	for action in DevelopmentUI.ACTIONS:
		if not text.contains(action[1]) and not text.contains(Rules.FACILITY_NAMES.get(action[0], action[1])): continue
		var detail := "%s：%s" % [action[1], action[4]]
		if action[0] == "energy":
			details.erase("燃料")
			detail = ENERGY_HELP
		if action[0] == "grapple":
			details.erase("抓钩")
			detail = OPERATION_HELP["抓钩"] + "全岛限建一座。"
		if asks_use and action[0] in ["energy", "grapple"]:
			details[action[1]] = detail
			continue
		if action[3] != "": detail += " 需研究" + str(Rules.TECH[action[3]].name) + "一级。"
		if Rules.BUILD_COSTS.has(action[0]):
			var cost := Rules.cost_text(Rules.BUILD_COSTS[action[0]])
			detail = "%s需要%s。" % [action[1], cost] if asks_cost else detail + " 在 B 开发面板选择，消耗" + cost + "。"
		details[action[1]] = detail
	for key in Rules.TECH:
		var tech: Dictionary = Rules.TECH[key]
		if not text.contains(tech.name): continue
		for title in details.keys():
			if str(tech.name).contains(title) and not text.replace(tech.name, "").contains(title): details.erase(title)
		var detail := "科技树·%s：%s。" % [tech.name, tech.effect]
		for required in tech.needs:
			detail += " 需%s%d级。" % [Rules.TECH[required].name, tech.needs[required]]
		var level: int = game.development.tech[key]
		if level < int(tech.max): detail += " 研究到%d级花费：%s。" % [level + 1, Rules.cost_text(Rules.research_cost(key, level))]
		details[tech.name] = detail
	return details

func _feature_intro(text: String, details: Dictionary) -> String:
	var question_text := text.trim_prefix("爷爷").trim_prefix("，").trim_suffix("？").trim_suffix("?")
	if details.has(question_text): return details[question_text]
	for phrase in ["介绍", "怎么用", "如何使用", "有什么用", "作用", "功能", "干什么", "是什么", "怎么建", "怎么解锁", "需要什么", "要多少", "多少钱", "多少金", "花费", "按哪个键", "按什么键", "在哪", "怎么选"]:
		if question_text.contains(phrase): return "\n".join(details.values())
	for topic in OPERATION_HELP:
		if details.has(topic) and (question_text.contains("怎么" + topic) or question_text.contains("如何" + topic)): return details[topic]
	return ""

func _fuel_hint() -> String:
	var dev = game.development
	if not dev.has_facility("energy"):
		if int(dev.tech.automatic) > 0: return "岛上还没有能源工厂。打开 B 开发面板，选能源工厂建一座。"
		if int(dev.tech.bioenergy) > 0: return "岛上还没有能源工厂。你已经学会作物能源，按 T 研究能源自动化就能解锁工厂。"
		return "岛上还没有能源工厂。按 T 打开科技树，从作物能源开始，它通向解锁工厂的能源自动化。"
	if dev.fuel_source == "": return "工厂还没选燃料。按 R 打开能源面板，点一种有库存的燃料。"
	if game.energy >= game.energy_capacity - 0.01: return "储能已经满了，工厂就会停下来省料。等用掉一些电，有燃料它就会接着转。"
	if dev.fuel_stock(dev.fuel_source) <= 0:
		return "工厂选的%s已经用光了。补一份就会接着转，也可以按 R 换成有库存的燃料。" % Rules.FUEL_NAMES[dev.fuel_source]
	return "工厂正在用%s补电，每 %d 秒消耗一份。到下一次转化时再看电量。" % [Rules.FUEL_NAMES[dev.fuel_source], Rules.FUEL_CYCLE_SECONDS]

func _situational_hint(text: String, details: Dictionary) -> String:
	var dev = game.development
	var mentions_factory := text.contains("工厂") or details.has("能源工厂")
	if mentions_factory and (text.contains("停了") or text.contains("停工") or text.contains("不转") or text.contains("不工作") or text.contains("不发电") or text.contains("不补") or text.contains("没反应")):
		return _fuel_hint()
	var asks_drive := text.contains("开不动") or text.contains("推不动") or text.contains("怎么开岛") or RegEx.create_from_string("(可以开|能开|能走)(动|岛|了吗|么|吗|了|[？?]|$)").search(text) != null
	var drive_topic := details.is_empty() or details.has("引擎室")
	if drive_topic and (text.contains("岛") or text.contains("引擎") or text.contains("驾驶")) and asks_drive and not text.contains("飞船") and not text.contains("开店"):
		if dev.engine_power() <= 0:
			if int(dev.tech.engine) == 0: return "岛上缺引擎，光有储能室推不动。按 T 研究一级动力工程，就能建引擎室。"
			return "动力工程已经学会了，岛上还缺引擎室。按 B 打开开发面板，选引擎室建一座。"
		if game.energy <= 0: return "引擎能用，岛上却没电了。" + _fuel_hint()
		if text.contains("开不动") or text.contains("推不动"): return "引擎能用，岛上也有电。你按着方向键时，屏幕上出了什么提示？"
		return "可以。岛上有可用引擎，也有电，按 WASD 就能驾驶。"
	if (text.contains("稻") and text.contains("番茄")) and (text.contains("先种") or text.contains("种哪") or text.contains("选哪") or text.contains("怎么选")):
		return "要开新田，可以先种稻子，开田用得上粮食。要攒金币，可以先种番茄，同样收一格，番茄给的金币更多。"
	return ""

func ask(text: String) -> void:
	text = text.strip_edges().left(180)
	if text.is_empty() or not process_pipe.is_empty(): return
	var folder := _runtime_dir()
	var executable := folder.path_join("llama-completion.exe")
	var model := folder.path_join("grandpa.gguf")
	if not FileAccess.file_exists(executable) or not FileAccess.file_exists(model):
		spoken.emit("自由聊天组件没找齐。把下载包完整解压，再来聊吧。")
		return
	var details := _feature_details(text, text)
	if details.is_empty() and history.size() >= 2 and (text.contains("它") or text.begins_with("那")):
		details = _feature_details(history[-2], text)
	var intro := _situational_hint(text, details)
	if intro.is_empty(): intro = _feature_intro(text, details)
	if not intro.is_empty():
		question.clear()
		_remember(text,intro)
		spoken.emit(intro)
		return
	var note := _public_note(text)
	if note.is_empty() and (text.contains("作者") or text.contains("开发者") or text.contains("造岛那位")):
		question.clear()
		var reply := "造岛那位还没把这段写给我。我可不替他瞎编。"
		_remember(text,reply)
		spoken.emit(reply)
		return
	if details.is_empty() and history.size() >= 2: details = _feature_details(history[-2], text)
	var system_text := VOICE + "\n操作：" + str(game.GUIDE_TEXT)
	system_text += "\n选种植工具和作物后，点击空田播种，点击成熟作物收获。抓钩工具对准附近浮岛点击发射。" + ENERGY_HELP
	system_text += "\n相关功能资料：\n" + "\n".join(details.values())
	system_text += "\n只在相关时参考岛况：" + _island_facts() + "。\n作者公开手记：" + ("暂无。" if note.is_empty() else note)
	var prompt := _turn("system",system_text) + "".join(history) + _turn("user",text) + "<|im_start|>assistant\n"
	prompt_path = ProjectSettings.globalize_path("user://elder-%s-%s.txt" % [OS.get_process_id(), get_instance_id()])
	var file := FileAccess.open(prompt_path,FileAccess.WRITE)
	if file == null:
		spoken.emit("这回没能记下你的问题。过会儿再试试。")
		return
	file.store_string(prompt)
	file.close()
	process_pipe = OS.execute_with_pipe(executable,["-m",model,"-f",prompt_path,"-no-cnv","--no-display-prompt","--no-warmup","--offline","--no-escape","--simple-io","-t","3","-c","4096","-n","140","--temp","0.5","--repeat-penalty","1.15"],false)
	if process_pipe.is_empty():
		cancel()
		spoken.emit("这台电脑没能启动离线聊天。你也可以点上面的问题。")
		return
	pending = text
	question.clear()
	send_button.disabled = true
	started = Time.get_ticks_msec()
	spoken.emit("嗯，让我想想……")
	set_process(true)

func _process(_delta: float) -> void:
	var running := OS.is_process_running(process_pipe.pid)
	output.append_array(process_pipe.stdio.get_buffer(16384))
	process_pipe.stderr.get_buffer(16384)
	if running and Time.get_ticks_msec() - started < 90000: return
	var answer := ""
	if not running and OS.get_process_exit_code(process_pipe.pid) == 0:
		answer = output.get_string_from_utf8().split("<|")[0].strip_edges().trim_suffix("[end of text]").strip_edges()
		var sentences := RegEx.create_from_string("[^。！？\n]+[。！？]").search_all(answer)
		if not sentences.is_empty():
			answer = answer.left(sentences[-1].get_end()).strip_edges()
	if not answer.is_empty():
		_remember(pending,answer)
	cancel()
	spoken.emit(answer if not answer.is_empty() else "这回没接上话。再问一次，或挑个现成的话题吧。")

func _remember(asked: String, answered: String) -> void:
	history.append(_turn("user",asked))
	history.append(_turn("assistant",answered))
	if history.size() > 4: history = history.slice(-4)

func cancel() -> void:
	set_process(false)
	if not process_pipe.is_empty() and OS.is_process_running(process_pipe.pid):
		OS.kill(process_pipe.pid)
	process_pipe.clear()
	output.clear()
	pending = ""
	send_button.disabled = false
	if not prompt_path.is_empty() and FileAccess.file_exists(prompt_path):
		DirAccess.remove_absolute(prompt_path)
	prompt_path = ""

func _exit_tree() -> void:
	cancel()
