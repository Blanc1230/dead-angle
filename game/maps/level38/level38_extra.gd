extends RefCounted
## LEVEL 38 only: curtain wall, partitions with etched film, evening sun with one merged shadow caster, city, small dressing.
const DIR := "res://maps/level38/"
const MAT := DIR + "mat/"
const HEADING := -9.0                  ## same as in make_level38.gd
const SUNLIT := ["conf_a", "west", "recep", "recep_low", "office_1", "office_2", "office_3", "cor_sw", "hub", "meet1", "lounge", "board", "gal_w", "ante", "gal_n", "exec_rec"]
const CELL := 12.0                     ## metres, furniture shadow casters are merged per cell
var mr: MapRoot
var own: Callable
var geo: RefCounted
var ents: Dictionary
var data: Dictionary
var glass: Material
var node: Node3D

func build(root: MapRoot, e: Dictionary, g: RefCounted, o: Callable) -> void:
	mr = root; ents = e; geo = g; own = o; glass = load(MAT + "l38_glass.tres"); node = Node3D.new(); own.call(mr.get_node("Geometry"), node, "Level38")
	data = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../build/world/level38/map.json")))
	_materials(); _facade(ents.get("facade", [])); _panes(ents.get("panes", [])); _clutter(ents.get("clutter", [])); _loose(ents.get("loose", [])); _movables(ents.get("movables", [])); _screens(); _locked(ents.get("locked", [])); _decals(ents.get("marks38", [])); _specials(ents.get("specials", [])); _curtains(ents.get("curtains", [])); _evening(); _casters(); _merge(); _flat()

static func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])

## The assembler knows only the shared library; names starting with l38_ live beside this file.
func _materials() -> void:
	for mi: MeshInstance3D in mr.get_node("Geometry").find_children("G_*", "MeshInstance3D", false, false):
		for i in mi.mesh.get_surface_count():
			var n := (mi.mesh as ArrayMesh).surface_get_name(i); if n.begins_with("l38_"): mi.mesh.surface_set_material(i, load(MAT + n + ".tres")); geo.missing.erase(n)

# ---------------------------------------------------------------- glass
func _facade(list: Array) -> void:
	for e: Dictionary in list:
		var b := StaticBody3D.new(); b.set_script(load(DIR + "l38_facade.gd")); b.collision_layer = Layers.GLASS; b.collision_mask = 0; b.set_meta(&"surface", &"glass")
		var along: bool = e.axis == "x"; b.position = Vector3(e.a0, e.y0, e.at) if along else Vector3(e.at, e.y0, e.a0); b.rotation.y = 0.0 if along else -PI * 0.5; own.call(mr.get_node("Interactive"), b, "Facade")
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var xs: Array = [e.a0] + e.xs + [e.a1]; var inward := Vector3(0, 0, 1)
		for i in xs.size() - 1:
			var p: float = xs[i] - e.a0; var q: float = xs[i + 1] - e.a0
			if q - p < 0.05: continue
			for j in (e.ys as Array).size() - 1:
				var u: float = e.ys[j] - e.y0; var v: float = e.ys[j + 1] - e.y0
				for c: Vector2 in [Vector2(p, u), Vector2(q, v), Vector2(q, u), Vector2(p, u), Vector2(p, v), Vector2(q, v)]: st.set_normal(inward); st.set_uv(c); st.add_vertex(Vector3(c.x, c.y, 0))
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = load(MAT + "l38_facade.tres"); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; own.call(b, mi, "Panes")
		var s := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(e.a1 - e.a0, e.y1 - e.y0, 0.05); s.shape = bx; s.position = Vector3(bx.size.x * 0.5, bx.size.y * 0.5, 0); own.call(b, s, "Shape")

