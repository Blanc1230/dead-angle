extends Node
## Cost of the engine calls the opponent code depends on, on this machine.
func run() -> void:
	var m: MapRoot = (load("res://maps/training/training.scn") as PackedScene).instantiate(); add_child(m)
	for i in 6: await get_tree().physics_frame
	var nav := m.get_world_3d().navigation_map; var space := m.get_world_3d().direct_space_state
	var pts := PackedVector3Array(); for s in m.enemy_spawns: pts.append(s.global_position)
	var q := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ONE, Layers.SIGHT); var n := 5000
	var t := Time.get_ticks_usec()
	for i in n: q.from = pts[i % pts.size()] + Vector3.UP * 1.5; q.to = pts[(i * 7 + 3) % pts.size()] + Vector3.UP * 1.2; space.intersect_ray(q)
	print("ray us ", float(Time.get_ticks_usec() - t) / n); n = 2000
	t = Time.get_ticks_usec()
	for i in n: NavigationServer3D.map_get_path(nav, pts[i % pts.size()], pts[(i * 7 + 3) % pts.size()], true)
	print("map_get_path us ", float(Time.get_ticks_usec() - t) / n)
	var pa := NavigationPathQueryParameters3D.new(); var re := NavigationPathQueryResult3D.new(); pa.map = nav
	t = Time.get_ticks_usec()
	for i in n: pa.start_position = pts[i % pts.size()]; pa.target_position = pts[(i * 7 + 3) % pts.size()]; NavigationServer3D.query_path(pa, re)
	print("query_path us ", float(Time.get_ticks_usec() - t) / n)
	t = Time.get_ticks_usec()
	for i in n: NavigationServer3D.map_get_closest_point(nav, pts[i % pts.size()] + Vector3(0.2, 0, 0.3))
	print("closest us ", float(Time.get_ticks_usec() - t) / n)
	var bodies: Array[CharacterBody3D] = []
	for i in 22:
		var b := CharacterBody3D.new(); b.collision_layer = Layers.ENEMY; b.collision_mask = Layers.SOLID; var cs := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.28; c.height = 1.75; cs.shape = c; cs.position.y = 0.9; b.add_child(cs); add_child(b); b.global_position = pts[i % pts.size()]; b.velocity = Vector3(1.2, -0.5, 0.3); bodies.append(b)
	for pass_i in 3:
		await get_tree().physics_frame
		t = Time.get_ticks_usec()
		for b in bodies: b.velocity = Vector3(1.2 if pass_i % 2 else -1.2, -0.5, 0.3); b.move_and_slide()
		print("move_and_slide us each ", (Time.get_ticks_usec() - t) / 22.0)
	t = Time.get_ticks_usec()
	for k in 10:
		for b in bodies: b.global_position += Vector3(0.001, 0, 0)
	print("set position us ", (Time.get_ticks_usec() - t) / 220.0)
	print("nav polys ", m.nav_region.navigation_mesh.get_polygon_count(), " verts ", m.nav_region.navigation_mesh.get_vertices().size())
	print("ticks/s ", Engine.physics_ticks_per_second, " class exists Player: ", ProjectSettings.get_global_class_list().any(func(d: Dictionary) -> bool: return d["class"] == &"Player"))
