extends Node
## Pictures and cost from the camera marks of WARD 17 as the game shows them: lamp zones by room, equal shadow tiles.
## tools/gd tool -w -t 240 res://qa/tools/ward17_shots.gd [--marks=a,b] [--out=r3] [--views=name:x,y,z,tx,ty,tz;...] [--quick] [--size=2560x1440]
func run() -> void:
	var m := (load("res://maps/ward17/ward17.scn") as PackedScene).instantiate() as MapRoot; add_child(m); Game.map = m; var out := ProjectSettings.globalize_path("res://").path_join("../docs/qa/tmp/ward17/" + _arg("out", "now")); DirAccess.make_dir_recursive_absolute(out)
	var sz := _arg("size", "1920x1080").split("x"); var size := Vector2i(int(sz[0]), int(sz[1])); var vp := WorldStage.open(self, size); for i in 4: vp.set("positional_shadow_atlas_quad_%d" % i, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16)
	if _arg("full", "") != "": vp.scaling_3d_scale = 1.0
	var c := Camera3D.new(); vp.add_child(c); c.current = true; c.near = 0.05; c.far = 400.0; var only := _arg("marks", "").split(",", false); var zones := m.get_node(^"LampZones"); zones.set_process(false); var views := m.camera_marks.duplicate(); var worst := 0.0; var most := 0
	if _arg("views", "") != "":
		views.clear()
		for v in _arg("views", "").split(";", false): var n := v.get_slice(":", 1).split_floats(","); var k := Marker3D.new(); k.name = v.get_slice(":", 0); m.add_child(k); k.look_at_from_position(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5])); if n.size() > 6: k.set_meta(&"fov", n[6]); views.append(k)
	await WorldStage.frames(get_tree(), 30)
	for k: Marker3D in views:
		if not only.is_empty() and not only.has(String(k.name)): continue
		c.global_transform = k.global_transform; c.fov = k.get_meta(&"fov", 62.0); var r := m.room_at(c.global_position); zones.call(&"show_for", r.room_id if r else &""); await WorldStage.frames(get_tree(), 45); var img := vp.get_texture().get_image()
		if size.x > 1920: img.save_png(out.path_join(String(k.name) + ".png"))
		else: img.save_jpg(out.path_join(String(k.name) + ".jpg"), 0.93)
		var g := PackedFloat32Array(); var sh := 0
		if _arg("quick", "") == "": for i in 60: await WorldStage.frames(get_tree(), 1); g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())); sh = maxi(sh, vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		else: g.append(0.0)
		var lamps := 0; for l: Light3D in m.get_node("Lights").find_children("*", "Light3D", true, false): if l.is_visible_in_tree() and l.shadow_enabled and l.global_position.distance_to(c.global_position) < l.distance_fade_begin + l.distance_fade_length and _in_view(c, l): lamps += 1
		g.sort(); var med := g[g.size() / 2]; worst = maxf(worst, med); most = maxi(most, lamps); print("MARK %-12s gpu %.2f (median %.2f)  draws %d  shadow draws %d  shadowed lamps %d of %d  tris %dk  room %s" % [k.name, g[g.size() / 10], med, vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), sh, lamps, zones.call(&"shown"), vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000, r.room_id if r else &"none"])
	print("WORST median %.2f ms, most lamps %d, video memory %.0f MB" % [worst, most, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
static func _in_view(c: Camera3D, l: Light3D) -> bool:
	var reach := (l as SpotLight3D).spot_range if l is SpotLight3D else (l as OmniLight3D).omni_range if l is OmniLight3D else 5.0; for p in c.get_frustum(): if p.distance_to(l.global_position) > reach: return false
	return true
static func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k): return a.get_slice("=", 1) if "=" in a else "true"
	return d
