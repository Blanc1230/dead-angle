extends Node
## Turns build/world/<id>/{geometry.glb, map.json} into res://maps/<id>/<id>.scn (MapRoot contract).
## tools/gd tool res://maps/_build/assemble.gd --map=residence
var mr: MapRoot
func own(parent: Node, n: Node, nm: String) -> Node:
	n.name = nm; parent.add_child(n, true); n.owner = mr; return n
func run() -> void:
	var id: String = _arg("map", "residence"); var t0 := Time.get_ticks_msec(); var dir := ProjectSettings.globalize_path("res://").path_join("../build/world/" + id)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/map.json")); var ents: Dictionary = data.entities; var out := "res://maps/%s/%s.scn" % [id, _arg("as", id)]        # --as=<name> builds beside the scene that everybody uses
	mr = MapRoot.new(); mr.name = id.capitalize(); mr.map_id = StringName(id)
	for g in ["Geometry", "Props", "Lights", "Interactive", "Probes", "Rooms", "Markers"]: own(mr, Node3D.new(), g)
	var geo: RefCounted = load("res://maps/_build/asm_geometry.gd").new(); var ent: RefCounted = load("res://maps/_build/asm_entities.gd").new(); ent.mr = mr; ent.geo = geo; ent.own = own
	var gn: Node3D = mr.get_node("Geometry"); var meshes: Dictionary = geo.meshes(dir + "/geometry.glb", data.meshes); var tris := 0
	var ry := {}; for r: Dictionary in data.rooms: ry[r.id] = r.y0
	for n: String in meshes:
		var mi := MeshInstance3D.new(); mi.mesh = meshes[n]; var lit: bool = data.meshes[n].lm != null; tris += int(data.meshes[n].tris)
		mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC if lit else GeometryInstance3D.GI_MODE_DYNAMIC; own(gn, mi, "G_" + n.replace("~", "_detail"))
		mi.set_instance_shader_parameter(&"floor_y", ry.get(n.trim_suffix("~"), 0.0))
	var solids: int = geo.colliders(mr, gn, data, own); geo.occluder(gn, data, own); geo.blockers(gn, data, own)
	var lc: Dictionary = ent.lights(ents.get("lights", [])); ent.glass(ents.get("glass", [])); ent.doors(ents.get("doors", [])); ent.rooms(data.rooms); ent.markers(ents); var miss: Dictionary = ent.props(ents.get("props", [])); ent.decals(ents.get("decals", []))
	var extra := "res://maps/%s/%s_extra.gd" % [id, id]
	var ex: RefCounted = load(extra).new() if ResourceLoader.exists(extra) else null
	if ex: ex.call(&"build", mr, ents, geo, own)
	var env: Environment = load("res://maps/%s/environment.tres" % id); mr.environment = env; var we := WorldEnvironment.new(); we.environment = env; own(mr, we, "WorldEnvironment")
	var nav := NavigationRegion3D.new(); own(mr, nav, "Nav"); mr.nav_region = nav
	var lm := LightmapGI.new(); own(mr, lm, "Lightmap"); lm.quality = LightmapGI.BAKE_QUALITY_MEDIUM; lm.bounces = 4; lm.directional = true; lm.specular_intensity = 0.0; lm.interior = false; lm.environment_mode = LightmapGI.ENVIRONMENT_MODE_CUSTOM_COLOR; lm.environment_custom_color = env.get_meta(&"bake_sky", Color(0.5, 0.6, 0.75)); lm.environment_custom_energy = env.get_meta(&"bake_sky_energy", 0.1); lm.use_texture_for_bounces = true
	lm.generate_probes_subdiv = LightmapGI.GENERATE_PROBES_DISABLED; lm.max_texture_size = 4096; lm.denoiser_strength = 0.08; lm.supersampling = false; var ph := Node3D.new(); ph.set_script(load("res://maps/_build/bake_probes.gd")); own(mr, ph, "BakeProbes"); var pn: int = ent.light_probes(ph, data.rooms)
	var baked := out.get_basename() + ".lmbake"
	if ResourceLoader.exists(baked) and not (_arg("nobake", "") != ""): lm.light_data = load(baked); _forget(lm, baked)
	# a disabled node takes its bodies out of the physics space; rays cast by `finish` (rain shelter) would meet nothing
	ph.set_script(null); mr.process_mode = Node.PROCESS_MODE_DISABLED; var still := mr.find_children("*", "StaticBody3D", true, false); for b: StaticBody3D in still: b.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	add_child(mr); await get_tree().physics_frame; await get_tree().physics_frame; _open_glass_doors(); bake_nav(nav, data)
	if ex and ex.has_method(&"finish"): ex.call(&"finish", mr)
	for b: StaticBody3D in still: b.disable_mode = CollisionObject3D.DISABLE_MODE_REMOVE
	print("ASSEMBLE %s meshes=%d tris=%d colliders=%d lights=%s probes=%d nav=%d doors=%d spawns=%d rooms=%d" % [id, meshes.size(), tris, solids, lc, pn, nav.navigation_mesh.get_polygon_count(), mr.doors.size(), mr.enemy_spawns.size(), mr.rooms.size()])
	if not geo.missing.is_empty(): print("TEMP MATERIALS ", geo.missing.keys())
	if not miss.is_empty(): print("MISSING PROPS ", miss)
	remove_child(mr); mr.process_mode = Node.PROCESS_MODE_INHERIT; ent.switches(ents.get("switches", []))      # after the tree: a switch that starts off would zero its lamps before they are saved
	ph.set_script(load("res://maps/_build/bake_probes.gd")); var p := PackedScene.new(); var e1 := p.pack(mr); DirAccess.make_dir_recursive_absolute(out.get_base_dir()); var e2 := ResourceSaver.save(p, out, ResourceSaver.FLAG_COMPRESS)
	print("SAVE %s %s %s %.1fs %.1f MB" % [out, error_string(e1), error_string(e2), (Time.get_ticks_msec() - t0) / 1000.0, FileAccess.get_file_as_bytes(out).size() / 1e6]); set_meta(&"exit_code", 0 if e1 == OK and e2 == OK else 1); mr.free()
