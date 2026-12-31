extends Node
## Support tool of the packaged game: DEAD ANGLE --probe=<folder> [--steps=menu,play,measure] writes what the
## window, the mouse and the states really do to <folder>/probe.log, with pictures, then closes the game.
## It uses the normal start, so settings, records and the first-run question behave as for a player.
## --set=graphics/window_mode:windowed changes and saves an option first.  menu: look at the menu.  play: start the last mission, wait for --play=<s>.  measure: run the preset measurement.
## tour: a picture of every sheet of the menu.  first: answer the first-run question with Enter and take the proposal.  page: the same from the settings page.
## --watch takes twenty small pictures of the first eight seconds of the menu; --watch=raw without the veil of UiRoot.
## abandon: leave the measurement half way with Escape.  close: ask from outside to quit while it runs.  lang:en changes the language like the settings page.
var out := ""
var ui: UiRoot
var _file: FileAccess
var _seen := ""
var _args := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args(): var p := a.trim_prefix("--").split("=", true, 1); _args[p[0]] = p[1] if p.size() > 1 else ""
	DirAccess.make_dir_recursive_absolute(out); _file = FileAccess.open(out.path_join("probe.log"), FileAccess.WRITE)
	if _file == null: push_error("Probe: cannot write to " + out); queue_free(); return
	note("engine %s, %s, %s, screens %d" % [Engine.get_version_info().string, OS.get_name(), RenderingServer.get_video_adapter_name(), DisplayServer.get_screen_count()])
	for i in DisplayServer.get_screen_count(): note("screen %d: %s at %s, scale %.1f, %.0f Hz" % [i, DisplayServer.screen_get_size(i), DisplayServer.screen_get_position(i), DisplayServer.screen_get_scale(i), DisplayServer.screen_get_refresh_rate(i)])
	note("mouse on screen %d, window on screen %d" % [DisplayServer.get_screen_from_rect(Rect2(DisplayServer.mouse_get_position(), Vector2.ONE)), DisplayServer.window_get_current_screen()])
	Events.game_state_changed.connect(func(s: int) -> void: note("state %s" % Game.State.keys()[s]))
	for pair: String in str(_args.get("set", "")).split(",", false): Settings.set_value(StringName(pair.get_slice(":", 0)), pair.get_slice(":", 1)); Settings.save(); note("set " + pair)
	_run.call_deferred()

func note(text: String) -> void: _file.store_line("%8.2f  %s" % [Time.get_ticks_msec() / 1000.0, text]); _file.flush()

func _notification(what: int) -> void:
	var names := {NOTIFICATION_APPLICATION_FOCUS_IN: "application focus in", NOTIFICATION_APPLICATION_FOCUS_OUT: "application focus out", NOTIFICATION_WM_WINDOW_FOCUS_IN: "window focus in", NOTIFICATION_WM_WINDOW_FOCUS_OUT: "window focus out", NOTIFICATION_WM_CLOSE_REQUEST: "close request", NOTIFICATION_EXIT_TREE: "leaving"}
	if _file and names.has(what): note(names[what])

## Every change of the things a player would notice.
func _process(_d: float) -> void:
	var w := get_window(); var v := get_viewport()
	var now := "window mode %d, %s at %s on screen %d, 3D scale %.2f, logical %s, mouse mode %d, paused %s, screen '%s'" % [w.mode, w.size, w.position, w.current_screen, v.scaling_3d_scale, v.get_visible_rect().size.round(), Input.mouse_mode, get_tree().paused, ui.screen_id]
	if now != _seen: _seen = now; note(now)

