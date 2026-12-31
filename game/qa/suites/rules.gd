extends QASuite
## Promises of the mission system that a normal play-through does not prove:
## same seed same mission, restless last opponents, the late search hint, contested exits, wave entries, refused endings.
func run() -> void:
	var all := {"same seed, same mission": _repeatable, "last opponents grow restless": _restless, "late hint on forgiving levels": _hint, "no hint on hard levels": _no_hint, "taking the case alarms opponents": _alarm,
		"waves enter unseen": _waves, "an exit without the case does nothing": _early_exit, "ammunition and devices follow the difficulty": _supplies, "nobody is lost": _lost, "briefings tell the truth": _briefings, "every item can be asked for": _items, "attackers find a silent player, but nobody tells them where": _sought, "hand and picture belong to the same frame": _prompt, "rounds into the fallen are no hits": _fallen, "a dressed wound may recover again": _heals, "a crowd carries dressings, the villa does not": _carried, "late arrivals come": _late, "attacks change sides": _sides}
	for title: String in all:
		if QA.args.has("only") and not title.contains(QA.args.only): continue
		QA.watch.take_errors(); var t := now(); var why: String = await all[title].call(); var e := QA.watch.take_errors()
		var wanted: Array = ["fell out of the world", "disappeared without"] if title == "nobody is lost" else []      # provoked on purpose
		e = e.filter(func(x: Dictionary) -> bool: return not wanted.any(func(w: String) -> bool: return (x.text as String).contains(w)))
		if why == "" and not e.is_empty(): why = "%d errors in the log" % e.size()
		report({case = title, status = "pass" if why == "" else "fail", reason = why, errors = e, expected = wanted, real_s = snappedf(now() - t, 0.1)})

func _start(mode: String, level: String, s: int) -> String:
	var why := await load_mission(make_config(QA.arg("map", "training"), mode, level, s))
	if why == "": Game.player.controller = QABot.new(&"idle")
	return why

func _signature() -> String:
	var m: MissionDirector = Game.mission; var parts := [m.start.name]
	for e in m.living(): parts.append("%s %s %s %s" % [e.spawn.name, e.personality, e.weapon_id, e.spawn.room_id])
	if m.mode is ModeRecovery: parts.append((m.mode as ModeRecovery).spot.name)
	return " | ".join(parts)

func _repeatable() -> String:
	for mode: String in ["clearance", "recovery"]:
		var seen := {}; var first := ""
		for s: int in [41, 41, 42, 43, 44]:
			var why := await _start(mode, "professional", s)
			if why != "": return why
			var sig := _signature()
			if s == 41 and first == "": first = sig
			elif s == 41 and sig != first: return "%s: seed 41 gave two missions\n%s\n%s" % [mode, first, sig]
			seen[sig] = true
		if seen.size() < 4: return "%s: only %d different missions from 4 seeds" % [mode, seen.size()]
	return ""

## The player hides and waits; the last two must come closer within a few minutes.
func _restless() -> String:
	var why := await _start("clearance", "regular", 6)
	if why != "": return why
	var m: MissionDirector = Game.mission; var foes := m.living().duplicate(); foes.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_to(Game.player.global_position) > b.global_position.distance_to(Game.player.global_position))
	for e: Enemy in foes.slice(2): _remove(e)
	await get_tree().physics_frame
	if m.enemies_left() != 2: return "%d opponents left instead of 2" % m.enemies_left()
	var spots := Game.map.objective_points.duplicate(); var mode := m.mode as ModeClearance; var p: Player = Game.player
	var remote := func(c: Marker3D) -> float: return m.living().reduce(func(a: float, e: Enemy) -> float: return minf(a, m.population.walk(e.global_position, c.global_position)), INF)
	var hide := func() -> void:
		spots.sort_custom(func(a: Marker3D, b: Marker3D) -> bool: return remote.call(a) > remote.call(b)); p.teleport(Transform3D(Basis.IDENTITY, m.population.on_mesh(spots[0].global_position)))
	hide.call(); var said := [0]; var hear := func(_e: Node, _k: StringName) -> void: said[0] += 1
	# until the patience of the mode runs out the player slips away whenever somebody happens to come near
	while m.elapsed < 300.0 and mode._pressure.level == 0:
		await get_tree().process_frame; p.health = p.max_health
		for e: Enemy in m.living().duplicate().slice(2): _remove(e)      # in some stories two more arrive later
		if Engine.get_process_frames() % 30 == 0 and remote.call(m.start) != INF and m.living().any(func(e: Enemy) -> bool: return m.population.walk(e.global_position, p.global_position) < 7.0): hide.call()
	if mode._pressure.level == 0: return "nobody grew restless in 5 minutes"
	var began := m.elapsed; var near := INF; var met := false; Events.enemy_said.connect(hear)
	if m.objective_state().key != &"OBJ_CLEAR_LISTEN": return "the objective does not mention it"
	while m.elapsed < began + 180.0 and not met:
		await get_tree().process_frame; p.health = p.max_health
		for e in m.living(): near = minf(near, m.population.walk(e.global_position, p.global_position)); met = met or e.senses.visible or near < 5.0
	Events.enemy_said.disconnect(hear); print("RULES restless: from %.0f s on, heard %d times, met after another %.0f s at %.1f m" % [began, said[0], m.elapsed - began, near])
	return "" if met else "in 3 minutes nobody came closer than %.1f m" % near

