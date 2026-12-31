extends QASuite
## How dangerous the game is.
## --skill=human (novice, expert): missions played by a careful person (qa/bot/qa_human.gd). Reports the chance to get through, the length
##   and what killed him, and compares them with the wanted chances. --map=residence --modes=clearance,recovery,survival
##   --difficulties=.. --missions=8 --first=1 (seeds first..first+missions-1; run several ranges side by side)
##   --list=regular:clearance:3,veteran:survival:4 --budget=200: these missions instead, none started after so many real seconds.
##   Every mission is printed at once as BALANCE_ROW; source/balance_table.py hands out what is missing until each cell is full.
## without --skill: how fast one opponent kills a player who stands still in a lit corridor. --range=10 --trials=5
const WANTED := {recruit = [0.85, 0.95], regular = [0.60, 0.75], professional = [0.35, 0.50], veteran = [0.20, 0.30], realism = [0.08, 0.15]}      ## careful average player, per attempt
var _death := {}
var _falls: Array[Dictionary] = []      ## opponents that went down: state, metres from their post, distance of the shot
var _states := {}                       ## last state of each opponent before he died

func run() -> void:
	if QA.args.has("skill"): await _missions()
	else: await _duel()

# ---------------------------------------------------------------- whole missions
func _missions() -> void:
	var map_id := QA.arg("map", "residence"); var n := int(QA.number("missions", 8)); var first := int(QA.number("first", 1))
	Events.player_died.connect(_on_died); Events.enemy_died.connect(_on_fall); Events.enemy_state_changed.connect(_on_state)
	if QA.args.has("list"): await _list(map_id)
	else:
		for level: String in QA.arg("difficulties", "recruit,regular,professional,veteran,realism").split(",", false):
			for mode: String in QA.arg("modes", "clearance,recovery,survival").split(",", false):
				var rows: Array = []
				for i in n: rows.append(await _mission(map_id, mode, level, first + i))
				_judge_cell(map_id, mode, level, rows)
	Events.player_died.disconnect(_on_died); Events.enemy_died.disconnect(_on_fall); Events.enemy_state_changed.disconnect(_on_state)

## The missions somebody asked for, as many as fit into the time.
func _list(map_id: String) -> void:
	var until := now() + QA.number("budget", 200.0); var faults := PackedStringArray(); var done := 0
	for item: String in QA.arg("list", "").split(",", false):
		if now() > until: break
		var q := item.split(":"); var row := await _mission(map_id, q[1], q[0], q[2].to_int()); done += 1
		if row.has("fault"): faults.append("%s: %s" % [item, row.fault])
	report({map = map_id, case = "list", status = "pass" if faults.is_empty() else "fail", reason = "; ".join(faults), stats = {missions = done}, errors = []})

func _mission(map_id: String, mode: String, level: String, seed_: int) -> Dictionary:
	var cfg := make_config(map_id, mode, level, seed_); _death = {}; _falls = []; _states = {}
	if not QA.args.has("primary"): cfg.primary = [&"halden6", &"tern9", &"kitec", &"orsk12"][seed_ % 4]
	if not QA.args.has("utility"): cfg.utility = [&"flash", &"decoy"][seed_ / 2 % 2]
	if DisplayServer.get_name() == "headless": Events.mission_started.connect(func(_c: MissionConfig) -> void: AIDirector.current.budget_us = 1 << 30, CONNECT_ONE_SHOT)      # no time slicing: the same seed plays the same mission
	var r := await play(cfg, &"win", QA.number("timeout", 2400.0)); var row := {map = map_id, mode = mode, difficulty = level, seed = seed_}
	if not r.has("result") or not r.errors.is_empty():
		row.fault = "%s %s" % [r.reason, r.errors.slice(0, 1)]; print("BALANCE_ROW ", JSON.stringify(row)); print("BALANCE_FAULT ", JSON.stringify(r).left(1500)); return row
	var q: Dictionary = r.result; var person: Dictionary = r.bot.get("person", {})
	row.merge({won = q.success, s = roundi(q.time), kills = "%d/%d" % [q.kills, q.enemies_total], waves = q.waves, health = roundi(q.health_left), lost = roundi(q.damage_taken), hits = "%d/%d" % [q.hits, q.shots], primary = cfg.primary, death = _death, falls = _falls, person = person, walked = roundi(r.bot.walked_m)})
	print("BALANCE_ROW ", JSON.stringify(row))
	print("MISSION %s %s seed %d: %s after %.0f s, %d/%d down, wave %d, %d/%d hits, lost %.0f health %s %s" % [level, mode, seed_, "won " if q.success else "DIED", q.time, q.kills, q.enemies_total, q.waves, q.hits, q.shots, q.damage_taken, _death if not q.success else "", [person.get("seconds", {}), "%d zones" % person.get("rooms_seen", 0), "%.0f m" % r.bot.walked_m]])
	return row