## A piece of furniture that was taken away after the last bake still has a place in the baked light; the engine would report the missing node at every start.
func _forget(lm: LightmapGI, file: String) -> void:
	var u: Array = lm.light_data.get(&"user_data"); var keep := []
	for i in range(0, u.size(), 4): if lm.has_node(u[i]): keep.append_array(u.slice(i, i + 4))
	if keep.size() == u.size(): return
	# never save it from here: without a window the renderer hands out empty light probes, and the light of everything that moves would be gone
	print("ASSEMBLE baked light still names %d meshes that no longer exist. Take them out: tools/gd tool -w res://maps/_build/forget_light.gd --map=%s --as=%s" % [(u.size() - keep.size()) / 4, _arg("map", "residence"), file.get_file().get_basename()])
## The leaf of a glass door lies on the glass layer like a fixed pane. It is a door and no wall, so the navigation must not see it (leaves are built in _ready and never saved).
func _open_glass_doors() -> void:
	for d in mr.doors:
		for b: CollisionObject3D in d.find_children("*", "CollisionObject3D", true, false): if b.collision_layer & Layers.GLASS: b.collision_layer = 0
func bake_nav(nav: NavigationRegion3D, data: Dictionary) -> void:
	var nm := NavigationMesh.new(); nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; nm.geometry_collision_mask = Layers.WORLD | Layers.GLASS; nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN; nm.geometry_source_group_name = &"nav_source"
	nm.cell_size = 0.1; nm.cell_height = 0.05; nm.agent_radius = 0.3; nm.agent_height = 1.8; nm.agent_max_climb = 0.25; nm.agent_max_slope = 40.0; nm.region_min_size = 6.0; nm.edge_max_error = 0.8; nm.sample_partition_type = NavigationMesh.SAMPLE_PARTITION_MONOTONE        # watershed regions tear stairs from their landings, and the default outline cuts corners by 13 cm
	for g in ["Geometry", "Props", "Interactive"]: mr.get_node(g).add_to_group(&"nav_source", true)
	var lo := Vector3(1e6, 1e6, 1e6); var hi := -lo
	for r: Dictionary in data.rooms: lo = lo.min(Vector3(r.x0, r.y0, r.z0)); hi = hi.max(Vector3(r.x1, r.y1, r.z1))
	var panes := {}; for d in mr.doors: for b: CollisionObject3D in d.find_children("*", "CollisionObject3D", true, false): if b.collision_layer & Layers.GLASS: panes[b] = b.collision_layer; b.collision_layer = 0        # glazed leaves and vision panels move out of the way, they are not walls
	nav.navigation_mesh = nm; nav.bake_navigation_mesh(false); for b: CollisionObject3D in panes: b.collision_layer = panes[b]
	prune(nm); settle(nm)
