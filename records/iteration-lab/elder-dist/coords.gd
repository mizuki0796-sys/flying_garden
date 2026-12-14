extends SceneTree
func _init():call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for n in g.intro_panel.find_children("*","Button",true,false):print(n.text," ",n.get_global_rect())
	g._start_demo()
	await process_frame
	var m=g.development.market_ui
	print("chat ",m.chat_button.get_global_rect())
	m.chat_button.button_pressed=true
	await process_frame
	await process_frame
	print("input ",m.local_chat.question.get_global_rect()," send ",m.local_chat.send_button.get_global_rect())
	quit()