func wait(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func picture(name: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png")); note("picture " + name)
func until(state: int, limit := 300.0) -> bool:
	var end := Time.get_ticks_msec() + int(limit * 1000.0)
	while Game.state != state and Time.get_ticks_msec() < end: await get_tree().process_frame
	return Game.state == state

func _run() -> void:
	await RenderingServer.frame_post_draw; await picture("first_frame"); await until(Game.State.MENU)
	if _args.has("watch"): await _watch()
	await wait(1.0); await picture("menu")
	if ui.dialog: note("first-run question: %s" % (ui.dialog.get(&"_title") as StringName))
	for step: String in str(_args.get("steps", "menu")).split(","):
		note("step " + step)
		match step.get_slice(":", 0):
			"menu": await wait(4.0); await picture("menu_later")
			"measure": await _measure()
			"lang": Settings.set_value(&"game/language", step.get_slice(":", 1)); await wait(0.6)
			"first": await _first()
			"page": await _page(); await _result()
			"abandon": await _abandon()
			"close": await _page(); await _until_step(2); note("ready to close"); await wait(30.0); note("NOT closed")
			"play": await _play()
			"tour": await _tour()
	note("settings: " + ", ".join(Settings.DEFS.keys().filter(func(k: StringName) -> bool: return Settings.get_value(k) != Settings.DEFS[k].d).map(func(k: StringName) -> String: return "%s=%s" % [k, Settings.get_value(k)])))
	if _args.has("stay"): note("ready"); return
	Game.quit()

func _watch() -> void:
	var from := Time.get_ticks_msec()
	if _args.watch == "raw": (ui.get(&"_veil") as CanvasItem).hide()
	for i in 20:
		await RenderingServer.frame_post_draw; var img := get_viewport().get_texture().get_image(); img.resize(960, 960 * img.get_height() / img.get_width(), Image.INTERPOLATE_BILINEAR); img.save_jpg(out.path_join("watch_%02d.jpg" % i), 0.9)
		note("watch %d at %.2f s" % [i, (Time.get_ticks_msec() - from) / 1000.0]); await wait(0.36)

func _tour() -> void:
	if ui.dialog: ui.dialog.chosen.emit(1); await wait(0.2)
	for id: StringName in [&"operations", &"loadout", &"training", &"statistics", &"settings", &"credits"]: ui.open(id); await wait(1.2); await picture("tour_" + id); ui.back(); await wait(0.3)

func _measure() -> void:
	if ui.dialog: ui.dialog.chosen.emit(1); await wait(0.2)
	ui.open(&"benchmark"); var end := Time.get_ticks_msec() + 90000
	while str(ui.screen.state.get("best", "")) == "" and Time.get_ticks_msec() < end: await get_tree().process_frame
	for p: String in ui.screen.state.get("results", {}): var r: Dictionary = ui.screen.state.results[p]; note("%s: %.0f fps, 1%% low %.0f, median %.1f ms, GPU %.1f ms, 3D %s" % [p, r.avg_fps, r.low1_fps, r.median_ms, r.gpu_ms, r.get("size", "")])
	note("recommended " + str(ui.screen.state.get("best", "nothing"))); await wait(0.5); await picture("measured"); (ui.screen.focusables()[0] as UiItem).pressed.emit(); await wait(0.5)

func key(k: Key) -> void:
	for down: bool in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame

func _first() -> void:
	if ui.dialog == null: note("FAULT: no first-run question"); return
	await picture("question"); await key(KEY_ENTER); await _result()

## The entry of the settings page, found and pressed like a player with a keyboard does.
func _page() -> void:
	ui.states.erase(&"benchmark")                       # otherwise the sheet shows its last proposal again
	if ui.dialog: await key(KEY_ESCAPE)
	ui.open(&"settings", {tab = &"graphics"}); await wait(0.6)
	for c in ui.screen.focusables(): if c is UiItem and (c as UiItem).text() == tr(&"BENCH_OPEN"): c.grab_focus()
	await picture("page_" + TranslationServer.get_locale()); await key(KEY_ENTER)

func _until_step(n: int, limit := 240.0) -> void:
	var end := Time.get_ticks_msec() + int(limit * 1000.0)
	while ui.screen_id == &"benchmark" and int(ui.screen.get(&"_step")) < n and Time.get_ticks_msec() < end: await get_tree().process_frame
	await wait(1.5)

## Waits for the proposal, writes it down and takes it with Enter.
func _result() -> void:
	if ui.screen_id != &"benchmark": note("FAULT: the measurement did not open"); return
	var lang := TranslationServer.get_locale(); var t := Time.get_ticks_msec(); var longest := 0; var last := t; var half := false
	while ui.screen_id == &"benchmark" and str(ui.screen.state.get("best", "")) == "" and Time.get_ticks_msec() - t < 300000:
		await get_tree().process_frame; var now := Time.get_ticks_msec(); longest = maxi(longest, now - last); last = now
		if not half and int(ui.screen.get(&"_step")) == 2: half = true; await picture("measuring_" + lang); last = Time.get_ticks_msec()
	for p: String in ui.screen.state.get("results", {}): var r: Dictionary = ui.screen.state.results[p]; note("%s: %.0f fps, 1%% low %.0f, median %.1f ms, %d frames, 3D %s" % [p, r.avg_fps, r.low1_fps, r.median_ms, r.frames, r.get("size", "")])
	note("recommended %s after %.1f s, longest frame %d ms" % [ui.screen.state.get("best", "nothing"), (Time.get_ticks_msec() - t) / 1000.0, longest]); await wait(0.6); await picture("proposal_" + lang)
	await key(KEY_ENTER); await wait(0.6); note("taken: preset %s, limit %s, vsync %s, screen '%s', buildings in the world %d, probes %d" % [Settings.get_value(&"graphics/preset"), Settings.get_value(&"graphics/fps_limit"), Settings.get_value(&"graphics/vsync"), ui.screen_id, Game.world.get_child_count(), _probes()]); await picture("after_" + lang)

func _probes() -> int: return Game.world.find_children("*", "ReflectionProbe", true, false).size()

func _abandon() -> void:
	var before := str(Settings.get(&"_values")); var probes := _probes(); await _page(); await _until_step(2); note("leaving at preset %d of 4, probes %d" % [int(ui.screen.get(&"_step")) + 1, _probes()]); await key(KEY_ESCAPE); await wait(1.0)
	note("left: settings %s, screen '%s', buildings in the world %d, probes %d of %d" % ["as before" if str(Settings.get(&"_values")) == before else "FAULT: changed", ui.screen_id, Game.world.get_child_count(), _probes(), probes]); await picture("left")

func _play() -> void:
	if ui.dialog: ui.dialog.chosen.emit(1); await wait(0.2)
	if _args.has("map"): Profile.last.map = _args.map
	ui.deploy(); await until(Game.State.BRIEFING); note("loaded in %.1f s" % Game.last_load_seconds); await wait(1.0); await picture("briefing"); Game.begin_play(); await wait(1.0); await picture("play"); Perf.begin()
	await wait(str(_args.get("play", "8")).to_float()); var r := Perf.finish(); note("play: %.0f fps, 1%% low %.0f, median %.1f ms, GPU %.1f ms, state %s" % [r.avg_fps, r.low1_fps, r.median_ms, r.gpu_ms, Game.State.keys()[Game.state]]); await picture("play_end")
