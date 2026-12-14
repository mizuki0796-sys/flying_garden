extends Node

var failures := 0
var game
var chat

func _ready() -> void:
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
		await get_tree().process_frame
	var answer: String = game.development.market_ui.greeting.line.text
	check(not chat.history.is_empty() and not answer.is_empty(), "Generated reply reached the visible dialogue")
	var f := FileAccess.open("user://reply-%s.txt" % str(start),FileAccess.WRITE)
	f.store_string(answer)
	f.close()
	print("CHAT ", Time.get_ticks_msec() - start, "ms ", words, " -> ", answer)
	return answer

func run() -> void:
	game = load("res://main.tscn").instantiate()
	get_tree().root.add_child(game)
	await get_tree().process_frame
	game._start_demo()
	var market = game.development.market_ui
	chat = market.local_chat
	market.chat_button.button_pressed = true
	check(chat.is_visible_in_tree(), "Free input visible in grandpa's chat")
	if not FileAccess.file_exists(chat._runtime_dir().path_join("grandpa.gguf")):
		push_error("This integration test needs the bundled offline model")
		get_tree().quit(1)
		return
	var first := await ask("爷爷，我的岛有电，可以开了吗？")
	check(first.contains("引擎") or first.contains("动力"), "No-engine answer explains propulsion")
	var dev = game.development
	check(dev.research("engine") and dev.build(Vector2i(0,-2),"power"), "Installed engine through normal construction")
	market.chat_button.button_pressed = false
	market.chat_button.button_pressed = true
	var second := await ask("爷爷，我的岛有电，可以开了吗？")
	check(second != first and not second.contains("没有可用引擎"), "Different island state receives a fresh answer")
	await ask("爷爷，陪我聊聊天，岛上的晚风怎么样？",true)
	chat.question.text_submitted.emit("刚才那句是什么意思？")
	var pid: int = chat.process_pipe.get("pid",-1)
	market.chat_button.button_pressed = false
	await get_tree().create_timer(0.2).timeout
	check(pid > 0 and not OS.is_process_running(pid) and chat.history.is_empty(), "Closing chat stops generation and clears the conversation")
	var done := FileAccess.open("user://done.txt",FileAccess.WRITE)
	done.store_string(str(failures))
	done.close()
	print("OFFLINE ELDER: ", failures, " failures")
	get_tree().quit(0 if failures == 0 else 1)
