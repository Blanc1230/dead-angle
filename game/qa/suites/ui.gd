extends QASuite
## Pictures of every screen in every language, and a check of what is written on them.
## --qa=ui --screen=all|menu,settings,hud,.. --lang=en,zh_TW --out=<dir>. Works without a window too (checks only).
const FROM_MENU := ["menu", "operations", "difficulty", "loadout", "training", "statistics", "settings", "benchmark", "credits"]
const IN_MISSION := ["briefing", "hud", "pause", "results"]
var ui: UiRoot

func run() -> void:
	ui = get_node("/root/Main/UI")
	var want := QA.arg("screen", "all"); var names: Array = FROM_MENU + IN_MISSION if want == "all" else Array(want.split(",", false))
	for lang: String in QA.arg("lang", "en,zh_TW").split(",", false):
		Settings.set_value(&"game/language", lang); await Game.to_menu(); await frames(10)
		for n: String in names.filter(func(x: String) -> bool: return x not in IN_MISSION):
			if not UiRoot.SCREENS.has(StringName(n)): report({screen = n, status = "fail", reason = "unknown screen"}); continue
			ui.close(); ui.open(&"menu")
			if n != "menu": ui.open(StringName(n))
			await _shoot(n, lang)
		var mission := names.filter(func(x: String) -> bool: return x in IN_MISSION)
		if mission.is_empty(): continue
		var why := await load_mission(make_config(QA.arg("map", "training"), QA.arg("mode", "recovery"), "regular", 5))
		if why != "": report({screen = ",".join(mission), lang = lang, status = "fail", reason = why}); continue
		if "hud" in mission: await seconds(1.5); await _shoot("hud", lang)
		if "pause" in mission: Game.toggle_pause(); await _shoot("pause", lang); Game.toggle_pause()
		if "briefing" in mission: ui.open(&"briefing"); await _shoot("briefing", lang); ui.close()
		if "results" in mission: Game.mission.abort(); await _shoot("results", lang)

func _shoot(n: String, lang: String) -> void:
	await get_tree().create_timer(0.6, true, false, true).timeout; await frames(12); var file := await picture("ui_%s_%s" % [n, lang])
	var faults := lint(ui.host); var errors := QA.watch.take_errors(); var why := "; ".join(faults.slice(0, 6))
	if why == "" and not errors.is_empty(): why = "%d errors in the log" % errors.size()
	report({screen = n, lang = lang, file = file, status = "pass" if why == "" else "fail", reason = why, faults = faults, errors = errors})

## Keys that were never translated, text cut off by its box, text outside the screen.
func lint(root: Control) -> PackedStringArray:
	var faults := PackedStringArray(); var key := RegEx.create_from_string("^[A-Z][A-Z0-9]*(_[A-Z0-9]+)+$"); var view := root.get_viewport().get_visible_rect()
	for c: Control in root.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or not (c is Label or c is Button): continue
		var raw: String = c.get(&"text"); var shown := c.atr(raw)
		if shown == "": continue
		if key.search(shown): faults.append("untranslated %s" % shown); continue
		var box := c.get_global_rect(); var clipped := false; var p := c.get_parent()
		while p is Control:
			if p is ScrollContainer: clipped = true; break                  # may lie outside, it can be scrolled
			p = p.get_parent()
		if not clipped and not view.grow(1.0).encloses(box) and box.size.x > 0.0: faults.append("'%s' leaves the screen (%s)" % [shown.left(24), box])
		if c is Label and (c as Label).autowrap_mode == TextServer.AUTOWRAP_OFF and not (c as Label).clip_text and (c as Label).get_minimum_size().x > box.size.x + 1.0: faults.append("'%s' is wider than its box" % shown.left(24))
	return faults
