extends "res://qa/tools/ui_kit.gd"
## Changes every option during a running mission and compares a broad reading of the engine and the game
## before and after. An option without any difference is reported. tools/gd tool -w -t 240 res://qa/tools/ui_effects.gd [--map=residence]
var root_vp: Viewport
func run() -> void:
	root_vp = get_viewport(); main = Node.new(); add_child(main); Game.world = Node3D.new(); main.add_child(Game.world); ui = UiRoot.new(); ui.layer = 10; main.add_child(ui); await frames(3)
	var c := MissionConfig.new(); c.map_id = StringName(QA.args.get("map", "training")); c.training = c.map_id == &"training"; c.mode = &"recovery"; c.difficulty = Game.difficulty(&"regular"); c.rng_seed = 3; await Game.start_mission(c); await get_tree().create_timer(1.0).timeout
	var silent := PackedStringArray(); var n := 0
	for k: StringName in Settings.DEFS:
		if k in [&"graphics/window_mode", &"graphics/resolution"]: continue       # see _window()
		var d: Dictionary = Settings.DEFS[k]; var v0: Variant = Settings.get_value(k); var v1: Variant = _other(d, v0); n += 1
		await _quiet(); var a := await _read(k); await _quiet(); var again := await _read(k); Settings.set_value(k, v1); await _quiet(); var b := await _read(k); var diff := PackedStringArray()
		for q: String in b: if str(a.get(q)) == str(again.get(q)) and str(again.get(q)) != str(b[q]): diff.append("%s: %s -> %s" % [q, str(a.get(q)).left(40), str(b[q]).left(40)])
		if diff.is_empty(): silent.append(k); print("SILENT ", k, " ", v0, " -> ", v1)
		else: print("EFFECT %s %s -> %s | %s" % [k, v0, v1, "; ".join(diff.slice(0, 3))])
		Settings.set_value(k, v0)
		if d.get("preset", false): Settings.set_value(&"graphics/preset", "high")
	if not await _window(): silent.append("graphics/window_mode")
	n += 2
	print("EFFECTS options %d, silent %d: %s" % [n, silent.size(), ", ".join(silent)]); set_meta(&"exit_code", 1 if silent.size() else 0)

## The window options are ignored by Settings during automated runs, so they are tried once without that guard.
func _window() -> bool:
	var qa: Variant = QA.args.qa; QA.args.erase("qa"); var seen := PackedStringArray()
	for v: Array in [["graphics/window_mode", "windowed"], ["graphics/resolution", "1280x720"], ["graphics/resolution", "1600x900"], ["graphics/window_mode", "borderless"], ["graphics/window_mode", "fullscreen"], ["graphics/resolution", "1280x720"], ["graphics/resolution", "native"], ["graphics/window_mode", "windowed"]]:
		Settings.set_value(StringName(v[0]), v[1]); await get_tree().create_timer(1.3).timeout; seen.append("%s=%s: mode %d, window %s, 3D scale %.2f, logical %s" % [v[0].get_slice("/", 1), v[1], DisplayServer.window_get_mode(), DisplayServer.window_get_size(), root_vp.scaling_3d_scale, root_vp.get_visible_rect().size])
	QA.args.qa = qa
	for s in seen: print("WINDOW ", s)
	return seen[1].get_slice(", window ", 1) != seen[2].get_slice(", window ", 1) and "mode 4" in seen[4] and "mode 0" in seen[7]

func _other(d: Dictionary, v: Variant) -> Variant:
	match d.t:
		"bool": return not v
		"float": return d.max if absf(float(v) - d.max) > absf(float(v) - d.min) else d.min
	if d.o == ["low", "medium", "high", "ultra"] and v == "high": return "low"
	if d.o == ["low", "high", "ultra"] and v == "high": return "ultra"          # the lightmap filter of "low" cannot be read back, the bounce light of "ultra" can
	if "taa" in d.o: return "fxaa"            # "off" and "taa" are the same while a temporal upscaler is active, by design
	var i: int = d.o.find(v); return d.o[0] if i != 0 else d.o[-1]
func _quiet() -> void: await frames(24)

