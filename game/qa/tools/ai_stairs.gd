extends "res://qa/tools/ai_lab.gd"
## Real steps (0.17 x 0.28) up to a landing, with and without a ramp collider: can opponents walk them both ways?
func run() -> void:
	rng.seed = 1; Enemy.body_script = load("res://qa/tools/ai_body_stub.gd")
	map = MapRoot.new(); map.map_id = &"stairs"; var geo := Node3D.new(); geo.name = "Geometry"; map.add_child(geo)
	_box(geo, Vector3(0, -0.1, 0), Vector3(16, 0.2, 4)); _box(geo, Vector3(9.4, 1.5, 0), Vector3(6, 0.2, 4))
	for i in 10: _box(geo, Vector3(3.6 + i * 0.28 + 0.14, (i + 1) * 0.17 * 0.5 - 0.05, 0), Vector3(0.28, (i + 1) * 0.17 + 0.1, 1.4))
	var r := RoomVolume.new(); r.room_id = &"r"; r.size = Vector3(30, 8, 10); r.position = Vector3(4, 3, 0); map.add_child(r); map.rooms.append(r)
	for p: Vector3 in [Vector3(-6, 0, 0), Vector3(10, 1.6, 0)]:
		var s := EnemySpawn.new(); s.position = p; map.add_child(s); map.enemy_spawns.append(s)
	var nav := NavigationRegion3D.new(); map.add_child(nav); map.nav_region = nav; add_child(map); await get_tree().physics_frame; await get_tree().physics_frame
	var nm := NavigationMesh.new(); nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; nm.geometry_collision_mask = Layers.WORLD; nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN; nm.geometry_source_group_name = &"nav_source"; geo.add_to_group(&"nav_source")
	nm.cell_size = 0.1; nm.cell_height = 0.05; nm.agent_radius = 0.3; nm.agent_height = 1.8; nm.agent_max_climb = 0.25; nm.agent_max_slope = 40.0; nav.navigation_mesh = nm; nav.bake_navigation_mesh(false)
	nav.free(); nav = NavigationRegion3D.new(); nav.navigation_mesh = nm; map.add_child(nav); map.nav_region = nav
	note("mesh polygons ", nm.get_polygon_count())
	for i in 200:
		await get_tree().physics_frame; OS.delay_msec(4)
		if NavigationServer3D.map_get_path(map.get_world_3d().navigation_map, Vector3(-6, 0, 0), Vector3(2, 0, 0), true).size() > 1: break
	var nm_map := map.get_world_3d().navigation_map; note("iteration ", NavigationServer3D.map_get_iteration_id(nm_map), " closest ", NavigationServer3D.map_get_closest_point(nm_map, Vector3(2, 0, 0)), " path ", NavigationServer3D.map_get_path(nm_map, Vector3(-6, 0, 0), Vector3(2, 0, 0), true), " verts ", nm.get_vertices().size(), " first poly ", nm.get_polygon(0), " at ", nm.get_vertices()[0])
	Game.map = map; dir = AIDirector.new(); add_child(dir); dir.setup(map)
	var up := NavigationServer3D.map_get_path(dir.world.nav, Vector3(-6, 0, 0), Vector3(10, 1.6, 0), true); check(up.size() > 1 and up[-1].distance_to(Vector3(10, 1.6, 0)) < 0.5, "the mesh covers the stairs (%d cells, %d zones)" % [dir.world.cells.size(), dir.world.zone_pos.size()])
	for speed: float in [0.9, 1.4, 3.2]:
		for force_pace: int in [1, 2]:
			var e := add_enemy(Vector3(-2, 0, 0)); e.next_slice = 1e9; e.pace = force_pace; var tops := 0.0; var jerk := 0.0; var last := e.global_position.y; var t := []
			for goal: Vector3 in [Vector3(10, 1.6, 0), Vector3(-2, 0, 0)]:
				var t0 := dir.now; e.nav.go(goal, speed)
				while e.nav.moving() and dir.now - t0 < 40.0:
					await get_tree().physics_frame; var y := e.global_position.y + (e.body as Node3D).position.y; jerk = maxf(jerk, absf(y - last)); last = y; tops = maxf(tops, e.global_position.y)
				t.append(dir.now - t0); check(e.global_position.distance_to(goal) < 0.6 and not e.nav.failed, "%.1f m/s, every %d ticks: reached %s in %.1f s" % [speed, force_pace, goal, dir.now - t0])
			note("  highest %.2f m, largest vertical jump of the figure per tick %.3f m, stuck events %d" % [tops, jerk, dir.stats.stuck]); e.queue_free(); await get_tree().physics_frame
	finish("stairs")
func _box(p: Node3D, c: Vector3, s: Vector3) -> void:
	var sb := StaticBody3D.new(); sb.collision_layer = Layers.WORLD; sb.collision_mask = 0; var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = s; cs.shape = b; sb.add_child(cs); sb.position = c; p.add_child(sb)
