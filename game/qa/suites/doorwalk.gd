extends QASuite
## A person walks through every door of a map from both sides, and through every pair of doors that stand close to each
## other, the way the bot does it: look, press, walk. Nobody may be held up.
## --qa=doorwalk --map=<id> [--only=Door7,Door18] [--pairs] [--shard=1/3] [--slow=6] [--tell]
class Walker extends QABot:
	func poll(delta: float) -> PlayerCommand:
		cmd = PlayerCommand.new(); hands.maintain(delta)
		if not legs.walk(1, delta) and not legs.arrived: hands.look_at(legs.outlook(), delta, 0.7)
		return cmd
var bot: Walker
var nav: RID

func run() -> void:
	var id := QA.arg("map", "ward17"); var why := await load_mission(make_config(id, "recovery", "recruit", 7))
	if why != "": report({map = id, status = "fail", reason = why}); return
	AIDirector.current.process_mode = Node.PROCESS_MODE_DISABLED; Game.mission.set_process(false); Game.mission.set_physics_process(false)      # it would miss those who are put away below
	for e: Node3D in Game.mission.living(): e.process_mode = Node.PROCESS_MODE_DISABLED; e.global_position = Vector3(0, -80, 0)
	bot = Walker.new(&"walk"); Game.player.set(&"controller", bot); nav = Game.map.get_world_3d().navigation_map
	var doors := Game.map.doors; var only := QA.arg("only", "").split(",", false); var routes: Array[Array] = []
	for n in doors:
		var d := n as Door; var z := d.global_basis.z
		for s: float in [1.0, -1.0]: routes.append([[d], d.global_position + z * s * 1.35, d.global_position - z * s * 1.35])
	for i in doors.size():
		for j in range(i + 1, doors.size()):
			var a := doors[i] as Door; var b := doors[j] as Door
			if a.global_position.distance_to(b.global_position) > 3.0: continue
			for s: float in [1.0, -1.0]:
				for t: float in [1.0, -1.0]:         # the short way from outside the one to outside the other
					var from := a.global_position + a.global_basis.z * s * 1.35; var to := b.global_position + b.global_basis.z * t * 1.35
					if signf((b.global_position - a.global_position).dot(a.global_basis.z)) == s or signf((a.global_position - b.global_position).dot(b.global_basis.z)) == t: continue
					routes.append([[a, b], from, to]); routes.append([[b, a], to, from])
	if QA.args.has("pairs"): routes = routes.filter(func(r: Array) -> bool: return r[0].size() > 1)
	if only: routes = routes.filter(func(r: Array) -> bool: return r[0].any(func(d: Door) -> bool: return only.has(String(d.name))))
	var part := QA.arg("shard", "1/1").split("/"); var n := 0; var bad := 0; var worst := 0.0; var list := []
	for i in routes.size():
		if i % int(part[1]) != int(part[0]) - 1: continue
		var r := routes[i]; var out := await _walk(r)
		if out.is_empty(): continue
		n += 1; worst = maxf(worst, out.t)
		var slow: bool = out.t > QA.number("slow", 6.0) * r[0].size() or not out.there
		if slow: bad += 1; list.append(out.text)
		if slow or QA.args.has("tell"): print("DOORWALK ", "FAIL " if slow else "ok   ", out.text)
	bot.release(); report({map = id, status = "fail" if bad else "pass", reason = "%d of %d walks held up" % [bad, n] if bad else "", walks = n, slowest = snappedf(worst, 0.1), held_up = list})

func _walk(r: Array) -> Dictionary:
	for d: Door in Game.map.doors:                          # everything as at the start of a mission
		for l in d.leaves: l.phase = DoorLeaf.REST; l.velocity = 0.0; l.angle = d.start_openness * (l.limit_front if l.limit_front > 0.0 else -l.limit_back); l.goal = l.angle; l.rotation.y = l.hand * l.angle
		d.locked = false; d._user = null; d._easing = 0.0; d._refresh()
	var a := NavigationServer3D.map_get_closest_point(nav, r[1]); var b := NavigationServer3D.map_get_closest_point(nav, r[2])
	var p := NavigationServer3D.map_get_path(nav, a, b, true); var len := 0.0
	for i in range(1, p.size()): len += p[i - 1].distance_to(p[i])
	if p.size() < 2 or len > 7.0: return {}                 # the way does not lead through here
	Game.player.teleport(Transform3D(Basis.looking_at((b - a) * Vector3(1, 0, 1)), a)); Game.player.velocity = Vector3.ZERO
	bot.legs = QALegs.new(bot); bot.legs.go(b); var t := 0.0
	while t < 14.0:
		await get_tree().physics_frame; t += 1.0 / Engine.physics_ticks_per_second
		if bot.feet().distance_to(b) < 0.6: break
		if QA.args.has("trace") and int(t * Engine.physics_ticks_per_second) % 60 == 0: print("  %.1f s feet %s look %s move %s door %s focus %s err %.0f  %s" % [t, bot.feet().snappedf(0.01), rad_to_deg(Game.player.yaw) as int, bot.cmd.move.snappedf(0.1), bot.legs.door.name if bot.legs.door else &"-", bot.focus_name().get_slice("Interactive/", 1), bot.hands.error_deg, r[0].map(func(d: Door) -> String: return "%s %.2f" % [d.name, d.openness])])
	var names := " + ".join(r[0].map(func(d: Door) -> String: return "%s %.2f" % [d.name, d.openness])); var there := bot.feet().distance_to(b) < 0.6
	return {t = t, there = there, text = "%s  from %s to %s  %.1f s  %s caught %d  stopped at %s  %s" % [names, a.snappedf(0.1), b.snappedf(0.1), t, "arrived" if there else "NOT THERE", bot.legs.stuck_at.size(), bot.feet().snappedf(0.01), r[0].map(func(d: Door) -> Variant: return d.get_meta(&"rooms", ""))]}
