extends "res://qa/tools/ai_lab.gd"
## Every flight of steps of a real map, up and down: does the way know that it is steep, and how fast do people walk there?
func run() -> void:
	await open(QA.args.get("map", "residence"), 6.0); var w := dir.world; var tested := 0
	for z in w.zone_pos.size():
		for y in w.zone_links[z]:
			if y < z or absf(w.zone_pos[z].y - w.zone_pos[y].y) < 0.9: continue
			tested += 1; var e := add_enemy(w.zone_pos[z]); e.next_slice = 1e9; await sim(0.2)
			for goal: Vector3 in [w.zone_pos[y], w.zone_pos[z]]:
				var top := 0.0; var steps := 0; var t0 := dir.now; var ok := e.nav.go(goal, 1.8); var steep := Array(e.nav._steep).count(1); var parts := e.nav._steep.size(); var last := e.global_position; var sum := 0.0
				while e.nav.moving() and dir.now - t0 < 40.0:
					for i in 12: await get_tree().physics_frame
					var p := e.global_position; var way := Vector2(p.x - last.x, p.z - last.z).length()
					if absf(p.y - last.y) > 0.3 * way and way > 0.01: steps += 1; sum += e.flat_speed(); top = maxf(top, e.flat_speed())
					last = p
				check(ok and not e.nav.failed and (steps == 0 or sum / steps < 0.95), "%s to %s: %d steep of %d parts, mean %.2f m/s on steps (most %.2f), %.1f s, stuck %d" % [e.global_position.snappedf(0.1), goal.snappedf(0.1), steep, parts, sum / maxi(steps, 1), top, dir.now - t0, dir.stats.stuck])
			e.queue_free(); await sim(0.1)
	note("pairs of zones with a height difference: ", tested); finish("stair_speed")
