extends SceneTree
func _initialize(): call_deferred("test")
func test():
	var exe=ProjectSettings.globalize_path("res://../.codex_tmp/elder-dist/llama/llama-completion.exe")
	var pipe=OS.execute_with_pipe(exe,["--version"],false)
	if pipe.is_empty():quit(1);return
	for i in 20:
		await create_timer(0.1).timeout
		var a=pipe.stdio.get_buffer(4096)
		var b=pipe.stderr.get_buffer(4096)
		if not a.is_empty() or not b.is_empty():print("bytes ",a.get_string_from_utf8()," err ",b.get_string_from_utf8())
		if not OS.is_process_running(pipe.pid):
			print("done ",OS.get_process_exit_code(pipe.pid));break
	quit()
