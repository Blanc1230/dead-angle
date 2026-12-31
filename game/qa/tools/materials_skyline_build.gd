extends Node
## Builds materials/sky/skyline_dusk.tscn, skyline_night.tscn, skyline_predawn.tscn and the matching Sky + Environment resources.
## Needs a window (tools/gd tool -w): the headless renderer keeps no MultiMesh data.
## Origin = street level at the middle of the free plot. Raise or lower the scene, never scale it. Camera far plane: 5000 m or more.
const DIR := "res://materials/sky/"
const PANO := {"dusk": "res://assets/hdri/belfast_sunset_puresky.hdr", "night": "res://assets/hdri/kloppenheim_07_puresky.hdr", "predawn": "res://assets/hdri/kloppenheim_07_puresky.hdr"}
var shared := {}
var L := {} # look table, linear light values
func _look() -> void:
	var az := TAU * 0.622 # azimuth of the glow in the dusk panorama, measured from -Z towards +X
	var sun := Vector3(sin(az), 0.075, -cos(az)).normalized()
	L = {
		"dusk": {"sun_dir": sun, "sky_light": Vector3(0.20, 0.21, 0.29), "sun_color": Vector3(2.1, 0.92, 0.34), "street_glow": Vector3(0.085, 0.048, 0.022), "haze_color": Vector3(0.155, 0.148, 0.195), "haze_sun": Vector3(1.9, 0.98, 0.46), "haze_density": 0.00020, "haze_ground": 1.0, "sun_focus": 9.0, "pano_energy": 0.40, "pano_tint": Color(1, 1, 1), "lit": 0.40, "lit_energy": 0.85, "cool_share": 0.38, "ground": Vector3(0.10, 0.095, 0.11), "lamp": 0.55, "beacon": 2.0},
		"night": {"sun_dir": Vector3(0, 1, 0), "sky_light": Vector3(0.010, 0.013, 0.020), "sun_color": Vector3.ZERO, "street_glow": Vector3(0.05, 0.028, 0.013), "haze_color": Vector3(0.024, 0.019, 0.017), "haze_sun": Vector3(0.024, 0.019, 0.017), "haze_density": 0.00055, "haze_ground": 1.0, "sun_focus": 1.0, "pano_energy": 0.045, "pano_tint": Color(0.80, 0.88, 1.0), "lit": 0.22, "lit_energy": 1.0, "cool_share": 0.3, "ground": Vector3(0.006, 0.007, 0.009), "lamp": 0.9, "beacon": 1.6},
		"predawn": {"sun_dir": Vector3(0, 1, 0), "sky_light": Vector3(0.050, 0.058, 0.064), "sun_color": Vector3.ZERO, "street_glow": Vector3(0.030, 0.024, 0.014), "haze_color": Vector3(0.060, 0.069, 0.073), "haze_sun": Vector3(0.060, 0.069, 0.073), "haze_density": 0.0014, "haze_ground": 0.8, "sun_focus": 1.0, "pano_energy": 0.20, "pano_tint": Color(0.90, 1.0, 0.98), "lit": 0.13, "lit_energy": 0.9, "cool_share": 0.6, "ground": Vector3(0.03, 0.034, 0.036), "lamp": 0.35, "beacon": 1.0}}
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR)); _look()
	for k: String in L: _sky(k); _city(k)
	for k: String in ["dusk", "night"]: var m := _facade(k, 0); m.resource_name = "facade_" + k; m.set_meta(&"surface", &"concrete"); ResourceSaver.save(m, "res://materials/facade_%s.tres" % k)
	print("SKYLINE done")
func _common(m: ShaderMaterial, k: String) -> void:
	for p: String in ["sun_dir", "haze_color", "haze_sun", "haze_density", "haze_ground", "sun_focus"]: m.set_shader_parameter(p, L[k][p])
func _facade(k: String, kind: int) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/surf_facade.gdshader"); _common(m, k); m.set_shader_parameter("pano", load(PANO[k])); m.set_shader_parameter("street_height", 45.0)
	for p: String in ["sky_light", "sun_color", "street_glow", "pano_energy", "pano_tint", "lit", "lit_energy", "cool_share"]: m.set_shader_parameter(p, L[k][p])
	var t: Dictionary = [{"bay": Vector2(1.5, 3.9), "pane": Vector2(0.95, 0.80), "wall_a": Color(0.36, 0.37, 0.38), "wall_b": Color(0.16, 0.17, 0.19), "glass_f0": 0.24, "block": 7.0}, {"bay": Vector2(1.8, 3.6), "pane": Vector2(0.72, 0.58), "wall_a": Color(0.62, 0.59, 0.54), "wall_b": Color(0.40, 0.33, 0.29), "glass_f0": 0.10, "block": 4.0}, {"bay": Vector2(3.2, 3.0), "pane": Vector2(0.66, 0.55), "wall_a": Color(0.66, 0.64, 0.60), "wall_b": Color(0.45, 0.42, 0.40), "glass_f0": 0.07, "block": 2.0, "cool_share": 0.12, "room_depth": 4.0}][kind]
	for p: String in t: m.set_shader_parameter(p, t[p])
	return m