func _judge_cell(map_id: String, mode: String, level: String, rows: Array) -> void:
	var good := rows.filter(func(r: Dictionary) -> bool: return not r.has("fault")); var faults := rows.filter(func(r: Dictionary) -> bool: return r.has("fault")).map(func(r: Dictionary) -> String: return "seed %d: %s" % [r.seed, r.fault])
	var won := good.filter(func(r: Dictionary) -> bool: return r.won); var causes := {}
	for r: Dictionary in good:
		if r.won: continue
		var k: String = "%s, %s, %s" % [r.death.get("state", "?"), r.death.get("weapon", "?"), "seen" if r.death.get("seen", false) else "unseen"]; causes[k] = int(causes.get(k, 0)) + 1
	var column := func(from: Array, f: Callable) -> float: var a: Array[float] = []; a.assign(from.map(f)); return _mean(a)
	var seconds := func(r: Dictionary) -> float: return r.s
	var span := _interval(won.size(), good.size()); var want: Array = WANTED[level]; var fits: bool = not good.is_empty() and span[0] <= want[1] and span[1] >= want[0]
	report({map = map_id, mode = mode, difficulty = level, case = QA.arg("skill", ""), status = "pass" if faults.is_empty() and (fits or QA.arg("skill", "") != "human") else "fail", reason = "; ".join(PackedStringArray(faults)) if not faults.is_empty() else ("" if fits else "%d of %d won, wanted %.0f to %.0f %%" % [won.size(), good.size(), want[0] * 100.0, want[1] * 100.0]),
		stats = {won = "%d/%d" % [won.size(), good.size()], chance = "%.0f %% (%.0f to %.0f)" % [100.0 * won.size() / maxi(good.size(), 1), span[0] * 100.0, span[1] * 100.0], minutes_won = snappedf(column.call(won, seconds) / 60.0, 0.1), minutes = snappedf(column.call(good, seconds) / 60.0, 0.1), health_left = column.call(won, func(r: Dictionary) -> float: return r.health), down = column.call(good, func(r: Dictionary) -> float: return _share(r.kills)), accuracy = column.call(good, func(r: Dictionary) -> float: return _share(r.hits))}, causes = causes, missions = rows, errors = []})

static func _share(t: String) -> float: return t.get_slice("/", 0).to_float() / maxf(t.get_slice("/", 1).to_float(), 1.0)

func _on_state(e: Node, s: StringName) -> void: if s != &"dead": _states[e] = s
func _on_fall(e: Node, _info: DamageInfo) -> void:
	var f := e as Enemy; _falls.append({state = String(_states.get(e, "idle")), moved = roundi(f.global_position.distance_to(f.spawn.global_position)), metres = roundi(f.global_position.distance_to(Game.player.global_position)), s = roundi(Game.mission.elapsed), room = str(Game.map.room_at(f.global_position + Vector3.UP).room_id) if Game.map.room_at(f.global_position + Vector3.UP) else ""})

