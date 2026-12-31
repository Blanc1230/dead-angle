extends "res://qa/tools/ui_kit.gd"
## Runs the preset measurement through its screen, with the menu stage behind it as in the game, and checks that every
## setting and the stage are restored afterwards.
## tools/gd tool -w res://qa/tools/ui_bench.gd [--lang=en]
func run() -> void:
	stay_visible(false); main = Node.new(); add_child(main); Game.world = Node3D.new(); main.add_child(Game.world); ui = UiRoot.new(); ui.layer = 10; main.add_child(ui); await frames(3)
	Game.world.add_child((load(Game.MENU_SCENE) as PackedScene).instantiate()); await frames(260); var probes := Game.world.find_children("*", "ReflectionProbe", true, false).size()
	Settings.set_value(&"game/language", QA.args.get("lang", "en")); Settings.set_value(&"graphics/preset", "medium"); Settings.set_value(&"graphics/fps_limit", "60"); await frames(4)
	var before := (Settings.get(&"_values") as Dictionary).duplicate(); ui.open(&"settings", {tab = &"graphics"}); await frames(3); ui.open(&"benchmark"); var t := 0.0; var shot_done := false; var dir := ProjectSettings.globalize_path("res://../docs/qa/tmp/ui/bench"); DirAccess.make_dir_recursive_absolute(dir)
	while str(ui.screen.state.get("best", "")) == "" and t < 70.0:
		await frames(1); t += get_process_delta_time() if DisplayServer.window_can_draw() else 0.0      # the measurement waits while another window covers this one
		if Engine.get_process_frames() % 60 == 0: printerr("BENCH t=%.1f %s" % [t, (ui.screen.get(&"_status") as Label).text])
		if not shot_done and (ui.screen.state.get("results", {}) as Dictionary).size() == 2: shot_done = true; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(dir + "/running.png")
	await frames(30); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(dir + "/done.png")
	print("BENCH best %s after %.1f s" % [ui.screen.state.get("best", "none"), t])
	for p: String in ui.screen.state.get("results", {}): var r: Dictionary = ui.screen.state.results[p]; print("BENCH %s avg %.0f fps, 1%% low %.0f, median %.2f ms, gpu %.2f ms, cpu %.2f ms, draws %d" % [p, r.avg_fps, r.low1_fps, r.median_ms, r.gpu_ms, r.cpu_ms, r.draw_calls])
	var changed := PackedStringArray(); var after: Dictionary = Settings.get(&"_values")
	for k: StringName in before: if str(before[k]) != str(after[k]): changed.append(k)
	var back := Game.world.find_children("*", "ReflectionProbe", true, false).size(); print("BENCH not restored: ", changed, "  world children ", Game.world.get_child_count(), "  probes %d of %d" % [back, probes]); audit(ui.host, "bench")
	(ui.screen.focusables()[0] as UiItem).pressed.emit(); await frames(4); print("BENCH applied ", Settings.get_value(&"graphics/preset"), " screen ", ui.screen_id)
	ui.ask(&"BENCH_OFFER_TITLE", tr(&"BENCH_OFFER_BODY"), [&"BENCH_RUN", &"BENCH_SKIP"], func(_i: int) -> void: pass); await frames(10)
	for q in problems: print("LAYOUT ", q)
	set_meta(&"exit_code", 1 if changed.size() or problems.size() or back != probes else 0)
