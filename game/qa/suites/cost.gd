extends QASuite
## What aiming and firing cost the graphics card, and which part of the picture causes it: "GPU ms / frame ms" with one
## thing switched off at a time. --map=level38 --yaw=270. Run it with "tools/gd perf", alone on the machine.
class Hold:
	var aim := false
	var fire := false
	func poll(_d: float) -> PlayerCommand: var c := PlayerCommand.new(); c.aim = aim; c.fire_held = fire; c.fire_pressed = fire and Engine.get_physics_frames() % 12 == 0; return c
var _rows := {}
var _bot := Hold.new()

func run() -> void:
	Settings.set_value(&"graphics/vsync", "off"); Settings.set_value(&"graphics/fps_limit", "0"); Settings.set_value(&"graphics/preset", QA.arg("preset", "high"))
	for id: String in QA.arg("map", "level38").split(","):
		var why := await load_mission(make_config(id, "clearance", "regular", int(QA.number("seed", 5))))
		if why != "": report({map = id, status = "fail", reason = why}); return
		var p: Player = Game.player; p.controller = _bot; Game.mission.set_physics_process(false); AIDirector.current.enabled = false; p.set_look(deg_to_rad(QA.number("yaw", 270.0)), 0.0); await seconds(1.0)
		var fx: CameraFx = p.fx; var env := Game.map.environment; _rows = {}
		await _measure("all", func(_on: bool) -> void: pass)
		if QA.args.has("smoke"): await _smoke()
		else:
			await _measure("no soft lens", func(on: bool) -> void: fx._s.dof = 0.0 if on else fx._s.get(&"dof_was", 0.0))
			await _measure("no reflections", func(on: bool) -> void: env.ssr_enabled = not on)
			await _measure("no image pass", func(on: bool) -> void: fx._rect.visible = not on)
			await _measure("no effects", func(on: bool) -> void: for n: Node in Fx.get_children(): if &"visible" in n: n.set(&"visible", not on))
			await _measure("no weapon", func(on: bool) -> void: p.weapons.visible = not on)
		for k: String in _rows: print("COST %-8s %-15s %s" % [id, k, _rows[k]])
		report({map = id, status = "pass", stats = _rows, errors = QA.watch.take_errors()})

## Only smoke against no smoke (--smoke).
func _smoke() -> void:
	await _measure("no smoke", func(on: bool) -> void: Fx.particles._smoke.visible = not on)

func _measure(what: String, off: Callable) -> void:
	var fx: CameraFx = Game.player.fx; if not fx._s.has(&"dof_was"): fx._s.dof_was = fx._s.dof
	off.call(true); var row := {}; await seconds(0.4)
	if what.begins_with("smoke "): _bot.fire = true; await seconds(1.0); _bot.fire = false; await seconds(5.0)      # compiled now
	row.hip = await _gpu(); _bot.aim = true; await seconds(0.7); row.aim = await _gpu()
	for w in Game.player.weapons.slots: if w: w.magazine = w.data.magazine
	_bot.fire = true; await seconds(0.25); row.aim_fire = await _gpu(); _bot.fire = false; _bot.aim = false; await seconds(0.15); row.smoke = await _gpu(20); if QA.args.has("pics"): get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://").path_join("../docs/qa/tmp/lead/smoke_%s.jpg" % what.validate_filename().replace(" ", "_")), 0.9)
	off.call(false); await seconds(2.5); _rows[what] = row

func _gpu(n := 30) -> String:
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true); var a: Array[float] = []; var f: Array[float] = []; var t := Time.get_ticks_usec()
	for i in n: await get_tree().process_frame; a.append(RenderingServer.viewport_get_measured_render_time_gpu(vp)); var u := Time.get_ticks_usec(); f.append((u - t) / 1000.0); t = u
	a.sort(); f.sort(); return "%.1f / %.1f" % [a[n / 2], f[n / 2]]
