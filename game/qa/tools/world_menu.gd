extends Node
## Pictures and GPU time of the menu backdrop: start, middle and end of every camera move, and a check that the player's
## brightness setting reaches the picture.  tools/gd perf -- -s res://qa/tool_runner.gd -- --qa=tool --tool=res://qa/tools/world_menu.gd  for quiet numbers
func run() -> void:
	var s := (load("res://maps/menu/menu_stage.tscn") as PackedScene).instantiate() as MenuStage; var vp := WorldStage.open(self); vp.add_child(s); var out := ProjectSettings.globalize_path("res://").path_join("../docs/qa/tmp/world/menu/"); DirAccess.make_dir_recursive_absolute(out); s.set_process(false)
	await WorldStage.frames(get_tree(), 30); var worst := 0.0; print("VIEW ", vp.size, " scale ", vp.scaling_3d_scale)
	for i in s.SHOTS.size():
		for u: float in [0.0, 0.5, 1.0]:
			s.seek(i, u); await WorldStage.frames(get_tree(), 40); vp.get_texture().get_image().save_jpg(out + "shot%d_%d.jpg" % [i, int(u * 100)], 0.92)
			var g := PackedFloat32Array(); for k in 60: await get_tree().process_frame; g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
			g.sort(); worst = maxf(worst, g[30]); print("MENU shot %d %.1f  gpu %.2f ms (best %.2f)  draws %d" % [i, u, g[30], g[5], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	var mean := func() -> float:
		await WorldStage.frames(get_tree(), 6); var im := vp.get_texture().get_image(); im.resize(1, 1, Image.INTERPOLATE_LANCZOS); return im.get_pixel(0, 0).get_luminance()
	s.seek(0, 0.5); await WorldStage.frames(get_tree(), 20); var was: Variant = Settings.get_value(&"graphics/brightness"); var a: float = await mean.call(); s.fx._put(&"brightness", 1.3); s.fx.update(0.016); var b: float = await mean.call(); s.fx._put(&"brightness", was)
	print("MENU worst median %.2f ms; brightness 1.3 changes the mean from %.3f to %.3f: %s" % [worst, a, b, "ok" if b > a * 1.05 else "NO EFFECT"])
