extends "res://qa/tools/player_common.gd"
## Random movement around one place of a map until the body is inside something. --map= --at=x,y,z --reach=1.6 --runs=250 --seed=1
func what(at: Vector3, r := 0.28) -> Array[String]:
	var q := PhysicsShapeQueryParameters3D.new(); var c := CylinderShape3D.new(); c.radius = r; c.height = 0.85; q.shape = c; q.exclude = [p.get_rid()]; q.collision_mask = Layers.SOLID
	q.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * (0.34 + 0.02 + 0.425)); var out: Array[String] = []
	for h in p.get_world_3d().direct_space_state.intersect_shape(q, 4): out.append(str((h.collider as Node).get_path()).get_slice("/", 6) + "/" + str((h.collider as Node).name))
	return out
func run() -> void:
	var m := await load_map(QA.arg("map", "level38")); var a := QA.arg("at", "17,4.25,11.8").split_floats(","); var c := Vector3(a[0], a[1], a[2]); var reach := QA.number("reach", 1.6); var rng := RandomNumberGenerator.new(); rng.seed = int(QA.number("seed", 1))
	var nav := m.get_world_3d().navigation_map; await spawn(NavigationServer3D.map_get_closest_point(nav, c)); await ticks(20); Game.state = Game.State.PLAYING; var found := {}; var pinned := {}; var runs := int(QA.number("runs", 250))
	for k in runs:
		var s := NavigationServer3D.map_get_closest_point(nav, c + Vector3(rng.randf_range(-reach, reach), 0, rng.randf_range(-reach, reach))); place(s + Vector3.UP * 0.01, rng.randf() * TAU); d.still(); await ticks(3)
		if not what(p.global_position).is_empty(): continue
		var log_ := []
		for step in 5:
			var to := (c + Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.6, 0.6)) - p.global_position); p.set_look(atan2(-to.x, -to.z) + rng.randf_range(-0.5, 0.5), 0.0)
			d.cmd.move = Vector2(rng.randf_range(-0.6, 0.6), 1.0) if rng.randf() < 0.8 else Vector2(rng.randf_range(-1, 1), -1); d.cmd.crouch = rng.randf() < 0.25; d.cmd.sprint = rng.randf() < 0.25; var v := rng.randf() < 0.6
			if v: d.press("vault")
			log_.append("%s v%s" % [p.global_position.snappedf(0.01), v]); await ticks(rng.randi_range(15, 70))
			var w := what(p.global_position)
			if not w.is_empty() and not p.is_vaulting():
				var at := p.global_position; var key := str(w); var free := false
				for t in 8: d.cmd.crouch = false; d.cmd.move = Vector2.from_angle(TAU * t / 8.0); await ticks(30); free = free or (p.global_position - at).length() > 0.5
				if not found.has(key): found[key] = 0; print("INSIDE %s at %s, free again %s, way: %s, refusal %s" % [w, at, free, log_, (p.get(&"motor") as Object).get(&"vault").refusal if p.get(&"motor") else "?"])
				found[key] += 1
				if not free: pinned[key] = pinned.get(key, 0) + 1
				break
		d.still()
	print("RESULT runs=%d inside=%s never free=%s" % [runs, found, pinned])
