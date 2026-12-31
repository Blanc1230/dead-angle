extends Node
## Islands of the navigation mesh and where they are.
func run() -> void:
	var id := "residence"; for a in OS.get_cmdline_user_args(): if a.begins_with("--map="): id = a.get_slice("=", 1)
	var m := (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate() as MapRoot; add_child(m); var nm := m.nav_region.navigation_mesh; var v := nm.get_vertices(); var n := nm.get_polygon_count(); var edge := {}; var par := PackedInt32Array(); for i in n: par.append(i)
	var find := func(x: int) -> int:
		while par[x] != x: x = par[x]
		return x
	for i in n:
		var p := nm.get_polygon(i)
		for k in p.size():
			var a := v[p[k]].snapped(Vector3.ONE * 0.02); var b := v[p[(k + 1) % p.size()]].snapped(Vector3.ONE * 0.02); var key := [a, b] if a < b else [b, a]
			if edge.has(key):
				var q: int = find.call(i); par[q] = find.call(edge[key])
			else: edge[key] = i
	var g := {}
	for i in n:
		var r: int = find.call(i); var c := Vector3.ZERO; var p := nm.get_polygon(i)
		for k in p: c += v[k]
		if not g.has(r): g[r] = {n = 0, lo = Vector3.INF, hi = -Vector3.INF, rooms = {}}
		c /= p.size(); g[r].n += 1; g[r].lo = (g[r].lo as Vector3).min(c); g[r].hi = (g[r].hi as Vector3).max(c); var rm := m.room_at(c + Vector3.UP * 0.4); if rm: g[r].rooms[rm.room_id] = true
	for r: int in g: if g[r].n > 2: print("INFO island polys %d  %s .. %s  %s" % [g[r].n, g[r].lo, g[r].hi, g[r].rooms.keys()])
