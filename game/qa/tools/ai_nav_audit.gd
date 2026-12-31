extends "res://qa/tools/ai_lab.gd"
## First every door is walked through once in both directions, then agents tour the zones of the map together, as in a mission
## where everybody is on the move. Nobody can see the whole building in ten minutes, so the rooms are counted for all together.
## --agents=12 --minutes=10 --map= --fast=
class Tourist extends EnemyBrain:
	var tour := PackedInt32Array(); var step := 0; var way := 1; var legs := 0; var failures := 0; var wait := 0.0; var rest_pos := Vector3.ZERO; var rest_time := 0.0; var worst := 0.0; var worst_at := Vector3.ZERO; var visited := {}; var rooms := {}; var crossings := {}; var last_side := {}; var rounds := 0; var leg_start := 0.0; var told := 0.0; var worst_leg := 0.0; var struck := 0; var spots: Array = []
	func think(t: float, _dt: float) -> void:
		var p := e.global_position
		if e.nav.strikes >= 2 and e.nav.strikes > struck:
			var c := PackedStringArray()
			for i in e.get_slide_collision_count(): var o := e.get_slide_collision(i).get_collider() as Node; c.append(str(o.get_parent().name) + "/" + str(o.name) if o else "?")
			for d in e.world.doors: if d.global_position.distance_squared_to(p) < 5.0: c.append("%s %s" % [d.name, d.leaves.map(func(l: DoorLeaf) -> int: return roundi(rad_to_deg(l.angle)))])
			spots.append([p, "mode %d door %d step %d hold %s behind %s near %d next %s of %s: %s" % [e.nav.mode, e.nav.door, e.nav.door_step, e.nav._holding, e.nav._behind, e.nav.near.size(), e.nav.path[e.nav.at].snappedf(0.1) if e.nav.at < e.nav.path.size() else "-", e.nav.goal.snappedf(0.1), ", ".join(c)]])
		struck = e.nav.strikes
		if p.distance_to(rest_pos) > 0.6: rest_pos = p; rest_time = t
		elif e.nav.moving() and t - rest_time > worst: worst = t - rest_time; worst_at = p
		if e.nav.moving() and t - rest_time > 13.0 and t > told:
			told = t + 6.0; var n := e.nav; var c := ""
			for i in e.get_slide_collision_count(): c += str(e.get_slide_collision(i).get_collider()) + " of " + str(e.get_slide_collision(i).get_collider().get_parent().name) + " n " + str(e.get_slide_collision(i).get_normal().snapped(Vector3.ONE * 0.1)) + "; "
			c += " round %s rest %.2f leaves %s" % [n._round.snappedf(0.01), n._round_rest, n.leaves.map(func(o: Door) -> String: return "%s at %s z %s %s" % [o.name, o.global_position.snappedf(0.01), o.global_basis.z.snappedf(0.1), o.leaves.map(func(l: DoorLeaf) -> int: return roundi(rad_to_deg(l.angle)))])]
			print("  STANDS %.0f s at %s: mode %d door %d step %d holding %s waited %.1f strikes %d detour %.1f behind %s near %d v %.2f next %s of %s, count %s way %s openness %s, touches %s" % [t - rest_time, p.snapped(Vector3.ONE * 0.01), n.mode, n.door, n.door_step, n._holding, n._waited, n.strikes, n._detour, n._behind, n.near.size(), e.flat_speed(), n.path[n.at].snapped(Vector3.ONE * 0.01) if n.at < n.path.size() else "-", n.goal, e.world.door_count[n.door] if n.door >= 0 else -1, e.world.door_way[n.door] if n.door >= 0 else 0.0, e.world.door_openness(n.door) if n.door >= 0 else -1.0, c])
		var z := e.world.zone_at(p); visited[z] = true; rooms[e.world.zone_room[z]] = true
		for d in e.world.doors.size():                 # which way each door was walked through
			var off := p - e.world.door_pos[d]
			if off.length_squared() > 2.2: continue
			var s := signf(off.dot(e.world.door_normal[d]))
			if last_side.has(d) and last_side[d][0] != s and t - last_side[d][1] < 6.0: crossings[Vector2i(d, int(s))] = int(crossings.get(Vector2i(d, int(s)), 0)) + 1
			last_side[d] = [s, t]
		if e.nav.moving(): return
		if wait > 0.0:
			if t >= wait: wait = 0.0; _next(t)
			return
		if e.nav.failed: failures += 1
		legs += 1; worst_leg = maxf(worst_leg, t - leg_start); wait = t + e.rng.randf_range(0.1, 0.8); rest_time = t
	func _next(t: float) -> void:
		step += way
		if step < 0 or step >= tour.size(): way = -way; step += way * 2; rounds += 1
		leg_start = t; e.nav.go(e.world.zone_pos[tour[step]], e.rng.randf_range(1.1, 2.8), e.rng.randf() < 0.4); rest_time = t
	func urgency() -> int: return 1
