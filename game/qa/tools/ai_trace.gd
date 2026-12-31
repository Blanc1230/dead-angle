extends "res://qa/tools/ai_lab.gd"
## One person walks from --from=x,y,z to --to=x,y,z (and back): every quarter of a second while he makes no headway. --map=
class Walker extends EnemyBrain:
	func think(_t: float, _dt: float) -> void: pass
	func urgency() -> int: return 1
func _point(k: String, d: Vector3) -> Vector3:
	var a := str(QA.args.get(k, "")).split_floats(","); return Vector3(a[0], a[1], a[2]) if a.size() == 3 else d
func run() -> void:
	await open(QA.args.get("map", "residence"), 4.0); var a := _point("from", Vector3(20.5, 0, 9.5)); var b := _point("to", Vector3(20.5, 3.4, 9.5))
	var e := add_enemy(dir.world.snap(a)); e.brain = Walker.new(e); e.next_slice = 1e9
	for goal: Vector3 in [b, a]:
		var ok := e.nav.go(goal, 1.8); var t0 := dir.now; note("way to %s: %s, points %s steep %s doors %s" % [goal, ok, Array(e.nav.path).map(func(p: Vector3) -> String: return str(p.snappedf(0.01))), e.nav._steep, e.nav._doors]); var last := e.global_position
		while e.nav.moving() and dir.now - t0 < 40.0:
			await sim(0.25); var p := e.global_position
			if p.distance_to(last) < 0.09:
				var c := ""
				for i in e.get_slide_collision_count(): c += "%s n %s; " % [(e.get_slide_collision(i).get_collider() as Node).name, e.get_slide_collision(i).get_normal().snappedf(0.01)]
				note("  %.2f at %s v %.2f mode %d door %d/%d at %d next %s strikes %d detour %.1f grounded %s %s" % [dir.now - t0, p.snappedf(0.01), e.flat_speed(), e.nav.mode, e.nav.door, e.nav.door_step, e.nav.at, e.nav.path[e.nav.at].snappedf(0.01) if e.nav.at < e.nav.path.size() else Vector3.ZERO, e.nav.strikes, e.nav._detour, e._grounded, c])
			last = p
		note("  arrived %s after %.1f s, stuck %d" % [e.global_position.snappedf(0.01), dir.now - t0, dir.stats.stuck])
	finish("trace")