func _remove(e: Enemy) -> void:
	var d := DamageInfo.new(); d.amount = 1000.0; d.source = Game.player; e.take_damage(d)

func _hint() -> String:
	var why := await _start("recovery", "recruit", 6)
	if why != "": return why
	var m: MissionDirector = Game.mission
	if m.objective_state().position != null: return "the place is given away at once"
	while m.elapsed < 330.0 and m.objective_state().key != &"OBJ_FIND_HINT": await get_tree().process_frame; Game.player.health = Game.player.max_health
	var o := m.objective_state(); print("RULES hint after %.0f s at %s, item at %s" % [m.elapsed, o.position, (m.mode as ModeRecovery).spot.global_position])
	if o.key != &"OBJ_FIND_HINT": return "no hint after %d s" % m.elapsed
	if not o.position is Vector3: return "the hint has no place"
	return "the hint names the exact place" if (o.position as Vector3).distance_to((m.mode as ModeRecovery).spot.global_position) < 0.3 else ""

func _no_hint() -> String:
	var why := await _start("recovery", "veteran", 6)
	if why != "": return why
	var m: MissionDirector = Game.mission
	while m.elapsed < 330.0: await get_tree().process_frame; Game.player.health = Game.player.max_health
	return "a hint was given" if m.objective_state().key == &"OBJ_FIND_HINT" else ""

func _alarm() -> String:
	var why := await _start("recovery", "professional", 9)
	if why != "": return why
	var m: MissionDirector = Game.mission; var mode := m.mode as ModeRecovery; var woke := {}
	var watch := func(e: Node, s: StringName) -> void: if s in EnemyBrain.HUNT or s in EnemyBrain.FIGHT: woke[e] = true
	Events.enemy_state_changed.connect(watch); var hide := m.start.global_position; var far := 0.0; var bad: Array = Game.map.extraction_points + [mode.spot]
	for c: Marker3D in Game.map.objective_points:                    # out of the way of everything, or he would leave with the thing at once
		var d: float = bad.reduce(func(a: float, x: Marker3D) -> float: return minf(a, x.global_position.distance_to(c.global_position)), INF)
		if d > far: far = d; hide = m.population.on_mesh(c.global_position)
	Game.player.teleport(Transform3D(Basis.IDENTITY, hide)); mode.item.call(&"take", Game.player); var said := {}; Events.enemy_said.connect(func(_e: Node, k: StringName) -> void: said[k] = true)
	# nobody can know at once. Those within earshot, or the one who comes to look after it, find the place empty and call the others
	await seconds(3.0); var early := woke.size(); var near := 0; var w := AIDirector.current.world
	for e in m.living(): near += int(w.trace(mode.spot.global_position, e.global_position) and w.trace_length + w.trace_doors * AIMap.DOOR_LOSS < 14.0 * e.difficulty.hearing * 1.2)
	await wait_until(func() -> bool: Game.player.health = 100.0; return said.has(&"AI_GONE_1") or said.has(&"AI_GONE_2") or m.elapsed > 150.0, 60.0); await seconds(8.0); Events.enemy_state_changed.disconnect(watch); print("RULES alarm: %d within earshot, %d react at once; after %.0f s %d of %d, the news was called out: %s" % [near, early, m.elapsed, woke.size(), m.enemies_left(), said.has(&"AI_GONE_1") or said.has(&"AI_GONE_2")])
	if early > near: return "%d opponents react at once, only %d are within earshot" % [early, near]
	if not mode.taken or m.objective_state().key != &"OBJ_EXTRACT": return "the objective did not change"
	print("RULES alarm: %d of %d opponents react" % [woke.size(), m.enemies_left()])
	return "" if woke.size() >= 1 else "nobody reacts"

