extends "res://qa/tools/ui_kit.gd"
## What ends the program at once and what asks first, with the request the engine sends for Cmd+Q, the close button and a
## shutdown. Every case is a process of its own in a private home folder, --case=read shows what the last one left behind:
## HOME=<folder with "qa_home" in its path> tools/gd tool res://qa/tools/ui_quit.gd --persist --case=menu|exit|briefing|once|twice|answer|driver|read
## menu: request in the main menu.  exit: the entry of the menu.  briefing: before the mission begins.  once: request in a mission, then stay.
## twice: a second request.  answer: "Exit".  driver: a test run (QA) that gets a request in a mission.
func run() -> void:
	var where := OS.get_user_data_dir(); var case: String = QA.args.get("case", "read")
	if not QA.args.has("persist") or not "qa_home" in where: print("QUIT refuses to touch the real data folder ", where); set_meta(&"exit_code", 1); return
	if case == "read": print("QUIT the files say: missions %d, field of view %d, last map %s" % [Profile.totals.missions, Settings.get_value(&"camera/fov"), Profile.last.map]); return
	QA.args.erase("qa"); var m: Node = (load("res://main.tscn") as PackedScene).instantiate(); add_child(m); ui = m.get_node("UI"); ui.set(&"_asked_benchmark", true); await _until(Game.State.MENU)
	if case == "driver": QA.args.qa = "tool"
	if case not in ["menu", "exit"]:
		var c := MissionConfig.new(); c.map_id = &"training"; c.mode = &"clearance"; c.difficulty = Game.difficulty(&"recruit"); Game.start_mission(c); await _until(Game.State.PLAYING if case == "driver" else Game.State.BRIEFING)
		if case not in ["driver", "briefing"]: Game.begin_play()
		await frames(30)
	Settings.set_value(&"camera/fov", 60.0 + ["menu", "exit", "briefing", "once", "twice", "answer", "driver"].find(case) + 1); Profile.last.map = "ward17"      # nothing of this has been saved yet
	if case == "exit": ui.screen.on_back(); await frames(3); _answer(0)
	else: _request()
	await frames(4); print("QUIT %s: after the first request state %s, question %s, missions counted %d" % [case, Game.State.keys()[Game.state], ui.dialog != null, Profile.totals.missions])
	match case:
		"once": _answer(1); await frames(4); Game.toggle_pause(); await frames(30); print("QUIT once: stayed, state %s, question %s, missions counted %d" % [Game.State.keys()[Game.state], ui.dialog != null, Profile.totals.missions]); return
		"twice": _request()
		"answer": _answer(0)
	await get_tree().create_timer(5.0).timeout; print("QUIT %s: FAULT, still running" % case); set_meta(&"exit_code", 1)

func _request() -> void: get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST); get_tree().root.close_requested.emit()
func _answer(i: int) -> void: ui.dialog.chosen.emit(i)
func _until(s: Game.State) -> void:
	var end := Time.get_ticks_msec() + 40000
	while Game.state != s and Time.get_ticks_msec() < end: await get_tree().process_frame
