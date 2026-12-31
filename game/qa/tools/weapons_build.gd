extends Node
## tools/gd tool res://qa/tools/weapons_build.gd --src=<raw dir> [--ids=a,b]   writes meshes, materials and scenes to assets/weapons
## ids may also contain optics and arms (default: everything). --keeptex keeps the textures, --world builds only the light versions, --scene only writes the view scenes again (new grips or markers)
## --texture=<id>:<albedo|orm|normal> --tex=<dir> compresses that one picture again and touches nothing else
const Lib := preload("res://qa/tools/weapons_lib.gd")
const IDS := "tern9,halden6,kitec,lode9,orsk12"
## Metres by which an opponent holds the fore-end nearer to himself than the player does: his arm is at full stretch there
## and the hand would hang in the air beside a long weapon. Checked with weapons_enemy.gd --reach.
const NEARER := {"halden6": 0.065, "orsk12": 0.05}
var _mats := {}
func run() -> void:
	if QA.args.has("texture"): var q: PackedStringArray = str(QA.args.texture).split(":"); _texture(str(QA.args.tex).path_join("%s_%s.png" % [q[0], q[1]]), q[1], q[0]); return
	var src: String = QA.args.get("src", ""); var optics := Lib.read(src, "optics"); var light := QA.args.has("scene"); var ids := String(QA.args.get("ids", IDS + ",optics,arms")).split(",")
	if "optics" in ids: _save(optics)
	if "arms" in ids and FileAccess.file_exists(src.path_join("arms.json")): _arms(src)
	for id in ids:
		if id in ["optics", "arms"]: continue
		if not light and FileAccess.file_exists(src.path_join(id + "_world.json")): _world(src, id)
		if QA.args.has("world"): continue
		var j := Lib.read(src, id)
		if not light: _save(j)
		var root := Lib.scene(j, optics, func(n: Dictionary, o: String) -> Mesh: return load(_path(o, n.name)))
		var p := PackedScene.new(); p.pack(root); print(id, " scene ", error_string(ResourceSaver.save(p, Lib.DIR + "%s/%s.tscn" % [id, id]))); root.free()
func _arms(src: String) -> void:
	var j := Lib.read(src, "arms"); _save(j); var root := Lib.arms(j, func(n: Dictionary, o: String) -> Mesh: return load(_path(o, n.name)), load("res://weapons/arms_rig.gd"))
	var p := PackedScene.new(); p.pack(root); print("arms scene ", error_string(ResourceSaver.save(p, Lib.DIR + "arms/arms.tscn"))); root.free(); DirAccess.copy_absolute(src.path_join("poses.json"), ProjectSettings.globalize_path(Lib.DIR + "arms/poses.json"))
## Light version for enemies and pickups: one mesh with automatic detail levels, 1K textures, no first-person depth trick.
func _world(src: String, id: String) -> void:
	var w := id + "_world"; var j := Lib.read(src, w); var tex: String = QA.args.get("tex", ""); var root := Node3D.new(); root.name = w.to_pascal_case()
	var mat := Lib.baked(w, func(n: String) -> Texture2D: return _texture(tex.path_join("%s_%s.png" % [w, n]), n, w, id), false); mat.ao_light_affect = 0.15; var mp := Lib.DIR + "%s/%s_mat.tres" % [id, w]; ResourceSaver.save(mat, mp); mat.take_over_path(mp)
	var tris := 0; var levels: PackedStringArray = []
	for d: Dictionary in j.nodes:      # Body, and the magazine as a node of its own so that opponents can really change it
		var im := ImporterMesh.new(); var flat := Lib.mesh(j, d, func(_k: String) -> Material: return mat); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, flat.surface_get_arrays(0), [], {}, mat, w); im.generate_lods(25.0, 60.0, []); var m := im.get_mesh(); var path := Lib.DIR + "%s/%s%s.res" % [id, w, "" if d.name == "Body" else "_" + String(d.name).to_lower()]; ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS); m.take_over_path(path)
		var mi := MeshInstance3D.new(); mi.name = d.name; mi.mesh = m; mi.position = Lib.v3(d.pivot); root.add_child(mi); mi.owner = root; tris += int(d.surfaces[0].tris); levels.append(str(im.get_surface_lod_count(0)))
	var grips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../source/weapons/grips.json"))
	for k: String in j.markers: var d: Dictionary = (grips.get(id, {}) as Dictionary).get(k, j.markers[k]); var n := Marker3D.new(); n.name = k; n.transform = Transform3D(Lib.basis_from(d.fwd, d.up), Lib.v3(d.pos) + Vector3(0, 0, NEARER.get(id, 0.0) if k == "GripL" else 0.0)); root.add_child(n); n.owner = root
	var p := PackedScene.new(); p.pack(root); print(id, " scene world ", error_string(ResourceSaver.save(p, Lib.DIR + "%s/%s.tscn" % [id, w])), " ", tris, " triangles in ", j.nodes.size(), " parts, lods ", ",".join(levels)); root.free()
