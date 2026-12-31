extends "res://qa/suites/mission_suite.gd"
## A calm, watchable run for the movie writer. "tools/qa record --map=residence --seconds=90" starts it, cuts the
## loading part off and writes an MP4. --preset=ultra --skill=route (who plays: route walks the chosen way of qa/bot/qa_film.gd,
## human and expert explore by themselves, film is the plain test bot with slow hands).
## Casting: "tools/gd headless -t 600 -- --fixed-fps 60 -- --qa=record --map=level38 --seeds=1,2,3" plays without a
## window and tells of every seed how much there would be to see.
const Film := preload("res://qa/bot/qa_film.gd")
var _view: Array[float] = []         ## metres of free sight, twenty times a second
var _light := 0.0
var _still := 0
var _rooms := {}
var _who := ""

func run() -> void:
	var headless := DisplayServer.get_name() == "headless"; load_limit = QA.number("load", 900.0)
	if not headless: Settings.set_value(&"graphics/preset", QA.arg("preset", "ultra"))
	Settings.set_value(&"game/language", QA.arg("lang", "en"))
	_who = QA.arg("skill", "route")
	if _who in ["film", "route"]: QA.args.erase("skill")
	for s: String in QA.arg("seeds", QA.arg("seed", "7")).split(","): await _film(s.to_int(), headless)

func _film(seed_: int, headless: bool) -> void:
	var cfg := make_config(QA.arg("map", "residence"), QA.arg("mode", "clearance"), QA.arg("difficulty", "regular"), seed_)
	for k: String in ["primary", "secondary", "utility"]: if QA.args.has(k): cfg.set(k, StringName(QA.args[k]))
	_view.clear(); _rooms.clear(); _light = 0.0; _still = 0; var why := await load_mission(cfg); var first := Engine.get_process_frames(); var limit := QA.number("seconds", 90.0); var played := 0.0; var fights: Array[int] = []
	if why == "":
		var bot: QABot = Film.new() if _who == "route" else Bot.new(&"film" if _who == "film" else &"win"); Game.player.set(&"controller", bot)
		for i in 30: await get_tree().process_frame                                          # the first view comes to rest
		first = Engine.get_process_frames(); var told := 0; var drawn := Engine.get_frames_drawn(); var n := 0; var kills := 0; var health := 100.0
		while Game.state == Game.State.PLAYING and Game.mission.elapsed < limit and not (bot is Film and (bot as Film).finished()):
			await get_tree().process_frame; played = Game.mission.elapsed; n += 1; health = Game.player.health if Game.player else 0.0
			if n % 3 == 0: _look()
			if Game.mission.stats.kills > kills: kills = Game.mission.stats.kills; fights.append(int(played))
			if not headless and int(played) / 10 > told: told = int(played) / 10; print("RECORD %d of %d s, %s, %d down" % [int(played), int(limit), bot.doing, kills])
		if Game.state != Game.State.PLAYING: await get_tree().create_timer(3.0).timeout              # the result sheet
		bot.release(); var lost := (Engine.get_process_frames() - first) - (Engine.get_frames_drawn() - drawn); var wide := _view.filter(func(d: float) -> bool: return d > 3.5).size() / maxf(_view.size(), 1.0)
		print("CAST seed %d: %.0f s, wide view %.0f %%, light %.2f, standing %.0f %%, down at %s s, health %d, rooms %s" % [seed_, played, wide * 100.0, _light / maxf(_view.size(), 1.0), 100.0 * _still / maxf(_view.size(), 1.0), fights, health, _rooms])
		if lost > 2 and not headless: why = "%d frames are missing in the recording, the window was covered" % lost
		elif played < minf(limit, 20.0): why = "the run was over after %.0f s" % played
	report({map = cfg.map_id, mode = cfg.mode, difficulty = cfg.difficulty.id, seed = cfg.rng_seed, first_frame = first, frames = Engine.get_process_frames() - first, played = snappedf(played, 0.1), kills = Game.mission.stats.kills if Game.mission else 0, status = "pass" if why == "" else "fail", reason = why, errors = QA.watch.take_errors()})

func _look() -> void:
	var p: Player = Game.player
	if p == null: return
	var from := p.eye_position(); var to := from + p.aim_direction() * 30.0; var hit := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Layers.SIGHT)); var room := Game.map.room_at(from)
	_view.append(from.distance_to(hit.position) if hit else 30.0); _light += Game.map.light_level(from); _still += int(p.speed() < 0.15)
	var k := String(room.room_id) if room else "none"; _rooms[k] = snappedf(_rooms.get(k, 0.0) + 0.05, 0.01)
