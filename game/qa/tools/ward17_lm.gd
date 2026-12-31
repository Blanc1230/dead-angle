extends Node
## Which objects fill the lightmap: tools/gd tool res://qa/tools/ward17_lm.gd [--map=ward17]
func run() -> void:
	var id := "ward17"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--map="): id = a.get_slice("=", 1)
	var m := (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate(); var per := {}; var total := 0
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if mi.gi_mode != GeometryInstance3D.GI_MODE_STATIC or mi.mesh == null or not (mi.mesh is ArrayMesh): continue
		var h := (mi.mesh as ArrayMesh).lightmap_size_hint; var t := int(h.x * h.y * mi.gi_lightmap_texel_scale * mi.gi_lightmap_texel_scale); var n: String = String(mi.name) if mi.get_parent().name == "Geometry" else mi.owner.scene_file_path.get_file() if mi.owner != m else String(mi.get_parent().name).rstrip("0123456789")
		var k := per.get_or_add(n, [0, 0]) as Array; k[0] += 1; k[1] += t; total += t
	var L := per.keys(); L.sort_custom(func(a: String, b: String) -> bool: return per[a][1] > per[b][1]); print("LM total %.2f M" % (total / 1e6))
	for i in mini(45, L.size()): print("LM %-32s %3d x  %.3f M" % [L[i], per[L[i]][0], per[L[i]][1] / 1e6])
	m.free()
