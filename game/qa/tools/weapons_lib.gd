extends RefCounted
## Turns the raw arrays written by source/weapons/export.py and bake.py into meshes, materials and scenes.
const DIR := "res://assets/weapons/"
const FLAT := {"alu": [Color(.10, .11, .115), .42, 1.0], "steel": [Color(.16, .155, .15), .45, 1.0], "poly": [Color(.028, .029, .028), .62, 0.0], "rubber": [Color(.018, .018, .018), .85, 0.0], "black": [Color(.05, .05, .052), .35, 1.0], "accent": [Color(.62, .28, .05), .4, 1.0], "glass": [Color(.05, .09, .1), .03, 0.0], "brass": [Color(.72, .5, .2), .3, 1.0], "hull": [Color(.09, .11, .07), .45, 0.0], "alu2": [Color(.2, .2, .195), .4, 1.0], "poly2": [Color(.10, .105, .085), .6, 0.0], "lens": [Color(.02, .02, .03), .05, 0.0], "chrome": [Color(.6, .6, .6), .12, 1.0], "cavity": [Color(.004, .004, .004), .9, 0.0], "matte": [Color(.09, .095, .1), .6, 1.0]}
static func read(src: String, id: String) -> Dictionary:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src.path_join(id + ".json"))); j["bin"] = FileAccess.get_file_as_bytes(src.path_join(id + ".bin")); return j
static func part(j: Dictionary, r: Array) -> PackedByteArray: return (j.bin as PackedByteArray).slice(int(r[0]), int(r[0]) + int(r[1]))
static func mesh(j: Dictionary, node: Dictionary, mats: Callable) -> ArrayMesh:
	var m := ArrayMesh.new()
	for s: Dictionary in node.surfaces:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = part(j, s.p).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = part(j, s.n).to_vector3_array(); a[Mesh.ARRAY_INDEX] = part(j, s.i).to_int32_array()
		if s.has("u"): a[Mesh.ARRAY_TEX_UV] = part(j, s.u).to_vector2_array(); a[Mesh.ARRAY_TANGENT] = part(j, s.t).to_float32_array()
		if s.has("b"): a[Mesh.ARRAY_BONES] = part(j, s.b).to_int32_array(); a[Mesh.ARRAY_WEIGHTS] = part(j, s.w).to_float32_array()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_name(m.get_surface_count() - 1, s.mat); m.surface_set_material(m.get_surface_count() - 1, mats.call(s.mat))
	return m
static func flat_material(n: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); var f: Array = FLAT[n]; m.albedo_color = f[0]; m.roughness = f[1]; m.metallic = f[2]; m.resource_name = n; view(m)
	if n == "glass": glass(m)
	return m
static func view(m: BaseMaterial3D) -> void: m.use_z_clip_scale = true; m.z_clip_scale = 0.35
static func glass(m: StandardMaterial3D) -> void:
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(.12, .2, .22, .10); m.roughness = 0.02; m.metallic = 0.0; m.metallic_specular = 0.7; m.cull_mode = BaseMaterial3D.CULL_BACK; m.clearcoat_enabled = false
static func basis_from(fwd: Array, up: Array) -> Basis:
	var z := -Vector3(fwd[0], fwd[1], fwd[2]).normalized(); var u := Vector3(up[0], up[1], up[2]); var x := u.cross(z).normalized(); return Basis(x, z.cross(x), z)
static func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
## Builds the node tree. mesh_of(node_dict, owner_id) returns the Mesh to use, so the caller decides between saved and live resources.
static func scene(j: Dictionary, optics: Dictionary, mesh_of: Callable) -> Node3D:
	var root := Node3D.new(); root.name = String(j.id).to_pascal_case(); var made := {}
	for n: Dictionary in j.nodes:
		var mi := MeshInstance3D.new(); mi.name = n.name; mi.mesh = mesh_of.call(n, j.id); var up: Node3D = made.get(n.parent, root) if n.parent is String else root; mi.position = v3(n.pivot) - (up.position if up != root else Vector3.ZERO); up.add_child(mi); mi.owner = root; made[n.name] = mi
		if n.name == "Shell": mi.visible = false
	for a: Dictionary in j.attach:
		var par: Node3D = made.get(a.get("parent", ""), root); var top: MeshInstance3D
		for n: Dictionary in optics.nodes:
			if n.name != a.src and not String(n.name).begins_with(a.src + "|"): continue
			var mi := MeshInstance3D.new(); mi.mesh = mesh_of.call(n, "optics")
			if n.name == a.src: mi.name = a.node; mi.position = v3(a.pos) - (par.position if par != root else Vector3.ZERO); par.add_child(mi); top = mi
			else: mi.name = String(n.name).get_slice("|", 1); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; top.add_child(mi)
			mi.owner = root
	var grips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../source/weapons/grips.json")) if FileAccess.file_exists("res://../source/weapons/grips.json") else {}
	for k: String in grips.get(j.id, {}):
		if k.begins_with("Grip"): j.markers[k] = grips[j.id][k]
		else: j.meta[k] = grips[j.id][k]
	for k: String in j.markers:
		var d: Dictionary = j.markers[k]; var m := Marker3D.new(); m.name = k; m.gizmo_extents = 0.03; m.transform = Transform3D(basis_from(d.fwd, d.up), v3(d.pos)); root.add_child(m); m.owner = root
	for k: String in j.meta:
		var v: Variant = j.meta[k]; root.set_meta(k, v3(v) if v is Array and v.size() == 3 else (StringName(v) if v is String else v))
	return root
