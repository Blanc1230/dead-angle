extends "res://qa/tools/ai_lab.gd"
## Can every door of a map be walked through, on the mesh and in the opponents' map knowledge?
func run() -> void:
	await open(QA.args.get("map", "residence")); var w := dir.world; var comp := w._components(); var n: int = Array(comp).max() + 1
	note("cells ", w.cells.size(), " zones ", w.zone_pos.size(), " doors ", w.doors.size(), " islands ", n)
	for d in w.doors.size():
		var a := w.door_pos[d] + w.door_normal[d] * 1.0; var b := w.door_pos[d] - w.door_normal[d] * 1.0; var p := NavigationServer3D.map_get_path(w.nav, a, b, true); var l := 0.0
		for i in range(1, p.size()): l += p[i - 1].distance_to(p[i])
		note("door %2d %s style %s locked %s: mesh way %.1f (ends %.1f / %.1f off), cell links %d, islands %d | %d" % [d, w.door_pos[d].snapped(Vector3.ONE * 0.1), w.doors[d].style, w.doors[d].locked, l, p[0].distance_to(a) if p.size() else -1.0, p[-1].distance_to(b) if p.size() else -1.0, w.astar.get_point_connections(w.door_cell[d]).size(), comp[w.cell_at(a)], comp[w.cell_at(b)]])
	for e in map.enemy_spawns:
		var c := w.cell_at(e.global_position)
		if comp[c] != comp[w.cell_at(map.enemy_spawns[0].global_position)]: note("spawn in another island: ", e.name, " ", e.global_position.snapped(Vector3.ONE * 0.1), " island ", comp[c], " size ", Array(comp).count(comp[c]))
	finish("doors")
