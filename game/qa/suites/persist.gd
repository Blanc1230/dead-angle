extends QASuite
## Settings and profile across a relaunch. Two process runs in a private home folder (tools/qa does
## this): --qa=persist --persist --phase=write, then --phase=verify.
const CHANGES := {&"camera/fov": 97.0, &"audio/master": 0.37, &"game/language": "en", &"controls/invert_y": true, &"graphics/shadows": "low", &"access/subtitle_size": 1.4}

func run() -> void:
	if not QA.args.has("persist"): report({status = "fail", reason = "--persist is missing, files would not be written"}); return
	var phase := QA.arg("phase", "write"); var home := OS.get_environment("HOME")
	if not home.contains("qa_home"): report({status = "fail", reason = "refusing to touch the real profile in " + home}); return
	if phase == "write": _write()
	else: _verify()

## Every number of the custom difficulty, away from its preset.
func _custom() -> Dictionary:
	var out := {}; var d: DifficultyData = Game.difficulties[&"recruit"]; var group := ""
	for p in d.get_property_list():
		if p.usage & PROPERTY_USAGE_GROUP: group = p.name; continue
		if not p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE or group not in ["Opponents", "Player"] or p.name == "score_factor": continue
		var r: PackedStringArray = p.hint_string.split(",")
		match p.type:
			TYPE_BOOL: out[p.name] = not d.get(p.name)
			TYPE_STRING_NAME: out[p.name] = "minimal"
			TYPE_INT: out[p.name] = 4 if d.get(p.name) != 4 else 5
			_: out[p.name] = snappedf(lerpf(r[0].to_float(), r[1].to_float(), 0.37), 0.01)
	return out

func _write() -> void:
	for k: StringName in CHANGES: Settings.set_value(k, CHANGES[k])
	var key := InputEventKey.new(); key.physical_keycode = KEY_J; Settings.rebind(&"reload", key); Settings.save()
	var r := {success = true, reason = "complete", map = &"training", mode = &"recovery", difficulty = &"veteran", time = 187.5, shots = 40, hits = 21, headshots = 5, kills = 6, enemies_total = 6, damage_taken = 35.0, health_left = 65.0, ammo_left = 80, objectives_done = 2, objectives_total = 2, waves = 0, score = 1212, grade = "A", new_best = false}
	var best := Profile.record_mission(r); Profile.loadout.primary = "kitec"; Profile.last.map = "ward17"; Profile.custom_difficulty = _custom(); Profile.last.custom_base = "recruit"; Profile.save()
	var why := "" if best else "the first record is not a new best"
	for p: String in ["user://settings.cfg", "user://profile.json"]:
		if not FileAccess.file_exists(p): why = p + " was not written"
	report({case = "write", status = "pass" if why == "" else "fail", reason = why, folder = OS.get_user_data_dir(), errors = QA.watch.take_errors()})

func _verify() -> void:
	var wrong := PackedStringArray()
	for k: StringName in CHANGES:
		var v: Variant = Settings.get_value(k)
		if (absf(v - CHANGES[k]) > 0.001) if v is float else (v != CHANGES[k]): wrong.append("%s is %s" % [k, v])
	if Settings.bindings[&"reload"] != ["J"]: wrong.append("reload is bound to %s" % [Settings.bindings[&"reload"]])
	if TranslationServer.get_locale() != "en": wrong.append("locale is " + TranslationServer.get_locale())
	var b := Profile.best(&"training", &"recovery", &"veteran")
	if int(b.get("score", 0)) != 1212 or b.get("grade", "") != "A": wrong.append("record is %s" % b)
	if int(Profile.totals.missions) != 1 or int(Profile.totals.shots) != 40: wrong.append("totals are %s" % Profile.totals)
	if Profile.loadout.primary != "kitec" or Profile.last.map != "ward17": wrong.append("loadout or last mission lost")
	var own := _custom(); var used := Game.difficulty(&"custom")
	if own.size() < 19: wrong.append("only %d custom values" % own.size())
	for k: String in own:
		var v: Variant = used.get(k)
		if (absf(v - own[k]) > 0.001) if v is float else (str(v) != str(own[k])): wrong.append("custom %s is %s instead of %s" % [k, v, own[k]])
	if Profile.last.custom_base != "recruit": wrong.append("the preset behind the custom values is %s" % Profile.last.custom_base)
	# a damaged or foreign profile: what is unknown falls back, what is good stays
	var f := FileAccess.open(Profile.PATH, FileAccess.WRITE); f.store_string('{"records": {"residence/clearance/regular": {"time": 60.0, "grade": "A", "score": 800}, "nonsense": 4}, "totals": {"missions": "many", "shots": 12}, "loadout": {"primary": "lode9", "secondary": "none", "utility": 5}, "last": {"map": "atlantis", "mode": "race"}, "custom_difficulty": {"hearing": 0.5, "wings": 2}}'); f.close()
	Profile._reset(); Profile._load(); Profile.validate(Game.maps, Game.difficulties, Game.weapons)
	if Profile.records.size() != 1 or int(Profile.totals.missions) != 0 or int(Profile.totals.shots) != 12: wrong.append("a damaged profile gives records %s and totals %s" % [Profile.records, Profile.totals])
	if Profile.loadout != {primary = "tern9", secondary = "lode9", utility = "flash"} or Profile.last.map != "residence" or Profile.last.mode != "clearance": wrong.append("a damaged profile gives %s and %s" % [Profile.loadout, Profile.last])
	if Profile.custom_difficulty != {"hearing": 0.5}: wrong.append("a damaged profile gives the difficulty %s" % Profile.custom_difficulty)
	report({case = "verify", status = "pass" if wrong.is_empty() else "fail", reason = "; ".join(wrong), errors = QA.watch.take_errors()})