func _on_died(info: DamageInfo) -> void:
	var e := info.source as Enemy
	if e == null: _death = {state = "accident"}; return
	var bot := Game.player.controller as QABot; var c: Variant = bot.human.senses.contacts.get(e) if bot and bot.human else null
	_death = {state = String(e.state), who = String(e.who.id), weapon = String(info.weapon_id), zone = String(info.zone), metres = snappedf(e.global_position.distance_to(Game.player.global_position), 0.1), seen = c != null and c.seen > bot._time - 4.0, room = str(Game.map.room_at(Game.player.global_position + Vector3.UP).room_id) if Game.map.room_at(Game.player.global_position + Vector3.UP) else "", friends = AIDirector.current.squad.in_fight() - 1, doing = bot.human.NAMES[bot.human.doing] if bot and bot.human else bot.doing}

## 80 percent confidence interval of a proportion (Wilson).
static func _interval(k: int, n: int) -> Array[float]:
	if n == 0: return [0.0, 1.0]
	const Z := 1.28; var p := float(k) / n; var d := 1.0 + Z * Z / n; var c := (p + Z * Z / (2.0 * n)) / d; var w := Z * sqrt(p * (1.0 - p) / n + Z * Z / (4.0 * n * n)) / d; return [maxf(0.0, c - w), minf(1.0, c + w)]

# ---------------------------------------------------------------- one against one
func _duel() -> void:
	var gap := QA.number("range", 10.0); var trials := int(QA.number("trials", 5)); QA.watch.take_errors()
	for level: String in QA.arg("difficulties", "recruit,regular,professional,veteran,realism").split(",", false):
		var shoot: Array[float] = []; var hit: Array[float] = []; var kill: Array[float] = []; var failed_text := ""
		for t in trials:
			failed_text = await load_mission(make_config("training", "survival", level, 100 + t))
			if failed_text != "": break
			var m: MissionDirector = Game.mission; m.set_physics_process(false)          # no waves, no ending
			var p: Player = Game.player; p.controller = QABot.new(&"idle"); p.teleport(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-10, 0, 0)))
			var s := EnemySpawn.new(); s.position = Vector3(-10 + gap, 0, 0); s.rotation.y = PI * 0.5; Game.map.add_child(s)
			var rng := RandomNumberGenerator.new(); rng.seed = 50 + t; var e: Enemy = m.spawn_enemy(s, rng); var times := [-1.0, -1.0]; var clock := [0.0]
			var on_shot := func(_w: WeaponData, by: Node) -> void: if by == e and times[0] < 0.0: times[0] = clock[0]
			var on_hurt := func(_i: DamageInfo, _h: float) -> void: if times[1] < 0.0: times[1] = clock[0]
			Events.weapon_fired.connect(on_shot); Events.player_damaged.connect(on_hurt)
			while p.alive and clock[0] < 30.0: await get_tree().physics_frame; clock[0] += 1.0 / Engine.physics_ticks_per_second
			Events.weapon_fired.disconnect(on_shot); Events.player_damaged.disconnect(on_hurt)
			shoot.append(times[0]); hit.append(times[1]); kill.append(clock[0] if not p.alive else -1.0)
		var dead := kill.any(func(k: float) -> bool: return k > 0.0)
		report({difficulty = level, status = "pass" if failed_text == "" and dead else "fail", reason = failed_text if failed_text != "" else ("" if dead else "the player survived 30 s in every trial"),
			stats = {first_shot = _mean(shoot), first_hit = _mean(hit), death = _mean(kill), fastest_death = snappedf(kill.min(), 0.01) if not kill.is_empty() else -1.0}, trials = kill, errors = QA.watch.take_errors()})

func _mean(a: Array[float]) -> float:
	var t := 0.0; var n := 0
	for x in a:
		if x >= 0.0: t += x; n += 1
	return snappedf(t / n, 0.01) if n > 0 else -1.0
