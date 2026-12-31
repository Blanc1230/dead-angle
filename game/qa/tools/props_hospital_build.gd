extends Node
## build/props_ward/<id>.json + .bin (source/props/hospital/build.py) -> assets/models/<id>/<id>.tscn + <id>.res
##   tools/gd tool res://qa/tools/props_hospital_build.gd [--ids=a,b] [--force] [--mats]   default: whatever changed
const MODELS := "res://assets/models/"
const COMMON := "res://assets/models/ward_common/"
var src: String = ProjectSettings.globalize_path("res://").path_join("../build/props_ward/")
var specs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../source/props/hospital/ward_materials.json")))
var cache := {}
func _args() -> Dictionary: # own parsing, so a broken QA autoload does not stop asset work
	var d := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"): d[a.get_slice("=", 0).trim_prefix("--")] = a.substr(a.find("=") + 1) if "=" in a else "1"
	return d
var args := _args()
func run() -> void:
	var ids: PackedStringArray = String(args.get("ids", "")).split(",", false); var all := ids.is_empty(); var n := 0
	if args.has("mats"):
		for k: String in specs: _material(k, true)
		print("materials ", cache.size()); return
	if all:
		for f in DirAccess.get_files_at(src):
			if f.ends_with(".json"): ids.append(f.get_basename())
	for id in ids:
		var out := MODELS + id + "/" + id
		if all and not args.has("force") and FileAccess.file_exists(out + ".tscn") and FileAccess.get_modified_time(out + ".tscn") > FileAccess.get_modified_time(src + id + ".json"): continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(src + id + ".json"))
		if ResourceLoader.exists(out + ".tscn") and FileAccess.file_exists(src + "../props/" + id + ".json"): print("SKIPPED ", id, ": another author builds this id"); continue
		if d is Dictionary: _build(id, d, out); n += 1
		else: print("NO DATA ", id)
	print("props_hospital_build: ", n, " built")
func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _x(a: Array) -> Transform3D: return Transform3D(Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5]), Vector3(a[6], a[7], a[8]), Vector3(a[9], a[10], a[11]))
func _build(id: String, d: Dictionary, out: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS + id)); var bin := FileAccess.get_file_as_bytes(src + id + ".bin")
	var root := Node3D.new(); root.name = id; var stat: bool = d.gi == "static"; var movable := float(d.mass) > 0.0; var i := 0
	for m: Dictionary in d.parts:
		var mesh := _mesh(m, bin, stat, float(d.get("texel", 0.08))); var path := out + ("" if i == 0 else "_" + String(m.name).to_snake_case()) + ".res"; mesh.resource_name = id + "_" + m.name
		ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS); mesh.take_over_path(path)
		var mi := MeshInstance3D.new(); mi.name = m.name; mi.mesh = mesh; mi.position = _v(m.pivot); mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC if stat else GeometryInstance3D.GI_MODE_DYNAMIC
		if d.get("no_shadow", false): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi); mi.owner = root; i += 1
	if not d.get("no_body", false):
		var by := {}
		for c: Dictionary in d.cols:
			var key := String(c.surface) + String(c.layer)
			if not by.has(key):
				var b := StaticBody3D.new(); b.name = "Body" if by.is_empty() else "Body%d" % (by.size() + 1); b.collision_mask = 0; b.set_meta(&"surface", StringName(c.surface)); b.collision_layer = {"world": Layers.PROP if movable else Layers.WORLD, "soft": Layers.SOFT, "glass": Layers.GLASS}[c.layer]; root.add_child(b); b.owner = root; by[key] = b
			var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = _v(c.size); cs.shape = bx; cs.transform = _x(c.xf); (by[key] as Node).add_child(cs, true); cs.owner = root
	for k: Dictionary in d.nodes:
		var mk := Marker3D.new(); mk.name = k.name; mk.transform = _x(k.xf); mk.gizmo_extents = 0.05; root.add_child(mk); mk.owner = root
		if (d.meta as Dictionary).has(k.name): mk.set_meta(&"light", d.meta[k.name])
	root.set_meta(&"size", _v(d.size)); root.set_meta(&"mount", String(d.mount)); root.set_meta(&"tags", PackedStringArray(d.tags)); root.set_meta(&"tris", int(d.tris)); root.set_meta(&"gi", String(d.gi)); root.set_meta(&"description", String(d.desc))
	if movable: root.set_meta(&"movable", true); root.set_meta(&"mass", float(d.mass))
	for k: String in d.meta: root.set_meta(k, d.meta[k])
	var ps := PackedScene.new(); ps.pack(root); var e := ResourceSaver.save(ps, out + ".tscn"); root.free()
	if e != OK: print("SAVE FAILED ", id, error_string(e))