func run() -> void:
	await open(QA.args.get("map", "training"), float(QA.args.get("fast", "10")))
	await _drill()
	var n := int(QA.args.get("agents", "12")); var minutes := float(QA.args.get("minutes", "10")); var list: Array[Enemy] = []; var w := dir.world
	for i in n:
		var z := (i * 7) % w.zone_pos.size(); var e := add_enemy(w.random_point_near(w.zone_pos[z], 1.5, rng)); var b := Tourist.new(e); e.brain = b; list.append(e)
		for k in w.zone_pos.size(): b.tour.append((k * 5 + i * 3) % w.zone_pos.size()) if w.zone_pos.size() % 5 else b.tour.append((k * 7 + i * 3) % w.zone_pos.size())
	var modes := {}; var trace := QA.args.has("trace"); var real := Time.get_ticks_msec(); var end := dir.now + minutes * 60.0; var out := 0
	while dir.now < end:
		await get_tree().physics_frame
		if trace and Engine.get_physics_frames() % 24 == 0:
			for e in list:
				var k := "pause"
				if e.nav.mode == Navigator.Mode.DOOR: k = "door %d %s" % [e.nav.door_step, "in" if e.nav._holding else "queue"]
				elif e.nav.moving(): k = "walk" if e.flat_speed() > 0.4 else ("behind" if e.nav._behind else "walk slow")
				if e.nav._detour > 0.0: k = "detour"
				modes[k] = int(modes.get(k, 0)) + 1
			if dir.now > 20.0 and dir.now < 60.0 and Engine.get_physics_frames() % 240 == 0:
				var q := list[int(QA.args.trace)]; note("  %.1f %s at %s v %.2f mode %d door %d step %d in %s open %.2f count %s strikes %d look %s" % [dir.now, q.name, q.global_position.snapped(Vector3.ONE * 0.01), q.flat_speed(), q.nav.mode, q.nav.door, q.nav.door_step, q.nav._holding, w.door_openness(q.nav.door) if q.nav.door >= 0 else -1.0, w.door_count, q.nav.strikes, q.nav.near.size()])
		if Engine.get_physics_frames() % 480 == 0:
			if dir.now > end - minutes * 30.0:                  # a large building takes longer to see: at least half the time, then until every zone was entered
				var seen_all := {}
				for e in list: seen_all.merge((e.brain as Tourist).visited)
				if seen_all.size() >= w.zone_pos.size(): break
			for e in list:
				if not w.walkable(e.global_position, 0.6): out += 1; note("  off the mesh ", e.name, e.global_position)
			for d in map.doors:                         # doors get closed again, so every crossing needs them
				if rng.randf() < 0.3 and d.is_open() and w.door_count[w.doors.find(d)] == 0: d.request_close(null)
	var legs := 0; var fails := 0; var worst := 0.0; var worst_leg := 0.0; var all_seen := 0; var rounds := 0; var relocs := 0; var been := {}; var zones := {}; var doors := {}; var room_total := {}
	for r in w.zone_room: room_total[r] = true
	for e in list:
		var b := e.brain as Tourist; legs += b.legs; fails += b.failures; worst_leg = maxf(worst_leg, b.worst_leg); rounds += b.rounds; relocs += e.nav.relocations
		if b.worst > worst: worst = b.worst
		been.merge(b.rooms); zones.merge(b.visited)
		for k: Vector2i in b.crossings: doors[k] = int(doors.get(k, 0)) + int(b.crossings[k])
		all_seen += int(b.visited.size() >= w.zone_pos.size())
		if b.worst > 8.0: note("  ", e.name, " stood ", snappedf(b.worst, 0.1), " s at ", b.worst_at, " doorstep ", e.nav.door, "/", e.nav.door_step)
	var places: Array = []
	for e in list:
		for sp: Array in (e.brain as Tourist).spots:
			var hit := false
			for q: Array in places:
				if (q[0] as Vector3).distance_to(sp[0]) < 0.9: q[1] += 1; hit = true; break
			if not hit: places.append([sp[0], 1, sp[1]])
	places.sort_custom(func(a: Array, c: Array) -> bool: return a[1] > c[1])
	for q: Array in places.slice(0, 24): note("  caught %dx at %s, first: %s" % [q[1], q[0].snappedf(0.1), q[2]])
	note("legs %d, failed %d, longest standstill while walking %.1f s, longest leg %.0f s, agents that saw every zone %d/%d, tour turns %d, off mesh %d, relocations %d, stuck events %d" % [legs, fails, worst, worst_leg, all_seen, n, rounds, out, relocs, dir.stats.stuck])
	if trace: note(modes)
	note("simulated %.0f s in %.0f s; move %.1f us per tick, think %.1f us per tick, worst %d us" % [dir.now, (Time.get_ticks_msec() - real) / 1000.0, float(dir.stats.move_us) / dir.stats.ticks, float(dir.stats.think_us) / dir.stats.ticks, dir.stats.worst_us])
	check(fails == 0, "no failed way in %d legs" % legs); check(worst < 12.0, "nobody is held up for long (longest standstill on the way %.1f s)" % worst)
	check(been.size() == room_total.size() and zones.size() >= w.zone_pos.size(), "together they entered %d of %d rooms and %d of %d zones" % [been.size(), room_total.size(), zones.size(), w.zone_pos.size()])
	check(dir.stats.stuck < legs * 0.05, "caught on something %d times in %d legs" % [dir.stats.stuck, legs]); check(relocs == 0, "nobody had to be moved")
	finish("nav")
