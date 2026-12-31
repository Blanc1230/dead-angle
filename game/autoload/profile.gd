extends Node
## Player progress: records per map/mode/difficulty, lifetime statistics and the last loadout.
const PATH := "user://profile.json"
var records: Dictionary = {}    ## "map/mode/difficulty" -> {time, grade, score, date}
var totals: Dictionary = {}
var loadout: Dictionary = {primary = "tern9", secondary = "lode9", utility = "flash"}
var custom_difficulty: Dictionary = {}
var last: Dictionary = {map = "residence", mode = "clearance", difficulty = "regular", custom_base = "professional"}
var ephemeral := false
func _enter_tree() -> void:
	ephemeral = QA.is_active() and not QA.args.has("persist")
	_reset()
	if not ephemeral: _load()
func _reset() -> void:
	records = {}
	totals = {missions = 0, successes = 0, deaths = 0, shots = 0, hits = 0, headshots = 0, neutralised = 0, damage_taken = 0.0, seconds = 0.0, waves = 0}
func key(map_id: StringName, mode: StringName, difficulty: StringName) -> String: return "%s/%s/%s" % [map_id, mode, difficulty]
func best(map_id: StringName, mode: StringName, difficulty: StringName) -> Dictionary: return records.get(key(map_id, mode, difficulty), {})
## Best record for a map over all modes and difficulties; empty when never completed.
func best_for_map(map_id: StringName) -> Dictionary:
	var out := {}
	for k: String in records:
		if k.begins_with(String(map_id) + "/") and (out.is_empty() or records[k].score > out.score): out = records[k].merged({key = k})
	return out
## Merges a mission result. Returns true when it is a new personal best.
func record_mission(r: Dictionary) -> bool:
	totals.missions += 1; totals.seconds += r.time; totals.shots += r.shots; totals.hits += r.hits
	totals.headshots += r.headshots; totals.neutralised += r.kills; totals.damage_taken += r.damage_taken; totals.waves += r.get("waves", 0)
	if r.success: totals.successes += 1
	if r.reason == "died": totals.deaths += 1
	var new_best := false
	if r.success and r.difficulty != "custom":
		var k := key(r.map, r.mode, r.difficulty); var old: Dictionary = records.get(k, {})
		if old.is_empty() or r.score > old.score:
			records[k] = {time = r.time, grade = r.grade, score = r.score, date = Time.get_date_string_from_system()}; new_best = true
	save(); return new_best
func save() -> void:
	if ephemeral: return
	var tmp := PATH + ".tmp"; var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: push_error("Profile could not be saved: %s" % error_string(FileAccess.get_open_error())); return
	f.store_string(JSON.stringify({version = 1, records = records, totals = totals, loadout = loadout, custom_difficulty = custom_difficulty, last = last}, "\t")); f.close()
	DirAccess.rename_absolute(tmp, PATH)
func _load() -> void:
	if not FileAccess.file_exists(PATH) and FileAccess.file_exists(PATH + ".tmp"): DirAccess.rename_absolute(PATH + ".tmp", PATH)      # Windows deletes the old file before it moves the new one
	if not FileAccess.file_exists(PATH): return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary: push_warning("Profile unreadable, starting fresh"); DirAccess.rename_absolute(PATH, PATH + ".corrupt"); return
	for k: String in _part(d, "records"):
		var r: Variant = d.records[k]
		if r is Dictionary and r.has_all(["time", "grade", "score"]) and k.count("/") == 2: records[k] = r
	for k: String in _part(d, "totals"): if totals.has(k) and (d.totals[k] is float or d.totals[k] is int): totals[k] = d.totals[k]
	loadout.merge(_part(d, "loadout"), true); custom_difficulty = _part(d, "custom_difficulty"); last.merge(_part(d, "last"), true)
func _part(d: Dictionary, k: String) -> Dictionary: return d[k] if d.get(k) is Dictionary else {}
## A file from another version or an edited one must not name things that do not exist. Called by Game once it knows them.
func validate(maps: Dictionary, difficulties: Dictionary, weapons: Dictionary) -> void:
	var fresh := {loadout = {primary = "tern9", secondary = "lode9", utility = "flash"}, last = {map = "residence", mode = "clearance", difficulty = "regular"}}
	for field: Array in [["primary", 1], ["secondary", 2]]:
		var w: WeaponData = weapons.get(StringName(str(loadout[field[0]])))
		if w == null or w.slot != field[1]: loadout[field[0]] = fresh.loadout[field[0]]
	if not WeaponUtilities.DEFS.has(StringName(str(loadout.utility))): loadout.utility = fresh.loadout.utility
	if not maps.has(StringName(str(last.map))): last.map = fresh.last.map
	if not StringName(str(last.mode)) in MissionConfig.MODES: last.mode = fresh.last.mode
	if last.difficulty != "custom" and not difficulties.has(StringName(str(last.difficulty))): last.difficulty = fresh.last.difficulty
	if not difficulties.has(StringName(str(last.get("custom_base")))): last.custom_base = "professional"
	var known := DifficultyData.new()
	for k: String in custom_difficulty.keys(): if known.get(k) is StringName and custom_difficulty[k] is String: custom_difficulty[k] = StringName(custom_difficulty[k])
	for k: String in custom_difficulty.keys(): if known.get(k) == null or typeof(known.get(k)) != typeof(custom_difficulty[k]) and not (known.get(k) is int and custom_difficulty[k] is float): custom_difficulty.erase(k)
