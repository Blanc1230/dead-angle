@abstract
class_name QASuite
extends Node
## Shared tools of all suites: playing one mission with a bot, waiting with limits, reporting.
var load_limit := QA.number("load", 90.0)      ## real seconds; the very first recording compiles shaders for minutes
var cases := 0
var failed := 0
@abstract func run() -> void

func report(r: Dictionary) -> void:
	cases += 1
	if r.get("status", "fail") != "pass": failed += 1
	var out := {suite = QA.args.qa}; out.merge(r)
	print("QA_RESULT ", JSON.stringify(out))

func now() -> float: return Time.get_ticks_usec() / 1e6

## Waits until check() is true. False when `limit` real seconds have passed.
func wait_until(check: Callable, limit: float) -> bool:
	var end := now() + limit
	while not check.call():
		if now() > end: return false
		await get_tree().process_frame
	return true

func seconds(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout

func make_config(map_id: String, mode: String, difficulty: String, rng_seed: int) -> MissionConfig:
	var c := MissionConfig.new(); c.map_id = StringName(map_id); c.mode = StringName(mode); c.rng_seed = rng_seed
	c.difficulty = Game.difficulty(StringName(difficulty)); c.primary = StringName(QA.arg("primary", "halden6")); c.secondary = StringName(QA.arg("secondary", "lode9"))
	c.utility = StringName(QA.arg("utility", "flash")); c.training = QA.args.has("training")
	return c

func load_mission(cfg: MissionConfig) -> String:
	Game.start_mission(cfg)
	if not await wait_until(func() -> bool: return Game.state in [Game.State.PLAYING, Game.State.MENU], load_limit): return "loading took more than %d s" % load_limit
	return "" if Game.state == Game.State.PLAYING else "the map did not load"

## One mission from loading to the result. style: win, die, abort, idle.
func play(cfg: MissionConfig, style: StringName, limit: float) -> Dictionary:
	QA.watch.take_errors(); QA.watch.take_warnings()
	var out := {map = cfg.map_id, mode = cfg.mode if not cfg.training else &"training", difficulty = cfg.difficulty.id, seed = cfg.rng_seed, style = style, status = "fail", reason = ""}
	var finishes := [0]; var count := func(_r: Dictionary) -> void: finishes[0] += 1
	Events.mission_finished.connect(count)
	var t0 := now(); out.reason = await load_mission(cfg); out.load_s = snappedf(now() - t0, 0.01); t0 = now()
	if out.reason == "":
		var bot := QABot.new(style); Game.player.set(&"controller", bot)
		if QA.args.has("story"): _tell_story()
		var give_up := t0 + QA.number("real", 240.0); var next_picture := 0.0
		while Game.state != Game.State.RESULTS and out.reason == "":
			await get_tree().process_frame
			if QA.args.has("snap") and Game.mission and Game.mission.elapsed >= next_picture: next_picture = Game.mission.elapsed + QA.number("snap", 5.0); await picture("%s_%s_%03d" % [cfg.map_id, out.mode, int(Game.mission.elapsed)])
			if Game.mission == null: out.reason = "the mission vanished"
			elif Game.mission.elapsed > limit: out.reason = "timeout after %d game seconds" % limit
			elif now() > give_up: out.reason = "timeout after %d real seconds" % (now() - t0)
		if out.reason != "": out.stuck = bot.explain()
		else:
			for i in 90: await get_tree().process_frame            # nothing may finish the mission twice
			out.result = Game.last_result
			out.reason = _judge(style, Game.last_result)
			var least: int = (Game.maps[cfg.map_id] as MapInfo).enemies_min
			if out.reason == "" and not cfg.training and Game.last_result.enemies_total < least: out.reason = "only %d opponents were placed, the map promises %d" % [Game.last_result.enemies_total, least]
			if finishes[0] != 1: out.reason = "mission_finished was emitted %d times" % finishes[0]
		out.bot = bot.statistics()
		out.game_s = snappedf(Game.mission.elapsed, 0.1) if Game.mission else 0.0; out.real_s = snappedf(now() - t0, 0.1)
		bot.release()
	Events.mission_finished.disconnect(count)
	out.errors = QA.watch.take_errors(); out.warnings = QA.watch.take_warnings().size(); out.notes = QA.watch.take_notes()
	if out.reason == "" and not out.errors.is_empty(): out.reason = "%d errors in the log" % out.errors.size()
	if out.reason == "": out.status = "pass"
	return out

const KEYS := {success = TYPE_BOOL, reason = TYPE_STRING, map = TYPE_STRING_NAME, mode = TYPE_STRING_NAME, difficulty = TYPE_STRING_NAME, time = TYPE_FLOAT, shots = TYPE_INT, hits = TYPE_INT, headshots = TYPE_INT, kills = TYPE_INT,
	enemies_total = TYPE_INT, damage_taken = TYPE_FLOAT, health_left = TYPE_FLOAT, ammo_left = TYPE_INT, objectives_done = TYPE_INT, objectives_total = TYPE_INT, waves = TYPE_INT, score = TYPE_INT, grade = TYPE_STRING, new_best = TYPE_BOOL}
## Checks the ending and the result contract. Empty text means everything holds.
func _judge(style: StringName, r: Dictionary) -> String:
	for k: String in KEYS:
		if not r.has(k): return "result has no '%s'" % k
		if typeof(r[k]) != KEYS[k]: return "result '%s' is %s" % [k, type_string(typeof(r[k]))]
	for k: String in r:
		if not KEYS.has(k): return "result has the unknown key '%s'" % k
	if r.hits > r.shots and r.shots > 0: return "more hits than shots"
	if r.success and (r.objectives_done != r.objectives_total): return "success with open objectives"
	var want: String = {&"win": "complete", &"die": "died", &"abort": "aborted"}.get(style, "complete")
	if r.reason != want: return "ended as '%s' instead of '%s'" % [r.reason, want]
	return ""

## --story: one line per event, to understand how a mission went.
func _tell_story() -> void:
	var p: Player = Game.player; var m: MissionDirector = Game.mission
	var say := func(text: String) -> void:
		if is_instance_valid(m) and is_instance_valid(p): print("STORY %6.2f hp %3.0f %s  %s" % [m.elapsed, p.health, p.global_position.snappedf(0.1), text])
	var on := func(sig: Signal, f: Callable) -> void:
		sig.connect(f); m.tree_exiting.connect(func() -> void: sig.disconnect(f))
	on.call(Events.wave_changed, func(w: int, t: int, r: bool, s: float) -> void: if not r or s >= 13.9: say.call("wave %d/%d resting %s" % [w, t, r]))
	on.call(Events.objective_updated, func(k: StringName, d: int, t: int, _p: Variant) -> void: say.call("objective %s %d/%d" % [k, d, t]))
	on.call(Events.enemy_spawned, func(e: Enemy) -> void: say.call("%s %s %s enters at %s, %.1f m away" % [e.name, e.personality, e.weapon_id, e.global_position.snappedf(0.1), e.global_position.distance_to(p.global_position)]))
	on.call(Events.enemy_state_changed, func(e: Enemy, s: StringName) -> void: say.call("%s %s at %.1f m" % [e.name, s, e.global_position.distance_to(p.global_position)]))
	on.call(Events.enemy_died, func(e: Enemy, i: DamageInfo) -> void: say.call("%s down by %s %s" % [e.name, i.source.name if i.source else &"?", i.zone]))
	on.call(Events.player_damaged, func(i: DamageInfo, h: float) -> void: say.call("hurt by %s %s %.0f -> %.0f, seen by the bot: %s" % [i.source.name if i.source else &"?", i.zone, i.amount, h, i.source in p.controller._seen if p.controller is QABot else false]))
	on.call(Events.weapon_fired, func(w: WeaponData, by: Node) -> void:
		if by == p: say.call("fires %s, aim off by %.1f deg, sights %.2f, ends at %s (%.1f m) in '%s'" % [w.id, p.controller.hands.error_deg if p.controller is QABot else 0.0, p.weapons.aim_fraction, p.weapons.fire.last.end.snappedf(0.01), p.eye_position().distance_to(p.weapons.fire.last.end), p.weapons.fire.last.zone]))
	on.call(Events.door_changed, func(d: Node, o: bool, by: Node) -> void: say.call("%s %s by %s" % [d.name, "opened" if o else "closed", by.name if by else &"?"]))

## Saves what is on the screen. Does nothing without a window.
func picture(title: String) -> String:
	if DisplayServer.get_name() == "headless": return ""
	var dir := QA.arg("out", "docs/qa/tmp/mission"); var root := ProjectSettings.globalize_path("res://").path_join("..")
	if not dir.is_absolute_path(): dir = root.path_join(dir)
	DirAccess.make_dir_recursive_absolute(dir); await RenderingServer.frame_post_draw
	var file := dir.path_join(title + ".png"); get_viewport().get_texture().get_image().save_png(file); return file

func frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func memory() -> Dictionary:
	return {static_mb = snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.01), nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		objects = int(Performance.get_monitor(Performance.OBJECT_COUNT)), resources = int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), video_mb = snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1), bodies = int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))}