func _waves() -> String:
	var why := await _start("survival", "professional", 12)
	if why != "": return why
	var m: MissionDirector = Game.mission; var bad: Array[String] = []; var n := [0]
	var check := func(e: Enemy) -> void:
		n[0] += 1; var d := m.population.walk(Game.player.global_position, e.global_position)
		if m.population.visible_from(Game.player.eye_position(), e.global_position): bad.append("%s in view" % e.name)
		if d < MissionPopulation.MIN_WAVE_WALK - 0.5: bad.append("%s only %.1f m away" % [e.name, d])
	Events.enemy_spawned.connect(check); var waves := {}; Game.player.max_health = 1.0e6
	while m.elapsed < 700.0 and Game.state == Game.State.PLAYING and n[0] < 60:
		await get_tree().process_frame; Game.player.health = Game.player.max_health; var o := m.objective_state(); waves[o.wave] = true
		if not o.resting and o.incoming == 0 and m.enemies_left() > 0: _remove(m.living()[0])
		if o.leaving and o.incoming == 0 and m.enemies_left() == 0: Game.player.teleport(m.nearest_exit().global_transform)      # the pursuers have come as well
	Events.enemy_spawned.disconnect(check); print("RULES waves: %d entries over waves %s in %.0f s, %s" % [n[0], waves.keys(), m.elapsed if is_instance_valid(m) else 0.0, m.objective_state() if is_instance_valid(m) else {}])
	if not bad.is_empty(): return "; ".join(bad.slice(0, 5))
	return "" if Game.state == Game.State.RESULTS and Game.last_result.reason == "complete" and Game.last_result.waves == ModeSurvival.PLAN.size() else "the way out after the last wave did not end the mission"

var _still: PackedStringArray = []
## Notes everybody who wants to walk and has not moved for ten seconds.
func _watch_still(e: Enemy, t: float) -> void:
	var n := e.nav; var was: Vector3 = e.get_meta(&"was", Vector3.INF)
	if not n.moving() or n.queueing() or was.distance_to(e.global_position) > 0.25: e.set_meta(&"was", e.global_position); e.set_meta(&"since", t); return
	if t - float(e.get_meta(&"since", t)) < 10.0: return
	e.set_meta(&"since", t); var hits := []
	for i in e.get_slide_collision_count(): var c := e.get_slide_collision(i); hits.append("%s %s" % [(c.get_collider() as Node).name if c.get_collider() else "?", c.get_normal().snappedf(0.1)])
	_still.append("%s %s at %s to %s, round %s left %.1f, door %d/%d, strikes %d, detour %.1f, ghost %.1f, leaves %s, touches %s" % [e.name, e.state, e.global_position.snappedf(0.01), n.path[n.at].snappedf(0.01) if n.at < n.path.size() else "-", n._round.snappedf(0.01), n._round_left, n.door, n.door_step, n.strikes, n._detour, e.ghost_until - e.now(), n.leaves.map(func(d: Door) -> String: return "%s %.2f" % [d.name, d.openness]), hits]); print("STILL ", _still[-1])

