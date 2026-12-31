extends "res://qa/suites/mission_suite.gd"
## The whole application loop: menu, mission, pause, results, restart, abort, next mission, menu,
## and the impatient cases: starting twice, leaving while loading, pausing at the last moment.
var seen: Array[int] = []
var map_id := "training"

func run() -> void:
	Events.game_state_changed.connect(func(s: int) -> void: seen.append(s)); map_id = QA.arg("map", "training")
	await _step("open the menu", func() -> String:
		await Game.to_menu(); return "" if Game.state == Game.State.MENU else "state is %d" % Game.state)
	await _step("play to the results", func() -> String:
		var r := await play(make_config(map_id, "recovery", "recruit", 11), &"win", 900.0)
		return r.reason if r.status != "pass" and not (r.has("result") and r.result.reason == "died" and r.errors.is_empty()) else "")
	await _step("restart from the results", func() -> String:
		var old: int = Game.config.rng_seed; Game.restart_mission()
		if not await _reach(Game.State.PLAYING): return "never played again"
		if Game.config.rng_seed == old: return "the restart repeats the same seed"
		return "" if Game.mission.stats.shots == 0 and Game.player.health == Game.player.max_health and Game.mission.elapsed < 1.0 else "old state survived the restart")
	await _step("pause and resume", func() -> String:
		var before: float = Game.mission.elapsed; Game.toggle_pause()
		if not get_tree().paused: return "the tree is not paused"
		await frames(30)
		if absf(Game.mission.elapsed - before) > 0.05: return "time passed while paused"
		Game.toggle_pause(); await frames(30)
		return "" if not get_tree().paused and Game.mission.elapsed > before else "play did not go on")
	await _step("abandon while paused", func() -> String:
		Game.toggle_pause(); Game.mission.abort(); await frames(3)
		if Game.state != Game.State.RESULTS: return "state is %d" % Game.state
		if get_tree().paused: return "the tree stays paused"
		return "" if Game.last_result.reason == "aborted" and not Game.last_result.success else "wrong result")
	await _step("next mission", func() -> String:
		Game.next_mission(); var want := Game.config.map_id
		if not await _reach(Game.State.PLAYING, true): return "" if not ResourceLoader.exists(Game.maps[want].scene_path) else "the next map never started"
		return "")
	await _step("start twice", func() -> String:
		Game.start_mission(make_config(map_id, "clearance", "recruit", 3)); await frames(2); Game.start_mission(make_config(map_id, "survival", "recruit", 4))
		if not await _reach(Game.State.PLAYING): return "never played"
		await frames(20)
		if Game.config.mode != &"survival" or _in_world(MapRoot) != 1: return "%d maps in the world" % _in_world(MapRoot)
		return "")
	await _step("leave while loading", func() -> String:
		for wait: int in [0, 1, 2, 4, 9, 20, 40]:                     # every stage of loading must let go
			Game.start_mission(make_config(map_id, "clearance", "recruit", 5)); await frames(wait); await Game.to_menu(); await frames(60)
			if Game.state != Game.State.MENU: return "after %d frames: state is %s" % [wait, Game.State.keys()[Game.state]]
			if Game.mission != null or _in_world(MapRoot) > 0 or _in_world(MissionDirector) > 0: return "after %d frames: the mission still started" % wait
			if _in_world(MenuStage) != 1: return "after %d frames: %d menu stages" % [wait, _in_world(MenuStage)]
		return "")
	await _step("start while the menu opens", func() -> String:
		for wait: int in [0, 1, 2, 5]:
			Game.to_menu(); await frames(wait); Game.start_mission(make_config(map_id, "recovery", "recruit", 7))
			if not await _reach(Game.State.PLAYING): return "after %d frames: never played" % wait
			await frames(40)
			if Game.state != Game.State.PLAYING or _in_world(MapRoot) != 1 or _in_world(MenuStage) != 0: return "after %d frames: %d maps and %d menu stages in state %s" % [wait, _in_world(MapRoot), _in_world(MenuStage), Game.State.keys()[Game.state]]
		return "")
	await _step("die", func() -> String:
		var r := await play(make_config(map_id, "clearance", "realism", 21), &"die", 600.0); return r.reason)
	await _step("death beats completion", _death_beats_completion)
	await _step("buttons: training from the menu", func() -> String:
		await Game.to_menu(); await frames(20)
		for key: StringName in [&"MENU_TRAINING", &"TRAINING_START"]:
			var why := await _press(key)
			if why != "": return why
		if not await _reach(Game.State.PLAYING): return "the training never started"
		return "" if Game.config.training else "it is not the training mode")
	await _step("buttons: pause and restart", func() -> String:
		await seconds(0.5); _action(&"pause"); await frames(10)
		if Game.state != Game.State.PAUSED: return "the pause key does nothing"
		for key: StringName in [&"PAUSE_RESTART", &"PAUSE_RESTART"]:          # the second one confirms the question
			var why := await _press(key)
			if why != "": return why
		return "" if await _reach(Game.State.PLAYING) else "the restart never played")
	await _step("the click that continues does not fire", func() -> String:
		await seconds(1.5); _action(&"pause"); await frames(10); var shots: int = Game.mission.stats.shots; var ui: UiRoot = get_node("/root/Main/UI"); var b: Control = null
		if Game.state != Game.State.PAUSED: return "the pause key does nothing"
		for c in ui.screen.find_children("*", "BaseButton", true, false): if c.get(&"text_key") == &"PAUSE_CONTINUE": b = c
		var at := b.get_global_rect().get_center(); _mouse(at, true); await frames(12)
		if Game.state != Game.State.PLAYING: return "a click on it does not continue"
		_mouse(at, false); await frames(12)
		if Game.mission.stats.shots != shots: return "the click fired %d rounds" % (Game.mission.stats.shots - shots)
		_mouse(at, true); await frames(6); _mouse(at, false); await frames(6)
		return "" if Game.mission.stats.shots > shots else "the next click does not fire")
	await _step("an attempt given up is in the statistics", func() -> String:
		var before: Dictionary = Profile.totals.duplicate(); Game.start_mission(make_config(map_id, "clearance", "recruit", 6)); Game.config.training = false; await _reach(Game.State.PLAYING); await seconds(0.5); Game.restart_mission()
		if Profile.totals.missions != before.missions + 1 or Profile.totals.deaths != before.deaths: return "a restart gives %s after %s" % [Profile.totals, before]
		await _reach(Game.State.PLAYING); await seconds(0.3); var i := DamageInfo.new(); i.amount = 500.0; i.zone = &"torso"; Game.player.take_damage(i); await frames(5); Game.restart_mission()
		if Profile.totals.missions != before.missions + 2 or Profile.totals.deaths != before.deaths + 1: return "a restart after dying gives %s after %s" % [Profile.totals, before]
		return "" if await _reach(Game.State.PLAYING) else "never played again")
	await _step("buttons: results", func() -> String:
		Game.start_mission(make_config(map_id, "clearance", "recruit", 6)); await _reach(Game.State.PLAYING); await seconds(0.5); Game.mission.abort(); await frames(5)
		for a: StringName in [&"ui_accept", &"pause"]:                           # keys that were still meant for the fight
			_action(a); await frames(5)
			if Game.state != Game.State.RESULTS: return "'%s' pressed at once sends the result away" % a
		await seconds(1.0); var why := await _press(&"RESULT_RETRY")
		if why != "": return why
		if not await _reach(Game.State.PLAYING): return "retry never played"
		await seconds(0.5); Game.mission.abort(); await seconds(1.0); why = await _press(&"RESULT_MENU")
		if why != "": return why
		return "" if await _reach(Game.State.MENU) else "the menu did not open")
	await _step("back to the menu", func() -> String:
		await Game.to_menu(); await frames(5); return "" if Game.state == Game.State.MENU and not get_tree().paused else "state is %d" % Game.state)