static func arms(j: Dictionary, mesh_of: Callable, script: Script) -> Node3D:
	var root := Node3D.new(); root.name = "Arms"
	if script: root.set_script(script)
	var sk := Skeleton3D.new(); sk.name = "Skeleton3D"; root.add_child(sk); sk.owner = root; var rest := {}; var skin := Skin.new()
	for b: Dictionary in j.bones:
		var c: Array = b.basis; var g := Transform3D(Basis(Vector3(c[0], c[1], c[2]), Vector3(c[3], c[4], c[5]), Vector3(c[6], c[7], c[8])).orthonormalized(), v3(b.origin)); var i := sk.add_bone(b.name); rest[b.name] = g
		if b.parent != "": sk.set_bone_parent(i, sk.find_bone(b.parent)); sk.set_bone_rest(i, (rest[b.parent] as Transform3D).affine_inverse() * g)
		else: sk.set_bone_rest(i, g)
		skin.add_named_bind(b.name, g.affine_inverse()); sk.reset_bone_pose(i)
	for n: Dictionary in j.nodes:
		var m := MeshInstance3D.new(); m.name = String(n.name).replace(".", ""); m.mesh = mesh_of.call(n, "arms"); sk.add_child(m); m.owner = root; m.skin = skin; m.skeleton = NodePath(".."); m.extra_cull_margin = 0.5
	root.set_meta(&"palm_r", Transform3D(Basis(), v3(j.palm_r))); root.set_meta(&"palm_l", Transform3D(Basis(), v3(j.palm_l))); return root
## Textured material. tex(name) returns the texture for albedo, orm or normal.
static func baked(id: String, tex: Callable, first_person := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.resource_name = id; m.albedo_texture = tex.call("albedo"); m.normal_enabled = true; m.normal_texture = tex.call("normal"); var o: Texture2D = tex.call("orm")
	m.ao_enabled = true; m.ao_texture = o; m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED; m.ao_light_affect = 0.25; m.roughness = 1.0; m.roughness_texture = o; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; m.metallic = 1.0; m.metallic_texture = o; m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if first_person: view(m)
	return m
static func file_texture(path: String) -> Texture2D:
	var i := Image.load_from_file(path)
	if i == null: return null
	i.generate_mipmaps("_normal" in path); return ImageTexture.create_from_image(i)
## Everything in memory from a raw folder, without touching the project (used for previews while modelling).
static func live(src: String, tex: String, id: String, cache: Dictionary) -> PackedScene:
	var mat := func(o: String, k: String) -> Material:
		var key := o + "/" + k if k == "glass" or not FileAccess.file_exists(tex.path_join(o + "_albedo.png")) else o
		if not cache.has(key): cache[key] = flat_material(k) if key != o else baked(o, func(n: String) -> Texture2D: return file_texture(tex.path_join("%s_%s.png" % [o, n])))
		return cache[key]
	var optics := read(src, "optics"); var j := read(src, id); var root := scene(j, optics, func(n: Dictionary, o: String) -> Mesh:
		var key := "mesh/" + o + "/" + String(n.name)
		if not cache.has(key): cache[key] = mesh(optics if o == "optics" else j, n, func(k: String) -> Material: return mat.call(o, k))
		return cache[key])
	var p := PackedScene.new(); p.pack(root); root.free(); return p
## macOS stops drawing a window that is completely covered, and a picture is then waited for in vain. Stays in front, a little beside the test windows of others.
static func in_front(w: Window) -> void:
	if DisplayServer.get_name() == "headless": return
	w.position = DisplayServer.screen_get_usable_rect(w.current_screen).position + Vector2i(72, 112); w.always_on_top = true