func _path(id: String, node: String) -> String: return Lib.DIR + "%s/%s_%s.res" % [id, id, node.replace("|", "_").replace(".", "_").to_lower()]
func _save(j: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(Lib.DIR + j.id); var n := 0
	for d: Dictionary in j.nodes:
		var m := Lib.mesh(j, d, func(k: String) -> Material: return _material(j, k)); var e := ResourceSaver.save(m, _path(j.id, d.name), ResourceSaver.FLAG_COMPRESS); if e: print("SAVE ", error_string(e), " ", d.name)
		m.take_over_path(_path(j.id, d.name)); for s: Dictionary in d.surfaces: n += int(s.tris)
	print(j.id, " triangles ", n)
## Textures are compressed here (ASTC 4x4) and stored as resources, so the shared import cache is never locked for them.
func _texture(png: String, name: String, id: String, dir := "") -> Texture2D:
	var path := Lib.DIR + "%s/%s_%s.res" % [dir if dir else id, id, name]; var i := Image.load_from_file(png)
	if i == null: print("MISSING ", png); return null
	if i.get_format() != Image.FORMAT_RGB8: i.convert(Image.FORMAT_RGB8)
	if name == "orm" and i.get_width() > 2048: i.resize(i.get_width() / 2, i.get_height() / 2, Image.INTERPOLATE_TRILINEAR)
	i.generate_mipmaps(name == "normal"); var e := i.compress(Image.COMPRESS_ASTC, Image.COMPRESS_SOURCE_NORMAL if name == "normal" else (Image.COMPRESS_SOURCE_SRGB if name == "albedo" else Image.COMPRESS_SOURCE_GENERIC), Image.COMPRESS_PROFILE_MAX_QUALITY)
	if e: print("COMPRESS ", error_string(e))
	var t := ImageTexture.create_from_image(i); ResourceSaver.save(t, path); t.take_over_path(path); print("texture ", path.get_file(), " ", i.get_width(), " ", i.get_data().size() / 1048576, " MB"); return t
func _material(j: Dictionary, k: String) -> Material:
	var own: bool = j.get("baked", false) and k == j.id
	var path := Lib.DIR + ("%s/%s_mat.tres" % [j.id, j.id] if own else "flat/%s.tres" % k)
	if not _mats.has(path):
		if own and QA.args.has("keeptex") and ResourceLoader.exists(path): _mats[path] = load(path); return _mats[path]
		DirAccess.make_dir_recursive_absolute(Lib.DIR + "flat"); var tex: String = QA.args.get("tex", ""); var m := Lib.flat_material(k) if not own else Lib.baked(k, func(n: String) -> Texture2D: return _texture(tex.path_join("%s_%s.png" % [k, n]), n, k))
		ResourceSaver.save(m, path); m.take_over_path(path); _mats[path] = m
	return _mats[path]
