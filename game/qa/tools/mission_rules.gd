extends Node
## Checks the pure rules of the mission system without playing: population, starts, spawns, waves, scoring.
## tools/gd tool res://qa/tools/mission_rules.gd [--map=training] [--n=200]
var bad := 0
func expect(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("RULE BROKEN ", what)

func run() -> void:
	_scoring(); await _placement()
	print("RULES broken=%d" % bad); set_meta(&"exit_code", 1 if bad else 0)

func _scoring() -> void:
	var base := {success = true, reason = "complete", map = &"residence", mode = &"clearance", difficulty = &"regular", time = 200.0, shots = 30, hits = 20, headshots = 5, kills = 8, enemies_total = 8, damage_taken = 0.0, health_left = 100.0, ammo_left = 50, objectives_done = 8, objectives_total = 8, waves = 0, noise = 2, score = 0, grade = "", new_best = false}
	for c: Array in [["clean", {shots = 24}, "S"], ["loud", {noise = 30}, "B A"], ["a person", {time = 600.0, shots = 90, hits = 32, damage_taken = 60.0, noise = 12}, "B C"], ["a good person", {time = 520.0, shots = 60, hits = 30, damage_taken = 25.0, noise = 3}, "A B"], ["slow", {time = 1200.0}, "B A"], ["hurt", {damage_taken = 90.0}, "B A"], ["sloppy", {shots = 200, hits = 20, damage_taken = 110.0, time = 900.0}, "C D"], ["no shot", {mode = &"recovery", shots = 0, hits = 0, objectives_done = 2, objectives_total = 2}, "S"],
			["dead", {success = false, reason = "died", objectives_done = 4, damage_taken = 100.0}, "D"], ["aborted at once", {success = false, reason = "aborted", objectives_done = 0, shots = 0, hits = 0, time = 0.0}, "D"], ["survival", {mode = &"survival", objectives_done = 6, objectives_total = 6, damage_taken = 20.0, time = 900.0, noise = 60}, "A"], ["survival, hurt", {mode = &"survival", objectives_done = 6, objectives_total = 6, damage_taken = 110.0, time = 900.0}, "B C"],
			["training", {mode = &"training", map = &"training", objectives_done = 17, objectives_total = 17, time = 45.0}, "S A"]]:
		var r := base.duplicate(); r.merge(c[1], true); MissionScoring.evaluate(r); var rows := MissionScoring.breakdown(r); var most := 0; var sum := 0
		for p in rows: most += p.max; sum += p.points; expect(p.points >= 0 and p.points <= p.max, "%s: %s outside its range" % [c[0], p.key])
		expect(most == 1000, "%s: parts add up to %d" % [c[0], most]); expect(r.grade in (c[2] as String).split(" "), "%s: grade %s" % [c[0], r.grade]); expect(r.score == sum, "%s: score %d is not the sum %d at factor 1" % [c[0], r.score, sum])
		print("SCORE %-16s %4d %s  %s" % [c[0], r.score, r.grade, rows.map(func(p: Dictionary) -> int: return p.points)])
	expect(MissionScoring.difficulty_factor(&"realism") > MissionScoring.difficulty_factor(&"recruit"), "difficulty factor")

func _placement() -> void:
	var id := StringName(QA.arg("map", "training")); var info: MapInfo = Game.maps[id]; var map: MapRoot = (load(info.scene_path) as PackedScene).instantiate(); add_child(map); Game.map = map
	for i in 12: await get_tree().physics_frame
	var pop := MissionPopulation.new(map); var n := int(QA.number("n", 100)); var layouts := {}; var starts := {}; var t := Time.get_ticks_usec(); var spots_used := {}
	for level: StringName in [&"recruit", &"regular", &"professional", &"veteran", &"realism"]:
		var d := Game.difficulty(level); var low := 99; var high := 0; var total := 0
		for i in n:
			var rng := RandomNumberGenerator.new(); rng.seed = i + 1; var c := MissionPopulation.head_count(info, d, rng); low = mini(low, c); high = maxi(high, c); total += c
			expect(c >= info.enemies_min and c <= info.enemies_max, "%s: %d opponents" % [level, c])
		print("COUNT %-13s %d..%d mean %.1f" % [level, low, high, float(total) / n])
	for i in n:
		var a := _layout(pop, info, i + 1); var b := _layout(pop, info, i + 1)
		expect(a.names == b.names and a.start == b.start, "seed %d gives two different layouts" % (i + 1))
		layouts[a.names] = true; starts[a.start.name] = starts.get(a.start.name, 0) + 1
		for s: EnemySpawn in a.spots:
			spots_used[s.name] = spots_used.get(s.name, 0) + 1; var w := pop.walk(a.start.global_position, s.global_position)
			expect(w >= MissionPopulation.MIN_WALK, "seed %d: %s is %.1f m from the start" % [i + 1, s.name, w]); expect(not pop.visible_from(a.start.global_position + Vector3.UP * 1.66, s.global_position), "seed %d: %s in sight of the start" % [i + 1, s.name])
		expect(a.spots.size() == a.count, "seed %d: %d of %d opponents placed" % [i + 1, a.spots.size(), a.count])
	print("LAYOUTS %d different of %d, starts %s, %d of %d spawns used, %.1f ms each" % [layouts.size(), n, starts, spots_used.size(), map.enemy_spawns.size(), (Time.get_ticks_usec() - t) / 2000.0 / n])
	var rng := RandomNumberGenerator.new(); rng.seed = 9; var none := 0; var tried := 0
	for s in map.enemy_spawns:
		var eye := s.global_position + Vector3.UP * 1.66; tried += 1; var w := pop.choose_wave_spawns(3, eye, rng)
		if w.is_empty(): none += 1
		for o in w: expect(not pop.visible_from(eye, o.global_position), "a wave entry is in view of %s" % s.name)
	print("WAVES no entry from %d of %d places" % [none, tried])

func _layout(pop: MissionPopulation, info: MapInfo, s: int) -> Dictionary:
	var a := RandomNumberGenerator.new(); a.seed = s; var b := RandomNumberGenerator.new(); b.seed = s * 77
	var start := pop.choose_start(info.enemies_max, a); var count := MissionPopulation.head_count(info, Game.difficulty(&"professional"), b); var spots := pop.choose_spawns(count, start.global_position, b)
	var names := spots.map(func(x: EnemySpawn) -> String: return x.name); names.sort(); return {start = start, spots = spots, names = ",".join(names), count = count}
