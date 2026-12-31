extends "res://qa/tools/player_common.gd"
## Ten game minutes of erratic walking through a map at high time scale: nobody may leave it, sink, or stay stuck.
## tools/gd tool res://qa/tools/player_walk_test.gd [--map=training] [--minutes=10] [--seed=1]
const SPEED := 10
func run() -> void:
	var id: String = QA.args.get("map", "training"); var m := await load_map(id); Game.player = await spawn(m.player_starts[0].global_position)
	var rng := RandomNumberGenerator.new(); rng.seed = int(QA.args.get("seed", "1")); var minutes := float(QA.args.get("minutes", "10")); var nav := m.get_world_3d().navigation_map
	if QA.args.has("vaults"): await _vaults(m, rng, int(QA.args["vaults"])); print("RESULT failures=", bad); return
	var box_ := AABB(m.rooms[0].global_position, Vector3.ZERO)
	for r in m.rooms: box_ = box_.merge(AABB(r.global_position - r.size * 0.5, r.size))
	var ground := minf(box_.position.y, 0.0); box_ = box_.grow(0.3); Engine.time_scale = SPEED; Engine.physics_ticks_per_second = 120 * SPEED; Engine.max_physics_steps_per_frame = 120
	var goals := m.enemy_spawns + m.wave_spawns; var goal := p.global_position; var until := 0.0; var t := 0.0; var out := 0; var inside := 0; var lowest := 0.0; var highest := 0.0; var walked := 0.0; var vaults := 0; var was := false
	var last := p.global_position; var rooms := {}; var calm := 0.0; var stuck := 0.0; var longest := 0.0; var hung_at := Vector3.ZERO; var reached := 0; var wall := Time.get_ticks_msec(); var jump := 0.0; var overlap := 0; var checks := 0
	var q := PhysicsShapeQueryParameters3D.new(); var c := CylinderShape3D.new(); c.radius = PlayerMotor.RADIUS - 0.02; q.shape = c; q.collision_mask = Layers.WORLD; q.exclude = [p.get_rid()]
	Events.focus_changed.connect(func(it: Interactable, _k: StringName) -> void: if it and it is DoorFocus and rng.randf() < 0.8: d.press("interact_pressed"))
	while t < minutes * 60.0:
		await get_tree().physics_frame; t += 1.0 / 120.0; var a := p.global_position; var step := a.distance_to(last); walked += step
		if not p.is_vaulting() and not was: jump = maxf(jump, Vector2(a.x - last.x, a.z - last.z).length())
		if p.is_vaulting() and not was: vaults += 1
		was = p.is_vaulting(); last = a; lowest = minf(lowest, a.y); highest = maxf(highest, a.y); out += int(not box_.has_point(a + Vector3.UP * 0.5)); inside += 1
		if Engine.get_physics_frames() % 60 == 0:
			var r := m.room_at(a + Vector3.UP); if r: rooms[r.room_id] = true
			c.height = p.motor.height() - PlayerMotor.STEP_CLEAR - 0.05; q.transform.origin = a + Vector3.UP * (PlayerMotor.STEP_CLEAR + 0.03 + c.height * 0.5); checks += 1
			if not was and not p.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty(): overlap += 1
		# steer: half the time towards a real goal along the navigation path, otherwise at random
		var flat := Vector3(goal.x - a.x, 0, goal.z - a.z)
		if flat.length() < 0.6: reached += 1; goal = goals[rng.randi() % goals.size()].global_position; stuck = 0.0
		if t > until:
			until = t + rng.randf_range(0.25, 1.6); d.cmd.sprint = rng.randf() < 0.35; d.cmd.crouch = rng.randf() < 0.2; d.cmd.lean = [0.0, 0.0, 0.0, -1.0, 1.0][rng.randi() % 5]; calm = rng.randf()
			if rng.randf() < 0.25: d.press("vault")
			d.cmd.move = Vector2(0, 1) if calm < 0.65 else Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
			d.cmd.look = Vector2.ZERO if calm < 0.65 else Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.02, 0.02))
		if calm < 0.65 and Engine.get_physics_frames() % 12 == 0:
			var path := NavigationServer3D.map_get_path(nav, a, goal, true)
			var next := goal
			for v in path:
				if Vector2(v.x - a.x, v.z - a.z).length() > 0.35: next = v; break
			var dir := next - a; p.yaw = atan2(-dir.x, -dir.z); p.pitch = -0.05
		stuck += 1.0 / 120.0
		if stuck > longest: longest = stuck; hung_at = a
		if stuck > 45.0 and QA.args.has("trace"): var tp := NavigationServer3D.map_get_path(nav, a, goal, true); print("INFO t=%.0f stuck at %s goal %s path %d end %s speed %.2f walls %s cmd %s" % [t, a, goal, tp.size(), tp[-1] if tp.size() else Vector3.INF, p.speed(), p.motor._walls, d.cmd.move])
		if stuck > 45.0: goal = goals[rng.randi() % goals.size()].global_position; stuck = 0.0
	ok("random walk " + id, out == 0 and lowest > ground - 0.05 and overlap == 0 and jump < 0.09, "%.0f game minutes in %.0f s, %.0f m walked, %d goals, %d vaults, rooms %d of %d, outside %d ticks, height %.2f..%.2f, inside walls %d of %d checks, largest step %.3f m, longest without a goal %.0f s at %s" % [t / 60.0, (Time.get_ticks_msec() - wall) / 1000.0, walked, reached, vaults, rooms.size(), m.rooms.size(), out, lowest, highest, overlap, checks, jump, longest, hung_at])
	print("RESULT failures=", bad)
## Vault attempts from random places and angles beside every cover: each one must end on free floor.
func _vaults(m: MapRoot, rng: RandomNumberGenerator, count: int) -> void:
	var why := {}; var done := 0; var wrong := PackedStringArray(); var space := p.get_world_3d().direct_space_state; var tops := {}; var q := PhysicsShapeQueryParameters3D.new(); var c := CylinderShape3D.new(); c.radius = PlayerMotor.RADIUS - 0.01; c.height = 0.85; q.shape = c; q.collision_mask = Layers.SOLID; q.exclude = [p.get_rid()]
	for i in count:
		var at := m.cover_points[rng.randi() % m.cover_points.size()]; var y := at.global_rotation.y + rng.randf_range(-0.9, 0.9); place(at.global_position + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8)), y); await ticks(4)
		q.transform.origin = p.global_position + Vector3.UP * 0.8
		if not space.intersect_shape(q, 1).is_empty(): continue                # the random start was inside something
		var from := p.global_position; d.cmd.crouch = rng.randf() < 0.3; d.press("vault"); await get_tree().process_frame; await ticks(3)
		if not p.is_vaulting(): why[p.motor.vault.refusal.left(12)] = why.get(p.motor.vault.refusal.left(12), 0) + 1; continue
		done += 1; tops[snappedf(p.motor.vault.top, 0.05)] = true; var n := 0
		while p.is_vaulting() and n < 300: await ticks(1); n += 1
		await seconds(0.3); q.transform.origin = p.global_position + Vector3.UP * 0.8
		if not space.intersect_shape(q, 1).is_empty() or absf(p.global_position.y) > 0.01 or not p.grounded or m.room_at(p.global_position + Vector3.UP) == null: wrong.append("%s -> %s" % [from, p.global_position])
	d.still(); ok("vaults " + String(m.map_id), wrong.is_empty() and done > 10, "%d of %d attempts were possible, obstacle heights %s, refused %s, bad endings %s" % [done, count, tops.keys(), why, wrong])
