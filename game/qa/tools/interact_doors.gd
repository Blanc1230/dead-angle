extends Node3D
## Every door style closed, ajar and open from both sides.  tools/gd tool -w res://qa/tools/interact_doors.gd [--styles=a,b] [--swing=front]
const OUT := "res://../docs/qa/tmp/interact/"
var cam: Camera3D
func run() -> void:
	var styles := String(QA.args.get("styles", ",".join(DoorStyle.STYLES.keys()))).split(","); var sw := String(QA.args.get("swing", "away"))
	stage(self, styles.size(), styles); cam = Camera3D.new(); add_child(cam); cam.fov = 48; cam.current = true
	var doors: Array[Door] = []; var t0 := Time.get_ticks_usec()
	for i in styles.size():
		var d: Door = (load("res://interact/door.tscn") as PackedScene).instantiate(); d.style = styles[i]; d.leaf_width = 1.6 if styles[i] == "hospital_double" else 0.95; d.swing = sw; d.hinge_left = i % 2 == 0; d.position = Vector3(i * 4.0, 0, 0); add_child(d); doors.append(d)
	print("BUILD %d doors %.1f ms" % [styles.size(), (Time.get_ticks_usec() - t0) / 1000.0])
	for i in styles.size():
		var tri := 0
		for m in doors[i].find_children("*", "MeshInstance3D", true, false): for s in (m as MeshInstance3D).mesh.get_surface_count(): tri += (m as MeshInstance3D).mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3 if (m as MeshInstance3D).mesh is ArrayMesh else 12
		print("TRIS ", styles[i], " ", tri)
	for i in 30: await get_tree().process_frame
	var strips := {}
	for stage_name: String in ["closed", "ajar", "open"]:
		for d in doors:
			if stage_name == "ajar": d.request_ajar(null, 0.3)
			elif stage_name == "open": d.request_open(null)
		if stage_name != "closed": for i in 420: await get_tree().physics_frame
		for i in styles.size():
			for side: float in [1.0, -1.0]:
				cam.global_position = Vector3(i * 4.0 + 0.75 * side, 1.45, side * 2.55); cam.look_at(Vector3(i * 4.0, 1.08, 0))
				for k in 14: await get_tree().process_frame
				var im := get_viewport().get_texture().get_image(); im.resize(960, 540, Image.INTERPOLATE_LANCZOS); im = im.get_region(Rect2i(240, 0, 480, 540)); (strips.get_or_add(styles[i], []) as Array).append(im)
	for s: String in strips:
		var o := Image.create(480 * 6, 540, false, Image.FORMAT_RGB8)
		for k in 6: var im: Image = strips[s][k]; im.convert(Image.FORMAT_RGB8); o.blit_rect(im, Rect2i(0, 0, 480, 540), Vector2i(k * 480, 0))
		o.save_png(OUT + "door_%s%s.png" % [s, "" if sw == "away" else "_" + sw])
	if QA.args.has("close"):
		for d in doors: d.request_close(null)
		for i in 300: await get_tree().physics_frame
		for i in styles.size():
			cam.global_position = Vector3(i * 4.0 + (0.30 if i % 2 == 0 else -0.30), 1.25, 0.62); cam.look_at(Vector3(i * 4.0 + (0.36 if i % 2 == 0 else -0.36), 1.0, 0)); for k in 14: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(OUT + "door_close_%s.png" % styles[i])
static func stage(root: Node3D, n: int, styles := PackedStringArray()) -> void:
	var wall := StandardMaterial3D.new(); wall.albedo_color = Color(0.56, 0.55, 0.52); wall.roughness = 0.85; var floor_m := StandardMaterial3D.new(); floor_m.albedo_color = Color(0.20, 0.195, 0.185); floor_m.roughness = 0.42
	_slab(root, Vector3((n - 1) * 2.0, -0.1, 0), Vector3(n * 4.0 + 4, 0.2, 10), floor_m, &"concrete"); _slab(root, Vector3((n - 1) * 2.0, 3.0, 0), Vector3(n * 4.0 + 4, 0.2, 10), wall, &"plaster")
	for z: float in [-5.0, 5.0]: _slab(root, Vector3((n - 1) * 2.0, 1.45, z), Vector3(n * 4.0 + 4, 3.0, 0.2), wall, &"plaster")
	for i in n:
		var w := 1.6 if i < styles.size() and styles[i] == "hospital_double" else 0.95; var x := i * 4.0
		for s: float in [-1.0, 1.0]: var l := 2.0 - w * 0.5; _slab(root, Vector3(x + s * (w * 0.5 + l * 0.5), 1.45, 0), Vector3(l, 2.9, 0.16), wall, &"plaster")
		_slab(root, Vector3(x, 2.5, 0), Vector3(w, 0.8, 0.16), wall, &"plaster")
		for z: float in [2.2, -2.2]:
			var l := SpotLight3D.new(); l.position = Vector3(x + 0.7, 2.85, z); l.spot_range = 7; l.spot_angle = 62; l.spot_attenuation = 1.0; l.light_energy = 4.5; l.light_size = 0.12; l.light_color = Color(1, 0.94, 0.86); l.shadow_enabled = true; root.add_child(l); l.look_at(Vector3(x, 0.8, 0))
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.05, 0.055, 0.06); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.75, 0.8, 0.85); env.ambient_light_energy = 0.32; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.ssao_enabled = true; env.ssil_enabled = true
	var we := WorldEnvironment.new(); we.environment = env; root.add_child(we)
	for i in n: for z: float in [2.5, -2.5]: var p := ReflectionProbe.new(); p.size = Vector3(4, 3, 5); p.position = Vector3(i * 4.0, 1.45, z); p.box_projection = true; p.interior = true; p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; root.add_child(p)
static func _slab(root: Node3D, c: Vector3, s: Vector3, m: Material, surf: StringName) -> StaticBody3D:
	var b := StaticBody3D.new(); b.collision_layer = Layers.WORLD; b.collision_mask = 0; b.set_meta(&"surface", surf); b.position = c; var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = s; cs.shape = bs; b.add_child(cs)
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = s; mi.mesh = bm; mi.material_override = m; b.add_child(mi); root.add_child(b); return b
