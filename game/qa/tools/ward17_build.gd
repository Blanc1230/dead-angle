extends Node
## Assembles and checks a map in one engine run, so it waits only once in the queue.
## tools/gd tool -t 400 res://qa/tools/ward17_build.gd --map=ward17 [--skip=assemble]
func run() -> void:
	var skip := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--skip="): skip = a.get_slice("=", 1)
	for s: String in ["res://maps/ward17/make_environment.gd", "res://maps/_build/assemble.gd", "res://maps/_build/check_map.gd"]:
		if skip != "" and skip in s: continue
		var n := Node.new(); n.set_script(load(s)); add_child(n); await n.call(&"run"); if n.has_meta(&"exit_code"): set_meta(&"exit_code", n.get_meta(&"exit_code"))
		n.queue_free(); await get_tree().process_frame
