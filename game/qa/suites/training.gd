extends "res://qa/suites/mission_suite.gd"
## A pupil works through every exercise of the training round, on foot and with the real controls, runs the house and
## reads the result. A second round skips everything with the key that the screen names.
class Pupil extends "res://qa/suites/mission_bot.gd":
	const DEVICE_WAIT := 4.0
	var pulse := 0.0
	var began := {}
	var peeked: Door = null
	func foes() -> Array:
		var m := mission.mode as ModeTraining; var id := m.current(); var lesson: String = {&"FIRE": "Target_4", &"DARK": "Target_6"}.get(id, "")
		if id == &"HOUSE" or (lesson != "" and m._marks.is_empty()): return m.house.filter(func(t: TrainingTarget) -> bool: return t.alive)
		return m.targets.filter(func(t: TrainingTarget) -> bool: return t.alive and lesson != "" and String(t.name).begins_with(lesson))
	func poll(delta: float) -> PlayerCommand:
		var m := mission.mode as ModeTraining; var id := m.current(); pulse += delta
		if not began.has(id): began[id] = _time; pulse = 0.0
		if id in [&"HOUSE", &"FIRE", &"DARK"]: return super.poll(delta)
		cmd = PlayerCommand.new(); _time += delta; hands.maintain(delta); var place := m._place(); var there := place == null or feet().distance_to(place.global_position) < (1.1 if id != &"MOVE" else 0.4)
		if id == &"MOVE" and place == null: legs.go(map.objective_points[0].global_position); there = false
		if id in [&"SPRINT", &"CROUCH"]: legs.go(map.objective_points[0].global_position if feet().distance_to(map.objective_points[0].global_position) > 3.0 else mission.start.global_position); legs.walk(2, delta); cmd.crouch = id == &"CROUCH"; cmd.sprint = id == &"SPRINT"; hands.look_at(legs.outlook(), delta, 0.7); return cmd
		if id in [&"DOOR", &"PEEK"]: _use_door(id, place, delta); return cmd
		if not there:
			if place: legs.go(place.global_position)
			if not legs.walk(1, delta): hands.look_at(legs.outlook(), delta, 0.7)
			return cmd
		if place: hands.look_at(eye() - place.global_basis.z * 5.0, delta)
		var tap := pulse > 0.8
		if tap and id not in [&"LEAN", &"AIM"]: pulse = 0.0
		match id:
			&"LEAN": cmd.lean = 1.0
			&"AIM": cmd.aim = true
			&"RELOAD": cmd.reload = tap; cmd.fire_pressed = pulse > 0.3 and pulse < 0.32
			&"FIREMODE": cmd.fire_mode = tap
			&"LIGHT": cmd.flashlight = tap
			&"SWAP": cmd.slot = (2 if rig.current.slot == 1 else 1) if tap else 0
			&"UTILITY": cmd.utility = tap and _time - began[id] < DEVICE_WAIT or pulse < 0.02
		return cmd
	## Opens the nearest closed door; for the second lesson with a short press-and-hold, like a careful person.
	func _use_door(id: StringName, place: Marker3D, delta: float) -> void:
		var doors: Array = map.doors.filter(func(d: Door) -> bool: return d.usable and not d.locked and d.openness < 0.05 or d == peeked); var from := place.global_position if place else feet()
		doors.sort_custom(func(a: Door, b: Door) -> bool: return a.passage_centre().distance_to(from) < b.passage_centre().distance_to(from))
		if doors.is_empty(): return
		var d: Door = doors[0]; var side := signf((feet() - d.global_position).dot(d.global_basis.z)); var stand := d.passage_centre() + d.global_basis.z * side * 0.95
		if Vector2(stand.x - feet().x, stand.z - feet().z).length() > 0.35: legs.go(stand); cmd.move = Vector2.ZERO; legs.walk(1, delta); hands.look_at(d.handle_position(), delta, 0.7); return
		hands.look_at(d.handle_position(), delta)
		if hands.error_deg > 4.0 or not is_instance_valid(focus): pulse = 0.0; return
		if id == &"DOOR": cmd.interact_pressed = pulse > 0.4 and pulse < 0.42
		else: peeked = d; cmd.interact_pressed = pulse > 0.4 and pulse < 0.42; cmd.interact_held = pulse > 0.4 and d.openness < 0.18

func run() -> void:
	await _round("every exercise done", false); await _round("everything skipped", true)

func _round(title: String, skipping: bool) -> void:
	QA.watch.take_errors(); var cfg := make_config("training", "clearance", "recruit", int(QA.number("seed", 4))); cfg.training = true
	var why := await load_mission(cfg); var m: MissionDirector = Game.mission; var seen := {}; var times := {}; var last := &""
	if why == "":
		var bot: QABot = Pupil.new(&"win") if not skipping else Bot.new(&"idle"); Game.player.controller = bot; var mode := m.mode as ModeTraining; var brief := m.briefing_text()
		if (brief.story as String).contains("{") or brief.story == "TRAIN_BRIEF": why = "unfinished briefing: " + brief.story
		while Game.state == Game.State.PLAYING and why == "" and m.elapsed < QA.number("timeout", 300.0):
			var o := m.objective_state(); var text := String(o.key)
			if mode.current() != last: last = mode.current(); times[last] = snappedf(m.elapsed, 0.1); print("TRAINING %5.1f s  %-10s %s  at %s" % [m.elapsed, last, text, bot.feet().snappedf(0.1)]); if not skipping: await picture("training_%s" % last)
			seen[text] = true
			if text.contains("{") or text.begins_with("TRAIN_"): why = "unfinished text: " + text
			if skipping: _press_key(ModeTraining._skip_key()); await frames(4)
			else: await get_tree().process_frame
		if why == "" and Game.state == Game.State.PLAYING: why = "exercise %s was never completed" % mode.current()
		if why == "":
			var r := Game.last_result; why = _judge(&"win" if not skipping else &"abort", r); print("TRAINING result ", r)
			if not skipping and (mode.done != mode.steps.size() or r.kills != mode.house.size() or r.time <= 0.0): why = "%d of %d exercises, %d of %d targets" % [mode.done, mode.steps.size(), r.kills, mode.house.size()]
			if skipping and (mode.skipped != mode.steps.size() or r.objectives_done != 0): why = "%d of %d exercises were skipped, %d count as done" % [mode.skipped, mode.steps.size(), r.objectives_done]
			if not Profile.records.is_empty(): why = "the training entered the records"
		if why != "" and is_instance_valid(m): print("TRAINING stuck: ", bot.explain())
		bot.release()
	var e := QA.watch.take_errors()
	report({case = title, mode = &"training", status = "pass" if why == "" and e.is_empty() else "fail", reason = why if why != "" else ("%d errors in the log" % e.size() if not e.is_empty() else ""), exercises = times, result = Game.last_result if why == "" else null, errors = e})
	await Game.to_menu()

func _press_key(k: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new(); ev.physical_keycode = k; ev.keycode = k; ev.pressed = down; Input.parse_input_event(ev)
		if down: await get_tree().physics_frame; await get_tree().physics_frame
