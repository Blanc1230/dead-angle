extends QASuite
## What a player feels on the first start: seconds to the menu, seconds to play, then the first occurrence of
## everything that happens in the first minute, each with its worst frame. Run it with an empty HOME for a cold
## start (tools/qa launch does that) and in the exported application.
## --map=residence[,ward17,..] --limit=50 (ms) --play=3 (seconds allowed to play, 0 only reports) --loadonly[=ward17,..] (load, do not measure)
class Puppet:
	var cmd := PlayerCommand.new()
	func poll(_delta: float) -> PlayerCommand:
		var c := cmd; cmd = PlayerCommand.new(); cmd.aim = c.aim; cmd.fire_held = c.fire_held; return c
const MONITORS := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW]
var _puppet := Puppet.new()
var _rows: Array[Dictionary] = []
var _p: Player
var _last := 0

func run() -> void:
	if DisplayServer.get_name() == "headless": report({status = "fail", reason = "needs a window"}); return
	var told := [-1.0]; Events.loading_progress.connect(func(f: float, k: StringName) -> void: if f > told[0] + 0.08 or f < told[0] or f >= 1.0: told[0] = f; print("LAUNCH %7.2f s  loading %3.0f %% %s" % [Time.get_ticks_msec() / 1000.0, f * 100.0, tr(k)]))
	Events.game_state_changed.connect(func(s: int) -> void: print("LAUNCH %7.2f s  state %s" % [Time.get_ticks_msec() / 1000.0, Game.State.keys()[s]]))
	var started := Time.get_ticks_msec() / 1000.0; var freeze := [0.0]; var last := [Time.get_ticks_usec()]
	var tick := func() -> void: var u := Time.get_ticks_usec(); freeze[0] = maxf(freeze[0], (u - last[0]) / 1000.0); last[0] = u
	get_tree().process_frame.connect(tick); await Game.to_menu(); await frames(3); get_tree().process_frame.disconnect(tick); var menu_s := Time.get_ticks_msec() / 1000.0; await seconds(QA.number("menu", 1.0))
	print("LAUNCH slow preparations of the menu: %s %s\nLAUNCH frames: %s" % [Game.Warmup.phases, Game.Warmup.slow, Game.Warmup.frames])
	for id: String in QA.arg("map", "residence").split(","): await _mission(id, {engine_s = snappedf(started, 0.01), menu_s = snappedf(menu_s, 0.01), menu_worst_ms = snappedf(freeze[0], 1.0)})

