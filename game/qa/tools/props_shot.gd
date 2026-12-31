extends Node
## Studio pictures of props: tools/gd tool -w res://qa/tools/props_shot.gd --ids=a,b,c [--out=docs/qa/tmp/props/x.png] [--cols=3] [--cell=960x720]
##   [--yaw=35] [--pitch=16] [--zoom=1] [--focus=x,y,z --dist=m] [--figure] [--labels] [--title=..] [--light=neutral|warm|dim|cold] [--plain]
## Scenes other than assets/models/<id>/<id>.tscn can be given as full res:// paths.
var args := {}
var vp: SubViewport
var cam: Camera3D
var stage: Node3D
var floor_mi: MeshInstance3D
var wall: MeshInstance3D
var ceil_mi: MeshInstance3D
var figure: Node3D
var ruler: Node3D
func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args(): args[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1) if a.contains("=") else "true"
func f(k: String, d: float) -> float: return String(args[k]).to_float() if args.has(k) else d
func run() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # the camera must stand where it was put, in the same frame
	## --jobs=file.json holds a list of argument sets, all rendered by one process: [{"ids": "a,b", "out": "..", "cols": "5"}, ...]
	if args.has("jobs"):
		var base := args.duplicate()
		for j: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(args.jobs)): args = base.merged(j, true); args.erase("jobs"); await _sheet()
	else: await _sheet()
func _sheet() -> void:
	if vp: vp.queue_free(); await get_tree().process_frame
	var ids: PackedStringArray = String(args.get("ids", "")).split(",", false); var cols := int(f("cols", mini(3, ids.size()))); var c: PackedStringArray = String(args.get("cell", "960x720")).split("x"); var cell := Vector2i(int(c[0]), int(c[1])); var labels := args.has("labels")
	vp = SubViewport.new(); vp.size = Vector2i(cell * f("ss", 1.5)); vp.msaa_3d = Viewport.MSAA_4X; vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.mesh_lod_threshold = f("lod", 1.0); add_child(vp); _studio(String(args.get("light", "neutral")))
	var shots: Array[Image] = []; var info: Array[String] = []; var first := true
	for id in ids:
		var path := id if id.begins_with("res://") else "res://assets/models/%s/%s.tscn" % [id, id]
		if not ResourceLoader.exists(path): print("no scene ", path); continue
		var n: Node3D = (load(path) as PackedScene).instantiate(); stage.add_child(n); _frame(n)
		if args.has("view"): _debug(n, String(args.view))
		for i in (30 if first else 10): await get_tree().process_frame
		first = false; var im := vp.get_texture().get_image(); im.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS); shots.append(im); var s: Vector3 = n.get_meta(&"size", Vector3.ZERO)
		info.append("%s\n%.2f x %.2f x %.2f m   %s   %d tris" % [n.name, s.x, s.z, s.y, n.get_meta(&"mount", ""), n.get_meta(&"tris", 0)]); n.queue_free(); await get_tree().process_frame
	if shots.is_empty(): return
	var rows := ceili(shots.size() / float(cols)); var head := 64 if args.has("title") else 0; var foot := 46 if labels else 0; var sheet := SubViewport.new(); sheet.size = Vector2i(cols * cell.x, rows * (cell.y + foot) + head); sheet.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(sheet)
	var bg := ColorRect.new(); bg.color = Color("141614"); bg.size = sheet.size; sheet.add_child(bg)
	if head: _label(sheet, String(args.title).replace("_", " "), Vector2(18, 14), 28)
	for i in shots.size():
		var t := TextureRect.new(); t.texture = ImageTexture.create_from_image(shots[i]); t.position = Vector2(i % cols * cell.x, head + i / cols * (cell.y + foot)); sheet.add_child(t)
		if labels: _label(sheet, info[i], t.position + Vector2(10, cell.y + 3), 14)
	for i in 3: await get_tree().process_frame
	var out := String(args.get("out", "docs/qa/tmp/props/shot.png")); out = ProjectSettings.globalize_path("res://").path_join("..").path_join(out).simplify_path() if not out.begins_with("/") else out
	DirAccess.make_dir_recursive_absolute(out.get_base_dir()); var img := sheet.get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.save_png(out); sheet.queue_free(); print("PICTURE ", out, " ", img.get_size())