## The player hides without a sound. The orders must not point at him, and yet every wave has to find him before long.
func _sought() -> String:
	var why := await _start("survival", "professional", 5)
	if why != "": return why
	var m: MissionDirector = Game.mission; var mode := m.mode as ModeSurvival; var p: Player = Game.player; var hide := m.start.global_position; var far := 0.0; var exits: Array = Game.map.extraction_points
	for c: Marker3D in Game.map.objective_points:
		var d: float = exits.reduce(func(a: float, x: Marker3D) -> float: return minf(a, x.global_position.distance_to(c.global_position)), INF)
		if d > far: far = d; hide = m.population.on_mesh(c.global_position)
	p.teleport(Transform3D(Basis.IDENTITY, hide)); m._trace = Vector3.INF; var wave := 0; var began := 0.0; var took: Array[int] = []; var gaps: Array[float] = []; var rng := RandomNumberGenerator.new(); _still.clear()
	for n in 40: gaps.append(m.rumour(rng).distance_to(p.global_position))
	gaps.sort(); var told := 0
	while took.size() < 3 and m.elapsed < 900.0:
		await get_tree().physics_frame; p.health = p.max_health
		if Engine.get_physics_frames() % 60 == 0: for e: Enemy in m.living(): _watch_still(e, m.elapsed)
		if mode.wave != wave and not mode.resting: wave = mode.wave; began = m.elapsed
		if wave > took.size() and (m.living().any(func(e: Enemy) -> bool: return e.senses.visible) or m.elapsed - began > 300.0):
			took.append(roundi(m.elapsed - began)); m._trace = Vector3.INF
			for e: Enemy in m.living().duplicate(): _remove(e)
		for e: Enemy in m.living(): told += int(took.size() == wave and wave > 0); if took.size() == wave and wave > 0: _remove(e); break
	print("RULES sought: rooms named without a trace lie %.0f to %.0f m away, middle %.0f; found after %s s" % [gaps[0], gaps[-1], gaps[20], took])
	if not _still.is_empty(): return "stuck: " + "; ".join(_still.slice(0, 3))
	if gaps[4] < 3.0: return "the orders point at the player: %.1f m" % gaps[4]
	return "" if took.size() == 3 and took.max() < 285 else "the waves needed %s s to find him" % [took]

func _early_exit() -> String:
	var why := await _start("recovery", "recruit", 3)
	if why != "": return why
	var m: MissionDirector = Game.mission; Game.player.teleport(Game.map.extraction_points[0].global_transform); await get_tree().create_timer(4.0).timeout
	return "" if Game.state == Game.State.PLAYING and m.outcome() == &"" else "the mission ended without the case"

func _supplies() -> String:
	var last := INF; var text := PackedStringArray()
	for level: String in ["recruit", "regular", "professional", "veteran", "realism"]:
		var why := await _start("clearance", level, 5)
		if why != "": return why
		var rig := Game.player.weapons as WeaponRig; var found := get_tree().get_nodes_in_group(&"pickup").size(); text.append("%s %d+%d rounds, %d devices, %d finds" % [level, rig.ammo_in_magazine, rig.ammo_spare, rig.utility_count, found])
		if rig.utility_count != Game.difficulty(StringName(level)).utilities: return "%s: %d devices instead of %d" % [level, rig.utility_count, Game.difficulty(StringName(level)).utilities]
		if rig.ammo_spare > last: return "%s has more ammunition than the easier level" % level
		last = rig.ammo_spare
	print("RULES supplies: ", "; ".join(text)); return ""

## Freed or falling opponents, and a falling player, must not leave a mission that cannot end.
func _lost() -> String:
	var why := await _start("clearance", "professional", 5)
	if why != "": return why
	var m: MissionDirector = Game.mission; var total := m.enemies_left(); m.living()[0].queue_free(); await get_tree().create_timer(1.2).timeout
	if m.enemies_left() != total - 1: return "a freed opponent still counts"
	var e := m.living()[0]; e.global_position.y -= 60.0; Game.player.global_position.y -= 60.0; await get_tree().create_timer(1.5).timeout
	if e.global_position.y < -5.0: return "an opponent stays under the floor"
	if Game.player.global_position.y < -5.0: return "the player stays under the floor"
	for f in m.living().duplicate(): _remove(f)
	await wait_until(func() -> bool: return Game.state == Game.State.RESULTS, 30.0)
	return "" if Game.last_result.reason == "complete" and Game.last_result.kills == total - 1 else "result %s with %d down" % [Game.last_result.reason, Game.last_result.kills]

