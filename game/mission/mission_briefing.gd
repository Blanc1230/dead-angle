extends RefCounted
## What the player is told before a mission: a story chosen by the seed, an honest estimate of the opposition,
## one true observation and what nobody knows. The story also decides what a recovery mission looks for.
const RECOVERY := {                  ## map -> item of each recovery story
	&"residence": ["data_drive", "document_case", "ledger"], &"ward17": ["sample_box", "data_drive", "ledger"], &"level38": ["key_module", "document_case", "data_drive"],
}
const STORIES := {&"clearance": 2, &"survival": 2}
const LATE_STORY := 2                ## clearance: some of the opponents arrive later
var story := 1
var place_key := "ANY"               ## part of the text keys; ANY for buildings without a story
var estimate := Vector2i.ZERO
var item := "document_case"
var _d: MissionDirector

func _init(director: MissionDirector) -> void:
	_d = director; var id := StringName(director.info.id); var rng := director.stream("story")
	if not RECOVERY.has(id): return
	place_key = String(id).to_upper()
	if director.config.mode == &"recovery": story = 1 + rng.randi() % (RECOVERY[id] as Array).size(); item = RECOVERY[id][story - 1]
	else: story = 1 + rng.randi() % int(STORIES.get(director.config.mode, 1))

func has_late_arrivals() -> bool: return _d.config.mode == &"clearance" and place_key != "ANY" and story == LATE_STORY

## The number that was counted from outside: right within one to three people, never outside what the building holds.
func estimate_around(count: int, rng: RandomNumberGenerator) -> void:
	var blur := 1 + roundi(_d.difficulty.decision_quality * 2.0); var low := count - rng.randi_range(0, blur)
	estimate = Vector2i(maxi(low, _d.info.enemies_min), clampi(low + blur + 1, count, _d.info.enemies_max))
	if estimate.x == estimate.y: estimate.x = maxi(estimate.x - 1, 1)

## {place, time, conditions, story, task, observation, unknown, opposition, item}: translated, ready to show.
func text() -> Dictionary:
	var info := _d.info; var mode := String(_d.config.mode).to_upper(); var facts := {place = tr(info.name_key), time = info.time_of_day, weather = tr(info.conditions_key), a = estimate.x, b = estimate.y, n = _d.mode.planned_enemies()}
	var out := {place = facts.place, time = facts.time, conditions = facts.weather, opposition = "%d – %d" % [estimate.x, estimate.y], item = item, observation = ""}
	if _d.config.training:
		var mode_training := _d.mode as ModeTraining
		out.merge({story = tr(&"TRAIN_BRIEF").format({n = mode_training.house_targets(), skip = ModeTraining.skip_label()}), task = tr(&"TASK_TRAINING"), unknown = tr(&"TRAIN_UNKNOWN"), opposition = "0"}, true); return out
	out.story = tr(StringName("BRIEF_%s_%s_%d" % [place_key, mode, story])).format(facts); out.unknown = tr(StringName("UNKNOWN_%s_%s_%d" % [place_key, mode, story])).format(facts)
	out.task = tr({"CLEARANCE": &"OBJ_CLEAR", "RECOVERY": StringName("OBJ_FIND_" + item.to_upper()), "SURVIVAL": &"TASK_SURVIVAL"}[mode])
	if mode == "SURVIVAL": out.opposition = "≈ %d" % facts.n
	out.observation = _observation(); return out

## One fact from the real layout. Harder levels get less.
func _observation() -> String:
	var names := PackedStringArray(); var key := &"INTEL_ROOM"
	match _d.config.mode:
		&"recovery":
			key = &"INTEL_SEARCHED"
			for r in (_d.mode as ModeRecovery).empty_rooms(roundi(clampf(_d.difficulty.recovery, 0.0, 0.75) * 4.0)): _add(names, r)
		&"survival": key = &"INTEL_FIRST"; _add(names, _d.map.room_at((_d.mode as ModeSurvival).first_entry() + Vector3.UP))
		_:
			var seen := _d.living(); var rng := _d.stream("observation")
			if not seen.is_empty() and _d.difficulty.recovery > 0.0: _add(names, _d.map.room_at(seen[rng.randi() % seen.size()].global_position + Vector3.UP))
	return tr(&"INTEL_NONE") if names.is_empty() else tr(key).format({room = tr(&"LIST_COMMA").join(names)})

func _add(names: PackedStringArray, r: RoomVolume) -> void:
	if r and r.name_key != &"" and not names.has(tr(r.name_key)): names.append(tr(r.name_key))
