extends Node
## Turns build/props/<id>.json + .bin (written by source/props/propkit.py) into assets/models/<id>/<id>.res + <id>.tscn:
## tangents, UV2 with a sensible lightmap size, LODs, shadow mesh, colliders, metadata, markers, materials.
##   tools/gd tool res://qa/tools/props_build.gd [--ids=a,b | --area=villa] [--force] [--mats]    without ids: everything that changed
## Material names resolve in this order: source/props/**/materials.json (see _material), then res://materials/<name>.tres.
const MODELS := "res://assets/models/"
const MATS := "res://assets/models/_mats/"
var src: String = ProjectSettings.globalize_path("res://").path_join("../build/props/")
var specs := {}
var cache := {}
var missing := {}
var args := {}
func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args(): args[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1) if a.contains("=") else "true"
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MATS)); _read_specs(ProjectSettings.globalize_path("res://").path_join("../source/props"))
	var ids: PackedStringArray = String(args.get("ids", "")).split(",", false); var area := String(args.get("area", "")); var all := ids.is_empty(); var done := 0; var bad := 0
	if args.has("mats"):
		for k: String in specs: _material(k)
		print("materials ", cache.size())
		if all and area == "": _report(); return
	if all:
		for f in DirAccess.get_files_at(src):
			if f.ends_with(".json"): ids.append(f.get_basename())
	for id in ids:
		var t0 := Time.get_ticks_msec(); var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(src + id + ".json"))
		if not j is Dictionary: print("PROP missing build data ", id); bad += 1; continue
		var d: Dictionary = j
		if area != "" and d.area != area: continue
		var out := MODELS + id + "/" + id
		if FileAccess.file_exists(out + ".tscn"):
			var old := FileAccess.get_file_as_string(out + ".tscn")
			if not old.contains('metadata/source = "%s"' % d.area) and not args.has("claim"): print("SKIPPED ", id, ": this id belongs to somebody else (--claim overrides)"); bad += 1; continue
		if all and not args.has("force") and FileAccess.file_exists(out + ".tscn") and FileAccess.get_modified_time(out + ".tscn") > FileAccess.get_modified_time(src + id + ".json"): continue
		if d.has("set"): _build_set(id, d, out)
		else: _build(id, d, out)
		done += 1; print("BUILT %s %d tris %d ms" % [id, d.get("tris", 0), Time.get_ticks_msec() - t0])
	print("props_build: ", done, " built, ", bad, " missing"); _report()
func _report() -> void:
	if not missing.is_empty(): print("MATERIALS WITHOUT A DEFINITION: ", missing.keys())
func _read_specs(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		if f == "materials.json": specs.merge(JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(f))), true)
	for s in DirAccess.get_directories_at(dir): _read_specs(dir.path_join(s))
func _slice(b: PackedByteArray, r: Array) -> PackedByteArray: return b.slice(int(r[0]), int(r[0]) + int(r[1]))
func _v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _build(id: String, d: Dictionary, out: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS + id)); var bin := FileAccess.get_file_as_bytes(src + id + ".bin")
	var root := Node3D.new(); root.name = id; var nodes: Array = d.nodes; var n := 0
	for m: Dictionary in nodes:
		var stat: bool = m.gi == "static"; var mesh := _mesh(m, bin, stat, float(d.texel)); var mi := MeshInstance3D.new(); mi.name = m.name; mi.position = _v3(m.pivot)
		var path := out + ("" if n == 0 else "_" + String(m.name).to_snake_case()) + ".res"; mesh.resource_name = id + "_" + m.name
		ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS); mesh.take_over_path(path); mi.mesh = mesh; mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC if stat else GeometryInstance3D.GI_MODE_DYNAMIC
		if String(m.name).begins_with("Glass"): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi); mi.owner = root; n += 1
	if not (d.colliders as Array).is_empty(): _body(root, d, bin)
	for k: Dictionary in d.marks:
		var p := Marker3D.new(); p.name = k.name; p.position = _v3(k.at); p.gizmo_extents = 0.05
		for q: String in k.meta: p.set_meta(q, k.meta[q])
		root.add_child(p); p.owner = root
	_meta(root, d); _save(root, out + ".tscn")
