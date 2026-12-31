extends "res://qa/suites/mission_suite.gd"
## Pictures of the game as it is played: main menu and sheets, loading, briefing, moments of a real mission and its real result.
## tools/qa pictures --app --map=residence --mode=clearance --difficulty=regular --seed=3 --out=/absolute/folder
##   [--lang=zh_TW] [--preset=high] [--sheets] (menu and all sheets first) [--every=6] (seconds between two views) [--skill=expert]
var _out := ""
var _n := 0
var _shot := false
var _next := {}                       ## kind of picture -> not before this moment of the mission

func run() -> void:
	_out = QA.arg("out", "docs/qa/tmp/pictures"); load_limit = QA.number("load", 900.0)
	if not QA.args.has("skill"): QA.args.skill = "expert"
	Settings.set_value(&"game/language", QA.arg("lang", "zh_TW")); Settings.set_value(&"graphics/preset", QA.arg("preset", "high"))
	var ui: UiRoot = get_node("/root/Main/UI"); var cfg := make_config(QA.arg("map", "residence"), QA.arg("mode", "clearance"), QA.arg("difficulty", "regular"), int(QA.number("seed", 3)))
	Profile.last.map = QA.arg("map", "residence"); Profile.last.mode = String(cfg.mode); Profile.last.difficulty = String(cfg.difficulty.id)
	if QA.args.has("sheets"):
		await Game.to_menu(); await wait_until(func() -> bool: return not ui.get(&"_cover").visible, load_limit); await seconds(3.0); await _take("menu")
		for s: Array in [[&"operations", {}], [&"loadout", {}], [&"training", {}], [&"difficulty", {}], [&"statistics", {}], [&"settings", {tab = &"graphics"}], [&"settings", {tab = &"camera"}], [&"settings", {tab = &"controls"}], [&"settings", {tab = &"audio"}], [&"settings", {tab = &"access"}], [&"credits", {}]]:
			ui.close(); ui.open(s[0], s[1]); await seconds(1.6); await _take("%s%s" % [s[0], "_" + String(s[1].tab) if s[1].has("tab") else ""])
		ui.close()
	QA.args["hold-briefing"] = "1"; Game.start_mission(cfg)
	if not await wait_until(func() -> bool: return ui.screen_id == &"loading", load_limit): report({map = cfg.map_id, status = "fail", reason = "nothing loads"}); return
	await seconds(0.5); await _take("loading")
	if not await wait_until(func() -> bool: return Game.state == Game.State.BRIEFING, load_limit): report({map = cfg.map_id, status = "fail", reason = "no briefing"}); return
	await seconds(1.8); await _take("briefing"); Game.begin_play(); await get_tree().process_frame
	var bot: QABot = Bot.new(&"win"); var p: Player = Game.player; p.set(&"controller", bot); Events.weapon_fired.connect(_on_fired); var every := QA.number("every", 6.0)
	while Game.state == Game.State.PLAYING and Game.mission.elapsed < QA.number("limit", 900.0):
		await get_tree().process_frame
		if Game.state != Game.State.PLAYING: break
		var t: float = Game.mission.elapsed; var foe := _in_view(p)
		if _shot:                                       # as a block: a one-line `if` inside would take the `elif` below
			_shot = false
			if _due("fire", t, 2.5): await _take("fire")
		elif foe and p.weapons.aim_fraction > 0.9 and _due("aim", t, 3.0): await _take("aim")
		elif foe and _due("people", t, 3.0): await _take("people")
		elif p.is_light_on() and _due("light", t, 8.0): await _take("light")
		elif _due("view", t, every): await _take("view")
	Events.weapon_fired.disconnect(_on_fired)
	await wait_until(func() -> bool: return Game.state == Game.State.RESULTS, 20.0); await seconds(2.5); await _take("results"); var r := Game.last_result; bot.release()
	report({map = cfg.map_id, mode = cfg.mode, difficulty = cfg.difficulty.id, seed = cfg.rng_seed, status = "pass" if _n > 5 else "fail", reason = "%d pictures in %s" % [_n, _out], result = r})

func _on_fired(_d: WeaponData, by: Node) -> void: _shot = _shot or by == Game.player
func _due(kind: String, t: float, gap: float) -> bool:
	if t < float(_next.get(kind, 0.0)): return false
	_next[kind] = t + gap; return true

func _in_view(p: Player) -> Enemy:
	var frame := Vector2(get_viewport().get_visible_rect().size)
	for e: Enemy in Game.mission.living():
		var at := e.global_position + Vector3.UP * 1.2
		if p.camera.is_position_behind(at) or p.eye_position().distance_to(at) > 16.0: continue
		var s := p.camera.unproject_position(at)
		if s.x > frame.x * 0.15 and s.x < frame.x * 0.85 and s.y > 0.0 and s.y < frame.y and AIDirector.current.world.clear(p.eye_position(), at): return e
	return null

func _take(what: String) -> void:
	if DisplayServer.get_name() == "headless": return
	var dir := _out if _out.is_absolute_path() else ProjectSettings.globalize_path("res://").path_join("..").path_join(_out)
	DirAccess.make_dir_recursive_absolute(dir); await RenderingServer.frame_post_draw; _n += 1
	var t := "%04d" % int(Game.mission.elapsed) if Game.mission and Game.state in [Game.State.PLAYING, Game.State.RESULTS] else "0000"
	get_viewport().get_texture().get_image().save_jpg(dir.path_join("%s_%03d_%s_%s.jpg" % [QA.arg("map", "residence"), _n, t, what]), 0.93)