## Every story of every building in both languages, and what the first mission of each mode says about itself.
func _briefings() -> String:
	var before := TranslationServer.get_locale(); var texts := 0
	for lang: String in ["en", "zh_TW"]:
		TranslationServer.set_locale(lang)
		for id: String in ["ANY", "RESIDENCE", "WARD17", "LEVEL38"]:
			for mode: String in ["CLEARANCE", "RECOVERY", "SURVIVAL"]:
				var n: int = 1 if id == "ANY" else (3 if mode == "RECOVERY" else 2)
				for k in range(1, n + 1):
					for part: String in ["BRIEF", "UNKNOWN"]:
						var key := "%s_%s_%s_%d" % [part, id, mode, k]; var t := tr(key); texts += 1
						if t == key: TranslationServer.set_locale(before); return "%s has no text in %s" % [key, lang]
						if part == "BRIEF" and (not t.contains("{time}") or not t.contains("{n}" if mode == "SURVIVAL" else "{a}")): TranslationServer.set_locale(before); return "%s in %s leaves out the time or the opposition" % [key, lang]
	TranslationServer.set_locale(before)
	for mode: String in ["clearance", "recovery", "survival"]:
		for s in range(1, 7):
			var why := await _start(mode, ["recruit", "regular", "veteran"][s % 3], s * 31)
			if why != "": return why
			var m: MissionDirector = Game.mission; var b := m.briefing_text()
			for k: String in ["story", "task", "unknown", "observation", "opposition", "place", "time", "conditions"]:
				if not b.has(k) or str(b[k]) == "" or str(b[k]).contains("{"): return "%s seed %d: '%s' is '%s'" % [mode, s * 31, k, b.get(k)]
			if s == 1: print("RULES briefing %s: %s | %s | %s | %s | %s" % [mode, b.story, b.task, b.opposition, b.observation, b.unknown])
			if mode != "survival" and (m.enemies_total < m.briefing.estimate.x or m.mode.planned_enemies() > m.briefing.estimate.y): return "%s: %d opponents, but %s were announced" % [mode, m.enemies_total, m.briefing.estimate]
			if mode == "recovery":
				var here := m.map.room_at((m.mode as ModeRecovery).spot.global_position + Vector3.UP * 0.5)
				if (m.mode as ModeRecovery).empty_rooms(9).has(here): return "the room with the item was reported as searched"
	return ""

## Each kind of thing can be found, taken and carried out.
func _items() -> String:
	for kind: String in ["document_case", "data_drive", "sample_box", "ledger", "key_module"]:
		var why := await _start("recovery", "recruit", 5)
		if why != "": return why
		var m: MissionDirector = Game.mission; var mode := m.mode as ModeRecovery; mode.item.queue_free(); m.briefing.item = kind; mode.item = mode._make_item(kind); mode.add_child(mode.item); mode.item.global_transform = mode.spot.global_transform; mode.item.connect(&"taken", mode._on_taken)
		if tr(m.objective_state().key) == String(m.objective_state().key): return "%s: the objective %s has no text" % [kind, m.objective_state().key]
		for e: Enemy in m.living().duplicate(): _remove(e)
		mode.item.call(&"take", Game.player); await get_tree().create_timer(0.5).timeout
		if not mode.taken: return "%s cannot be taken" % kind
		Game.player.teleport(m.nearest_exit().global_transform)
		if not await wait_until(func() -> bool: return Game.state == Game.State.RESULTS, 20.0) or Game.last_result.reason != "complete": return "%s: leaving did not end the mission" % kind
	return ""

## The story with a second car keeps its promise: they are counted from the start and enter unseen.
func _late() -> String:
	var map := QA.arg("late_map", "residence")
	if not ResourceLoader.exists(Game.maps[StringName(map)].scene_path): return ""
	for s in range(1, 40):
		var why := await load_mission(make_config(map, "clearance", "professional", s))
		if why != "": return why
		Game.player.controller = QABot.new(&"idle"); var m: MissionDirector = Game.mission; var mode := m.mode as ModeClearance
		if mode._late == 0: continue
		Game.player.max_health = 1.0e6; Game.player.health = 1.0e6; var total := mode.total; var inside := m.enemies_left()
		if total != inside + ModeClearance.LATE: return "%d inside, %d outside, %d announced" % [inside, mode._late, total]
		while m.enemies_left() > 0: _remove(m.living()[0]); await get_tree().physics_frame
		await wait_until(func() -> bool: return m.enemies_left() == ModeClearance.LATE or Game.state != Game.State.PLAYING, 40.0)
		print("RULES late: seed %d, %d of %d were inside, the others came after %.0f s, %s" % [s, inside, total, m.elapsed, m.objective_state().key])
		if m.enemies_left() != ModeClearance.LATE: return "%d of %d arrived" % [m.enemies_left(), ModeClearance.LATE]
		for e: Enemy in m.living().duplicate(): _remove(e)
		return "" if await wait_until(func() -> bool: return Game.state == Game.State.RESULTS, 20.0) and Game.last_result.kills == total else "the mission did not end with %d down" % total
	return "no story with late arrivals in 40 missions"

