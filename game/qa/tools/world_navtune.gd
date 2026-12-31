extends Node
## Bakes the navigation of a map with several settings and counts points where a person does not fit. Nothing is saved.
var m: MapRoot
func run() -> void:
	var id := "residence"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--map="): id = a.get_slice("=", 1)
	m = (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate(); add_child(m); for i in 6: await get_tree().physics_frame
	var asm: Node = load("res://maps/_build/assemble.gd").new(); asm.mr = m; var base := m.nav_region.navigation_mesh; measure("saved", base)
	for set: Dictionary in [{edge_max_error = 0.8, cell_height = 0.025}, {edge_max_error = 0.8, cell_height = 0.04}, {edge_max_error = 0.8, detail_sample_distance = 3.0, detail_sample_max_error = 0.5}, {edge_max_error = 0.8, detail_sample_distance = 2.0, detail_sample_max_error = 1.0}, {edge_max_error = 0.8, edge_max_length = 1.2}, {edge_max_error = 1.0, sample_partition_type = 1}, {edge_max_error = 0.8, sample_partition_type = 1}, {edge_max_error = 0.8, sample_partition_type = 2}, {edge_max_error = 1.0, sample_partition_type = 2, detail_sample_distance = 3.0, detail_sample_max_error = 0.5}, {edge_max_error = 1.0, sample_partition_type = 2, cell_height = 0.025}]:
		var nm := base.duplicate() as NavigationMesh
		for k: String in set: nm.set(k, set[k])
		var t := Time.get_ticks_msec(); m.nav_region.navigation_mesh = nm; m.nav_region.bake_navigation_mesh(false); asm.prune(nm); measure(str(set) + " %d ms" % (Time.get_ticks_msec() - t), nm); await get_tree().physics_frame
func measure(what: String, nm: NavigationMesh) -> void:
	var space := m.get_world_3d().direct_space_state; var v := nm.get_vertices(); var bad := 0; var n := 0; var groups := {}
	for i in nm.get_polygon_count():
		var p := nm.get_polygon(i)
		for k in range(1, p.size() - 1):
			var a := v[p[0]]; var b := v[p[k]]; var c := v[p[k + 1]]; var s := (b - a).cross(c - a).length() * 0.5; var q := maxi(1, ceili(s / 0.12))
			for j in q:
				var u := fposmod(0.5 + j * 0.7548776662, 1.0); var w := fposmod(0.5 + j * 0.569840291, 1.0)
				if u + w > 1.0: u = 1.0 - u; w = 1.0 - w
				var at := a + (b - a) * u + (c - a) * w; var sh := PhysicsShapeQueryParameters3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.29; cap.height = 1.8; sh.shape = cap; sh.transform.origin = at + Vector3.UP * 0.96; sh.collision_mask = Layers.WORLD | Layers.GLASS | Layers.PROP; n += 1; var h := space.intersect_shape(sh, 1)
				if h: bad += 1; var key := str((at / 1.0).snappedf(1.0)) + " " + str(m.get_path_to(h[0].collider)); groups[key] = groups.get(key, 0) + 1
	var keys := groups.keys(); keys.sort_custom(func(x: String, y: String) -> bool: return groups[x] > groups[y]); var out := PackedStringArray(); for k: String in keys.slice(0, 7): out.append("%s x%d" % [k, groups[k]])
	var lo := INF; var hi := -INF; for q in v.size(): pass
	for i in nm.get_polygon_count(): for q in nm.get_polygon(i): lo = minf(lo, v[q].y); hi = maxf(hi, v[q].y)
	print("NAVTUNE %s: y %.1f..%.1f polygons %d, %d of %d points blocked: %s" % [what, lo, hi, nm.get_polygon_count(), bad, n, "; ".join(out)])
