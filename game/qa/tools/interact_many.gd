extends Node
## Runs several picture tools in one window, so a crowded machine starts the engine only once.  --list=interact_props,interact_rain
func run() -> void:
	for n in String(QA.args.get("list", "interact_props,interact_rain")).split(","):
		var t: Node = (load("res://qa/tools/%s.gd" % n) as GDScript).new(); add_child(t); var t0 := Time.get_ticks_msec(); await t.call(&"run"); print("PART %s %.1f s" % [n, (Time.get_ticks_msec() - t0) / 1000.0]); t.queue_free(); Fx.clear(); for i in 5: await get_tree().process_frame
