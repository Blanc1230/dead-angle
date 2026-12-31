extends "res://qa/tools/ui_kit.gd"
## Presses everything with real input events and checks that something happens; walks the whole flow of a
## mission; checks that every control can be reached with the keyboard alone.
## tools/gd tool res://qa/tools/ui_walk.gd [--part=menus|options|bindings|flow]
var failed := 0
var passed := 0
func check(ok: bool, what: String) -> void:
	if ok: passed += 1
	else: failed += 1; print("FAIL ", what)

func key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new(); e.keycode = code; e.physical_keycode = code; e.pressed = down; Input.parse_input_event(e); view.push_input(e); await frames(1)
	await frames(2)
func click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var m := InputEventMouseMotion.new(); m.position = at; m.global_position = at; view.push_input(m, true); await frames(1)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = button; e.pressed = down; e.position = at; e.global_position = at; view.push_input(e, true); await frames(1)
	await frames(2)
func centre(c: Control) -> Vector2: return c.get_global_rect().get_center()
func focus() -> Control: return view.gui_get_focus_owner()

func run() -> void:
	var part: String = QA.args.get("part", "menus"); sample_profile(); QA.args.erase("qa"); await boot(Vector2i(1920, 1080), 1.0); ui.set(&"_asked_benchmark", true); Settings.set_value(&"access/reduced_motion", true); ui.open(&"menu"); await frames(4)
	match part:
		"menus": await _menus()
		"options": await _options()
		"bindings": await _bindings()
		"flow": await _flow()
	print("WALK %s passed %d failed %d" % [part, passed, failed]); set_meta(&"exit_code", 1 if failed else 0)

# ---------------------------------------------------------------- menus
func _menus() -> void:
	var expect := [&"", &"operations", &"loadout", &"training", &"statistics", &"settings", &""]
	for i in range(1, 6):
		for n in 7: if ui.screen.focusables().find(focus()) != i: await key(KEY_DOWN)
		check(ui.screen.focusables().find(focus()) == i, "menu entry %d focused by keyboard" % i); await key(KEY_ENTER); check(ui.screen_id == expect[i], "Enter opens %s, got %s" % [expect[i], ui.screen_id])
		_reach(ui.screen_id); await key(KEY_ESCAPE); check(ui.screen_id == &"menu", "Escape returns from %s" % expect[i]); check(ui.screen.focusables().find(focus()) == i, "focus is back on entry %d" % i)
	_reach(&"menu"); await key(KEY_ESCAPE); check(ui.dialog != null, "Escape asks before leaving"); await key(KEY_ESCAPE); check(ui.dialog == null, "Escape closes the question")
	await key(KEY_C); check(ui.screen_id == &"credits", "C opens the credits"); _reach(&"credits"); await key(KEY_ESCAPE)
	for id: StringName in [&"operations", &"loadout", &"training", &"statistics", &"difficulty", &"settings"]:
		ui.open(id); await frames(3); _reach(id); await _press_all(id); ui.back(); await frames(2)
	await _arrows(); await _own_numbers(); await _pages()

## With the largest interface the end of some sheets lies below the edge. Page Down must reach it, and the sheet must say so.
func _pages() -> void:
	view.size_2d_override = Vector2i(1371, 771); await frames(20)
	for id: StringName in [&"results", &"briefing", &"credits"]:
		if id != &"credits": sample_mission(&"residence")
		ui.close(); ui.open(id); await frames(10); var area: ScrollContainer = ui.screen.get(&"_area"); var bar := area.get_v_scroll_bar(); var most := bar.max_value - bar.page; check(most > 2.0, "%s does not fit at 140 %%" % id)
		check(ui.screen.find_children("*", "UiHint", true, false).any(func(h: UiHint) -> bool: return h.text_key == &"UI_SCROLL" and h.is_visible_in_tree()), "%s names the keys that scroll" % id)
		await _hold(KEY_PAGEDOWN, func() -> bool: return area.scroll_vertical >= minf(most, 400.0) - 1.0); check(area.scroll_vertical >= minf(most, 400.0) - 1.0, "Page Down shows the end of %s: %d of %d" % [id, area.scroll_vertical, most]); await _hold(KEY_PAGEUP, func() -> bool: return area.scroll_vertical <= 0); check(area.scroll_vertical <= 0, "Page Up returns on %s" % id)
		ui.close(); Game.config = null
		if Game.mission: Game.mission.queue_free(); Game.mission = null
	view.size_2d_override = Vector2i(1920, 1080); await frames(20); ui.open(&"menu"); await frames(3)

