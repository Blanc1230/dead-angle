@abstract
extends QASuite
## Plays whole missions with a bot and judges the ending, the result and its evaluation. Base of the suites that play.
const Bot := preload("res://qa/suites/mission_bot.gd")
const RESULT := {success = TYPE_BOOL, reason = TYPE_STRING, map = TYPE_STRING_NAME, mode = TYPE_STRING_NAME, difficulty = TYPE_STRING_NAME, time = TYPE_FLOAT, shots = TYPE_INT, hits = TYPE_INT, headshots = TYPE_INT, kills = TYPE_INT, enemies_total = TYPE_INT,
	damage_taken = TYPE_FLOAT, health_left = TYPE_FLOAT, ammo_left = TYPE_INT, objectives_done = TYPE_INT, objectives_total = TYPE_INT, waves = TYPE_INT, noise = TYPE_INT, score = TYPE_INT, grade = TYPE_STRING, new_best = TYPE_BOOL, breakdown = TYPE_ARRAY}

## One mission from loading to the result. style: win, die, abort, idle, film.
func play(cfg: MissionConfig, style: StringName, limit: float) -> Dictionary:
	QA.watch.take_errors(); QA.watch.take_warnings()
	var out := {map = cfg.map_id, mode = cfg.mode if not cfg.training else &"training", difficulty = cfg.difficulty.id, seed = cfg.rng_seed, style = style, status = "fail", reason = ""}
	var finishes := [0]; var count := func(_r: Dictionary) -> void: finishes[0] += 1
	Events.mission_finished.connect(count); var t0 := now(); out.reason = await load_mission(cfg); out.load_s = snappedf(now() - t0, 0.01); t0 = now()
	if out.reason == "":
		out.story = Game.mission.briefing_text().get("item", "") if cfg.mode == &"recovery" else str(Game.mission.briefing.story)
		var bot: QABot = Bot.new(style); Game.player.set(&"controller", bot)
		if QA.args.has("story"): _tell_story()
		out.reason = await _watch_mission(cfg, limit)
		if out.reason != "": out.stuck = bot.explain()
		else:
			for i in 90: await get_tree().process_frame            # nothing may finish the mission twice
			out.result = Game.last_result.duplicate(true); out.reason = _judge(style, Game.last_result); var least: int = (Game.maps[cfg.map_id] as MapInfo).enemies_min
			if out.reason == "" and not cfg.training and Game.last_result.enemies_total < least: out.reason = "only %d opponents were placed, the map promises %d" % [Game.last_result.enemies_total, least]
			if finishes[0] != 1: out.reason = "mission_finished was emitted %d times" % finishes[0]
		out.bot = bot.statistics(); out.game_s = snappedf(Game.mission.elapsed, 0.1) if Game.mission else 0.0; out.real_s = snappedf(now() - t0, 0.1); bot.release()
	Events.mission_finished.disconnect(count)
	out.errors = QA.watch.take_errors(); out.warnings = QA.watch.take_warnings().size(); out.notes = QA.watch.take_notes()
	if out.reason == "" and not out.errors.is_empty(): out.reason = "%d errors in the log" % out.errors.size()
	if out.reason == "": out.status = "pass"
	return out

func _watch_mission(cfg: MissionConfig, limit: float) -> String:
	var began := now(); var give_up := began + QA.number("real", 240.0); var next_picture := 0.0
	while Game.state != Game.State.RESULTS:
		await get_tree().process_frame
		if Game.mission == null: return "the mission vanished"
		if QA.args.has("snap") and Game.mission.elapsed >= next_picture: next_picture = Game.mission.elapsed + QA.number("snap", 5.0); await picture("%s_%s_%03d" % [cfg.map_id, cfg.mode, int(Game.mission.elapsed)])
		if Game.mission.elapsed > limit: return "timeout after %d game seconds" % limit
		if now() > give_up: return "timeout after %d real seconds" % (now() - began)
	return ""

## Checks the ending and the result contract. Empty text means everything holds.
func _judge(style: StringName, r: Dictionary) -> String:
	for k: String in RESULT:
		if not r.has(k): return "result has no '%s'" % k
		if typeof(r[k]) != RESULT[k]: return "result '%s' is %s" % [k, type_string(typeof(r[k]))]
	for k: String in r: if not RESULT.has(k): return "result has the unknown key '%s'" % k
	if r.hits > r.shots and r.shots > 0: return "more hits than shots"
	if r.success and (r.objectives_done != r.objectives_total): return "success with open objectives"
	var sum := 0; var most := 0
	for p: Dictionary in r.breakdown:
		sum += p.points; most += p.max
		if tr(p.key) == String(p.key): return "the evaluation names '%s' without a text" % p.key
	if most != 1000: return "the evaluation gives %d instead of 1000 points" % most
	if r.score != roundi(sum * MissionScoring.difficulty_factor(r.difficulty)): return "score %d does not follow from the evaluation (%d)" % [r.score, sum]
	var want: String = {&"win": "complete", &"die": "died", &"abort": "aborted"}.get(style, "complete")
	return "" if r.reason == want else "ended as '%s' instead of '%s'" % [r.reason, want]
