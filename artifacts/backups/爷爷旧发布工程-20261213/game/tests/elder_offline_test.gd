extends SceneTree

var failures := 0
var game
var chat

func _init() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func ask(words: String, generated := false) -> String:
	chat.question.text = words
	var start := Time.get_ticks_msec()
	chat.question.text_submitted.emit(words)
	if generated: check(not chat.process_pipe.is_empty(), "Bundled model process started")
	while not chat.process_pipe.is_empty():
		await process_frame
	var answer: String = game.development.market_ui.greeting.line.text
	check(not chat.history.is_empty() and not answer.is_empty(), "Generated reply reached the visible dialogue")
	print("CHAT ", Time.get_ticks_msec() - start, "ms ", words, " -> ", answer)
	return answer

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_demo()
	var market = game.development.market_ui
	chat = market.local_chat
	market.chat_button.button_pressed = true
	check(chat.is_visible_in_tree(), "Free input visible in grandpa's chat")
	if not FileAccess.file_exists(chat._runtime_dir().path_join("grandpa.gguf")):
		push_error("This integration test needs the bundled offline model")
		quit(1)
		return
	var first := await ask("爷爷，我的岛有电，可以开了吗？")
	check(first.contains("引擎") and first.contains("动力工程") and first.contains("T"), "Missing research gives the next available action")
	var dev = game.development
	check(dev.research("engine"), "Player researched engine power")
	var researched := await ask("引擎已经研究了，我的岛怎么还开不动？")
	check(researched.contains("按 B") and researched.contains("引擎室"), "Completed research leads to the construction hint")
	check(dev.build(Vector2i(0,-2),"power"), "Installed engine through normal construction")
	market.chat_button.button_pressed = false
	market.chat_button.button_pressed = true
	var second := await ask("爷爷，我的岛有电，可以开了吗？")
	check(second != first and not second.contains("没有可用引擎"), "Different island state receives a fresh answer")
	var facts := await ask("爷爷，引擎室有什么用？")
	check(facts.contains("推力") and facts.contains("动力工程") and facts.contains("40 金币"), "Facility introduction uses its effect, unlock and build price")
	check((await ask("那它要多少金币？")).contains("40 金币"), "A follow-up about the same building gets its actual cost")
	var radar := await ask("介绍一下天空雷达")
	check(radar.contains("可见距离") and radar.contains("岛屿开拓"), "Technology introduction gives the effect and prerequisite")
	check((await ask("能源工厂怎么用？")).contains("按 R 打开能源面板"), "Fuel instructions identify the exact panel")
	var feature := await ask("能源工厂怎么用？在哪选燃料？")
	check(feature.contains("R") and (feature.contains("燃料") or feature.contains("来源")), "Free chat gives the fuel control and operation")
	var question := "我的能源工厂怎么停了？"
	check((await ask(question)).contains("没有能源工厂"), "Checks whether a factory exists before blaming fuel")
	game.coins = 1000
	dev.materials.merge({"wood":100, "stone":100, "ore":100}, true)
	check(dev.research("bioenergy") and dev.research("automatic") and dev.build(Vector2i(1,-2),"energy"), "Built a working energy factory")
	check((await ask(question)).contains("没选燃料"), "Unselected source has its own hint")
	dev.select_fuel("tomato")
	game.energy = game.energy_capacity
	check((await ask(question)).contains("满了"), "Full storage is explained without telling the player to buy fuel")
	game.energy = 0
	game.energy_crop_stock = 0
	check((await ask("那它为什么不转了？")).contains("番茄已经用光了"), "Follow-up identifies the actual exhausted fuel")
	var choice := await ask("稻子和番茄，你觉得先种哪个？")
	check(choice.contains("开新田") and choice.contains("攒金币"), "A requested recommendation explains each choice by goal")
	var stop := await ask("急停按哪个键？")
	check(stop.contains("空格") and stop.contains("作物"), "Warns about crop loss when explaining the control")
	await ask("爷爷，陪我聊聊天，岛上的晚风怎么样？",true)
	chat.question.text_submitted.emit("刚才那句是什么意思？")
	var pid: int = chat.process_pipe.get("pid",-1)
	market.chat_button.button_pressed = false
	await create_timer(0.2).timeout
	check(pid > 0 and not OS.is_process_running(pid) and chat.history.is_empty(), "Closing chat stops generation and clears the conversation")
	print("OFFLINE ELDER: ", failures, " failures")
	quit(0 if failures == 0 else 1)
