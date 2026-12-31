extends QASuite
## Measured with the engine's own timers: a walk through the camera marks at eye height, then a fight
## with N opponents. --map= --enemies=12 --walk=25 --fight=20 --preset=high. Run it with "tools/gd perf".
func run() -> void:
	if DisplayServer.get_name() == "headless": report({status = "fail", reason = "performance needs a window"}); return
	Settings.set_value(&"graphics/vsync", "off"); Settings.set_value(&"graphics/fps_limit", "0"); Settings.set_value(&"graphics/preset", QA.arg("preset", "high"))
	var id := QA.arg("map", "training"); var cfg := make_config(id, "survival", "professional", 77)
	var why := await load_mission(cfg)
	if why != "": report({map = id, status = "fail", reason = why}); return
	var size := get_window().size; var base := {map = id, preset = QA.arg("preset", "high"), window = "%dx%d" % [size.x, size.y], render_scale = snappedf(get_viewport().scaling_3d_scale, 0.01), load_s = snappedf(Game.last_load_seconds, 0.01), gpu = RenderingServer.get_video_adapter_name()}
	Game.player.set(&"controller", QABot.new(&"idle")); Game.mission.set_physics_process(false)        # no waves during the walk
	get_tree().physics_frame.connect(_open_frame); get_tree().process_frame.connect(_open_frame); RenderingServer.frame_pre_draw.connect(_close_frame)
	await _walk(base); await _fight(base)

## Main-thread time of one frame: from the first physics or process callback to the start of drawing. The engine's
## own TIME_PROCESS monitor reports the worst frame of the last second, which says nothing about the average.
var _opened := 0
var _main := PackedFloat32Array()
var _draw := PackedFloat32Array()
func _open_frame() -> void:
	if _opened == 0: _opened = Time.get_ticks_usec()
func _close_frame() -> void:
	if _opened > 0 and Perf.recording:
		_main.append((Time.get_ticks_usec() - _opened) / 1000.0); _draw.append(RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu())
	_opened = 0
func _spread(a: PackedFloat32Array, prefix: String, out: Dictionary) -> void:
	var s := a.duplicate(); s.sort(); var t := 0.0
	for x in s: t += x
	out[prefix + "_ms"] = snappedf(t / maxi(s.size(), 1), 0.01); out[prefix + "_p99_ms"] = snappedf(s[int(s.size() * 0.99)] if not s.is_empty() else 0.0, 0.01)

func _walk(base: Dictionary) -> void:
	var player: Player = Game.player; var nav: RID = Game.map.get_world_3d().navigation_map; var stops := PackedVector3Array(); var at := player.global_position
	for r in Game.map.rooms:
		if not r.exterior: stops.append(NavigationServer3D.map_get_closest_point(nav, r.global_position - Vector3.UP * r.size.y * 0.4))
	var route := PackedVector3Array()
	for s in stops:
		var p := NavigationServer3D.map_get_path(nav, at, s, true)
		if p.size() > 1: route.append_array(p); at = p[-1]
	for d in Game.map.doors: (d as Door).request_open(player, true)
	await seconds(1.5); player.freeze(true)
	var length := 0.0
	for i in range(1, route.size()): length += route[i - 1].distance_to(route[i])
	var limit := QA.number("walk", 25.0); var pace := maxf(length / limit, 1.6); var travelled := 0.0; var i := 1; var here := route[0]; var yaw := player.yaw
	for warm in 2:                      # the first pass fills caches, the second one is measured
		if warm == 1: Perf.begin()
		travelled = 0.0; i = 1; here = route[0]; var end := now() + (limit if warm == 1 else 6.0); var speed := pace if warm == 1 else length / 6.0
		while i < route.size() and now() < end + 5.0:
			var step := speed * get_process_delta_time()
			while i < route.size() and here.distance_to(route[i]) <= step: step -= here.distance_to(route[i]); here = route[i]; i += 1
			if i >= route.size(): break
			var d := (route[i] - here).normalized(); here += d * step; travelled += step
			if Vector2(d.x, d.z).length() > 0.1: yaw = lerp_angle(yaw, atan2(-d.x, -d.z), minf(get_process_delta_time() * 4.0, 1.0))
			player.teleport(Transform3D(Basis(Vector3.UP, yaw), here)); await get_tree().process_frame
	_result(base, "walk", Perf.finish(), {metres = snappedf(length, 0.1)}); player.freeze(false)

func _fight(base: Dictionary) -> void:
	var m: MissionDirector = Game.mission; var rng := RandomNumberGenerator.new(); rng.seed = 3; var want := int(QA.number("enemies", 12))
	Game.player.teleport(Game.map.player_starts[0].global_transform); var pool: Array = Game.map.enemy_spawns.duplicate()
	pool.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(Game.player.global_position) < b.global_position.distance_to(Game.player.global_position))
	for k in mini(want, pool.size()): m.spawn_enemy(pool[k], rng).call(&"assault", Game.player.global_position)
	var bot := QABot.new(&"win"); Game.player.set(&"controller", bot); await seconds(2.0); Perf.begin(); var end := now() + QA.number("fight", 20.0); var most := 0
	while now() < end:
		Game.player.health = Game.player.max_health            # the measurement must not end early
		most = maxi(most, m.enemies_left())
		if m.enemies_left() < want / 2:                        # keeps the load up
			m.spawn_enemy(pool[rng.randi() % pool.size()], rng).call(&"assault", Game.player.global_position)
		await get_tree().process_frame
	bot.release(); _result(base, "fight", Perf.finish(), {opponents = most, shots = m.stats.shots, kills = m.stats.kills})

func _result(base: Dictionary, scene: String, s: Dictionary, extra: Dictionary) -> void:
	var out := base.duplicate(); out.scene = scene; out.merge(extra)
	for k: String in s: out[k] = snappedf(s[k], 0.01)
	out.erase("cpu_ms"); _spread(_main, "main", out); _spread(_draw, "draw", out); out.cpu_ms = snappedf(out.main_ms + out.draw_ms, 0.01)
	out.errors = QA.watch.take_errors(); var why := ""
	if s.is_empty() or s.frames < 60: why = "too few frames were measured"
	elif _main.size() < s.frames * 0.98: why = "the window was covered, %d of %d frames were not drawn" % [s.frames - _main.size(), s.frames]
	elif not out.errors.is_empty(): why = "%d errors in the log" % out.errors.size()
	elif s.gpu_ms > QA.number("gpu_budget", 16.6): why = "GPU %.1f ms is over the budget" % s.gpu_ms
	elif out.cpu_ms > QA.number("cpu_budget", 6.0): why = "CPU %.1f ms is over the budget (game %.1f, drawing %.1f)" % [out.cpu_ms, out.main_ms, out.draw_ms]
	out.status = "pass" if why == "" else "fail"; out.reason = why; _main.clear(); _draw.clear(); report(out)