func _read(k: StringName) -> Dictionary:
	var out := {}; var vp := root_vp
	for p: String in ["scaling_3d_mode", "scaling_3d_scale", "use_taa", "msaa_3d", "screen_space_aa", "anisotropic_filtering_level", "texture_mipmap_bias", "positional_shadow_atlas_size"]: out["viewport." + p] = vp.get(p)
	out["max_fps"] = Engine.max_fps; out["vsync"] = DisplayServer.window_get_vsync_mode(); out["locale"] = TranslationServer.get_locale(); out["window.scale"] = get_window().content_scale_factor
	var env := (Game.map as MapRoot).environment
	for p: String in ["ssao_enabled", "ssil_enabled", "volumetric_fog_enabled", "ssr_enabled", "ssr_max_steps", "glow_enabled"]: out["environment." + p] = env.get(p)
	for i in AudioServer.bus_count:
		out["bus.%s" % AudioServer.get_bus_name(i)] = snappedf(AudioServer.get_bus_volume_db(i), 0.01)
		for e in AudioServer.get_bus_effect_count(i): var fx := AudioServer.get_bus_effect(i, e); out["bus.%s.%d" % [AudioServer.get_bus_name(i), e]] = "%s %s" % [AudioServer.is_bus_effect_enabled(i, e), _props(fx)]
	out["audio"] = _props(AudioDirector); out["fx"] = _props(Fx)
	var p: Node = Game.player; var rig: Node = p.get(&"rig"); var fxn: Node = p.get(&"fx")
	if fxn: out["camera_fx.settings"] = str(fxn.get(&"_s")); out["camera_fx.sent"] = str(fxn.get(&"_sent"))
	var cam: Camera3D = p.get(&"camera"); out["fov"] = snappedf(cam.fov, 0.5)
	if rig: out["rig"] = _props(rig)
	var w: Node = p.get(&"weapons"); var motion: Object = w.get(&"motion"); out["motion"] = "%s %s %s" % [motion.get(&"motion_scale"), motion.get(&"shake"), motion.get(&"bob_scale")]
	for q: String in ["condition", "weapon", "objective", "centre", "subtitles", "marker"]: var h: Object = ui.hud.get(q); out["hud." + q] = "%s %s" % [h.get(&"allowed"), h.get(&"hold")]
	out["hud.flags"] = "%s %s %s %s %s %s" % [ui.hud.weapon.show_ammo, ui.hud.weapon.show_equipment, ui.hud.centre.cross, ui.hud.centre.dot_only, ui.hud.centre.get_meta(&"prompts"), ui.hud.centre.key_only]; out["hud.readout"] = ui.hud.readout.text.length() > 0
	out["style"] = "%s %s %s" % [UiStyle.focus, UiStyle.ink, UiStyle.contrast]; out["subtitle.size"] = ui.hud.subtitles.letter; out["subtitle.backing"] = ui.hud.subtitles.backing_alpha
	out["environment.ssil"] = env.ssil_enabled
	if k in [&"controls/sensitivity", &"controls/ads_sensitivity", &"controls/invert_y", &"controls/smoothing"]: out["turn"] = await _turn(k)
	if k in [&"controls/aim_toggle", &"controls/crouch_toggle", &"controls/lean_toggle"]: out["held"] = await _tap({&"controls/aim_toggle": &"aim", &"controls/crouch_toggle": &"crouch", &"controls/lean_toggle": &"lean_left"}[k])
	if k == &"graphics/effects": out["fx.casings"] = _props(Fx.get(&"casings"))
	if k in [&"graphics/window_mode", &"graphics/resolution"]: out["window"] = "%s %s" % [DisplayServer.window_get_mode(), DisplayServer.window_get_size()]
	var flat := {}                    # single values, so one that moves by itself does not hide the others
	for q: String in out:
		var parts: PackedStringArray = str(out[q]).split(",") if q.begins_with("camera_fx") else str(out[q]).split(" ")
		if parts.size() < 2: flat[q] = out[q]
		else: for i in parts.size(): flat["%s/%s" % [q, parts[i].get_slice("=", 0).get_slice(":", 0) if "=" in parts[i] or ":" in parts[i] else str(i)]] = parts[i]
	return flat

## Feeds mouse counts into the input reader and returns the radians it delivers over a few frames.
func _turn(k: StringName) -> String:
	var input: Object = Game.player.get(&"controller"); if input == null: return "no controller"
	if k == &"controls/ads_sensitivity": Input.action_press(&"aim"); await get_tree().create_timer(0.5).timeout
	input.set(&"_look", Vector2(100, 40)); var c: PlayerCommand = input.call(&"poll", 1.0 / 60.0); Input.action_release(&"aim"); await frames(4); return "%.4f %.4f" % [c.look.x, c.look.y]
func _tap(a: StringName) -> String:
	Input.action_press(a); await frames(3); Input.action_release(a); await frames(3); var c: PlayerCommand = Game.player.get(&"command"); var s := "%s %s %s" % [c.aim, c.crouch, c.lean]; Input.action_press(a); await frames(3); Input.action_release(a); await frames(3); return s
func _props(o: Object) -> String:
	var s := ""
	for p in o.get_property_list(): if (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE or o is AudioEffect) and p.type in [TYPE_FLOAT, TYPE_INT, TYPE_BOOL, TYPE_DICTIONARY, TYPE_VECTOR2]: var v: Variant = o.get(p.name); if not v is float or not p.name.begins_with("_"): s += "%s=%s " % [p.name, v]
	return s