func _mesh(m: Dictionary, bin: PackedByteArray, stat: bool, texel: float) -> ArrayMesh:
	var am := ArrayMesh.new(); var mats: Array[Material] = []
	for s: Dictionary in m.surfaces:
		var a := []; a.resize(Mesh.ARRAY_MAX); var o := int(s.offset); var n := int(s.verts)
		# offsets advance in the order written by wkit.dump: position, normal, tangent, uv, colour, index
		var q := [12, 12, 16, 8, 4]; var p := [o]; for b: int in q: p.append(int(p[-1]) + b * n)
		a[Mesh.ARRAY_VERTEX] = bin.slice(p[0], p[1]).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = bin.slice(p[1], p[2]).to_vector3_array(); a[Mesh.ARRAY_TANGENT] = bin.slice(p[2], p[3]).to_float32_array(); a[Mesh.ARRAY_TEX_UV] = bin.slice(p[3], p[4]).to_vector2_array()
		var cb := bin.slice(p[4], p[5]); var col := PackedColorArray(); col.resize(n)
		for i in n: col[i] = Color8(cb[i * 4], cb[i * 4 + 1], cb[i * 4 + 2], cb[i * 4 + 3])
		a[Mesh.ARRAY_COLOR] = col; a[Mesh.ARRAY_INDEX] = bin.slice(p[5], int(p[5]) + int(s.indices) * 4).to_int32_array()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); am.surface_set_name(am.get_surface_count() - 1, s.material); mats.append(_material(s.material))
	var hint := Vector2i.ZERO
	if stat:
		if am.lightmap_unwrap(Transform3D.IDENTITY, texel) != OK: print("  unwrap failed")
		hint = am.lightmap_size_hint
	var im := ImporterMesh.new()
	for i in am.get_surface_count(): im.add_surface(Mesh.PRIMITIVE_TRIANGLES, am.surface_get_arrays(i), [], {}, mats[i], am.surface_get_name(i), Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	im.generate_lods(60.0, 25.0, []); var r := im.get_mesh(); r.lightmap_size_hint = hint
	for i in r.get_surface_count(): r.surface_set_material(i, mats[i]); r.surface_set_name(i, am.surface_get_name(i))
	r.shadow_mesh = _shadow(im); return r
## positions only and welded, with the same LODs, so depth passes stay cheap
func _shadow(im: ImporterMesh) -> ArrayMesh:
	var o := ImporterMesh.new()
	for i in im.get_surface_count():
		var a := im.get_surface_arrays(i); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var map := {}; var re := PackedInt32Array(); re.resize(v.size()); var w := PackedVector3Array()
		for k in v.size():
			if not map.has(v[k]): map[v[k]] = w.size(); w.append(v[k])
			re[k] = map[v[k]]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate(); for k in ix.size(): ix[k] = re[ix[k]]
		var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = w; b[Mesh.ARRAY_INDEX] = ix; var lods := {}
		for l in im.get_surface_lod_count(i):
			var li := im.get_surface_lod_indices(i, l).duplicate(); for k in li.size(): li[k] = re[li[k]]
			lods[im.get_surface_lod_size(i, l)] = li
		o.add_surface(Mesh.PRIMITIVE_TRIANGLES, b, [], lods, null, "", Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return o.get_mesh()
func _t(f: String) -> Texture2D: return load(COMMON + f)
func _material(name: String, force := false) -> Material:
	if cache.has(name): return cache[name]
	var path := COMMON + "mat_" + name + ".tres"
	if not force and ResourceLoader.exists(path): cache[name] = load(path); return cache[name]
	var s: Dictionary = specs.get(name, {}); if s.is_empty(): print("NO MATERIAL ", name); s = {"color": "#ff00ff"}
	var kind: String = s.get("kind", "surface"); var m: Material
	match kind:
		"surface", "cloth":
			var sm := ShaderMaterial.new(); sm.shader = load(COMMON + ("ward_cloth" if kind == "cloth" else "ward_surface") + ".gdshader"); var det: String = s.get("detail", "peel")
			for k: Array in [["grunge", _t("grunge.png")], ["detail_normal", _t("n_%s.png" % det)], ["detail_mod", _t("m_%s.png" % det)], ["base_color", Color(s.get("color", "#888888"))], ["aged_color", Color(s.get("aged", s.get("color", "#888888")))], ["under_color", Color(s.get("under", "#504a44"))], ["rim_color", Color(s.get("rim", s.get("under", "#4b3324")))]]: sm.set_shader_parameter(k[0], k[1])
			var f := {"age": ["age", 0.5], "metal": ["metal", 0.0], "rough": ["rough", 0.5], "rough_var": ["rv", 0.4], "detail_scale": ["ds", 8.0], "detail_strength": ["dn", 0.3], "lum_mod": ["lum", 0.5], "chips": ["chips", -1.0], "chip_edge": ["edge", 0.0], "under_metal": ["um", 0.6], "under_rough": ["ur", 0.6], "scratch": ["scratch", 0.0], "dirt": ["dirt", 0.7], "dust": ["dust", 0.4], "backlight": ["back", 0.0]}
			for k: String in f: sm.set_shader_parameter(k, float(s.get(f[k][0], f[k][1])))
			if kind == "cloth": sm.set_shader_parameter("mesh_open", float(s.get("mesh", 0.0)))
			m = sm
		"print":
			var sm := ShaderMaterial.new(); sm.shader = load(COMMON + "ward_print.gdshader"); sm.set_shader_parameter("atlas", _t(s.atlas)); sm.set_shader_parameter("grunge", _t("grunge.png"))
			for k: String in ["rough", "dirt", "age", "emit"]: sm.set_shader_parameter(k, float(s.get(k, 0.0)))
			m = sm
		"glass":
			var g := StandardMaterial3D.new(); var c := Color(s.color); g.albedo_color = Color(c.r, c.g, c.b, s.alpha); g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; g.roughness = s.rough; g.metallic_specular = 0.6; g.cull_mode = BaseMaterial3D.CULL_BACK; m = g
		"emit":
			var g := StandardMaterial3D.new(); g.albedo_color = Color(s.color) * 0.7; g.emission_enabled = true; g.emission = Color(s.color); g.emission_energy_multiplier = s.energy; m = g
	m.resource_name = name; ResourceSaver.save(m, path); m.take_over_path(path); cache[name] = m; return m