func _sky(k: String) -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/surf_sky.gdshader"); var p := {"pano": load(PANO[k]), "energy": L[k].pano_energy, "tint": L[k].pano_tint, "haze_color": L[k].haze_color, "haze_sun": L[k].haze_sun, "sun_dir": (L[k].sun_dir * Vector3(1, 0, 1)).normalized() if k == "dusk" else Vector3(0, 0, -1), "sun_focus": L[k].sun_focus, "ground_color": L[k].ground * 0.5}
	p.merge({"dusk": {"haze_height": 0.035, "haze_amount": 0.35}, "night": {"haze_height": 0.10, "haze_amount": 0.9, "saturation": 0.7}, "predawn": {"haze_height": 0.16, "haze_amount": 0.95, "flatten": 0.62, "saturation": 0.45}}[k])
	for q: String in p: m.set_shader_parameter(q, p[q])
	var s := Sky.new(); s.sky_material = m; s.radiance_size = Sky.RADIANCE_SIZE_256; s.process_mode = Sky.PROCESS_MODE_QUALITY; ResourceSaver.save(s, DIR + "sky_%s.tres" % k)
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = load(DIR + "sky_%s.tres" % k); e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; ResourceSaver.save(e, DIR + "environment_%s.tres" % k)
func _city(k: String) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 3817; var root := Node3D.new(); root.name = "Skyline" + k.capitalize(); root.set_script(load("res://materials/sky/skyline.gd")); root.set("look", k); var sets: Array[Array] = [[], [], []]; var roofs: Array = []; var beacons: PackedVector3Array = []; var B := 92.0
	for gx in range(-34, 34):
		for gz in range(-34, 34):
			var c := Vector3((gx + 0.5) * B, 0, (gz + 0.5) * B); var d := Vector2(c.x, c.z).length()
			if d < 78.0 or d > 3100.0 or r.randf() < smoothstep(900.0, 3100.0, d) * 0.55: continue
			var core := exp(-pow((Vector2(c.x, c.z) - Vector2(420, -560)).length() / 620.0, 2.0)) + 0.75 * exp(-pow((Vector2(c.x, c.z) - Vector2(-900, 700)).length() / 520.0, 2.0)) + 0.55 * exp(-pow((Vector2(c.x, c.z) - Vector2(1500, 500)).length() / 480.0, 2.0))
			var plots := 1 if r.randf() < 0.35 + core * 0.3 else 2
			for i in plots:
				var w := (B - 17.0) * (0.86 if plots == 1 else 0.44); var at := c + Vector3((i - 0.5) * 37.0 if plots == 2 else 0.0, 0, 0); var hgt := 16.0 + pow(r.randf(), 2.2) * 62.0 + core * r.randf_range(40.0, 205.0)
				if d < 170.0: hgt = clampf(hgt, 24.0, 205.0)
				if r.randf() < core * 0.10: hgt += 60.0
				var kind := 0 if hgt > 95.0 and r.randf() < 0.72 else (1 if r.randf() < 0.55 else 2); _tower(r, sets[kind], roofs, beacons, at, Vector2(w * r.randf_range(0.72, 1.0), (B - 17.0) * r.randf_range(0.5, 0.95)), hgt, d)
	for i in 3: _multi(root, "Towers%d" % i, sets[i], _facade(k, i), k, i)
	var rm := StandardMaterial3D.new(); rm.albedo_color = Color(0.3, 0.3, 0.3); rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_multi(root, "Roofs", roofs, _facade(k, 1), k, 3)
	var g := MeshInstance3D.new(); g.name = "Ground"; var pm := PlaneMesh.new(); pm.size = Vector2(9000, 9000); g.mesh = pm; var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/surf_city_ground.gdshader"); _common(gm, k); gm.set_shader_parameter("light_level", L[k].ground); gm.set_shader_parameter("lamp_energy", L[k].lamp); g.material_override = gm; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(g); g.owner = root
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var sm := QuadMesh.new(); sm.size = Vector2.ONE; mm.mesh = sm; mm.instance_count = beacons.size()
	for i in beacons.size(): mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, beacons[i])); mm.set_instance_custom_data(i, Color(r.randf(), 0, 0, 0))
	if k == "dusk": ResourceSaver.save(mm, DIR + "beacons.res"); mm.take_over_path(DIR + "beacons.res"); shared["b"] = mm
	mm = shared["b"]; var bi := MultiMeshInstance3D.new(); bi.name = "Beacons"; bi.multimesh = mm; var bm := ShaderMaterial.new(); bm.shader = load("res://shaders/surf_beacon.gdshader"); bm.set_shader_parameter("energy", L[k].beacon); bm.set_shader_parameter("haze_density", L[k].haze_density); bi.material_override = bm; bi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(bi); bi.owner = root
	root.set_meta(&"sun_direction", L[k].sun_dir); root.set_meta(&"camera_far", 5000.0); var ps := PackedScene.new(); ps.pack(root); ResourceSaver.save(ps, DIR + "skyline_%s.tscn" % k); root.free(); print("SKYLINE ", k, " towers ", sets.map(func(a: Array) -> int: return a.size()), " roofs ", roofs.size(), " beacons ", beacons.size())