func _mission(id: String, stats: Dictionary) -> void:
	_rows.clear(); var cfg := make_config(id, "clearance", "regular", int(QA.number("seed", 5))); cfg.training = id == "training"; var t := now(); var worst := [0.0, 0]; Game.start_mission(cfg)
	while Game.state != Game.State.PLAYING and now() - t < load_limit:                # the loading screen must keep moving as well
		var a := Time.get_ticks_usec(); await get_tree().process_frame; var ms := (Time.get_ticks_usec() - a) / 1000.0; worst[0] = maxf(worst[0], ms); worst[1] += int(ms > 250.0)
		if ms > 250.0: print("LAUNCH %s %6.2f s: a frame of %.0f ms, %s, %d nodes" % [id, now() - t, ms, Game.State.keys()[Game.state], Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	var play_s := now() - t; var where := "in the menu again" if Game.state == Game.State.MENU else String(Game.State.keys()[Game.state])
	if Game.state != Game.State.PLAYING: report({map = id, status = "fail", reason = "never played, %s after %.0f s" % [where, play_s], stats = stats, errors = QA.watch.take_errors()}); return
	print("LAUNCH %s after %.2f s, slow preparations: %s %s\nLAUNCH frames: %s" % [id, play_s, Game.Warmup.phases, Game.Warmup.slow, Game.Warmup.frames]); var foes: int = Game.mission.enemies_total
	if QA.arg("loadonly", "").split(",").has(id) or QA.arg("loadonly", "") == "true": report({map = id, status = "pass", stats = stats.merged({play_s = snappedf(play_s, 0.01), loading_worst_ms = snappedf(worst[0], 1.0), long_frames = worst[1], opponents = foes})}); return
	_p = Game.player; _p.controller = _puppet; Game.mission.set_physics_process(false)
	AIDirector.current.enabled = false                                      # nobody may interrupt the measurement
	await _all()
	var limit := QA.number("limit", 50.0); var bad := _rows.filter(func(r: Dictionary) -> bool: return r.ms > limit); var why := ""
	if Game.Warmup.blind: why = "the window was covered by another one, nothing was measured"
	elif foes == 0 and not cfg.training: why = "an empty mission"
	elif not bad.is_empty(): why = ", ".join(bad.map(func(r: Dictionary) -> String: return "%s %.0f ms" % [r.what, r.ms]))
	elif QA.number("play", 0.0) > 0.0 and play_s > QA.number("play", 0.0): why = "%.1f s to play" % play_s
	for r in _rows: if r.ms > 25.0 or r.pipelines.max() > 0: print("LAUNCH %s %-22s worst %6.1f ms, median %5.1f, GPU %4.1f, pipelines %s" % [id, r.what, r.ms, r.median, r.gpu, r.pipelines])
	print("LAUNCH faster versions compiled in the background: ", Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)); print("LAUNCH pipelines ", range(4).map(func(k: int) -> int: return int(Performance.get_monitor(MONITORS[k]))))
	stats.merge({play_s = snappedf(play_s, 0.01), loading_worst_ms = snappedf(worst[0], 1.0), long_frames = worst[1], opponents = foes, worst_ms = snappedf(_rows.map(func(r: Dictionary) -> float: return r.ms).max(), 0.1)}); print("LAUNCH %s %s" % [id, stats])
	report({map = id, status = "pass" if why == "" else "fail", reason = why, stats = stats, rows = _rows.duplicate(), errors = QA.watch.take_errors()})

## Runs `act`, then watches the next frames.
func _event(what: String, act: Callable, watch := 24) -> void:
	await frames(12); var vp := get_viewport().get_viewport_rid(); var gpu: Array[float] = []; RenderingServer.viewport_set_measure_render_time(vp, true); var before := MONITORS.map(func(m: int) -> int: return int(Performance.get_monitor(m))); var ms: Array[float] = []; var a := Time.get_ticks_usec()
	act.call()
	for i in watch: await get_tree().process_frame; var b := Time.get_ticks_usec(); ms.append((b - a) / 1000.0); a = b; gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	gpu.sort(); var s := ms.duplicate(); s.sort(); var now_: Array = MONITORS.map(func(m: int) -> int: return int(Performance.get_monitor(m)))
	_rows.append({what = what, ms = snappedf(s[-1], 0.1), median = snappedf(s[s.size() / 2], 0.1), gpu = snappedf(gpu[gpu.size() / 2], 0.1), pipelines = range(4).map(func(k: int) -> int: return now_[k] - before[k])})

func _face(from: Vector3, at: Vector3) -> void:
	var nav := Game.map.get_world_3d().navigation_map; _p.teleport(Transform3D(Basis.IDENTITY, NavigationServer3D.map_get_closest_point(nav, from)))
	var d := at - (_p.global_position + Vector3.UP * 1.66); _p.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))