var _frost := {}
func _panes(list: Array) -> void:
	var script: Script = load("res://interact/breakable_glass.gd")
	for e: Dictionary in list:
		var size := Vector2(e.w, e.h); var n := Node3D.new(); n.set_script(script); n.set(&"size", size); n.set(&"thickness", 0.012); var mode: int = e.frost; var m: Material = glass; var band := Vector2(e.band[0], minf(e.band[1], e.h - 0.02))
		if mode > 0:
			var k := "%d %.3f %.2f %.2f" % [mode, e.h, band.x, band.y]
			if not _frost.has(k): var f := (load(MAT + "l38_frost.tres") as ShaderMaterial).duplicate() as ShaderMaterial; f.set_shader_parameter(&"mode", mode); f.set_shader_parameter(&"band", band); f.set_shader_parameter(&"half_height", e.h * 0.5); _frost[k] = f
			m = _frost[k]
		n.set(&"pane_material", m); n.position = _v(e.pos); n.rotation.y = deg_to_rad(e.yaw); own.call(mr.get_node("Interactive"), n, "Pane")
		if mode == 1 or mode == 2:                        # a dense film hides what is behind it, for everybody
			var top := band.y if mode == 1 else lerpf(band.x, band.y, 0.86); var b := StaticBody3D.new(); b.set_script(load(DIR + "l38_film.gd")); b.collision_layer = Layers.SOFT; b.collision_mask = 0; b.set_meta(&"surface", &"glass"); own.call(n, b, "Film")
			var s := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(size.x, top - band.x, 0.004); s.shape = bx; s.position.y = (band.x + top) * 0.5 - size.y * 0.5; own.call(b, s, "Shape")

# ---------------------------------------------------------------- sun, city, shadows
func _evening() -> void:
	var sky := (load("res://materials/sky/skyline_dusk.tscn") as PackedScene).instantiate() as Node3D; sky.set(&"heading", HEADING); sky.position = Vector3(24, -150, 18); own.call(mr, sky, "Skyline")
	var dir: Vector3 = sky.call(&"sun_direction"); var sun := DirectionalLight3D.new(); sun.basis = Basis.looking_at(-dir, Vector3.UP); sun.position = Vector3(24, 6, 18); sun.light_color = Color(1.0, 0.64, 0.35); sun.light_energy = 3.4; sun.light_indirect_energy = 1.3; sun.light_specular = 0.6; sun.light_angular_distance = 0.6
	sun.light_bake_mode = Light3D.BAKE_DYNAMIC; sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; sun.shadow_enabled = true; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.2; sun.shadow_blur = 1.5; sun.shadow_opacity = 1.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_max_distance = 58.0; sun.directional_shadow_split_1 = 0.10; sun.directional_shadow_split_2 = 0.24; sun.directional_shadow_split_3 = 0.50; sun.directional_shadow_fade_start = 0.94; sun.directional_shadow_pancake_size = 70.0; sun.directional_shadow_blend_splits = false; own.call(mr, sun, "Sun")
	var n := Node.new(); n.set_script(load(DIR + "l38_evening.gd")); own.call(mr, n, "Evening")

