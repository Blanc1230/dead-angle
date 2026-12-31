extends Node
## Pictures and GPU time from the camera marks of LEVEL 38, with the exposure the player's camera uses.
## tools/gd tool -w res://qa/tools/level38_shots.gd [--marks=a,b] [--out=r1] [--time] [--fixed] [--views=name:x,y,z,tx,ty,tz[,fov];...] [--size=2560x1440] [--png] [--people]
## [--scene=<file> a second scene made with build_map --as; without a bake of its own it borrows the light of the real one] [--lamps=server:1,mech:0]
func run() -> void:
	var m := (load(_arg("scene", "res://maps/level38/level38.scn")) as PackedScene).instantiate() as MapRoot; var lm := m.get_node("Lightmap") as LightmapGI; if lm.light_data == null: lm.light_data = load("res://maps/level38/level38.lmbake")
	add_child(m); var out := ProjectSettings.globalize_path("res://").path_join("../docs/qa/tmp/level38/" + _arg("out", "now")); DirAccess.make_dir_recursive_absolute(out)
	var sz := _arg("size", "1920x1080").split("x"); var size := Vector2i(int(sz[0]), int(sz[1])); var vp: SubViewport = preload("res://qa/tools/world_stage.gd").open(self, size); var c := Camera3D.new(); vp.add_child(c); c.current = true; c.near = 0.05; c.far = 5000.0
	if _arg("scale", "") != "": vp.scaling_3d_scale = float(_arg("scale", "1"))
	if _arg("fixed", "") == "":                       # numbers of player/camera_fx.gd, profile "tactical", adaptation 0.4
		var a := CameraAttributesPractical.new(); a.auto_exposure_enabled = true; a.auto_exposure_scale = 0.115; a.auto_exposure_speed = 6.0; a.auto_exposure_min_sensitivity = 0.115 / lerpf(1.0, 1.9, 0.4) * 800.0; a.auto_exposure_max_sensitivity = 0.115 / lerpf(1.0, 0.62, 0.4) * 800.0; c.attributes = a
	var gm := get_node_or_null(^"/root/Game"); if gm: gm.set(&"map", m)
	if _arg("debug", "") != "": vp.debug_draw = int(_arg("debug", "0")) as Viewport.DebugDraw
	var sun := m.get_node_or_null("Sun") as DirectionalLight3D
	if _arg("nosun", "") != "": sun.visible = false
	if _arg("energy", "") != "": sun.light_energy = float(_arg("energy", "3"))
	if _arg("ev", "") != "": m.environment.tonemap_exposure = float(_arg("ev", "1"))
	if _arg("people", "") != "": _people(m)
	for q in _arg("lamps", "").split(",", false): for s: LightSwitch in m.find_children("*", "LightSwitch", true, false): if s.room and String(s.room.room_id) == q.get_slice(":", 0): s.set_on(q.ends_with(":1"))
	await WorldStage.frames(get_tree(), 40); var views := m.camera_marks.duplicate(); var only: PackedStringArray = str(_arg("marks", "")).split(",", false); var worst := 0.0
	if _arg("views", "") != "":
		views.clear()
		for v in _arg("views", "").split(";", false): var n := v.get_slice(":", 1).split_floats(","); var k := Marker3D.new(); k.name = v.get_slice(":", 0); m.add_child(k); k.look_at_from_position(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5])); k.set_meta(&"fov", n[6] if n.size() > 6 else 64.0); views.append(k)
	for k: Marker3D in views:
		if not only.is_empty() and not only.has(String(k.name)): continue
		c.global_transform = k.global_transform; c.fov = k.get_meta(&"fov", 62.0); await WorldStage.frames(get_tree(), 40)
		var img := vp.get_texture().get_image()
		if _arg("png", "") != "": img.save_png(out.path_join(String(k.name) + ".png"))
		else: img.save_jpg(out.path_join(String(k.name) + ".jpg"), 0.92)
		if _arg("time", "") == "": continue
		var g := PackedFloat32Array(); var r := vp.get_viewport_rid()
		for i in 60: await get_tree().process_frame; g.append(RenderingServer.viewport_get_measured_render_time_gpu(r))
		g.sort(); worst = maxf(worst, g[30]); var q := func(t: int, i: int) -> int: return RenderingServer.viewport_get_render_info(r, t, i)
		print("MARK %-12s gpu %.2f ms (best %.2f)  visible %d draws %dk tris  shadow %d draws %dk tris" % [k.name, g[30], g[6], q.call(0, 2), q.call(0, 1) / 1000, q.call(1, 2), q.call(1, 1) / 1000])
	print("WORST %.2f ms  video memory %.0f MB" % [worst, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
## Standing figures at the spawns, to judge silhouettes and the shadows that give people away.
func _people(m: MapRoot) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 4; var i := 0
	for s in m.enemy_spawns:
		i += 1
		if i % 2 == 0: continue
		var b: Node3D = load("res://ai/body/enemy_body.gd").call(&"obtain"); m.add_child(b); b.global_transform = s.global_transform; b.call(&"build", i % 15, &"disciplined", &"halden6", rng); b.call(&"locomotion", Vector3.ZERO, &"stand" if s.posture == &"stand" else s.posture, 0.0)
static func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k): return a.get_slice("=", 1) if "=" in a else "true"
	return d
