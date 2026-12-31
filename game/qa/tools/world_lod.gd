extends Node
func run() -> void:
	var n := 0; var with := 0
	for id in ["sofa_low_corner", "books_row_60", "dining_chair", "place_setting_eaten", "bookshelf_240", "ph_lounge_chair", "fridge_open", "curtain_tall_300", "table_lamp_ceramic", "wardrobe_open", "shelving_garage"]:
		var s := (load("res://assets/models/%s/%s.tscn" % [id, id]) as PackedScene).instantiate()
		for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			var lod := 0; var t := 0; for i in mi.mesh.get_surface_count(): var d := RenderingServer.mesh_get_surface(mi.mesh.get_rid(), i); lod = maxi(lod, (d.get("lods", []) as Array).size()); t += int(d.index_count) / 3
			print("INFO %-22s %-10s surfaces %d tris %d lods %d hint %s vis %.1f" % [id, mi.name, mi.mesh.get_surface_count(), t, lod, mi.mesh.lightmap_size_hint, mi.visibility_range_end])
		s.free()