## The pancake size covers the whole floor on purpose: a long wall that is cut by the near plane of a cascade is recorded too far away and lets the sun through.
## Everything that stands still throws its shadow through a few merged, simplified meshes. Seen geometry casts nothing itself,
## which keeps the four sun cascades at a handful of draw calls; doors, loose objects and people cast on their own.
func _casters() -> void:
	var v := PackedVector3Array(); var ix := PackedInt32Array()
	for s: Dictionary in data.solids:
		if not (s.b or s.o or s.k == "world"): continue
		var lo := _v(s.lo); var hi := _v(s.hi); var d := hi - lo; var t := d.min_axis_index(); var grow := Vector3.ONE * 0.04; grow[t] = -minf(0.012, d[t] * 0.3); lo -= grow; hi += grow; geo._box(v, ix, lo, hi)
	for s: Dictionary in ents.get("casters", []): geo._box(v, ix, _v(s.lo), _v(s.hi))
	var cells := {"house": [v, ix]}
	for mi: MeshInstance3D in mr.get_node("Geometry").find_children("G_*", "MeshInstance3D", false, false): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mi.name in ["G_recep_detail", "G_stair_a", "G_stair_b"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flight := mr.get_node_or_null("Geometry/G_stairs_open") as MeshInstance3D; if flight: flight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for mi: MeshInstance3D in mr.get_node("Props").find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var x := Transform3D.IDENTITY; var n: Node = mi
		while n != mr: x = (n as Node3D).transform * x; n = n.get_parent()
		var k := "%d %d %d" % [int(x.origin.x / CELL), int(x.origin.z / CELL), int(x.origin.y > 3.5)]
		if not cells.has(k): cells[k] = [PackedVector3Array(), PackedInt32Array()]
		var c: Array = cells[k]; var l := _light(mi.mesh); var base: int = c[0].size()
		for p: Vector3 in l[0]: c[0].append(x * p)
		for i: int in l[1]: c[1].append(base + i)
	var tris := 0; var shade: Material = load(MAT + "l38_shade.tres")
	for k: String in cells:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = cells[k][0]; a[Mesh.ARRAY_INDEX] = cells[k][1]; tris += cells[k][1].size() / 3; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(0, shade)
		var mi := MeshInstance3D.new(); mi.mesh = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; own.call(node, mi, "Shade")
	print("INFO shadow casters: %d meshes, %d triangles" % [cells.size(), tris])

var _low := {}
## Positions and indices of a mesh, welded and cut down to what a shadow needs: about a fourteenth of its triangles.
func _light(m: Mesh) -> Array:
	var key := m.get_rid().get_id()
	if _low.has(key): return _low[key]
	var pos := PackedVector3Array(); var idx := PackedInt32Array(); var seen := {}
	for s in m.get_surface_count():
		var mat := m.surface_get_material(s)
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA: continue
		if mat is ShaderMaterial and "glass" in String(mat.resource_name): continue
		var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var use: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if use.is_empty(): for i in v.size(): use.append(i)
		for i in use:
			var p := v[i].snapped(Vector3.ONE * 0.002)
			if not seen.has(p): seen[p] = pos.size(); pos.append(p)
			idx.append(seen[p])
	if idx.size() > 900:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = pos; a[Mesh.ARRAY_INDEX] = idx; var st := SurfaceTool.new(); st.create_from_arrays(a); var q := st.generate_lod(0.05, maxi(idx.size() / 20, 540)); if q.size() > 30: idx = q
		var used := {}; var np := PackedVector3Array(); var ni := PackedInt32Array()
		for i in idx:
			if not used.has(i): used[i] = np.size(); np.append(pos[i])
			ni.append(used[i])
		pos = np; idx = ni
	_low[key] = [pos, idx]; return _low[key]

# ---------------------------------------------------------------- fewer, larger meshes
const PATCH := 2.6
## Small things on desks and shelves become one mesh per patch and size class, one surface per material, with levels of detail.
func _merge() -> void:
	var holder := mr.get_node("Props/Clutter"); var groups := {}; var before := 0
	for mi: MeshInstance3D in holder.get_children():
		if mi.material_override: continue
		var big := mi.mesh.get_aabb().get_longest_axis_size() * mi.transform.basis.get_scale().x; var c := mi.transform * mi.mesh.get_aabb().get_center(); var size := 2 if big > 1.2 else (1 if big > 0.27 else 0)
		if size == 2: continue
		var k := "%d %d %d %d" % [int(floor(c.x / PATCH)), int(floor(c.z / PATCH)), int(floor(c.y / 2.0)), size]
		if not groups.has(k): groups[k] = []
		groups[k].append(mi); before += 1
	var made := 0
	for k: String in groups:
		if groups[k].size() < 2: continue
		var tools := {}
		for mi: MeshInstance3D in groups[k]:
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s)
				if not tools.has(m): var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); tools[m] = st
				(tools[m] as SurfaceTool).append_from(mi.mesh, s, mi.transform)
		var am := ArrayMesh.new()
		for m: Material in tools: (tools[m] as SurfaceTool).index(); (tools[m] as SurfaceTool).commit(am); am.surface_set_material(am.get_surface_count() - 1, m)
		var im := ImporterMesh.from_mesh(am); im.generate_lods(25.0, 60.0, []); var out := MeshInstance3D.new(); out.mesh = im.get_mesh(); out.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; out.visibility_range_end = 15.0 if k.ends_with("0") else 34.0; out.visibility_range_end_margin = 0.5; own.call(holder, out, "Patch"); made += 1
		for mi: MeshInstance3D in groups[k]: holder.remove_child(mi); mi.free()
	for mi: MeshInstance3D in mr.get_node("Props").find_children("*", "MeshInstance3D", true, false): if mi.visibility_range_end > 30.0 and mi.mesh and mi.mesh.get_aabb().get_longest_axis_size() < 1.4: mi.visibility_range_end = 30.0
	print("INFO dressing: %d small meshes became %d patches" % [before, made])

