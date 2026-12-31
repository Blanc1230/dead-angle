extends Node
## Does threaded loading leave objects behind? Loads and drops a map several times with and without sub-threads.
func run() -> void:
	var path := "res://maps/%s/%s.scn" % [QA.arg("map", "residence"), QA.arg("map", "residence")]
	for how: String in ["direct", "direct", "sub-threads", "sub-threads", "sub-threads", "one thread", "one thread", "one thread"]:
		var a := int(Performance.get_monitor(Performance.OBJECT_COUNT)); var t := Time.get_ticks_msec()
		if how == "direct": load(path)
		else:
			ResourceLoader.load_threaded_request(path, "PackedScene", how == "sub-threads")
			while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await get_tree().process_frame
			ResourceLoader.load_threaded_get(path)
		t = Time.get_ticks_msec() - t
		for i in 30: await get_tree().process_frame
		print("LOADLEAK %-12s %+d objects, %d ms" % [how, int(Performance.get_monitor(Performance.OBJECT_COUNT)) - a, t])