func _hold(code: Key, until: Callable) -> void:
	var e := InputEventKey.new(); e.keycode = code; e.physical_keycode = code; e.pressed = true; Input.parse_input_event(e); var end := Time.get_ticks_msec() + 3000
	while not until.call() and Time.get_ticks_msec() < end: await frames(1)
	var r := e.duplicate() as InputEventKey; r.pressed = false; Input.parse_input_event(r); await frames(2)

## Numbers of the player's own are not thrown away without a question; as long as there are none, nobody asks.
func _own_numbers() -> void:
	Profile.custom_difficulty = {}; ui.open(&"difficulty", {base = "professional", focus = -1}); await frames(3)
	await _press(&"DIFF_VETERAN"); check(ui.dialog == null and is_equal_approx(Profile.custom_difficulty.awareness, (Game.difficulties[&"veteran"] as DifficultyData).awareness), "another start without own numbers needs no question")
	Profile.custom_difficulty.population = 1.45; await _press(&"DIFF_RECRUIT"); check(ui.dialog != null and Profile.custom_difficulty.population == 1.45, "own numbers ask first"); await key(KEY_ESCAPE); check(Profile.custom_difficulty.population == 1.45, "Escape keeps them")
	await _press(&"DIFF_RECRUIT"); await _press(&"DIFF_REPLACE"); check(ui.dialog == null and is_equal_approx(Profile.custom_difficulty.population, (Game.difficulties[&"recruit"] as DifficultyData).population) and Profile.last.custom_base == "recruit", "the answer replaces them: %s" % Profile.custom_difficulty.population); ui.back(); await frames(2); sample_profile()

## The arrow keys carry the choice along inside a list and never across its border; in the loadout only Enter equips.
func _arrows() -> void:
	sample_profile(); Profile.last.mode = "survival"; Profile.custom_difficulty = {}; ui.open(&"operations", {focus = -1}); await frames(3); var terms := func() -> String: return "%s/%s/%s" % [Profile.last.map, Profile.last.mode, Profile.last.difficulty]
	for step: Array in [[KEY_RIGHT, &"MODE_SURVIVAL"], [KEY_RIGHT, &"DIFF_PROFESSIONAL"], [KEY_RIGHT, &"MENU_DEPLOY"], [KEY_LEFT, &"DIFF_PROFESSIONAL"], [KEY_LEFT, &"MODE_SURVIVAL"], [KEY_LEFT, &"MAP_RESIDENCE"]]:
		await key(step[0]); check(focus() is UiItem and (focus() as UiItem).text_key == step[1], "%s leads to %s, not to %s" % [OS.get_keycode_string(step[0]), step[1], _text(focus())]); check(terms.call() == "residence/survival/professional", "%s keeps the terms: %s" % [OS.get_keycode_string(step[0]), terms.call()])
	await key(KEY_DOWN); check(terms.call() == "ward17/survival/professional", "down takes the next building: %s" % terms.call()); await key(KEY_RIGHT); await key(KEY_UP); check(terms.call() == "ward17/recovery/professional", "up takes the mission above: %s" % terms.call()); await key(KEY_RIGHT)
	for i in 3: await key(KEY_DOWN)
	check(terms.call() == "ward17/recovery/custom" and ui.screen_id == &"operations", "down to the custom level stays on the sheet: %s, %s" % [terms.call(), ui.screen_id]); check(is_equal_approx(Game.difficulty(&"custom").population, (Game.difficulties[&"professional"] as DifficultyData).population), "without own numbers the custom level is the one it would start from")
	await key(KEY_ENTER); check(ui.screen_id == &"difficulty", "Enter on it opens the numbers"); await key(KEY_ESCAPE); await _stroll(&"operations"); ui.back(); await frames(2)
	sample_profile(); Profile.loadout = {primary = "tern9", secondary = "lode9", utility = "flash"}; ui.open(&"loadout", {focus = -1}); await frames(3); var items: Dictionary = ui.screen.get(&"_items")
	for i in 8: if focus() != items[&"decoy"]: await key(KEY_DOWN)
	check(focus() == items[&"decoy"] and Profile.loadout == {primary = "tern9", secondary = "lode9", utility = "flash"}, "walking down the loadout equips nothing: %s" % Profile.loadout); await key(KEY_ENTER)
	check(Profile.loadout == {primary = "tern9", secondary = "lode9", utility = "decoy"}, "Enter equips: %s" % Profile.loadout); await _stroll(&"loadout"); ui.back(); await frames(2); sample_profile()