var _unwrapped := {}
## Pictures, boards and notices hang on lit walls: they take part in the bake, because a light probe half a metre away sees another light.
func _flat() -> void:
	for n in mr.get_node("Props").get_children():
		var id := n.scene_file_path.get_file().get_basename(); var yes := false
		for k: String in ["art_", "ph_art", "whiteboard_wall", "l38_leaflet_wall", "l38_name", "sign_l38", "wall_clock", "fire_hose", "projector_screen"]: yes = yes or id.begins_with(k)
		if not yes: continue
		mr.set_editable_instance(n, true)
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var key := mi.mesh.get_rid().get_id()
			if not _unwrapped.has(key):
				var am := ArrayMesh.new(); for i in mi.mesh.get_surface_count(): am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(i)); am.surface_set_material(i, mi.mesh.surface_get_material(i))
				_unwrapped[key] = am if am.lightmap_unwrap(Transform3D.IDENTITY, 0.05) == OK else null
			if _unwrapped[key]: mi.mesh = _unwrapped[key]; mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC

# ---------------------------------------------------------------- dressing
var _parts := {}
## Mesh parts of a prop scene: [mesh, local transform, override].
func _look(id: String) -> Array:
	if _parts.has(id): return _parts[id]
	var out := []; var p := "res://assets/models/%s/%s.tscn" % [id, id]
	if not ResourceLoader.exists(p): print("MISSING CLUTTER ", id); _parts[id] = out; return out
	var s := (load(p) as PackedScene).instantiate()
	for mi: MeshInstance3D in ([s] if s is MeshInstance3D else []) + s.find_children("*", "MeshInstance3D", true, false):
		var x := mi.transform; var n := mi.get_parent()
		while n != null and n != s and n is Node3D: x = (n as Node3D).transform * x; n = n.get_parent()
		out.append([mi.mesh, x, mi.material_override])
	s.free(); _parts[id] = out; return out
func _clutter(list: Array) -> void:
	var holder := Node3D.new(); own.call(mr.get_node("Props"), holder, "Clutter")
	for e: Dictionary in list:
		var x := Transform3D(Basis.from_euler(Vector3(deg_to_rad(e.get("pitch", 0.0)), deg_to_rad(e.get("yaw", 0.0)), deg_to_rad(e.get("roll", 0.0)))).scaled(Vector3.ONE * e.get("scale", 1.0)), _v(e.pos))
		for q: Array in _look(e.id):
			var mi := MeshInstance3D.new(); mi.mesh = q[0]; mi.transform = x * (q[1] as Transform3D); mi.material_override = q[2]; mi.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; var big := mi.mesh.get_aabb().get_longest_axis_size()
			mi.visibility_range_end = e.get("far", clampf(big * 34.0 + 6.0, 10.0, 60.0)); mi.visibility_range_end_margin = 0.5; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if big > 0.28 and not String(e.id).begins_with("paper") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own.call(holder, mi, String(e.id).capitalize().replace(" ", ""))
