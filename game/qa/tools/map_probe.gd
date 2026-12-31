extends Node
## Counts, a long navigation path and a picture from every camera mark. --map=<id>
func run() -> void:
	var id: String = QA.args.get("map", "training"); var m: MapRoot = (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate(); add_child(m)
	print("starts ", m.player_starts.size(), " spawns ", m.enemy_spawns.size(), " waves ", m.wave_spawns.size(), " objectives ", m.objective_points.size(), " cover ", m.cover_points.size(), " doors ", m.doors.size(), " rooms ", m.rooms.size())
	for i in 4: await get_tree().physics_frame
	var a := m.player_starts[0].global_position; var b := m.enemy_spawns[-1].global_position
	var path := NavigationServer3D.map_get_path(m.get_world_3d().navigation_map, a, b, true); print("path points ", path.size(), " miss ", path[-1].distance_to(b) if path.size() else INF)
	if DisplayServer.get_name() == "headless": return
	var c := Camera3D.new(); add_child(c); c.fov = 65; c.current = true
	for k in m.camera_marks:
		c.global_transform = k.global_transform; for i in 25: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://../docs/qa/tmp/%s_%s.png" % [id, k.name])
