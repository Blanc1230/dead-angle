extends Node
## Does the navigation mesh lead through the doorways? Bakes a map with and without the door frames as
## obstacles and counts passable doors. Nothing is saved. --map=residence
func run() -> void:
	var id := QA.arg("map", "residence"); var m: MapRoot = (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate(); add_child(m)
	for i in 6: await get_tree().physics_frame
	for with_frames: bool in [true, false]:
		if not with_frames: m.get_node("Interactive").remove_from_group(&"nav_source")
		else: m.get_node("Interactive").add_to_group(&"nav_source")
		var nm := m.nav_region.navigation_mesh.duplicate() as NavigationMesh; m.nav_region.navigation_mesh = nm; m.nav_region.bake_navigation_mesh(false)
		var nav := m.get_world_3d().navigation_map
		for i in 40: await get_tree().physics_frame; NavigationServer3D.map_force_update(nav); OS.delay_msec(3)
		var ok := 0; var closed := PackedStringArray()
		for d: Door in m.doors:
			var c := d.passage_centre(); c.y = d.global_position.y; var out := d.global_basis.z.normalized(); var a := NavigationServer3D.map_get_closest_point(nav, c + out * 0.9); var b := NavigationServer3D.map_get_closest_point(nav, c - out * 0.9)
			var p := NavigationServer3D.map_get_path(nav, a, b, true); var l := 0.0
			for i in range(1, p.size()): l += p[i - 1].distance_to(p[i])
			if p.size() > 1 and p[-1].distance_to(b) < 0.3 and l < 3.4: ok += 1
			else: closed.append("%s(%s, %.2f m wide)" % [d.name, d.style, d.leaf_width])
		print("DOORNAV %s frames as obstacles %s: %d of %d doorways passable, %d polygons. Closed: %s" % [id, with_frames, ok, m.doors.size(), nm.get_polygon_count(), ", ".join(closed)])