func _loose(list: Array) -> void:
	for e: Dictionary in list:
		var p := (load("res://interact/physics_prop.tscn") as PackedScene).instantiate() as Node3D; p.set(&"kind", e.kind); p.position = _v(e.pos); p.rotation.y = deg_to_rad(e.get("yaw", 0.0)); own.call(mr.get_node("Interactive"), p, "Loose")
## Small things of the dressing that are real bodies: they can be pushed, shot and knocked over, as in WARD 17. They cast their own shadow
## and never enter the merged meshes.
var _keep_out: Array[Node] = []
func _movables(list: Array) -> void:
	for e: Dictionary in list:
		var s := (load("res://assets/models/%s/%s.tscn" % [e.id, e.id]) as PackedScene).instantiate(); var r := RigidBody3D.new(); r.set_script(load("res://interact/physics_prop.gd")); r.set(&"kind", "custom"); r.mass = s.get_meta(&"mass", 0.5); r.position = _v(e.pos); r.rotation.y = deg_to_rad(e.yaw); r.sleeping = true; own.call(mr.get_node("Interactive"), r, String(e.id).capitalize().replace(" ", ""))
		var box := AABB(); var first := true
		for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			var c := MeshInstance3D.new(); c.mesh = m.mesh; c.transform = m.transform; c.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; var big := m.mesh.get_aabb().get_longest_axis_size(); c.visibility_range_end = clampf(big * 34.0 + 6.0, 10.0, 60.0); c.visibility_range_end_margin = 0.5; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if big > 0.15 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own.call(r, c, "Mesh"); var b := m.transform * m.mesh.get_aabb(); box = b if first else box.merge(b); first = false
		for b: StaticBody3D in s.find_children("*", "StaticBody3D", true, false):
			r.set_meta(&"surface", b.get_meta(&"surface", &"plastic")); for q in b.get_children(): if q is CollisionShape3D: var c := CollisionShape3D.new(); c.shape = (q as CollisionShape3D).shape; c.transform = b.transform * (q as CollisionShape3D).transform; own.call(r, c, "Shape")
		if fmod(r.position.y + 4.25, 4.25) < 0.1: _avoid(r.position, r.rotation.y, Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(0.36))
		s.free()
## A hole in the navigation mesh, needed only while it is baked. area: x and z around `at`, turned by yaw.
func _avoid(at: Vector3, yaw: float, area: Rect2) -> void:
	var o := NavigationObstacle3D.new(); o.avoidance_enabled = false; o.affect_navigation_mesh = true; o.carve_navigation_mesh = true; o.height = 1.0; o.vertices = PackedVector3Array([Vector3(area.position.x, 0, area.position.y), Vector3(area.end.x, 0, area.position.y), Vector3(area.end.x, 0, area.end.y), Vector3(area.position.x, 0, area.end.y)])
	o.position = at - Vector3.UP * 0.1; o.rotation.y = yaw; own.call(mr.get_node("Props"), o, "KeepOut"); _keep_out.append(o)
## The security desk is a common prop; here its monitors show the rooms of this floor.
func _screens() -> void:
	for n in mr.get_node("Props").get_children():
		if n.scene_file_path.get_file() != "security_desk.tscn": continue
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): for i in mi.mesh.get_surface_count(): if mi.mesh.surface_get_material(i).resource_name == "cctv": mi.set_surface_override_material(i, load(MAT + "l38_cctv.tres"))
## Doors that stay shut. They are not part of the way through the building, so the navigation never counts on them.
func _locked(list: Array) -> void:
	for e: Dictionary in list:
		var d := (load("res://interact/door.tscn") as PackedScene).instantiate() as Node3D; d.position = _v(e.pos); d.rotation.y = deg_to_rad(e.yaw); d.set(&"leaf_width", e.w); d.set(&"leaf_height", e.h); d.set(&"style", e.style); d.set(&"locked", true); d.set(&"wall_thickness", 0.05); own.call(mr.get_node("Interactive"), d, "LockedDoor")
