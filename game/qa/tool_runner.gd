extends SceneTree
## Runs a tool script after autoloads exist: tools/gd tool res://path/script.gd [--key=value ...]
## The script extends Node and implements `func run() -> void` (may await). The process quits when it returns.
func _initialize() -> void:
	var path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tool="): path = a.trim_prefix("--tool=")
	_go.call_deferred(path)
func _go(path: String) -> void:
	await process_frame
	var s := load(path) as GDScript
	if s == null or not s.can_instantiate(): print("TOOL cannot load ", path); quit(1); return
	var n: Node = s.new(); n.name = "Tool"; root.add_child(n)
	await n.call(&"run")
	print("TOOL done"); quit(int(n.get_meta(&"exit_code", 0)))
