extends Node
## Surface names and materials of props: tools/gd tool res://qa/tools/ward17_mats.gd --ids=a,b
func run() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--ids="): continue
		for id in a.get_slice("=", 1).split(","):
			var n := (load("res://assets/models/%s/%s.tscn" % [id, id]) as PackedScene).instantiate()
			for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				for i in m.mesh.get_surface_count(): var mt := m.get_active_material(i); print("%s/%s %d %s %s tris %d %s" % [id, m.name, i, mt.resource_name if mt else "none", mt.resource_path.get_file() if mt else "", (m.mesh as ArrayMesh).surface_get_array_index_len(i) / 3, "emit %.2f" % (mt as BaseMaterial3D).emission_energy_multiplier if mt is BaseMaterial3D and (mt as BaseMaterial3D).emission_enabled else ""])
			n.free()