func _debug(n: Node, what: String) -> void:
	var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded; void fragment(){ ALBEDO = %s; }" % {"ao": "vec3(COLOR.a * COLOR.a)", "col": "COLOR.rgb", "uv": "vec3(fract(UV * 10.0), 0.0)", "uv2": "vec3(fract(UV2 * 32.0), 0.3)", "nor": "NORMAL * 0.5 + 0.5"}[what]
	var m := ShaderMaterial.new(); m.shader = sh
	for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): q.material_override = m
func _label(p: Node, t: String, at: Vector2, s: int) -> void: var l := Label.new(); l.text = t; l.position = at; l.add_theme_font_size_override(&"font_size", s); l.add_theme_color_override(&"font_color", Color("E8E3D8")); p.add_child(l)
func _frame(n: Node3D) -> void:
	var b := AABB(); var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): var a := m.global_transform * m.get_aabb(); b = a if first else b.merge(a); first = false
	var mount := String(n.get_meta(&"mount", "floor")); var yaw := deg_to_rad(f("yaw", 32.0)); var pitch := deg_to_rad(f("pitch", -12.0 if mount == "ceiling" else 14.0)); var c := b.get_center(); var small := maxf(b.size.x, maxf(b.size.y, b.size.z)) < (0.95 if mount == "table" else 0.45)
	floor_mi.position.y = b.position.y - 1.2 if mount == "ceiling" else (minf(0, b.position.y) if mount != "wall" else b.position.y - (0.02 if b.size.y > 1.0 else 0.6)); wall.visible = mount == "wall"; wall.position = Vector3(0, 0, 0.012); ceil_mi.visible = mount == "ceiling"; ceil_mi.position.y = 0.012
	figure.visible = args.has("figure") and not small and mount != "ceiling"; ruler.visible = args.has("figure") and small
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch)); cam.fov = f("fov", 32.0); var asp := float(vp.size.x) / vp.size.y; var tv := tan(deg_to_rad(cam.fov) / 2)
	if figure.visible: figure.position = Vector3(b.end.x + 0.55, floor_mi.position.y, -0.25 if mount == "wall" else c.z + 0.1); b = b.merge(AABB(Vector3(b.end.x + 0.15, floor_mi.position.y, c.z - 0.1), Vector3(0.55, 1.8, 0.3)))
	if ruler.visible: ruler.position = Vector3(b.end.x + 0.03, maxf(floor_mi.position.y, b.position.y) if mount != "wall" else b.position.y, c.z)
	c = b.get_center(); var r := Basis.looking_at(-dir); var need := 0.0
	for i in 8: var q := b.get_endpoint(i) - c; need = maxf(need, maxf(absf(q.dot(r.x)) / (tv * asp), absf(q.dot(r.y)) / tv) + q.dot(dir))
	var d := need * 1.12 / f("zoom", 1.0)
	if args.has("focus"): var q: PackedStringArray = String(args.focus).split(";" if String(args.focus).contains(";") else ":"); c = Vector3(q[0].to_float(), q[1].to_float(), q[2].to_float()); d = f("dist", 1.0)
	cam.position = c + dir * d; cam.look_at(c); 
	for q: Node3D in [cam, stage, floor_mi, wall, ceil_mi, figure, ruler]: q.reset_physics_interpolation()
	cam.near = clampf(d * 0.02, 0.01, 0.1); cam.make_current()