func _tower(r: RandomNumberGenerator, out: Array, roofs: Array, beacons: PackedVector3Array, at: Vector3, foot: Vector2, h: float, d: float) -> void:
	var cd := Color(r.randf(), r.randf(), r.randf(), r.randf()); var y := 0.0; var f := foot; var steps := 1 if h < 60.0 or r.randf() < 0.55 else (2 if r.randf() < 0.75 else 3); var turn := Basis.IDENTITY; var off := Vector3.ZERO
	if h > 60.0 and r.randf() < 0.6: # podium, the shaft stands off centre
		var ph := r.randf_range(9.0, 24.0); _box(out, at, y, ph, f, Color(cd.r, cd.g, 1.0 - cd.b, cd.a), turn); y = ph; var nf := f * Vector2(r.randf_range(0.42, 0.82), r.randf_range(0.42, 0.82)); off = Vector3((f.x - nf.x) * r.randf_range(-0.42, 0.42), 0, (f.y - nf.y) * r.randf_range(-0.42, 0.42)); f = nf
	elif h > 110.0: f *= Vector2(r.randf_range(0.5, 0.8), r.randf_range(0.5, 0.8))
	at += off; var left := h - y
	for i in steps:
		var part := left if i == steps - 1 else left * r.randf_range(0.55, 0.85); _box(out, at, y, part, f, cd, turn); y += part; left -= part
		if i < steps - 1:
			var nf := f * Vector2(r.randf_range(0.55, 0.98), r.randf_range(0.80, 0.99)); at += Vector3((f.x - nf.x) * r.randf_range(-0.5, 0.5), 0, (f.y - nf.y) * r.randf_range(-0.5, 0.5)); f = nf
	if d < 900.0: # parapet
		for e: Array in [[Vector3(0, 0, f.y * 0.5 - 0.15), Vector2(f.x, 0.3)], [Vector3(0, 0, -f.y * 0.5 + 0.15), Vector2(f.x, 0.3)], [Vector3(f.x * 0.5 - 0.15, 0, 0), Vector2(0.3, f.y)], [Vector3(-f.x * 0.5 + 0.15, 0, 0), Vector2(0.3, f.y)]]: _box(roofs, at + e[0], y, 1.3, e[1], Color(cd.r, 0, cd.b, 1), turn)
	if d < 1100.0: # plant rooms and ducts on the roof
		_box(roofs, at + Vector3(r.randf_range(-0.12, 0.12) * f.x, 0, r.randf_range(-0.12, 0.12) * f.y), y, r.randf_range(3.0, 6.5), f * r.randf_range(0.28, 0.55), Color(cd.r, 0.0, cd.b, 1), turn)
		if d < 500.0:
			for i in r.randi_range(5, 14): _box(roofs, at + Vector3(r.randf_range(-0.42, 0.42) * f.x, 0, r.randf_range(-0.42, 0.42) * f.y), y, r.randf_range(1.2, 2.6), Vector2(r.randf_range(1.5, 5.0), r.randf_range(1.5, 4.0)), Color(r.randf(), 0, r.randf(), 1), turn)
	if h > 120.0: beacons.append(at + Vector3(0, y + 8.0, 0)); _box(roofs, at, y, 8.0, Vector2(0.5, 0.5), cd, turn)
func _box(out: Array, at: Vector3, y: float, h: float, f: Vector2, cd: Color, turn: Basis) -> void: out.append([Transform3D(turn.scaled(Vector3(f.x, h, f.y)), at + Vector3(0, y + h * 0.5, 0)), cd])
func _multi(root: Node3D, name_: String, list: Array, mat: Material, k: String, i: int) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var bm := BoxMesh.new(); mm.mesh = bm; mm.instance_count = list.size()
	for j in list.size(): mm.set_instance_transform(j, list[j][0]); mm.set_instance_custom_data(j, list[j][1])
	var path := DIR + "towers_%d.res" % i # same city for every look
	if k == "dusk": ResourceSaver.save(mm, path, ResourceSaver.FLAG_COMPRESS); mm.take_over_path(path); shared[path] = mm
	mm = shared[path]
	var mi := MultiMeshInstance3D.new(); mi.name = name_; mi.multimesh = mm; mi.material_override = mat; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(mi); mi.owner = root
