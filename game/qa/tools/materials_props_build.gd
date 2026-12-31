extends Node
## Downloaded props: downloads/props_work/<id>.glb + .json + materials.json -> assets/models/ph_<id>/ph_<id>.res and .tscn
## (tangents, UV2 for static ones, LODs, shadow mesh, box colliders, metadata).   --ids=a,b
const OUT := "res://assets/models/ph_%s/"
const TAGS := {"r": "residence", "w": "ward17", "l": "level38", "a": "any"}
var work := ProjectSettings.globalize_path("res://").path_join("../downloads/props_work/")
func run() -> void:
	var args := MaterialsBooth.args(); var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(work + "materials.json")); var ids: Array = info.keys()
	if args.has("ids"): ids = Array(String(args["ids"]).split(","))
	if args.has("shard"): var q := String(args["shard"]).split("/"); ids = ids.filter(func(x: String) -> bool: return info.keys().find(x) % int(q[1]) == int(q[0]))
	for id: String in ids: _build(id, info[id], JSON.parse_string(FileAccess.get_file_as_string(work + id + ".json")))
func _build(id: String, d: Dictionary, g: Dictionary) -> void:
	var name_ := "ph_" + id; var dir := OUT % id; DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir)); var doc := GLTFDocument.new(); var st := GLTFState.new(); st.handle_binary_image_mode = GLTFState.HANDLE_BINARY_IMAGE_MODE_DISCARD_TEXTURES
	if doc.append_from_file(work + id + ".glb", st) != OK or st.get_meshes().is_empty(): print("PROP FAILED ", id); return
	var src: ImporterMesh = (st.get_meshes()[0] as GLTFMesh).mesh; var size := Vector3(g.size[0], g.size[1], g.size[2]); var fixed: bool = d.gi != "dynamic" and maxf(size.x, maxf(size.y, size.z)) > 0.42 and (d.mass == 0.0 or d.mass >= 3.0)
	var am := ArrayMesh.new(); var mats: Array[Material] = []; var names: Array = g.materials
	for i in src.get_surface_count():
		var a := src.get_surface_arrays(i); var s := SurfaceTool.new(); a[Mesh.ARRAY_TANGENT] = null; s.create_from_arrays(a); if not a[Mesh.ARRAY_INDEX]: s.index()
		s.generate_tangents(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s.commit_to_arrays()); var mn := src.get_surface_name(i); var k := names.find(mn)
		if k < 0 and src.get_surface_material(i): k = names.find(src.get_surface_material(i).resource_name)
		if k < 0: k = mini(i, names.size() - 1)
		mats.append(load(d.materials[k]) as Material); am.surface_set_name(i, String(names[k]).left(40))
	var hint := Vector2i.ZERO
	if fixed:
		var e := am.lightmap_unwrap(Transform3D.IDENTITY, clampf(maxf(size.x, maxf(size.y, size.z)) / 40.0, 0.02, 0.08))
		if e == OK: hint = am.lightmap_size_hint
		else: print("  unwrap failed ", id, " ", error_string(e)); fixed = false
	var im := ImporterMesh.new()
	for i in am.get_surface_count(): im.add_surface(Mesh.PRIMITIVE_TRIANGLES, am.surface_get_arrays(i), [], {}, mats[i], am.surface_get_name(i), Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	im.generate_lods(60.0, 25.0, []); var m := im.get_mesh(); m.lightmap_size_hint = hint; m.resource_name = name_
	for i in m.get_surface_count(): m.surface_set_material(i, mats[i])
	var path := dir + name_ + ".res"; ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS); m.take_over_path(path)
	var root := Node3D.new(); root.name = name_; var mi := MeshInstance3D.new(); mi.name = "Mesh"; mi.mesh = m; mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC if fixed else GeometryInstance3D.GI_MODE_DYNAMIC; root.add_child(mi); mi.owner = root
	var tags: PackedStringArray = []
	for c in String(d.tags): tags.append(TAGS[c])
	root.set_meta(&"size", size); root.set_meta(&"mount", d.mount); root.set_meta(&"tags", tags); root.set_meta(&"tris", int(g.tris)); root.set_meta(&"gi", "static" if fixed else "dynamic"); root.set_meta(&"description", d.desc)
	if d.mass > 0.0: root.set_meta(&"movable", true); root.set_meta(&"mass", float(d.mass))
	if d.extra == "lamp":
		for i in mats.size(): if mats[i] is BaseMaterial3D and (mats[i] as BaseMaterial3D).emission_enabled: root.set_meta(&"lamp_surface", i)
	if not (g.boxes as Array).is_empty():
		var b := StaticBody3D.new(); b.name = "Body"; b.collision_layer = Layers.WORLD; b.collision_mask = 0; b.set_meta(&"surface", StringName(d.surface)); root.add_child(b); b.owner = root
		for q: Array in g.boxes:
			var lo := Vector3(q[0][0], q[0][1], q[0][2]); var hi := Vector3(q[1][0], q[1][1], q[1][2]); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = (hi - lo).max(Vector3.ONE * 0.01); cs.shape = bx; cs.position = (hi + lo) * 0.5; b.add_child(cs, true); cs.owner = root
	var ps := PackedScene.new(); ps.pack(root); ResourceSaver.save(ps, dir + name_ + ".tscn"); root.free(); var lods := 0
	print("BUILT %s %d tris, %s, %s, uv2 %s" % [name_, g.tris, size.snapped(Vector3.ONE * 0.01), "static" if fixed else "dynamic", hint])
