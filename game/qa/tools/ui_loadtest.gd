extends Node
## Loads a map the way Game does (--how=sub), in one thread (--how=plain) or directly (--how=direct). Shows the 4.8 loading deadlock.
func run() -> void:
	var p: String = QA.args.get("path", "res://maps/residence/residence.scn"); var t := Time.get_ticks_msec(); var how: String = QA.args.get("how", "direct")
	if how == "direct": var r := load(p); printerr("DIRECT ", r, " ", Time.get_ticks_msec() - t); return
	ResourceLoader.load_threaded_request(p, "", how == "sub"); var pr := []; var last := -1.0
	while ResourceLoader.load_threaded_get_status(p, pr) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		if pr[0] != last: last = pr[0]; printerr("  %.3f at %d" % [last, Time.get_ticks_msec() - t])
		await get_tree().process_frame
		if Time.get_ticks_msec() - t > 25000: printerr("STUCK at %.3f" % last); return
	printerr("THREADED ", ResourceLoader.load_threaded_get_status(p), " ", Time.get_ticks_msec() - t)
