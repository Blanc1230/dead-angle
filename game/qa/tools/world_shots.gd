extends Node
## Architectural pictures and GPU time from every camera mark of a map.
## tools/gd tool -w res://qa/tools/world_shots.gd --map=residence [--marks=a,b] [--out=dir] [--time] [--flat]
func run() -> void:
	var id: String = _arg("map", "residence"); var path: String = _arg("scene", "res://maps/%s/%s.scn" % [id, id]); var m := (load(path) as PackedScene).instantiate() as MapRoot
	var out := ProjectSettings.globalize_path("res://").path_join("../docs/qa/tmp/world/" + _arg("out", "now")); DirAccess.make_dir_recursive_absolute(out)
	var vp: SubViewport = preload("res://qa/tools/world_stage.gd").open(self); vp.add_child(m); var c := Camera3D.new(); vp.add_child(c); c.current = true; c.near = 0.05; c.far = 300.0; var only: PackedStringArray = str(_arg("marks", "")).split(",", false)
	# the map sits inside the measured view, so that rain follows its camera as in the game
	var gm := get_node_or_null(^"/root/Game"); if gm: gm.set(&"map", m)
	if (_arg("flat", "") != ""): m.environment.ambient_light_energy = 0.8; for l in m.get_node("Lights").get_children(): (l as Light3D).visible = false
	if (_arg("debug", "") != ""): vp.debug_draw = int(_arg("debug", "0")) as Viewport.DebugDraw
	print("VIEW ", vp.size, " mode ", vp.scaling_3d_mode, " scale ", vp.scaling_3d_scale); var worst := 0.0
	print("VIEW loaded %.1f s" % (Time.get_ticks_msec() / 1000.0))
	for i in 30: await get_tree().process_frame; if i < 4 or i == 29: print("VIEW frame %d at %.1f s" % [i, Time.get_ticks_msec() / 1000.0])
	var views := m.camera_marks.duplicate()
	if _arg("views", "") != "":                                     # --views=name:x,y,z,tx,ty,tz;name:...
		views.clear()
		for v in _arg("views", "").split(";", false):
			var n := v.split_floats(",") if ":" not in v else v.get_slice(":", 1).split_floats(","); var k := Marker3D.new(); k.name = v.get_slice(":", 0); m.add_child(k); k.look_at_from_position(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5])); views.append(k)
	for k: Marker3D in views:
		if not only.is_empty() and not only.has(String(k.name)): continue
		c.global_transform = k.global_transform; c.fov = k.get_meta(&"fov", 62.0)
		await WorldStage.frames(get_tree(), 45)
		var img := vp.get_texture().get_image(); if img.get_width() != 1920: img.resize(1920, 1080, Image.INTERPOLATE_LANCZOS)
		img.save_jpg(out.path_join(String(k.name) + ".jpg"), 0.93)
		var g := PackedFloat32Array()
		for i in 90: await get_tree().process_frame; g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
		g.sort(); worst = maxf(worst, g[9]); print("MARK %-12s gpu %.2f ms (median %.2f)  draws %d (shadow %d)  tris %d" % [k.name, g[9], g[45], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	print("WORST %.2f ms  video memory %.0f MB" % [worst, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
static func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k): return a.get_slice("=", 1) if "=" in a else "true"
	return d
