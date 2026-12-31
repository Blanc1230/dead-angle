extends Node
func run() -> void:
	var id := "residence"; for a in OS.get_cmdline_user_args(): if a.begins_with("--map="): id = a.get_slice("=", 1)
	var s := (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate()
	for g in s.get_children(): print("INFO ", g.name, " ", g.get_child_count())
	var st := {}; for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): var k := "%d %s" % [m.gi_mode, "uv2" if m.mesh is ArrayMesh and (m.mesh as ArrayMesh).lightmap_size_hint != Vector2i.ZERO else "-"]; st[k] = st.get(k, 0) + 1
	print("INFO gi ", st); for p in s.get_node("Props").get_children().slice(0, 4): print("INFO ", p.name, " ", p.scene_file_path, " ", p.position, " ", p.get_meta_list())