## Every entry with real key presses, whichever way the lists send the focus.
func _stroll(id: StringName) -> void:
	var seen := {focus(): true}; var open: Array[Control] = [focus()]
	while not open.is_empty():
		var c: Control = open.pop_back()
		for k: Key in [KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN]:
			c.grab_focus(); await key(k); if not seen.has(focus()): seen[focus()] = true; open.append(focus())
	for c in ui.screen.focusables(): check(seen.has(c), "%s: no key press leads to %s" % [id, _text(c)])

## Follows the engine's own focus graph from the first focus.
func _reach(id: StringName) -> void:
	var all := ui.screen.focusables(); var start := focus(); var seen := {start: true}; var open: Array[Control] = [start]
	while not open.is_empty():
		var c: Control = open.pop_back()
		if c == null: continue
		for n: Control in [c.find_valid_focus_neighbor(SIDE_LEFT), c.find_valid_focus_neighbor(SIDE_TOP), c.find_valid_focus_neighbor(SIDE_RIGHT), c.find_valid_focus_neighbor(SIDE_BOTTOM)]:
			if n and not seen.has(n): seen[n] = true; open.append(n)
	for c in all: check(seen.has(c), "%s: arrows never reach %s" % [id, _text(c)])

func _state() -> String:
	var s := "%s|%s|%s|%s|%s|%s" % [ui.screen_id, ui.dialog != null, Profile.last, Profile.loadout, Profile.custom_difficulty, Settings.get(&"_values")]
	for c in ui.screen.focusables(): if c is UiItem: s += "%s%s," % [(c as UiItem).selected, c.has_focus()]
	return s + str((ui.screen.get(&"_shown")))

func _press_all(id: StringName) -> void:
	var n := ui.screen.focusables().size(); var hits := 0
	for i in n:
		if ui.screen_id != id: ui.open(id); await frames(3)
		var c := ui.screen.focusables()[i] if i < ui.screen.focusables().size() else null
		if not c is UiItem or (c as UiItem).disabled or (c as UiItem).look == UiItem.Look.ACTION: continue      # starting a mission belongs to --part=flow
		var label := _text(c); var was := (c as UiItem).selected; c.grab_focus(); await frames(1); var before := _state(); await click(centre(c)); var after := _state(); hits += 1
		check(before != after or was, "%s: pressing %s does nothing" % [id, label])
		if ui.dialog: await key(KEY_ESCAPE)
		if ui.screen_id != id: ui.stack.clear(); ui.open(id); await frames(3)
	for h: UiHint in ui.screen.find_children("*", "UiHint", true, false): check(h.is_visible_in_tree() or h.text_key == &"UI_SCROLL", "%s hint visible" % id)      # that one is there while something is hidden
	print("  %s: %d controls, %d pressed" % [id, n, hits])

