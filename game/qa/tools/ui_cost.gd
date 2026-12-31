extends "res://qa/tools/ui_kit.gd"
## Script time of the HUD per frame in a running mission, of the plan drawing and of building each screen;
## also checks that a custom difficulty read back from JSON has the right types.
func run() -> void:
	await boot(Vector2i(1920, 1080), 1.0); sample_profile()
	for id: StringName in [&"menu", &"operations", &"loadout", &"settings", &"statistics", &"difficulty"]:
		var t0 := Time.get_ticks_usec(); ui.open(id); print("BUILD %s %.1f ms" % [id, (Time.get_ticks_usec() - t0) / 1000.0]); await frames(3)
	Profile.custom_difficulty = JSON.parse_string(JSON.stringify(Profile.custom_difficulty)); Profile.custom_difficulty.force_hud = "minimal"; var d := Game.difficulty(&"custom"); print("CUSTOM utilities %d hud %s sight %.1f crosshair %s" % [d.utilities, d.force_hud, d.sight_range, d.allow_crosshair])
	var plan := UiPlan.make(&"ward17"); ui.host.add_child(plan); await frames(2); var t := Time.get_ticks_usec(); for i in 100: plan.set(&"_t", i * 0.3); plan.call(&"_measure"); 
	print("PLAN measure %.2f ms, 25 times per second" % ((Time.get_ticks_usec() - t) / 100000.0)); plan.queue_free()
	var c := MissionConfig.new(); c.map_id = &"training"; c.training = true; c.difficulty = Game.difficulty(&"regular"); await Game.start_mission(c); await get_tree().create_timer(1.0).timeout
	t = Time.get_ticks_usec(); for i in 1000: ui.hud.call(&"_process", 0.0001); 
	print("HUD active %s eye %s, process %.4f ms per frame" % [ui.hud.get(&"_active"), ui.hud.eye != null, (Time.get_ticks_usec() - t) / 1000000.0])
	var on := 0.0; var off := 0.0
	for r in 6:
		ui.hud.visible = r % 2 == 0; await frames(10); var a := 0.0; for i in 40: await frames(1); a += RenderingServer.get_frame_setup_time_cpu() + RenderingServer.viewport_get_measured_render_time_cpu(view.get_viewport_rid())
		if r % 2 == 0: on += a / 120.0
		else: off += a / 120.0
	print("HUD draw submission %.3f ms with, %.3f ms without" % [on, off])