func _meta(root: Node, d: Dictionary) -> void:
	root.set_meta(&"size", _v3(d.size)); root.set_meta(&"mount", String(d.mount)); root.set_meta(&"tags", PackedStringArray(d.tags)); root.set_meta(&"tris", int(d.tris)); root.set_meta(&"gi", String(d.gi)); root.set_meta(&"description", String(d.desc)); root.set_meta(&"source", String(d.area))
	if d.movable: root.set_meta(&"movable", true); root.set_meta(&"mass", float(d.mass))
	for k: String in d.meta: root.set_meta(k, d.meta[k])
func _save(root: Node, path: String) -> void:
	var ps := PackedScene.new(); ps.pack(root); var e := ResourceSaver.save(ps, path); root.free()
	if e != OK: print("SAVE FAILED ", path, " ", error_string(e))
func _body(root: Node3D, d: Dictionary, bin: PackedByteArray) -> void:
	var by := {}
	for c: Dictionary in d.colliders:
		var s: String = c.surface if c.surface else d.surface
		if not by.has(s):
			var b := StaticBody3D.new(); b.name = "Body" if by.is_empty() else "Body_" + s; b.collision_mask = 0; b.collision_layer = {"world": Layers.WORLD, "glass": Layers.GLASS, "soft": Layers.SOFT, "prop": Layers.PROP}.get("glass" if s == "glass" else String(d.layer), Layers.WORLD); b.set_meta(&"surface", StringName(s)); root.add_child(b); b.owner = root; by[s] = b
		var cs := CollisionShape3D.new(); var body: StaticBody3D = by[s]
		if c.has("box"): var bx := BoxShape3D.new(); bx.size = _v3(c.box).max(Vector3.ONE * 0.01); cs.shape = bx; cs.position = _v3(c.at); cs.rotation_degrees = Vector3(c.rx, c.ry, 0)
		else: var h := ConvexPolygonShape3D.new(); h.points = _hull(_slice(bin, c.hull).to_vector3_array()); cs.shape = h
		body.add_child(cs, true); cs.owner = root
func _hull(p: PackedVector3Array) -> PackedVector3Array:
	var am := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX); var q := p.duplicate()
	while q.size() % 3 != 0 or q.size() < 6: q.append(q[0])
	a[Mesh.ARRAY_VERTEX] = q; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var s := am.create_convex_shape(true, true); return s.points if s and s.points.size() >= 4 else p
func _mesh(m: Dictionary, bin: PackedByteArray, stat: bool, texel: float) -> ArrayMesh:
	var am := ArrayMesh.new(); var mats: Array[Material] = []
	for s: Dictionary in m.surfaces:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _slice(bin, s.pos).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = _slice(bin, s.nor).to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = _slice(bin, s.uv).to_vector2_array(); a[Mesh.ARRAY_COLOR] = _colors(_slice(bin, s.col).to_color_array(), s.mat); a[Mesh.ARRAY_INDEX] = _slice(bin, s.idx).to_int32_array()
		var st := SurfaceTool.new(); st.create_from_arrays(a); st.generate_tangents(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays()); mats.append(_material(s.mat)); am.surface_set_name(am.get_surface_count() - 1, s.mat)
	var hint := Vector2i.ZERO
	if stat:
		var e := am.lightmap_unwrap(Transform3D.IDENTITY, texel)
		if e != OK: print("  unwrap failed ", error_string(e))
		hint = am.lightmap_size_hint
	var im := ImporterMesh.new(); var pv := PackedVector3Array(); var pi := PackedInt32Array()
	for i in am.get_surface_count():
		var a := am.surface_get_arrays(i); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mats[i], am.surface_get_name(i), Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	im.generate_lods(60.0, 25.0, []); var r := im.get_mesh(); r.lightmap_size_hint = hint
	for i in r.get_surface_count(): r.surface_set_material(i, mats[i]); r.surface_set_name(i, am.surface_get_name(i))
	r.shadow_mesh = _shadow(im); return r
## The shared shaders read grime, wear, wetness and occlusion from the vertex colour; a plain material would show them as a tint.
func _colors(c: PackedColorArray, mat: String) -> PackedColorArray:
	var m := _material(mat)
	if m is ShaderMaterial: return c
	var own := mat.begins_with("tint_") or mat.begins_with("coat_")
	for i in c.size(): var k := lerpf(1.0, c[i].a, 0.4); c[i] = Color(c[i].r, c[i].g, c[i].b) if own else Color(k, k, k)
	return c
