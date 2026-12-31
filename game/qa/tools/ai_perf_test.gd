extends "res://qa/tools/ai_lab.gd"
## Cost of the opponents in real time: calm, searching, fighting. --n=12 --map=residence --body=real --ai-spikes
## Budget for twelve in combat: 2 ms per frame at 60 frames per second on average, no single frame above 6 ms.
## Run it alone (tools/gd perf -- -s res://qa/tool_runner.gd -- --qa=tool --tool=res://qa/tools/ai_perf_test.gd ...): other
## programs interrupt this one for up to 100 ms when the machine is busy, and that looks like a spike.
func run() -> void:
	await open(QA.args.get("map", "training"), 1.0); var n := int(QA.args.get("n", "12")); var home := map.enemy_spawns[0].global_position if QA.args.get("map", "training") != "training" else Vector3(2, 0, -7.5)
	if QA.args.get("map", "") == "residence": home = Vector3(9.5, 0, 18.5)
	await _entrances(home)
	add_player(home); player.light_level = 0.0; player.immortal = true; var spots := map.enemy_spawns.duplicate(); spots.append_array(map.wave_spawns); spots.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(home) < b.global_position.distance_to(home))
	for i in n:
		var s: EnemySpawn = spots[(i * 2 + 1) % spots.size()]; add_enemy(s.global_position, s.global_rotation.y, &"veteran", Personality.IDS[i % 6])
	await sim(2.0); await _measure("calm", 6.0)
	for e in dir.enemies: e.assault(home)
	await sim(1.0); await _measure("searching", 10.0); await _parts()
	player.light_level = 0.8; Events.noise.emit(player.global_position, 70.0, &"shot", player); await sim(2.0); await _measure("fighting", 14.0); await _parts()
	finish("perf")
## What it costs when somebody enters during a survival wave: with a new body and with one from the pool.
func _entrances(at: Vector3) -> void:
	if QA.args.get("body", "stub") != "real": return
	Enemy.body_script = null; var out := ""
	for pass_i in 3:
		if pass_i < 2: EnemyBody.drain()
		var ms := PackedFloat32Array(); var list: Array[Enemy] = []
		for i in 6:
			await get_tree().process_frame; var t := Time.get_ticks_usec(); list.append(add_enemy(at + Vector3(i % 3, 0, i / 3), 0.0, &"veteran", Personality.IDS[i])); ms.append((Time.get_ticks_usec() - t) / 1000.0)
		for e in list: e.queue_free()
		await sim(0.2); out += "%s %s ms;  " % [["very first", "new body", "from the pool"][pass_i], Array(ms).map(func(x: float) -> float: return snappedf(x, 0.1))]
	note("one opponent enters: ", out)
## Time of the single parts, called directly. Medians, because other programs interrupt this one all the time.
func _parts() -> void:
	var all := {}
	for pass_i in 30:
		await get_tree().physics_frame; dir.enabled = false
		for e in dir.enemies:
			if not e.alive: continue
			var fwd := -e.global_basis.z; var t := Time.get_ticks_usec(); var w := e.nav.tick(0.008); t = _add(all, "nav", t); e.gun.tick(0.008, dir.now); t = _add(all, "gun", t); e._face(0.008, w, fwd); t = _add(all, "face", t)
			var v := e.velocity; e.velocity = Vector3(v.x, -0.6, v.z); e.move_and_slide(); t = _add(all, "slide", t); e.senses.look(dir.now + 0.01); t = _add(all, "look", t); e.senses.look_for_evidence(); e.senses.look_for_beam(dir.now, 0.1); t = _add(all, "evidence", t); e.brain.mind_upkeep(dir.now, 0.1); t = _add(all, "belief", t); e.brain.think(dir.now, 0.1); t = _add(all, "think", t)
			e.drive_body(0.008); t = _add(all, "drive", t)
		dir.enabled = true
	var s := "parts, median us per call:"
	for k: String in all:
		var v: PackedInt32Array = all[k]; v.sort(); s += "  %s %d" % [k, v[v.size() / 2]]
	note(s)
func _add(all: Dictionary, k: String, t: int) -> int:
	var now := Time.get_ticks_usec(); var v: PackedInt32Array = all.get(k, PackedInt32Array()); v.append(now - t); all[k] = v; return Time.get_ticks_usec()
func _measure(what: String, seconds: float) -> void:
	for k: String in dir.stats: dir.stats[k] = 0
	var t0 := dir.now; var per_frame := PackedFloat32Array(); var before := 0; var move := PackedFloat32Array(); var mb := 0; var bodies := 0.0; var worst_at := 0.0
	while dir.now - t0 < seconds:
		await get_tree().process_frame; var figures := 0
		for e in dir.enemies:
			if e.body is EnemyBody and (e.body as EnemyBody)._clock == 0.0: figures += (e.body as EnemyBody).cost_usec
		var all: int = dir.stats.total_us + dir.stats.body_us; var ms := (all - before + figures) / 1000.0; before = all; bodies += figures / 1000.0
		if per_frame.is_empty() or ms > worst_at: worst_at = ms
		per_frame.append(ms); move.append((dir.stats.move_us - mb) / 1000.0); mb = dir.stats.move_us
	per_frame.sort(); move.sort(); var n := per_frame.size(); var states := {}; var mean := 0.0
	for x in per_frame: mean += x / n
	for e in dir.enemies: states[e.state] = int(states.get(e.state, 0)) + 1
	note("%-10s %d opponents, per frame: mean %.2f ms (skeletons %.2f), median %.2f, 95th percentile %.2f, 99th %.2f, worst %.2f; %d frames, late slices %d; %s" % [what, dir.enemies.size(), mean, bodies / n, per_frame[n / 2], per_frame[int(n * 0.95)], per_frame[int(n * 0.99)], per_frame[-1], n, dir.stats.late, states])
	check(mean < 2.0, "%s: 2 ms on average" % what); check(per_frame[int(n * 0.995)] < 6.0, "%s: no frame above 6 ms (199 of 200)" % what)