func _decals(list: Array) -> void:
	for e: Dictionary in list:
		var d := Decal.new(); var t := "res://assets/textures/decals/%s" % e.id; d.texture_albedo = load(t + "_c.webp")
		if ResourceLoader.exists(t + "_n.webp"): d.texture_normal = load(t + "_n.webp")
		if ResourceLoader.exists(t + "_orm.webp"): d.texture_orm = load(t + "_orm.webp")
		d.size = Vector3(e.size[0], e.get("depth", 0.12), e.size[1]); d.position = _v(e.pos); d.rotation = Vector3(deg_to_rad(e.get("pitch", 0.0)), deg_to_rad(e.get("yaw", 0.0)), 0); d.modulate = Color(1, 1, 1, e.get("alpha", 1.0)); d.distance_fade_enabled = true; d.distance_fade_begin = 9.0; d.distance_fade_length = 3.0; d.upper_fade = 0.05; d.lower_fade = 0.05; own.call(node, d, "Decal")
func _specials(list: Array) -> void:
	for e: Dictionary in list:
		if e.kind == "phone":
			var p := Node3D.new(); p.set_script(load(DIR + "l38_phone.gd")); p.position = _v(e.pos); p.rotation.y = deg_to_rad(e.yaw); own.call(mr.get_node("Interactive"), p, "RingingPhone")
			for q: Array in _look("l38_phone"): var mi := MeshInstance3D.new(); mi.mesh = q[0]; mi.transform = q[1]; mi.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own.call(p, mi, "Phone")
func _curtains(list: Array) -> void:
	for e: Dictionary in list:
		var c := (load("res://interact/curtain.tscn") as PackedScene).instantiate() as Node3D; c.position = _v(e.pos); c.rotation.y = deg_to_rad(e.yaw); c.set(&"size", Vector2(e.size[0], e.size[1])); c.set(&"track_height", e.track); c.set(&"gathered", e.gathered); c.set(&"gather_side", int(e.side)); c.set(&"tint", Color(e.tint[0], e.tint[1], e.tint[2])); c.set(&"net_height", 0.0); c.set(&"translucency", 0.6); own.call(mr.get_node("Interactive"), c, "Curtain")

func finish(root: MapRoot) -> void:
	for o in _keep_out: o.free()
	var lm := root.get_node("Lightmap") as LightmapGI; lm.environment_mode = LightmapGI.ENVIRONMENT_MODE_SCENE; lm.bounces = 5; lm.quality = LightmapGI.BAKE_QUALITY_HIGH; lm.denoiser_strength = 0.2
	for p: ReflectionProbe in root.get_node("Probes").get_children(): p.max_distance = 60.0; p.enable_shadows = not SUNLIT.has(String(p.name).trim_prefix("Probe_"))       # a probe sees the sun without shadows or not at all: right for rooms full of sun, wrong for the core
	# the shared grid of light probes ends at 2.25 m; ducts and lamps under a high ceiling would borrow the light of the next sunny room
	for r: Dictionary in data.rooms:
		var y: float = r.y1 - 0.22; var nx := maxi(1, int(ceil((r.x1 - r.x0) / 2.6))); var nz := maxi(1, int(ceil((r.z1 - r.z0) / 2.6)))
		for i in nx: for j in nz: var q := LightmapProbe.new(); q.position = Vector3(lerpf(r.x0, r.x1, (i + 0.5) / nx), y, lerpf(r.z0, r.z1, (j + 0.5) / nz)); own.call(root.get_node("BakeProbes"), q, "Top")
