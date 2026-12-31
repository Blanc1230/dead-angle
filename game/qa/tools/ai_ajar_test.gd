extends "res://qa/tools/ai_lab.gd"
## Doors that somebody left half open: one person walks through each door from each side while the leaf stands towards him. Written by an
## independent reviewer who found that everybody was stopped between 40 and 57 degrees. Fails when more than 3 in 100 do not get through.
## tools/gd headless -t 58 -- --fixed-fps 60 -s res://qa/tool_runner.gd -- --qa=tool --tool=res://qa/tools/ai_ajar_test.gd --map=residence --angles=45,55
class Walker extends EnemyBrain:
	func think(_t: float, _dt: float) -> void: pass
	func urgency() -> int: return 1
func run() -> void:
	await open(QA.args.get("map", "ward17"), float(QA.args.get("fast", "10"))); var w := dir.world; var said := [0]; Events.enemy_said.connect(func(_e: Node, k: StringName) -> void: said[0] += int(k == &"AI_LOCKED_1"))
	var care: bool = QA.args.get("care", "0") == "1"; var until := Time.get_ticks_msec() + int(QA.number("budget", 44.0) * 1000.0)
	for text: String in QA.args.get("angles", "0,50").split(","):
		var a := deg_to_rad(text.to_float()); var jobs: Array = []; var passed := 0; var slow: Array = []; var lost: Array = []; var times: Array[float] = []; said[0] = 0
		for d in w.doors.size():
			for s: float in [1.0, -1.0]:
				var from := w.door_pos[d] + w.door_normal[d] * 1.9 * s; var end := w.snap(w.door_pos[d] - w.door_normal[d] * 1.9 * s); var deep := -(end - w.door_pos[d]).dot(w.door_normal[d]) * s
				if not w.walkable(from, 0.3) or deep < 0.8 or w.doors[d].locked: continue
				var lim := w.doors[d].leaves[0].limit_back if s > 0.0 else w.doors[d].leaves[0].limit_front
				if lim < a: continue                         # this leaf cannot stand towards that side
				jobs.append([d, s, w.snap(from), end])
		var total := 0
		while not jobs.is_empty() and Time.get_ticks_msec() < until:
			var now: Array = []; var used := {}
			for j: Array in jobs:
				if now.size() < 10 and not used.has(j[0]): used[j[0]] = true; now.append(j)
			for j: Array in now: jobs.erase(j)
			for d in w.doors:
				for l in d.leaves: l.angle = 0.0; l.goal = 0.0; l.velocity = 0.0; l.phase = DoorLeaf.REST; l.rotation.y = 0.0
				d._refresh()
			for d in w.doors.size(): w.door_blocked_until[d] = -1.0; w.door_count[d] = 0
			for j: Array in now:
				var d := w.doors[j[0]]
				for l in d.leaves: l.angle = -float(j[1]) * a; l.goal = l.angle; l.rotation.y = l.hand * l.angle
				d._announced = a > 0.02; d._refresh()
			await sim(0.1); var t0 := dir.now; var people: Array[Enemy] = []; var done := {}
			for j: Array in now: var e := add_enemy(j[2], yaw_to(j[2], j[3])); e.brain = Walker.new(e); people.append(e); e.nav.go(j[3], 1.3, care)
			while dir.now - t0 < 20.0 and done.size() < now.size():
				await get_tree().physics_frame
				for i in now.size():
					var off := people[i].global_position - w.door_pos[now[i][0]]
					if not done.has(i) and off.dot(w.door_normal[now[i][0]]) * float(now[i][1]) < -0.5 and off.length() < 2.6: done[i] = dir.now - t0
			for i in now.size():
				total += 1; var j: Array = now[i]; var d := w.doors[j[0]]
				if done.has(i):
					passed += 1; times.append(done[i])
					if done[i] > 7.0: slow.append("%s %.1f s" % [d.name, done[i]])
				else: lost.append("%s %s %s side %+.0f: at %s, moving %s failed %s, leaf %s" % [d.name, d.style, d.swing, j[1], people[i].global_position.snappedf(0.1), people[i].nav.moving(), people[i].nav.failed, d.leaves.map(func(l: DoorLeaf) -> int: return roundi(rad_to_deg(l.angle)))])
				people[i].queue_free()
			await sim(0.05)
		var m := 0.0; for x in times: m += x
		note("ANGLE %s: %d of %d got through within 20 s, mean %.1f s, slower than 7 s: %d, 'Locked' said %d times, not started %d" % [text, passed, total, m / maxi(times.size(), 1), slow.size(), said[0], jobs.size()])
		if passed < total * 0.97: set_meta(&"exit_code", 1)
		for l in lost.slice(0, 12): note("   not through: ", l)
		note("   slow: ", ", ".join(slow.slice(0, 14)))
	Game.player = null; Game.map = null
