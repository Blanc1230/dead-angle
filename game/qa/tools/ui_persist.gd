extends "res://qa/tools/ui_kit.gd"
## Changes every option through its row in the settings screen in one process and looks for the values in
## the next one. It refuses to run on the player's data folder: use a copy of the project whose
## custom_user_dir_name contains "uitest".
## tools/gd tool res://qa/tools/ui_persist.gd --persist --phase=write|read --file=<json>
func run() -> void:
	var where := OS.get_user_data_dir(); print("DATA ", where)
	if not QA.args.has("persist") or not "uitest" in where: print("FAIL refusing to touch the real data folder"); set_meta(&"exit_code", 1); return
	var path: String = QA.args.file; var bad := 0
	if QA.args.phase == "write":
		await boot(Vector2i(1920, 1080), 1.0); var out := {values = {}, bindings = {}}
		for tab: StringName in [&"graphics", &"camera", &"controls", &"audio", &"game", &"access"]:
			for k: StringName in Settings.DEFS:
				if not k.begins_with(String(tab) + "/") or k in [&"graphics/preset", &"camera/profile"]: continue
				ui.open(&"settings", {tab = tab}); await frames(2); var o: UiOption = (ui.screen.get(&"_rows") as Dictionary)[k]; o.call(&"_step", 1)
				if Settings.get_value(k) == Settings.DEFS[k].d: o.call(&"_step", -1)
				await frames(3)
		(ui.screen as UiScreen).leave(); Settings.rebind(&"reload", Settings.event_from_string("H")); Settings.save()
		for k: StringName in Settings.DEFS: out.values[k] = Settings.get_value(k); bad += int(out.values[k] == Settings.DEFS[k].d and k != &"camera/profile")
		out.bindings = Settings.bindings.duplicate(true); Profile.last.map = "level38"; Profile.loadout.primary = "orsk12"; Profile.custom_difficulty = {population = 1.3}; Profile.save()
		var f := FileAccess.open(path, FileAccess.WRITE); f.store_string(JSON.stringify(out)); print("WRITE options %d, still on default %d" % [out.values.size(), bad])
	else:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)); var n := 0
		for k: String in d.values:
			n += 1; var a: Variant = Settings.get_value(StringName(k)); var b: Variant = d.values[k]
			if (a is float and absf(a - float(b)) > 0.0001) or (not a is float and str(a) != str(b)): bad += 1; print("LOST ", k, " ", a, " instead of ", b)
		for a: String in d.bindings: if str(Settings.bindings[StringName(a)]) != str(d.bindings[a]): bad += 1; print("LOST key ", a)
		if Profile.last.map != "level38" or Profile.loadout.primary != "orsk12" or absf(Profile.custom_difficulty.population - 1.3) > 0.001: bad += 1; print("LOST profile")
		await boot(Vector2i(1920, 1080), 1.0); ui.open(&"settings", {tab = &"access"}); await frames(4); check_row(&"access/subtitle_size"); print("READ options %d, lost %d, locale %s" % [n, bad, TranslationServer.get_locale()])
	set_meta(&"exit_code", 1 if bad else 0)
func check_row(k: StringName) -> void: print("ROW ", k, " shows ", ((ui.screen.get(&"_rows") as Dictionary)[k] as UiOption).value_text())