## Cover points are generated beside every opening; those that land in furniture move to the nearest free spot or go.
func settle(nm: NavigationMesh) -> void:
	var v := nm.get_vertices(); var tri: Array[PackedVector3Array] = []; var gone := 0
	for i in nm.get_polygon_count(): var p := nm.get_polygon(i); for k in range(1, p.size() - 1): tri.append(PackedVector3Array([v[p[0]], v[p[k]], v[p[k + 1]]]))
	for m: Marker3D in mr.cover_points.duplicate():
		var best := Vector3.INF; for t in tri: if absf(t[0].y - m.position.y) < 0.5: var c := Geometry3D.get_closest_point_to_segment(m.position, t[0], t[0]) if t[0].is_equal_approx(t[1]) else _closest(m.position, t); if c.distance_to(m.position) < best.distance_to(m.position): best = c
		var d := Vector2(best.x - m.position.x, best.z - m.position.z).length() if best.is_finite() else INF
		if d > 0.75: mr.cover_points.erase(m); m.free(); gone += 1
		elif d > 0.02: m.position = Vector3(best.x, m.position.y, best.z)
	print("INFO cover: %d points kept, %d dropped" % [mr.cover_points.size(), gone])
static func _closest(p: Vector3, t: PackedVector3Array) -> Vector3:
	var q := Vector3(p.x, 0, p.z); var a := Vector3(t[0].x, 0, t[0].z); var b := Vector3(t[1].x, 0, t[1].z); var c := Vector3(t[2].x, 0, t[2].z); var s1 := (b - a).cross(q - a).y; var s2 := (c - b).cross(q - b).y; var s3 := (a - c).cross(q - c).y
	if (s1 >= 0 and s2 >= 0 and s3 >= 0) or (s1 <= 0 and s2 <= 0 and s3 <= 0): return Vector3(p.x, t[0].y, p.z)
	var best := Vector3.INF
	for e: Array in [[a, b], [b, c], [c, a]]: var r := Geometry3D.get_closest_point_to_segment(q, e[0], e[1]); if r.distance_to(q) < Vector3(best.x, 0, best.z).distance_to(q): best = Vector3(r.x, t[0].y, r.z)
	return best
## Keeps only the walkable region that contains the first player start: no islands on tables, roofs or behind walls.
func prune(nm: NavigationMesh) -> void:
	var v := nm.get_vertices(); var n := nm.get_polygon_count(); var par := PackedInt32Array(); var edge := {}; if mr.player_starts.is_empty(): return
	for i in n: par.append(i)
	var root := func(x: int) -> int:
		while par[x] != x: x = par[x]
		return x
	var best := -1; var bd := INF; var at := mr.player_starts[0].position
	for i in n:
		var p := nm.get_polygon(i); var c := Vector3.ZERO
		for k in p.size():
			var a := p[k]; var b := p[(k + 1) % p.size()]; var key := Vector2i(mini(a, b), maxi(a, b)); c += v[a]
			if edge.has(key):
				var q: int = root.call(i); par[q] = root.call(edge[key])
			else: edge[key] = i
		c /= p.size()
		if c.distance_to(at) < bd: bd = c.distance_to(at); best = i
	var keep: int = root.call(best); var out: Array[PackedInt32Array] = []
	for i in n: if root.call(i) == keep: out.append(nm.get_polygon(i))
	nm.clear_polygons(); for p in out: nm.add_polygon(p)
	print("INFO navigation: kept %d of %d polygons" % [out.size(), n])
static func _arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k): return a.get_slice("=", 1) if "=" in a else "true"
	return d