func _shadow(im: ImporterMesh) -> ArrayMesh:
	## positions only, welded, same LODs: the depth passes get far fewer vertices
	var o := ImporterMesh.new()
	for i in im.get_surface_count():
		var a := im.get_surface_arrays(i); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var map := {}; var re := PackedInt32Array(); re.resize(v.size()); var w := PackedVector3Array()
		for k in v.size():
			var key := v[k]
			if not map.has(key): map[key] = w.size(); w.append(key)
			re[k] = map[key]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate()
		for k in ix.size(): ix[k] = re[ix[k]]
		var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = w; b[Mesh.ARRAY_INDEX] = ix; var lods := {}
		for l in im.get_surface_lod_count(i):
			var li := im.get_surface_lod_indices(i, l).duplicate()
			for k in li.size(): li[k] = re[li[k]]
			lods[im.get_surface_lod_size(i, l)] = li
		o.add_surface(Mesh.PRIMITIVE_TRIANGLES, b, [], lods, null, "", Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return o.get_mesh()
# materials.json: {name: {from: "shared tres name", params: {uniform: value}}} or a plain material
# {name: {shared: "tres name", color: [r,g,b] (sRGB, multiplies), rough, metal, spec, albedo|normal|orm|emission_tex|height: "path", normal_scale, uv: [x, y], emission: [r,g,b], energy, alpha: "blend|scissor|hash", opacity, two_sided, clearcoat, transmission: [r,g,b], refraction, no_vcol, shader: "res://x.gdshader", params: {}}}
func _material(name: String) -> Material:
	if cache.has(name): return cache[name]
	var s: Dictionary = specs.get(name, {}); var path := "res://materials/%s.tres" % name; var m: Material
	if s.is_empty() and ResourceLoader.exists(path): s = {"from": name}
	if s.has("from"): m = _derive(String(s.from), s.get("params", {}))
	if m == null and s.is_empty(): missing[name] = true; s = {"color": [0.5, 0.5, 0.5], "rough": 0.6}
	if s.has("use"): m = load("res://materials/%s.tres" % s.use) if ResourceLoader.exists("res://materials/%s.tres" % s.use) else null
	if m == null and s.has("shader"): var sm := ShaderMaterial.new(); sm.shader = load(s.shader); _params(sm, s.get("params", {})); m = sm
	if m == null: m = _standard(s)
	if m.resource_path == "": m.resource_name = name; ResourceSaver.save(m, MATS + name + ".tres"); m.take_over_path(MATS + name + ".tres")
	cache[name] = m; return m
func _params(sm: ShaderMaterial, d: Dictionary) -> void:
	for k: String in d:
		var v: Variant = d[k]
		if v is String: v = _tex(v)
		elif v is Array: v = Color(v[0], v[1], v[2]) if v.size() == 3 else Vector2(v[0], v[1])
		sm.set_shader_parameter(k, v)
## The shared surface with the prop shader (adds the baked occlusion) and a few overrides. Other shader types are used as they are.
func _derive(shared: String, over: Dictionary) -> Material:
	var p := "res://materials/%s.tres" % shared
	if not ResourceLoader.exists(p): missing["shared:" + shared] = true; return null
	var b := load(p) as Material; var sb := b as ShaderMaterial
	if sb == null: return b
	if not sb.shader.resource_path.ends_with("surf_layered.gdshader"):
		if over.is_empty(): return b
		var c := sb.duplicate() as ShaderMaterial; c.resource_path = ""; _params(c, over); return c
	var sm := ShaderMaterial.new(); sm.shader = load("res://assets/models/_props/prop_layered.gdshader"); sm.set_shader_parameter(&"shift_tiling", true)
	for u: Dictionary in sm.shader.get_shader_uniform_list():
		var v: Variant = sb.get_shader_parameter(u.name)
		if v != null and v != RenderingServer.shader_get_parameter_default(sb.shader.get_rid(), u.name): sm.set_shader_parameter(u.name, v)      # an explicit colour default would be converted from sRGB
	if sb.has_meta(&"surface"): sm.set_meta(&"surface", sb.get_meta(&"surface"))
	if sb.get_shader_parameter(&"macro_tint") == null: sm.set_shader_parameter(&"macro_tint", Color(0.7354, 0.7354, 0.7354))      # neutral after sRGB conversion
	_params(sm, over); return sm
func _col(a: Array) -> Color: return Color(a[0], a[1], a[2])
func _tex(p: String) -> Texture2D:
	if not p.begins_with("res://"): p = MODELS + p
	if not ResourceLoader.exists(p): print("  no texture ", p); return null
	return load(p)
func _standard(s: Dictionary) -> Material:
	var m: BaseMaterial3D; var sh := "res://materials/%s.tres" % s.get("shared", "")
	if s.has("shared") and ResourceLoader.exists(sh) and load(sh) is BaseMaterial3D: m = (load(sh) as BaseMaterial3D).duplicate(); m.resource_path = ""
	else:
		m = StandardMaterial3D.new() if not s.has("orm") else ORMMaterial3D.new()
		if s.has("shared"): missing["shared:" + String(s.shared)] = true
	m.vertex_color_use_as_albedo = not s.has("no_vcol"); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if s.has("color"): var c := _col(s.color); m.albedo_color = Color(c.r, c.g, c.b, s.get("opacity", 1.0))
	if s.has("albedo"): m.albedo_texture = _tex(s.albedo)
	if s.has("orm"): (m as ORMMaterial3D).orm_texture = _tex(s.orm)
	if s.has("rough_tex"): m.roughness_texture = _tex(s.rough_tex); m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	if s.has("rough"): m.roughness = s.rough
	if s.has("metal"): m.metallic = s.metal
	if s.has("spec"): m.metallic_specular = s.spec
	if s.has("normal"): m.normal_enabled = true; m.normal_texture = _tex(s.normal)
	if s.has("normal_scale"): m.normal_scale = s.normal_scale
	if s.has("uv"): m.uv1_scale = Vector3(s.uv[0], s.uv[1], 1)
	if s.has("emission"): m.emission_enabled = true; m.emission = _col(s.emission); m.emission_energy_multiplier = s.get("energy", 1.0)
	if s.has("emission_tex"): m.emission_enabled = true; m.emission_texture = _tex(s.emission_tex); m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; m.emission = _col(s.get("emission", [1, 1, 1])); m.emission_energy_multiplier = s.get("energy", 1.0)
	if s.has("alpha"): m.transparency = {"blend": BaseMaterial3D.TRANSPARENCY_ALPHA, "scissor": BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, "hash": BaseMaterial3D.TRANSPARENCY_ALPHA_HASH, "prepass": BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS}[s.alpha]; m.alpha_scissor_threshold = s.get("cut", 0.5)
	if s.get("alpha", "") == "scissor": m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	if s.has("two_sided"): m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if s.has("clearcoat"): m.clearcoat_enabled = true; m.clearcoat = s.clearcoat; m.clearcoat_roughness = s.get("clearcoat_rough", 0.1)
	if s.has("transmission"): m.backlight_enabled = true; m.backlight = _col(s.transmission)
	if s.has("sheen"): m.rim_enabled = true; m.rim = s.sheen; m.rim_tint = 0.6
	if s.has("refraction"): m.refraction_enabled = true; m.refraction_scale = s.refraction
	if s.has("detail"): m.detail_enabled = true; m.detail_albedo = _tex(s.detail)
	return m
func _build_set(id: String, d: Dictionary, out: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MODELS + id)); var root := Node3D.new(); root.name = id; var tris := 0; var box := AABB(); var first := true
	for i: Dictionary in d.items:
		var p := MODELS + "%s/%s.tscn" % [i.id, i.id]
		if not ResourceLoader.exists(p): print("  set ", id, " lacks ", i.id); continue
		var n: Node3D = (load(p) as PackedScene).instantiate(); n.name = i.get("name", i.id); n.position = _v3(i.at); n.rotation_degrees = _v3(i.get("rot", [0, 0, 0])); root.add_child(n, true); n.owner = root; tris += int(n.get_meta(&"tris", 0))
		for q: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): var b := n.transform * q.transform * q.mesh.get_aabb(); box = b if first else box.merge(b); first = false
	d.size = [box.size.x, box.size.y, box.size.z]; d.tris = tris; d.meta = {"set": true}; _meta(root, d); _save(root, out + ".tscn")