func _in_world(kind: Script) -> int: return Game.world.get_children().filter(func(n: Node) -> bool: return is_instance_of(n, kind) and not n.is_queued_for_deletion()).size()

## Focuses a visible entry of the interface and presses it with the keyboard, like a person would.
func _press(key: StringName) -> String:
	var ui: UiRoot = get_node("/root/Main/UI"); var root: Node = ui.dialog if ui.dialog else ui.screen
	if root == null: return "no screen is open for %s" % key
	for c in root.find_children("*", "BaseButton", true, false):
		var b := c as BaseButton
		if b.get(&"text_key") != key or not b.is_visible_in_tree(): continue
		if b.disabled: return "%s is disabled" % key
		b.grab_focus(); await frames(3)
		if not b.has_focus(): return "%s cannot take the focus" % key
		_action(&"ui_accept"); await frames(6); return ""
	return "%s is not on the screen" % key

## A real mouse click, through the same door as those of the player.
func _mouse(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = get_viewport().get_final_transform() * at; e.global_position = e.position; Input.parse_input_event(e)

func _action(a: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new(); e.action = a; e.pressed = down; e.strength = float(down); Input.parse_input_event(e)

func _reach(s: Game.State, or_menu := false) -> bool:
	await wait_until(func() -> bool: return Game.state == s or (or_menu and Game.state == Game.State.MENU), load_limit); return Game.state == s

func _step(title: String, work: Callable) -> void:
	QA.watch.take_errors(); var t := now(); var why: String = await work.call(); var e := QA.watch.take_errors()
	if why == "" and not e.is_empty(): why = "%d errors in the log" % e.size()
	report({case = title, status = "pass" if why == "" else "fail", reason = why, errors = e, real_s = snappedf(now() - t, 0.1)})

## Completing and dying in the same frame, in both orders, must give one result: died.
func _death_beats_completion() -> String:
	for first: StringName in [&"complete", &"died"]:
		var why := await load_mission(make_config(map_id, "clearance", "recruit", 8))
		if why != "": return why
		var n := [0]; var count := func(_r: Dictionary) -> void: n[0] += 1
		Events.mission_finished.connect(count); await frames(10)
		var kill := func() -> void:
			var d := DamageInfo.new(); d.amount = 10000.0; Game.player.take_damage(d)
		if first == &"died": kill.call()
		Game.mission.end(&"complete")
		if first == &"complete": kill.call()
		if not await _reach(Game.State.RESULTS): Events.mission_finished.disconnect(count); return "no result"
		await seconds(3.5); Events.mission_finished.disconnect(count)
		if n[0] != 1: return "%d results" % n[0]
		if Game.last_result.reason != "died" or Game.last_result.success: return "result was %s" % Game.last_result.reason
	return ""