## Two assaults in a row must not come the same way when the building offers another one.
func _sides() -> String:
	for id: String in ["residence", "training", "ward17", "level38"]:
		if not ResourceLoader.exists(Game.maps[StringName(id)].scene_path): continue
		var why := await load_mission(make_config(id, "survival", "regular", 3))
		if why != "": return why
		Game.player.controller = QABot.new(&"idle"); var m: MissionDirector = Game.mission; var mode := m.mode as ModeSurvival; var same := 0; var most := 0; var sizes := []
		for p: Node3D in m.map.player_starts + m.map.objective_points:
			Game.player.teleport(p.global_transform); await get_tree().physics_frame; var n := m.population.routes(p.global_position).size(); sizes.append(n); most = maxi(most, n)
			mode._choose_ways(1); var a := mode._last_sides.duplicate(); mode._choose_ways(2); same += int(n > 1 and not a.is_empty() and (a[0] as Vector3).dot(mode._last_sides[0]) > 0.6)
			if n == 0: return "%s: no attack can reach %s" % [id, p.name]
		print("RULES sides %s: ways to every place %s, repeated %d times" % [id, sizes, same])
		if most < 2: return "%s: there is only one way to attack" % id
		if same > 1: return "%s: the same side twice in a row from %d places" % [id, same]
	return ""

## On a crowded map some of the opponents let a dressing fall: on the floor, within a step of the body, within reach of a hand. In the
## villa, whose crowd everything is balanced for, nobody does unless the house is unusually full.
func _carried() -> String:
	for map_id: String in ["residence", "level38"]:
		var why := await load_mission(make_config(map_id, "clearance", "professional", 11))
		if why != "": return why
		Game.player.controller = QABot.new(&"idle"); var m: MissionDirector = Game.mission; var before := _dressings().size(); var people := m.living().duplicate(); var wanted := roundi(maxf(m.mode.progress().y - AIDirector.SMALL_GROUP, 0.0) * lerpf(0.30, 0.60, (m.difficulty.ammo_factor - 0.75) / 0.75)); var at := {}
		for e: Enemy in people.slice(0, -1): at[e.global_position] = true; _remove(e); await seconds(0.7)
		var found := _dressings().slice(before); print("RULES carried: %s, %d opponents, %d dressings fell, %d wanted" % [map_id, people.size(), found.size(), wanted])
		if absi(found.size() - wanted) > 1 or wanted == 0 and not found.is_empty(): return "%s: %d dressings fell from %d opponents, wanted %d" % [map_id, found.size(), people.size(), wanted]
		for p: Node3D in found:
			var ground := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP * 0.3, p.global_position + Vector3.DOWN * 0.3, Layers.WORLD)); var near := INF
			for q: Vector3 in at: near = minf(near, q.distance_to(p.global_position))
			if ground.is_empty() or absf(ground.position.y - p.global_position.y) > 0.03: return "%s: a dressing does not lie on the floor at %s" % [map_id, p.global_position]
			if near > 1.2: return "%s: a dressing lies %.1f m from the nearest body" % [map_id, near]
			if m.population.reach_from(p.global_position).size() < 2: return "%s: a dressing is out of reach at %s" % [map_id, p.global_position]
	return ""
