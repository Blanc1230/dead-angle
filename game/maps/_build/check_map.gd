extends Node
## Cheap automatic checks of an assembled map. tools/gd tool res://maps/_build/check_map.gd --map=residence
## Holes (rays that escape a room), unreachable rooms and markers, doors that do not fit, floating or sunk props, missing contract parts.
var bad := 0
func fail(t: String) -> void: bad += 1; print("CHECK FAIL ", t)
func run() -> void:
	var id := "residence"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--map="): id = a.get_slice("=", 1)
	var file := id; for a in OS.get_cmdline_user_args(): if a.begins_with("--as="): file = a.get_slice("=", 1)
	var m := (load("res://maps/%s/%s.scn" % [id, file]) as PackedScene).instantiate() as MapRoot; add_child(m)
	for i in 1200: if i < 12 or NavigationServer3D.map_get_iteration_id(m.get_world_3d().navigation_map) < 2: await get_tree().physics_frame        # paths normally exist after four frames, on a busy Mac much later
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../build/world/%s/map.json" % id))); var space := m.get_world_3d().direct_space_state; var nav := m.get_world_3d().navigation_map
	# contract
	var info: MapInfo = Game.maps.get(StringName(id)); var most := info.enemies_max if info else 12
	for q: Array in [["player_starts", 4], ["enemy_spawns", most * 3], ["objective_points", 6], ["extraction_points", 2], ["wave_spawns", 8], ["cover_points", 40 if most > 6 else 28], ["camera_marks", 8]]: if (m.get(q[0]) as Array).size() < q[1]: fail("%s has %d, needs %d" % [q[0], (m.get(q[0]) as Array).size(), q[1]])
	# navigation: everything must reach the first start
	var home := NavigationServer3D.map_get_closest_point(nav, m.player_starts[0].global_position) if m.player_starts else Vector3.ZERO; var seen := {}
	var reach := func(p: Vector3, what: String, tol := 0.45) -> void:
		var c := NavigationServer3D.map_get_closest_point(nav, p); var flat := Vector2(c.x - p.x, c.z - p.z).length()
		if flat > tol or absf(c.y - p.y) > 1.3: fail("%s at %s is %.2f m off the navigation mesh" % [what, p, c.distance_to(p)]); return
		var path := NavigationServer3D.map_get_path(nav, home, c, true); if path.is_empty() or path[-1].distance_to(c) > 0.4: fail("%s at %s cannot be reached" % [what, p])
	for s in m.enemy_spawns:            # who sits is inside the furniture: 0.3 m behind the front edge of the seat, plus the margin of the mesh
		reach.call(s.global_position, "spawn " + s.room_id, 0.75 if s.posture == &"sit" else 0.45)
		var q := PhysicsRayQueryParameters3D.create(s.global_position + Vector3.UP * 1.0, s.global_position + Vector3.DOWN * 0.3, Layers.WORLD | Layers.ENEMY); var h := space.intersect_ray(q); var seat: float = h.position.y - s.global_position.y if h else 0.0
		if s.posture == &"sit" and (seat < 0.36 or seat > 0.56): fail("spawn %s at %s sits, but the seat is %.2f m high" % [s.room_id, s.global_position, seat])
		if s.posture == &"lean" and space.intersect_ray(PhysicsRayQueryParameters3D.create(s.global_position + Vector3.UP * 1.2, s.global_position + Vector3.UP * 1.2 + s.global_basis.z * 0.42, Layers.WORLD)).is_empty(): fail("spawn %s at %s leans on nothing" % [s.room_id, s.global_position])
	for s in m.wave_spawns: reach.call(s.global_position, "wave " + s.room_id)
	for s in m.player_starts:           # a whole person must fit here: a start inside a prop traps the player for the entire mission
		reach.call(s.global_position, "start", 0.12)
		var fit := PhysicsShapeQueryParameters3D.new(); var body := CylinderShape3D.new(); body.radius = 0.36; body.height = 1.66; fit.shape = body; fit.collision_mask = Layers.WORLD | Layers.GLASS | Layers.PROP | Layers.DOOR
		fit.transform = Transform3D(Basis.IDENTITY, s.global_position + Vector3.UP * 0.95); var by := space.intersect_shape(fit, 2)
		if not by.is_empty(): fail("a person does not fit at the start %s: %s" % [s.global_position, by.map(func(h: Dictionary) -> String: return str(m.get_path_to(h.collider)))])
	for s in m.extraction_points: reach.call(s.global_position, "exit")
	for s in m.objective_points: reach.call(s.global_position, "objective", 1.1)
	for s in m.cover_points: reach.call(s.global_position, "cover", 0.6)
	for s in m.enemy_spawns: for k in s.patrol: reach.call(k.global_position, "patrol of " + s.room_id)
	for d in m.doors: reach.call(d.global_position, "door " + str(d.get_meta(&"rooms", "")), 0.6)
	# rooms: a fan of rays from eye height must stay inside the building
	for r in m.rooms:
		if r.exterior: continue
		var c := Vector3.INF        # the middle of a stairwell is a hole, so its ends are tried as well
		for u: Vector2 in [Vector2.ZERO, Vector2(0, -0.4), Vector2(0, 0.4), Vector2(-0.4, 0), Vector2(0.4, 0)]: if not c.is_finite() or not r.contains(c + Vector3.UP * 0.3): c = NavigationServer3D.map_get_closest_point(nav, r.global_position + Vector3(u.x * r.size.x, -r.size.y * 0.5 + 0.2, u.y * r.size.z))
		if not r.contains(c + Vector3.UP * 0.3): fail("room %s has no walkable floor" % r.room_id); continue
		seen[r.room_id] = true; var o := c + Vector3.UP * 1.4; var out := 0
		for i in 400:
			var y := 1.0 - 2.0 * (i + 0.5) / 400.0; var a := i * 2.39996; var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)); var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 90.0, Layers.WORLD | Layers.GLASS | Layers.DOOR | Layers.PROP))
			if h.is_empty(): out += 1
		if out > 0: print("CHECK note room %s: %d of 400 rays reach the open" % [r.room_id, out]); if out > 24: fail("room %s is not closed" % r.room_id)
	# doors: the wall around the opening must be there, the opening itself must be free
	var touches := func(p: Vector3) -> bool: var q := PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); b.size = Vector3(0.12, 0.05, 0.12); q.shape = b; q.transform.origin = p; q.collision_mask = Layers.WORLD; return not space.intersect_shape(q, 1).is_empty()
	for d in m.doors:
		var w: float = d.get(&"leaf_width"); var hgt: float = d.get(&"leaf_height"); var x := d.global_basis.x
		for s: float in [-1.0, 1.0]:
			var p := d.global_position + x * s * (w * 0.5 + 0.05) + Vector3.UP * 1.2; if not touches.call(p): fail("door at %s has no wall on one side" % d.global_position)
		if not touches.call(d.global_position + Vector3.UP * (hgt + 0.06)): fail("door at %s has no lintel" % d.global_position)
		var leaf: Array[RID] = []; for q: CollisionObject3D in d.find_children("*", "CollisionObject3D", true, false): leaf.append(q.get_rid())       # its own glazed leaf standing ajar is no obstacle
		for z: float in [-0.75, 0.75]:
			var sh := PhysicsShapeQueryParameters3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.28; cap.height = 1.7; sh.shape = cap; sh.collision_mask = Layers.WORLD | Layers.PROP | Layers.GLASS; sh.exclude = leaf; sh.transform = Transform3D(Basis.IDENTITY, d.global_position + d.global_basis.z * z + Vector3.UP * 0.92); if not space.intersect_shape(sh, 1).is_empty(): fail("door at %s is blocked on side %.0f by %s" % [d.global_position, signf(z), (space.intersect_shape(sh, 1)[0].collider as Node).get_path()])
	# props: floor and table objects must rest on something
	for e: Dictionary in data.entities.get("props", []):
		var p := Vector3(e.pos[0], e.pos[1], e.pos[2]); var skip := false
		for k in ["wall", "pendant", "curtain", "rail", "tv", "rug", "picture", "clock"]: if k in str(e.id): skip = true
		if skip or e.get("free", false): continue
		var id2: String = e.id if e.id is String else e.id[0]; var sc := "res://assets/models/%s/%s.tscn" % [id2, id2]; var meta := (load(sc) as PackedScene).instantiate() if ResourceLoader.exists(sc) else null; var mount := String(meta.get_meta(&"mount", "floor")) if meta else "floor"; if meta: meta.free()
		if mount == "ceiling": continue
		if mount == "wall":
			var back := Basis(Vector3.UP, deg_to_rad(e.get("yaw", 0.0))).z; if space.intersect_ray(PhysicsRayQueryParameters3D.create(p - back * 0.05 + Vector3.UP * 0.02, p + back * 0.12 + Vector3.UP * 0.02, Layers.WORLD)).is_empty(): fail("wall prop %s at %s has no wall behind it" % [e.id, p])
			continue
		var ex: Array[RID] = []
		for n in m.get_node("Props").get_children() + m.get_node("Interactive").get_children():
			if (n as Node3D).global_position.distance_to(p) < 0.004: for b in n.find_children("*", "CollisionObject3D", true, false) + ([n] if n is CollisionObject3D else []): ex.append((b as CollisionObject3D).get_rid())
		var rq := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.12, p + Vector3.DOWN * 0.6, Layers.WORLD | Layers.PROP | Layers.GLASS, ex); rq.hit_from_inside = false; var h := space.intersect_ray(rq)
		if h.is_empty(): fail("prop %s at %s rests on nothing" % [e.id, p])
		elif absf(p.y - (h.position as Vector3).y) > 0.035: fail("prop %s at %s is %.3f m %s its support" % [e.id, p, absf(p.y - h.position.y), "above" if p.y > h.position.y else "below"])
	# interpenetrating doors and light data
	var lm := m.find_children("*", "LightmapGI", true, false); if lm.is_empty() or (lm[0] as LightmapGI).light_data == null: fail("no baked light")
	print("CHECK %s rooms=%d doors=%d spawns=%d cover=%d failures=%d" % [id, seen.size(), m.doors.size(), m.enemy_spawns.size(), m.cover_points.size(), bad]); set_meta(&"exit_code", 1 if bad else 0)