func _studio(light: String) -> void:
	stage = Node3D.new(); cam = Camera3D.new()
	for q: Node3D in [stage, cam]: q.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; vp.add_child(q)
	var e := Environment.new(); var warm := light == "warm" or light == "dim"
	var im := Image.create(512, 256, false, Image.FORMAT_RGBF); var base := {"neutral": 0.42, "warm": 0.10, "dim": 0.035, "cold": 0.3}[light] as float
	for y in 256:
		for x in 512:
			var v := lerpf(1.15, 0.35, smoothstep(0.25, 0.75, y / 256.0)) * base; var q := Color(v, v, v) if not warm else Color(v, v * 0.86, v * 0.7)
			if y > 40 and y < 104 and (absi(x - 130) < 34 or absi(x - 330) < 18): q = Color(6, 5.9, 5.7) * (base / 0.42)
			if y < 26 and absi(x - 256) < 120: q = Color(3, 3, 3) * (base / 0.42)
			im.set_pixel(x, y, q)
	im.generate_mipmaps(); var pano := PanoramaSkyMaterial.new(); pano.panorama = ImageTexture.create_from_image(im); var sky := Sky.new(); sky.sky_material = pano; sky.radiance_size = Sky.RADIANCE_SIZE_256
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.45, 0.45, 0.44) * (base / 0.42); e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.8; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.0
	e.ssao_enabled = true; e.ssao_radius = 0.6; e.ssao_intensity = 1.6; e.ssil_enabled = true; e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_depth_begin = 5.0; e.fog_depth_end = 22.0; e.fog_light_color = Color(0.45, 0.45, 0.44) * (base / 0.42); e.fog_density = 1.0; e.fog_sky_affect = 0.0; e.ssr_enabled = true; var w := WorldEnvironment.new(); w.environment = e; vp.add_child(w)
	var a := AreaLight3D.new(); a.area_size = Vector2(1.6, 1.2); a.area_range = 14; a.light_energy = 7.0 if not warm else 4.5; a.light_color = Color(1, 0.98, 0.95) if not warm else Color(1, 0.76, 0.5); a.shadow_enabled = true; vp.add_child(a); a.look_at_from_position(Vector3(3.2, 3.6, -2.6), Vector3(0, 0.5, 0))
	var b := AreaLight3D.new(); b.area_size = Vector2(1.2, 1.8); b.area_range = 14; b.light_energy = 2.0 if not warm else 0.6; b.light_color = Color(0.93, 0.97, 1) if not warm else Color(0.55, 0.7, 1); b.shadow_enabled = true; vp.add_child(b); b.look_at_from_position(Vector3(-3.6, 2.2, -1.4), Vector3(0, 0.6, 0))
	var g := StandardMaterial3D.new(); g.albedo_color = Color(0.42, 0.415, 0.405); g.roughness = 0.75; floor_mi = _plane(g, Vector2(60, 60), Vector3.UP); wall = _plane(g, Vector2(30, 30), Vector3.FORWARD); var gc: StandardMaterial3D = g.duplicate(); gc.emission_enabled = true; gc.emission = Color(0.4, 0.4, 0.39); gc.emission_energy_multiplier = 0.35 * (base / 0.42); ceil_mi = _plane(gc, Vector2(30, 30), Vector3.DOWN)
	figure = Node3D.new(); vp.add_child(figure); var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.33, 0.35, 0.36); fm.roughness = 0.8
	for q: Array in [[-0.1, 0.42, 0.075, 0.84], [0.1, 0.42, 0.075, 0.84], [0, 1.12, 0.15, 0.68], [-0.235, 1.12, 0.05, 0.66], [0.235, 1.12, 0.05, 0.66], [0, 1.66, 0.095, 0.27]]:
		var m := MeshInstance3D.new(); var cp := CapsuleMesh.new(); cp.radius = q[2]; cp.height = q[3]; m.mesh = cp; m.position = Vector3(q[0], q[1], 0); m.material_override = fm; figure.add_child(m)
	ruler = Node3D.new(); vp.add_child(ruler)
	for i in 10: var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.004, 0.01, 0.004); m.mesh = bm; m.position = Vector3(0, 0.005 + i * 0.01, 0); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.9, 0.9, 0.9) if i % 2 else Color(0.05, 0.05, 0.05); m.material_override = mt; ruler.add_child(m)
func _plane(m: Material, s: Vector2, up: Vector3) -> MeshInstance3D: var p := PlaneMesh.new(); p.size = s; p.orientation = PlaneMesh.FACE_Y if up.y != 0 else PlaneMesh.FACE_Z; var i := MeshInstance3D.new(); i.mesh = p; i.material_override = m; vp.add_child(i); i.rotation_degrees = Vector3(180, 0, 0) if up == Vector3.DOWN else (Vector3(0, 180, 0) if up == Vector3.FORWARD else Vector3.ZERO); return i
