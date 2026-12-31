extends Node
## Bounds of props: tools/gd tool res://qa/tools/ward17_info.gd --ids=a,b
func run() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--ids="): continue
		for id in a.get_slice("=", 1).split(","):
			var p := "res://assets/models/%s/%s.tscn" % [id, id]
			if not ResourceLoader.exists(p): print("NONE ", id); continue
			var n := (load(p) as PackedScene).instantiate() as Node3D; add_child(n); var b := AABB(); var first := true; var draws := 0
			for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				var q := m.global_transform * m.mesh.get_aabb(); b = q if first else b.merge(q); first = false; draws += m.mesh.get_surface_count()
			print("%-28s lo (%.2f %.2f %.2f) hi (%.2f %.2f %.2f) surfaces %d %s" % [id, b.position.x, b.position.y, b.position.z, b.end.x, b.end.y, b.end.z, draws, n.get_class()]); n.free()
