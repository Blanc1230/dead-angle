extends "res://qa/tools/ui_kit.gd"
## Pictures of every screen plus the layout check.
## tools/gd tool -w res://qa/tools/ui_shots.gd --size=1920x1080 --scale=1.0 --lang=en,zh_TW [--only=menu,settings] [--stage] [--contrast]
const ALL := ["menu", "operations", "operations:ward17", "operations:level38", "loadout", "device:5", "device:6", "device:7", "training", "statistics", "difficulty", "settings:graphics", "settings:camera", "settings:controls", "settings:audio", "settings:game", "settings:access", "dialog", "erase", "abort", "loading", "briefing", "pause", "info", "results", "died", "credits"]
func run() -> void:
	var s: String = QA.args.get("size", "1920x1080"); var scale := float(QA.args.get("scale", "1.0")); var out := "res://../docs/qa/tmp/ui/%s_%s" % [s, QA.args.get("scale", "1.0")]
	var only: PackedStringArray = str(QA.args.get("only", ",".join(ALL))).split(","); sample_profile(); if QA.args.has("contrast"): Settings.set_value(&"access/high_contrast", true); out += "_contrast"
	if QA.args.has("colour"): Settings.set_value(&"access/colorblind", QA.args.colour); out += "_" + str(QA.args.colour)
	await boot(Vector2i(s.get_slice("x", 0).to_int(), s.get_slice("x", 1).to_int()), scale)
	if QA.args.get("stage", "") == "menu": var st: Node = (load(Game.MENU_SCENE) as PackedScene).instantiate(); Game.world.add_child(st); await frames(4); st.call(&"seek", int(QA.args.get("shot", "0")), 0.5)
	elif QA.args.has("stage"): var m: Node = (load("res://maps/training/training.scn") as PackedScene).instantiate(); Game.world.add_child(m); var cam := Camera3D.new(); m.add_child(cam); cam.global_transform = (m as MapRoot).camera_marks[1].global_transform; cam.fov = 58; cam.current = true
	for lang: String in str(QA.args.get("lang", "en,zh_TW")).split(","):
		Settings.set_value(&"game/language", lang); await frames(8)
		for id in only:
			if not id in ALL: continue
			await _open(id); await frames(60); var tag := "%s %s %s x%.2f" % [id, lang, s, scale]; var n := audit(ui.dialog if ui.dialog else ui.host, tag); await shot("%s/%s_%s.png" % [out, id.replace(":", "_"), lang]); print("SHOT %s problems %d" % [tag, n]); _close()
	for p in problems: print("LAYOUT ", p)
	print("LAYOUT total %d" % problems.size()); set_meta(&"exit_code", 1 if problems.size() else 0)

func _open(id: String) -> void:
	ui.close()
	match id.get_slice(":", 0):
		"settings": ui.open(&"settings", {tab = StringName(id.get_slice(":", 1)), focus = 8})
		"operations": Profile.last.map = id.get_slice(":", 1) if ":" in id else "residence"; ui.open(&"operations")
		"device": ui.open(&"loadout", {focus = id.get_slice(":", 1).to_int()})
		"dialog": ui.open(&"menu"); await frames(2); ui.ask(&"BENCH_OFFER_TITLE", tr(&"BENCH_OFFER_BODY"), [&"BENCH_RUN", &"BENCH_SKIP"], func(_i: int) -> void: pass)
		"erase": ui.open(&"statistics"); await frames(2); ui.screen.call(&"_reset"); await frames(4); (ui.dialog.find_children("*", "UiItem", true, false)[0] as Control).grab_focus()      # the answers that turn dark red
		"abort": sample_mission(&"residence"); ui.open(&"pause"); await frames(2); ui.screen.call(&"_leave_mission"); await frames(4); (ui.dialog.find_children("*", "UiItem", true, false)[0] as Control).grab_focus()
		"loading": sample_mission(&"ward17"); ui.open(&"loading"); Events.loading_progress.emit(0.62, &"LOAD_MAP")
		"briefing", "pause": sample_mission(&"residence"); ui.open(StringName(id))
		"info": sample_mission(&"residence"); Game.state = Game.State.PLAYING; Input.action_press(&"mission_info")
		"results": sample_mission(&"residence"); ui.open(&"results")
		"died": sample_mission(&"residence"); Game.last_result.merge({success = false, reason = "died", grade = "D", new_best = false, health_left = 0.0, objectives_done = 4, kills = 4}, true); MissionScoring.evaluate(Game.last_result); ui.open(&"results")
		_: ui.open(StringName(id))
func _close() -> void:
	Input.action_release(&"mission_info"); Game.state = Game.State.MENU; ui.close()
	if ui.dialog: ui.dialog.queue_free(); ui.dialog = null
	if Game.mission: Game.mission.queue_free(); Game.mission = null
	Game.config = null