# ---------------------------------------------------------------- options
func _options() -> void:
	# a lower resolution takes lines away from the 3D picture, the native one leaves a preset all of them
	Settings.set_value(&"graphics/window_mode", "fullscreen")
	for p: String in Settings.PRESETS:
		var lines := []
		for r: String in ["native", "1600x900", "1280x720"]: Settings.set_value(&"graphics/resolution", r); lines.append(Settings.preset_scale(p) * float(Settings.call(&"_target_lines")))
		check(absf(lines[0] - Settings.PRESETS[p].lines) < 6.0 and lines[1] < lines[0] * 0.9 and lines[2] < lines[1] * 0.9, "resolutions of %s: %s" % [p, lines])
	Settings.reset_to_defaults(false); Settings.set_value(&"access/reduced_motion", true); check(Settings.call(&"_sanitize", &"graphics/vsync", "adaptive") == "on", "a value of an older version becomes the default")
	# a small window does not shrink the interface with it, a large one leaves it as the player has chosen
	var w := get_window(); var was := w.size
	for v: Array in [[Vector2i(1280, 720), 1.0, 1.4], [Vector2i(1600, 900), 1.0, 1.2], [Vector2i(1920, 1080), 1.0, 1.0], [Vector2i(3024, 1898), 1.0, 1.0], [Vector2i(3024, 1898), 1.25, 1.25], [Vector2i(1600, 900), 1.4, 1.4]]:
		w.size = v[0]; Settings.set_value(&"access/ui_scale", v[1]); Settings.call(&"_fit_interface"); check(is_equal_approx(w.content_scale_factor, v[2]), "window %s with %d %%: factor %.3f instead of %.2f" % [w.size, v[1] * 100.0, w.content_scale_factor, v[2]])
	w.size = was; Settings.set_value(&"access/ui_scale", 1.0); await frames(4)
	for tab: StringName in [&"graphics", &"camera", &"controls", &"audio", &"game", &"access"]:
		ui.open(&"settings", {tab = tab, focus = -1}); await frames(3); var count := 0
		for k: StringName in Settings.DEFS:
			if not k.begins_with(String(tab) + "/"): continue
			var rows: Dictionary = ui.screen.get(&"_rows"); check(rows.has(k), "%s has a row" % k)
			if not rows.has(k): continue
			count += 1; var o: UiOption = rows[k]; o.grab_focus(); await frames(1); var v0: Variant = Settings.get_value(k); var t0 := o.value_text()
			await key(KEY_RIGHT); var moved := 1
			if Settings.get_value(k) == v0: await key(KEY_LEFT); moved = -1
			await frames(4); rows = ui.screen.get(&"_rows"); o = rows[k]; check(Settings.get_value(k) != v0, "%s changes with the arrow keys" % k); check(o.value_text() != t0 and o.value == Settings.get_value(k), "%s shows the new value" % k)
			await key(KEY_LEFT if moved > 0 else KEY_RIGHT); await frames(4); check(Settings.get_value(k) == v0, "%s returns to its value" % k)
			rows = ui.screen.get(&"_rows"); o = rows[k]; o.grab_focus(); await frames(2)
			await click(o.get_global_rect().position + Vector2(o.size.x * 0.74 if o.call(&"_is_scale") else o.size.x * 0.5, o.size.y * 0.5)); await frames(4)
			check(Settings.get_value(k) != v0, "%s changes with the mouse" % k); Settings.set_value(k, v0); await frames(4)
			check(TranslationServer.translate(StringName("SETD_" + String(k).replace("/", "_").to_upper())).length() > 4, "%s is explained" % k)
		print("  %s: %d options" % [tab, count]); Settings.reset_to_defaults(false); Settings.set_value(&"access/reduced_motion", true); ui.back(); await frames(4)

# ---------------------------------------------------------------- key bindings
func _bindings() -> void:
	ui.open(&"settings", {tab = &"controls"}); await frames(3)
	for a: StringName in Settings.ACTIONS: check((ui.screen.get(&"_rows") as Dictionary).has(a), "row for %s" % a)
	await _bind(&"reload", KEY_B); check(Settings.bindings[&"reload"] == ["B"], "reload is on B"); check(InputMap.event_is_action(_ev(KEY_B), &"reload"), "the input map follows")
	await _bind(&"reload", KEY_ESCAPE); check(Settings.bindings[&"reload"] == ["B"], "Escape cancels")
	await _bind(&"reload", KEY_G); check(ui.dialog != null, "a taken key asks"); await _answer(0); check(Settings.bindings[&"reload"] == ["G"] and Settings.bindings[&"utility"] == ["B"], "exchange: %s %s" % [Settings.bindings[&"reload"], Settings.bindings[&"utility"]])
	await _bind(&"reload", KEY_T); await _answer(1); check(Settings.bindings[&"reload"] == ["T"] and (Settings.bindings[&"flashlight"] as Array).is_empty(), "take it leaves the other empty"); check(UiStyle.key_label(&"flashlight") == TranslationServer.translate(&"KEY_UNBOUND"), "an empty key is named")
	await _bind(&"reload", KEY_V); await _answer(2); check(Settings.bindings[&"reload"] == ["T"], "cancel keeps the key")
	var row: UiBinding = ui.screen.get(&"_rows")[&"interact"]; row.grab_focus(); await frames(2); await click(centre(row)); check(row.waiting, "click starts the capture"); await click(centre(row), MOUSE_BUTTON_MIDDLE); check(Settings.bindings[&"interact"] == ["m3"], "mouse button bound: %s" % [Settings.bindings[&"interact"]])
	check(Settings.bindings[&"weapon_swap"] == Settings.WHEEL, "the wheel changes the weapon by default"); await _bind(&"weapon_swap", KEY_X); check(Settings.bindings[&"weapon_swap"] == ["X"], "weapon change on X")
	row = ui.screen.get(&"_rows")[&"reload"]; row.grab_focus(); await frames(2); await click(centre(row)); await click(centre(row), MOUSE_BUTTON_WHEEL_UP); check(Settings.bindings[&"reload"] == ["T"] and not row.waiting, "the wheel is refused for reload: %s" % [Settings.bindings[&"reload"]])
	row = ui.screen.get(&"_rows")[&"weapon_swap"]; row.grab_focus(); await frames(2); await click(centre(row)); await click(centre(row), MOUSE_BUTTON_WHEEL_DOWN); check(Settings.bindings[&"weapon_swap"] == Settings.WHEEL, "the wheel comes back: %s" % [Settings.bindings[&"weapon_swap"]])
	await _press(&"BIND_RESET"); check(ui.dialog != null and Settings.bindings[&"reload"] == ["T"], "resetting the keys asks first"); await key(KEY_ESCAPE); check(Settings.bindings[&"reload"] == ["T"], "Escape keeps the own keys"); await _press(&"BIND_RESET"); await _press(&"UI_RESET")
	for a: StringName in Settings.ACTIONS: check(Settings.bindings[a] == Settings.ACTIONS[a], "%s is back on its default" % a)