## What the hand does must be in the picture of the same frame: a movement turns the camera, a click fires. No delay inside the game.
func _prompt() -> String:
	var why := await _start("clearance", "regular", 5)
	if why != "": return why
	var p: Player = Game.player; for e: Enemy in Game.mission.living().duplicate().slice(1): _remove(e)
	p.controller = p.get_node("Input"); await seconds(1.5); var turned: Array[int] = []; var fired: Array[int] = []
	for n in 24:
		await get_tree().process_frame; var yaw := p.camera.global_rotation.y; var shots: int = Game.mission.stats.shots; var click := n % 2 == 1
		if click: _button(true)
		else: var m := InputEventMouseMotion.new(); m.relative = Vector2(60, 0); m.screen_relative = m.relative; Input.parse_input_event(m); Input.flush_buffered_events()
		var frames_ := 0
		while frames_ < 12:
			await get_tree().process_frame; frames_ += 1                       # the signal comes before the next frame is worked on, so this is the state that was drawn
			if (Game.mission.stats.shots > shots) if click else (absf(angle_difference(p.camera.global_rotation.y, yaw)) > 0.02): break
		(fired if click else turned).append(frames_ - 1)
		if click: _button(false)
		await seconds(0.35)
	turned.sort(); fired.sort(); print("RULES prompt: frames of delay, view %s, shot %s" % [turned, fired])
	return "" if turned[-1] == 0 and fired[-2] == 0 else "frames of delay: view %s, shot %s" % [turned, fired]
func _button(down: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; Input.parse_input_event(e); Input.flush_buffered_events()

## Aimed at the chest from two metres: the first rounds hit a living person, those after the end hit only a body.
func _fallen() -> String:
	var why := await _start("clearance", "regular", 5)
	if why != "": return why
	var m: MissionDirector = Game.mission; var e: Enemy = m.living()[0]; var fire := WeaponFire.new(); fire.spread_scale = 0.0; var data: WeaponData = Game.weapons[&"tern9"]
	var shoot := func() -> WeaponFire.Report:
		var box: Hitbox = null
		for h: Hitbox in e.find_children("*", "Hitbox", true, false): if h.zone == &"torso" and (box == null or h.global_position.y > box.global_position.y): box = h
		var at := box.global_position; var from := at + e.global_basis.z * -0.6 + Vector3.UP * 0.5; return fire.shoot(e.get_world_3d().direct_space_state, data, from, (at - from).normalized(), 0.0, Game.player, [])
	await get_tree().physics_frame; var hits: int = m.stats.hits; var rounds := 0
	while e.alive and rounds < 12: shoot.call(); rounds += 1; await get_tree().physics_frame
	if e.alive: return "%d rounds into the chest did nothing" % rounds
	var counted: int = m.stats.hits - hits; await seconds(1.5); hits = m.stats.hits; var struck := 0
	for n in 5: struck += int(not (shoot.call() as WeaponFire.Report).victims.is_empty()); await get_tree().physics_frame
	print("RULES fallen: %d of %d rounds counted on the living, %d of 5 struck the body, %d counted" % [counted, rounds, struck, m.stats.hits - hits])
	if counted != rounds: return "%d of %d hits on a living person counted" % [counted, rounds]
	return "" if struck > 0 and m.stats.hits == hits else "%d rounds struck the body and %d counted" % [struck, m.stats.hits - hits]

## Half of a wound heals on Regular. After a dressing the next small wound heals by the same rule instead of not at all.
func _heals() -> String:
	var why := await _start("clearance", "regular", 5)
	if why != "": return why
	var p: Player = Game.player; for e: Enemy in Game.mission.living().duplicate().slice(1): _remove(e)
	var wound := func(to: float) -> void: p.health = to; p.set(&"_since_hit", 0.0)
	var i := DamageInfo.new(); i.amount = 70.0; i.zone = &"torso"; p.take_damage(i); var low := p.health; var top: float = p.get(&"_ceiling")
	if absf(low - 30.0) > 0.5 or absf(top - 65.0) > 0.5: return "from 100 to %.0f may recover to %.0f, not to 65" % [low, top]
	wound.call(90.0); i = DamageInfo.new(); i.amount = 10.0; i.zone = &"leg"; p.take_damage(i)
	return "" if absf(float(p.get(&"_ceiling")) - 90.0) < 0.5 else "after a dressing 90 to 80 may recover only to %.0f" % p.get(&"_ceiling")

func _dressings() -> Array: return get_tree().get_nodes_in_group(&"pickup").filter(func(p: Node3D) -> bool: return p.get(&"kind") == "medical" and not p.is_queued_for_deletion())