func _all() -> void:
	var map := Game.map; var rig: WeaponRig = _p.weapons
	await _event("standing", func() -> void: pass, 60)
	for k in 4: await _event("look %d" % (k * 90), func() -> void: _p.set_look(k * PI * 0.5, 0.0))
	await _event("flashlight", func() -> void: _puppet.cmd.flashlight = true)
	await _event("shot", func() -> void: _puppet.cmd.fire_pressed = true)
	await _event("aimed shots", func() -> void: _puppet.cmd.aim = true; _puppet.cmd.fire_held = true; _puppet.cmd.fire_pressed = true, 60)
	_puppet.cmd.aim = false; _puppet.cmd.fire_held = false
	await _event("reload", func() -> void: _puppet.cmd.reload = true, 200)
	await _event("second weapon", func() -> void: _puppet.cmd.slot = 2, 90)
	await _event("second weapon shot", func() -> void: _puppet.cmd.fire_pressed = true)
	var ahead := func() -> Dictionary:
		var q := PhysicsRayQueryParameters3D.create(_p.eye_position(), _p.eye_position() + _p.aim_direction() * 30.0, Layers.WORLD); return _p.get_world_3d().direct_space_state.intersect_ray(q)
	for s: StringName in FxSurfaces.TABLE:
		var h: Dictionary = ahead.call()
		if not h.is_empty(): await _event("impact " + s, func() -> void: Fx.impact(h.position, h.normal, s), 12)
	await _event("thrown device", func() -> void: _puppet.cmd.utility = true, 90)
	await _event("detonation", func() -> void: pass, 160)
	await _event("dust", func() -> void: Fx.dust(_p.eye_position() + _p.aim_direction() * 2.0, 2.0))
	await _doors(map); await _glass(map); await _people(map)
	await _event("hurt", func() -> void: var d := DamageInfo.new(); d.amount = 20.0; d.position = _p.global_position; _p.take_damage(d), 40)
	for s: LightSwitch in map.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is LightSwitch).slice(0, 2): await _event("light switch", func() -> void: s.set_on(false))
	await _event("supplies", func() -> void: for kind: String in ["ammo", "medical", "utility"]: var u: Node3D = (load("res://interact/pickup.tscn") as PackedScene).instantiate(); u.set(&"kind", kind); map.add_child(u); u.global_position = _p.global_position + _p.aim_direction() * 1.5)
	await _event("pause", Game.toggle_pause, 40); await _event("resume", Game.toggle_pause)
	for m in map.camera_marks: await _event("room " + m.name, func() -> void: _p.teleport(Transform3D(Basis.IDENTITY, m.global_position - Vector3.UP * 1.66)); _p.set_look(m.global_rotation.y, m.global_rotation.x), 16)
	Game.mission.set_physics_process(true); await _event("results", func() -> void: Game.mission.end(&"complete"), 160)

func _doors(map: MapRoot) -> void:
	var near := map.doors.duplicate(); near.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(_p.global_position) < b.global_position.distance_to(_p.global_position))
	for d: Door in near.slice(0, 3):
		_face(d.passage_centre() + d.global_basis.z * 1.8, d.passage_centre() + Vector3.UP * 1.2); await _event("door %s" % d.style, func() -> void: d.request_open(_p), 60)

func _glass(map: MapRoot) -> void:
	var panes := map.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is BreakableGlass and not (n as BreakableGlass).moving and not (n as BreakableGlass).wired)
	panes.sort_custom(func(a: BreakableGlass, b: BreakableGlass) -> bool: return a.size.x * a.size.y > b.size.x * b.size.y)
	if panes.is_empty(): return
	var g: BreakableGlass = panes[0]; _face(g.global_position + g.global_basis.z * 2.6, g.global_position)
	await _event("glass cracks", func() -> void: g.shatter(g.global_position, -g.global_basis.z, _p, 1.0)); await _event("glass breaks", func() -> void: g.shatter(g.global_position, -g.global_basis.z, _p, 3.0), 60)

func _people(map: MapRoot) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 11; var n := 0
	for s in map.enemy_spawns:
		if n >= 4: break
		var eye := s.global_position + Vector3.UP * 1.5; var from := eye - s.global_basis.z * 3.2
		if not _p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, from, Layers.SIGHT)).is_empty(): continue
		n += 1; _face(from - Vector3.UP * 1.5, eye - Vector3.UP * 0.3); await frames(20)
		var box := [null]; await _event("person %d" % n, func() -> void: box[0] = Game.mission.spawn_enemy(s, rng), 30)
		var e: Enemy = box[0]; e.stun(30.0); var hit := func(amount: float) -> DamageInfo: var d := DamageInfo.new(); d.amount = amount; d.source = _p; d.position = e.body.chest_position(); d.direction = s.global_basis.z; return d
		await _event("his shot %d" % n, func() -> void: e.body.fire(); Fx.tracer(e.muzzle(), _p.eye_position() + Vector3.RIGHT))
		await _event("wound %d" % n, func() -> void: Fx.blood(e.body.chest_position(), s.global_basis.z); e.take_damage(hit.call(20.0)))
		await _event("fall %d" % n, func() -> void: Fx.blood(e.body.chest_position(), s.global_basis.z); e.take_damage(hit.call(500.0)), 200)