func _ev(k: Key) -> InputEventKey: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = true; return e
func _bind(a: StringName, k: Key) -> void: var row: UiBinding = ui.screen.get(&"_rows")[a]; row.grab_focus(); await frames(2); await key(KEY_ENTER); check(row.waiting, "%s waits for a key" % a); await key(k); await frames(2)
func _answer(i: int) -> void:
	if ui.dialog == null: check(false, "dialog expected"); return
	ui.dialog.chosen.emit(i); await frames(3)

# ---------------------------------------------------------------- mission flow
func _wait_state(s: int, seconds := 25.0) -> bool:
	var t := 0.0
	while Game.state != s and t < seconds: await frames(1); t += get_process_delta_time()
	await frames(4); return Game.state == s
func _press(text: StringName) -> void:
	for c in (ui.dialog as Control if ui.dialog else ui.screen as Control).find_children("*", "UiItem", true, false):
		if (c as UiItem).text_key == text and c.is_visible_in_tree(): (c as UiItem).grab_focus(); await frames(1); await key(KEY_ENTER); return
	check(false, "%s is offered on %s" % [text, ui.screen_id])
## What the engine sends for Cmd+Q, the close button and a shutdown.
func _quit_request() -> void: get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST); await frames(3)
## The prompt of the use key gives way to large subtitles, and where not everything fits a sound gives way to speech.
func _large_subtitles() -> void:
	view.size_2d_override = Vector2i(1371, 771); Settings.set_value(&"access/subtitle_size", 1.8); await frames(12); var hud := ui.hud; hud.subtitles.clear(); await frames(2); check(is_equal_approx(hud.centre.low, roundf(hud.size.y * 0.67)), "the prompt stands in its place: %s" % hud.centre.low)
	for set: Array in [["Two men walked in by the loading door and one of them has a key.", "[steps]"], ["Two men walked in by the loading door and one of them has a key.", "Another car has stopped in the front court, and nobody has left it."]]:
		hud.subtitles.clear(); hud.subtitles.say("", set[0], 5.0); hud.subtitles.say("", set[1], 5.0, 0, set[1] == "[steps]"); await frames(3); check(hud.centre.low + 38.0 < hud.subtitles.top() and hud.centre.low > hud.size.y * 0.5 + 30.0, "prompt %d, subtitles from %d, middle %d" % [hud.centre.low, hud.subtitles.top(), hud.size.y * 0.5])
	view.size_2d_override = Vector2i(1920, 1080); Settings.set_value(&"access/subtitle_size", 1.0); hud.subtitles.clear(); await frames(12); check(is_equal_approx(hud.centre.low, roundf(hud.size.y * 0.67)), "and is back in its place")
