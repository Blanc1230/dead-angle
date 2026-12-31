extends Node
func run() -> void:
	var id: String = QA.args.get("map", "training")
	var m: MapRoot = (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate(); add_child(m)
	for i in 6: await get_tree().physics_frame
	var a := AIMap.new(); var t := Time.get_ticks_usec(); a.build(m); print("build ms ", (Time.get_ticks_usec() - t) / 1000.0)
	print("cells ", a.cells.size(), " zones ", a.zone_pos.size(), " doors ", a.doors.size(), " cover ", a.cover_pos.size(), " high ", a.cover_high.count(1))
	var comp := a._components(); print("islands ", Array(comp).max() + 1)
	for z in a.zone_pos.size(): print("zone ", z, " room ", m.rooms[a.zone_room[z]].room_id if a.zone_room[z] >= 0 else &"none", " at ", a.zone_pos[z].snapped(Vector3.ONE * 0.1), " samples ", a.zone_samples[z].size(), " links ", a.zone_links[z], " doors ", a.zone_link_door[z])
	t = Time.get_ticks_usec(); var n := 2000; var bad := 0
	for i in n:
		if not a.trace(a.cells[(i * 37) % a.cells.size()], a.cells[(i * 91 + 5) % a.cells.size()]): bad += 1
	print("trace us ", float(Time.get_ticks_usec() - t) / n, " unreachable ", bad)
	t = Time.get_ticks_usec()
	for i in n: a.cell_at(a.cells[(i * 37) % a.cells.size()] + Vector3(0.3, 0, 0.3))
	print("cell_at us ", float(Time.get_ticks_usec() - t) / n)
	var worst := 0.0
	for i in 200:
		var p := a.cells[(i * 37) % a.cells.size()]; var q := a.cells[(i * 91 + 5) % a.cells.size()]; a.trace(p, q)
		var path := NavigationServer3D.map_get_path(a.nav, p, q, true); var l := 0.0
		for k in range(1, path.size()): l += path[k - 1].distance_to(path[k])
		if l > 3.0: worst = maxf(worst, absf(a.trace_length / l - 1.0))
	print("worst length error vs navmesh ", worst)
