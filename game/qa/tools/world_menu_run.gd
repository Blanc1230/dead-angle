extends Node
## The real main menu left alone for a while: jumps of the camera, dark or black pictures at the change of a move, slow
## frames, memory.  tools/gd tool -w -t 200 res://qa/tools/world_menu_run.gd --minutes=10 --speed=4 [--pictures]
## --speed runs the clock of the game faster; the frame rate is then free, so ten minutes keep their number of frames.
var args := {}
var stage: MenuStage
func run() -> void:
	for a in OS.get_cmdline_user_args(): var p := a.trim_prefix("--").split("=", true, 1); args[p[0]] = p[1] if p.size() > 1 else "1"
	var speed := float(args.get("speed", "1")); var seconds := float(args.get("minutes", "10")) * 60.0; var out := ProjectSettings.globalize_path("res://").path_join("../docs/qa/tmp/world/menurun"); DirAccess.make_dir_recursive_absolute(out)
	var main := (load("res://main.tscn") as PackedScene).instantiate(); main.set_script(null); add_child(main); Game.world = main.get_node("World"); get_window().always_on_top = true; Game.to_menu(); var w := Time.get_ticks_msec()
	while Game.state != Game.State.MENU: await get_tree().process_frame; if Time.get_ticks_msec() - w > 90000: print("MENURUN FAIL no menu after 90 s"); set_meta(&"exit_code", 1); return
	for n in Game.world.get_children(): if n is MenuStage: stage = n
	print("MENURUN menu after %.1f s, dissolve %s, camera_fx %s" % [(Time.get_ticks_msec() - w) / 1000.0, stage._dissolve != null, stage.fx != null and stage.fx.get(&"_cam") == stage.camera])
	if speed != 1.0: Engine.time_scale = speed; Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp := get_viewport(); RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true); var gpu := PackedFloat32Array(); var ft := PackedFloat32Array(); var jump := 0.0; var jump_at := ""; var cuts := 0; var seen := 0; var cut_ms := PackedFloat32Array(); var lum: Array[String] = []; var worst_dip := 1.0
	var t := 0.0; var next := 0.0; var first: Array = []; var last: Array = []; var before := stage.camera.global_position; var turn := stage.camera.global_basis; var was := stage._t; var shot := stage._shot; var tick := Time.get_ticks_usec(); var next_pic := 0.0; var row: Array[float] = []; var skip := 3
	while t < seconds:
		await WorldStage.frames(get_tree(), 1); var now := Time.get_ticks_usec(); var real := (now - tick) / 1e6; tick = now; var d := real * speed; t += d; var cut := stage._shot != shot
		if cut: cuts += 1; shot = stage._shot; cut_ms.append(real * 1000.0)
		elif skip <= 0:
			var v := stage.camera.global_position.distance_to(before) / maxf(stage._t - was, 0.0005) if stage._t > was else 0.0; var r := turn.z.distance_to(stage.camera.global_basis.z) / maxf(stage._t - was, 0.0005) if stage._t > was else 0.0
			if v + r > jump: jump = v + r; jump_at = "shot %d at %.1f s: %.3f m/s, %.2f deg/s" % [shot, stage._t, v, rad_to_deg(r)]
			ft.append(real * 1000.0); gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
		skip -= 1; before = stage.camera.global_position; turn = stage.camera.global_basis; was = stage._t
		# pictures round the first change of every move
		var left := float(stage.SHOTS[shot].time) - stage._t
		if args.has("pictures") and seen < stage.SHOTS.size() and cuts <= stage.SHOTS.size() and (left < 0.8 or (cuts > 0 and stage._t < stage.fade_seconds + 0.6)):
			if t >= next_pic: next_pic = t + 0.28; await WorldStage.frames(get_tree(), 1); var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(640, 360, Image.INTERPOLATE_BILINEAR); im.save_jpg(out.path_join("cut%d_%02d.jpg" % [seen, row.size()]), 0.9); im.resize(1, 1, Image.INTERPOLATE_LANCZOS); row.append(im.get_pixel(0, 0).srgb_to_linear().get_luminance()); skip = 3; tick = Time.get_ticks_usec()
		elif row.size() > 4:
			var lo: float = row.min(); worst_dip = minf(worst_dip, lo / minf(row[0], row[-1])); lum.append(" ".join(row.map(func(q: float) -> String: return "%.4f" % q))); row = []; seen += 1
		if t >= next:
			next += 60.0 if seconds > 200.0 else 20.0; var pid := []; OS.execute("/bin/ps", ["-o", "rss=", "-p", str(OS.get_process_id())], pid); last = [t, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), str(pid[0]).to_float() / 1024.0]; skip = 3; tick = Time.get_ticks_usec()
			print("MENURUN %5.0f s  static %.1f MB  video %.0f MB  objects %d  nodes %d  process %.0f MB  shot %d" % (last + [stage._shot]));
			if t > 150.0 and first.is_empty(): first = last
	ft.sort(); gpu.sort(); var n := ft.size(); var slow := 0; for f in ft: slow += int(f > 33.4)
	print("MENURUN frames %d  frame median %.1f  99%% %.1f  worst %.1f ms  over 33 ms: %d  |  gpu median %.2f  99%% %.2f ms" % [n, ft[n / 2], ft[n * 99 / 100], ft[-1], slow, gpu[n / 2], gpu[n * 99 / 100]])
	print("MENURUN %d changes of the move, frames there up to %.1f ms; fastest camera %s" % [cuts, Array(cut_ms).max() if cuts else 0.0, jump_at])
	for l in lum: print("MENURUN luminance ", l)
	if lum: print("MENURUN darkest picture of a change: %.0f %% of the darker neighbour" % (worst_dip * 100.0))
	if first: print("MENURUN growth from %.0f s to %.0f s: static %+.1f MB, video %+.1f MB, objects %+d, nodes %+d, process %+.0f MB" % [first[0], last[0], last[1] - first[1], last[2] - first[2], last[3] - first[3], last[4] - first[4], last[5] - first[5]])
	Engine.time_scale = 1.0; await Game.call(&"_clear_world"); main.queue_free(); await get_tree().create_timer(0.2).timeout; print("MENURUN end")
