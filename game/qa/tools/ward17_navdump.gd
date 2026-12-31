extends Node
## Navigation polygons near a point: tools/gd tool res://qa/tools/ward17_navdump.gd --at=47.2,-1.0,17.6 --r=1.2
func run() -> void:
	var at := Vector3.ZERO; var r := 1.2
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="): var f := a.get_slice("=", 1).split_floats(","); at = Vector3(f[0], f[1], f[2])
		if a.begins_with("--r="): r = a.get_slice("=", 1).to_float()
	var m := (load("res://maps/ward17/ward17.scn") as PackedScene).instantiate() as MapRoot; var nm := m.nav_region.navigation_mesh; var v := nm.get_vertices()
	for i in nm.get_polygon_count():
		var p := nm.get_polygon(i); var c := Vector3.ZERO; var t := ""; for k in p: c += v[k]; t += "(%.2f %.2f %.2f) " % [v[k].x, v[k].y, v[k].z]
		if (c / p.size()).distance_to(at) < r: print("POLY ", t)
	m.free()