func _flow() -> void:
	var S := Game.State; ui.open(&"training"); await frames(3); var loading := []; Events.loading_progress.connect(func(f: float, k: StringName) -> void: loading.append([f, ui.screen_id, k]))
	await _press(&"TRAINING_START"); check(Game.state == S.LOADING and ui.screen_id == &"loading", "loading sheet: %s %s" % [Game.state, ui.screen_id]); check(await _wait_state(S.BRIEFING), "briefing after loading"); check(ui.screen_id == &"briefing", "briefing sheet"); check(loading[-1][0] == 1.0, "progress reaches 100 %"); print("  loading reports ", loading.size())
	check(get_tree().auto_accept_quit, "before the mission a quit request needs no question"); await _press(&"BRIEF_BEGIN"); check(Game.state == S.PLAYING and ui.screen == null and ui.hud.visible, "play begins, HUD visible"); await _quit_request()
	check(Game.state == S.PAUSED and ui.dialog != null and not get_tree().auto_accept_quit, "a quit request in a mission pauses and asks"); await key(KEY_ESCAPE); check(ui.dialog == null and Game.state == S.PAUSED and ui.screen_id == &"pause", "Escape stays in the mission"); await key(KEY_ESCAPE); await _large_subtitles(); await key(KEY_ESCAPE); check(Game.state == S.PAUSED and ui.screen_id == &"pause", "Escape pauses")
	_reach(&"pause"); await _press(&"PAUSE_SETTINGS"); check(ui.screen_id == &"settings", "settings in pause"); await key(KEY_ESCAPE); check(ui.screen_id == &"pause", "back to pause"); await key(KEY_ESCAPE); check(Game.state == S.PLAYING and ui.screen == null, "Escape continues"); await key(KEY_ESCAPE)
	await _press(&"PAUSE_RESTART"); check(ui.dialog != null, "restart asks"); await _press(&"UI_CANCEL"); check(ui.dialog == null and ui.screen_id == &"pause", "restart cancelled"); await _press(&"PAUSE_RESTART"); await _press(&"PAUSE_RESTART"); check(await _wait_state(S.BRIEFING), "restarted"); await _press(&"BRIEF_BEGIN")
	await key(KEY_ESCAPE); await _press(&"PAUSE_LEAVE"); await _press(&"UI_ABORT"); check(await _wait_state(S.MENU), "leaving the training ends in the menu"); check(ui.screen_id == &"menu", "menu sheet")
	Profile.last.merge({map = "training", mode = "clearance", difficulty = "regular"}, true); ui.close(); ui.open(&"menu"); await frames(2); await _press(&"MENU_DEPLOY"); check(ui.screen_id == &"loading", "DEPLOY loads the last mission"); check(await _wait_state(S.BRIEFING), "mission loads"); await _press(&"BRIEF_BEGIN"); await frames(10)
	var count: int = Profile.totals.missions; await key(KEY_ESCAPE); await _press(&"PAUSE_RESTART"); var other := ui.dialog; await _quit_request(); check(ui.dialog != null and ui.dialog != other and Game.state == S.PAUSED, "a quit request takes the place of another question"); await _press(&"UI_STAY")
	await _press(&"PAUSE_RESTART"); await _quit_request(); check(ui.dialog != null and Game.mission != null, "after staying the next request asks again"); await _press(&"UI_STAY"); check(Profile.totals.missions == count, "the question alone counts no attempt"); await key(KEY_ESCAPE)
	await key(KEY_ESCAPE); await _press(&"PAUSE_LEAVE"); await _press(&"UI_ABORT"); check(await _wait_state(S.RESULTS), "aborting shows the result"); check(ui.screen_id == &"results", "result sheet"); _reach(&"results"); audit(ui.host, "results")
	for k: Key in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]: await key(k); check(Game.state == S.RESULTS, "%s pressed at once leaves the fresh result sheet alone" % OS.get_keycode_string(k))
	await get_tree().create_timer(1.0).timeout; await _press(&"RESULT_RETRY"); check(await _wait_state(S.BRIEFING), "retry loads again"); await key(KEY_ESCAPE); check(ui.dialog != null, "Escape on the briefing asks"); await _press(&"UI_ABORT"); check(await _wait_state(S.MENU), "abort from the briefing")
	for p in problems: print("LAYOUT ", p)