## Every door, alone, from both sides: walks up, opens, passes, arrives.
func _drill() -> void:
	var w := dir.world; var jobs: Array = []; var bad := PackedStringArray(); var slowest := 0.0
	for d in w.doors.size():
		for s: float in [1.0, -1.0]:
			var a := w.door_pos[d] + w.door_normal[d] * 1.7 * s; var b := w.door_pos[d] - w.door_normal[d] * 1.7 * s
			for side: float in [0.0, 0.5, -0.5]:                    # furniture may stand right in front
				var q := a + w.door_normal[d].cross(Vector3.UP) * side
				if w.walkable(q, 0.3): a = q; break
			var end := w.snap(b); var deep := -(end - w.door_pos[d]).dot(w.door_normal[d]) * s                    # a cubicle has only a step of room behind its door
			if deep < 0.1: note("  door %d %s side %+.0f: no floor behind it" % [d, w.door_pos[d].snappedf(0.1), s]); continue
			jobs.append([d, s, w.snap(a), end, clampf(deep - 0.40, 0.02, 0.45)])
	while not jobs.is_empty():
		var now: Array = []; var used := {}
		for j: Array in jobs:                                       # one person per door at a time, six at once
			if now.size() < 6 and not used.has(j[0]): used[j[0]] = true; now.append(j)
		for j: Array in now:
			jobs.erase(j); w.doors[j[0]].request_close(null)
		await sim(2.2); var t0 := dir.now; var people: Array[Enemy] = []; var passed := {}
		for j: Array in now:
			var e := add_enemy(j[2]); e.brain = Walker.new(e); people.append(e); e.nav.go(j[3], 1.3, now.find(j) % 2 == 0)
		while dir.now - t0 < 16.0 and passed.size() < now.size():
			await get_tree().physics_frame
			for i in now.size():
				var j: Array = now[i]; var off := people[i].global_position - w.door_pos[j[0]]
				if not passed.has(i) and off.dot(w.door_normal[j[0]]) * float(j[1]) < -float(j[4]) and off.length() < 2.4: passed[i] = true; slowest = maxf(slowest, dir.now - t0)
		for i in now.size():
			if not passed.has(i): bad.append("%d %s side %+.0f: ends at %s, failed %s, step %d, strikes %d" % [now[i][0], w.door_pos[now[i][0]].snappedf(0.1), now[i][1], people[i].global_position.snappedf(0.1), people[i].nav.failed, people[i].nav.door_step, people[i].nav.strikes])
			people[i].queue_free()
		await sim(0.1)
	for t in bad: note("  door ", t)
	check(bad.is_empty(), "every door walked through from both sides, one person each (%d ways, slowest %.1f s)" % [w.doors.size() * 2, slowest])
	for k: String in dir.stats: dir.stats[k] = 0
	for d in w.doors: d.request_close(null)
	await sim(2.0)
class Walker extends EnemyBrain:
	func think(_t: float, _dt: float) -> void: pass
	func urgency() -> int: return 1
