extends "res://qa/tools/ai_lab.gd"
## Truth table of the senses. Runs the senses alone, without behaviour, in simulated time.
var e: Enemy
func run() -> void:
	await open(); dir.enabled = false
	add_player(Vector3(0, 0, 0)); e = add_enemy(Vector3(-10, 0, 0), -PI * 0.5)
	await get_tree().physics_frame
	note("SIGHT, seconds until recognised (inf = never within 12 s)")
	var corridor := Vector3(-10, 0, 0)
	for d: float in [2.0, 4.0, 6.0, 8.0, 12.0, 16.0, 20.0, 22.0]: note("  lit, walking, straight ahead %5.1f m: %.2f s" % [d, watch(corridor, -PI * 0.5, corridor + Vector3(d, 0, 0), 1.2)])
	var t := watch(corridor, -PI * 0.5, corridor + Vector3(2, 0, 0), 4.0); check(t >= 0.1 and t < 0.6, "2 m sprinting in full light: quick but not instant (%.2f)" % t)
	t = watch(corridor, -PI * 0.5, corridor + Vector3(6, 0, 0), 0.0); check(t < 1.6, "6 m standing still, lit, seen (%.2f)" % t)
	t = watch(corridor, PI * 0.5, corridor + Vector3(6, 0, 0), 1.5); check(t == INF, "behind the back never")
	t = watch(Vector3(-10, 0, -5), 0.0, Vector3(-10, 0, 0.4), 1.5); check(t == INF, "behind a wall never")
	# door at x=-9, z=-1.1 between hall_w and the corridor
	var door: Door = map.doors[0]; var dp := door.global_position; var inside := dp + Vector3(0, 0, -3.5); var outside := dp + Vector3(0, 0, 1.0)
	t = watch(inside, yaw_to(inside, outside), outside, 0.5); check(t == INF, "closed door never")
	door.request_open(null); await settle(1.5)
	t = watch(inside, yaw_to(inside, outside), outside, 0.5); check(t < 2.0, "same door open: seen (%.2f, openness %.2f)" % [t, door.openness])
	door.request_close(null); await settle(1.5)
	var pane := StaticBody3D.new(); pane.collision_layer = Layers.GLASS; var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(0.02, 2.8, 2.2); cs.shape = b; pane.add_child(cs); add_child(pane); pane.global_position = Vector3(-7, 1.4, 0); await get_tree().physics_frame
	t = watch(corridor, -PI * 0.5, corridor + Vector3(6, 0, 0), 1.0); check(t < 1.6, "through glass: seen (%.2f)" % t); pane.collision_layer = Layers.SOFT; await get_tree().physics_frame
	t = watch(corridor, -PI * 0.5, corridor + Vector3(6, 0, 0), 1.0); check(t == INF, "through a curtain never"); pane.queue_free(); await get_tree().physics_frame
	player.light_level = 0.03
	t = watch(corridor, -PI * 0.5, corridor + Vector3(9, 0, 0), 0.8); check(t == INF, "9 m in darkness never")
	t = watch(corridor, -PI * 0.5, corridor + Vector3(1.4, 0, 0), 0.8); check(t < 3.0, "1.4 m in darkness: a shape is seen (%.2f)" % t)
	player.light_level = 0.15; var dim := watch(corridor, -PI * 0.5, corridor + Vector3(9, 0, 0), 0.8); player.light_level = 0.6; var bright := watch(corridor, -PI * 0.5, corridor + Vector3(9, 0, 0), 0.8)
	check(dim > bright * 2.0, "dim light takes much longer (%.2f against %.2f)" % [dim, bright])
	player.light_level = 0.03; player.light = true; t = watch(corridor, -PI * 0.5, corridor + Vector3(9, 0, 0), 0.8); check(t < 2.0, "torch on in darkness: seen (%.2f)" % t); player.light = false; player.light_level = -1.0
	# edge of the eye
	var still := watch(Vector3(-10, 0, 5), 0.0, Vector3(-6.2, 0, 4.4), 0.0); var moving := watch(Vector3(-10, 0, 5), 0.0, Vector3(-6.2, 0, 4.4), 3.0); check(moving < still, "80 degrees to the side: moving %.2f, still %.2f" % [moving, still])
	var wall := StaticBody3D.new(); wall.collision_layer = Layers.WORLD; cs = CollisionShape3D.new(); b = BoxShape3D.new(); b.size = Vector3(0.3, 1.25, 2.2); cs.shape = b; wall.add_child(cs); add_child(wall); wall.global_position = Vector3(-4, 0.625, 0); await get_tree().physics_frame
	player.set_stance(&"crouch"); t = watch(corridor, -PI * 0.5, Vector3(-3.4, 0, 0), 0.0); check(t == INF, "crouched behind a low wall never"); player.set_stance(&"stand")
	t = watch(corridor, -PI * 0.5, Vector3(-3.4, 0, 0), 0.0); check(t < 3.0, "standing behind the same wall: seen (%.2f)" % t); wall.queue_free(); await get_tree().physics_frame
	player.set_stance(&"crouch"); var low := watch(corridor, -PI * 0.5, corridor + Vector3(10, 0, 0), 0.0); player.set_stance(&"stand"); var tall := watch(corridor, -PI * 0.5, corridor + Vector3(10, 0, 0), 0.0); check(low > tall, "crouching helps (%.2f against %.2f)" % [low, tall])
	var last := 0.0
	for d: StringName in [&"realism", &"veteran", &"professional", &"regular", &"recruit"]:
		e.difficulty = Game.difficulties[d]; t = watch(corridor, -PI * 0.5, corridor + Vector3(10, 0, 0), 1.0); check(t > last, "10 m on %s: %.2f s" % [d, t]); last = t
	# a recruit has no blind wall at 22 m, he only takes very long; beyond the range of the data nobody recognises anything
	t = watch(corridor, -PI * 0.5, corridor + Vector3(22, 0, 0), 1.0); check(t > 6.0, "recruit needs very long at 22 m (%.2f)" % t)
	e.difficulty = Game.difficulties[&"professional"].duplicate(); e.difficulty.sight_range = 18.0; check(watch(corridor, -PI * 0.5, corridor + Vector3(21.5, 0, 0), 1.0) == INF, "beyond 1.15 times the sight range never"); e.difficulty = Game.difficulties[&"professional"]
	await _hearing()
	finish("perception")
func settle(s: float) -> void:
	for i in int(s * 120.0): await get_tree().physics_frame
## Seconds until recognition with the given pose and speed.
func watch(at: Vector3, yaw: float, target: Vector3, speed: float) -> float:
	e.global_position = at; e.rotation.y = yaw; e._yaw = yaw; e.look_dir = Vector3(-sin(yaw), 0, -cos(yaw)); player.global_position = target; player.velocity = Vector3(speed, 0, 0)
	e.senses.awareness = 0.0; e.senses.visible = false; e.senses._glimpsed = false; e.senses.seen_time = -1e6; e.senses._last = dir.now; e.state = &"idle"; e.brain.vigilance = 0.0; e.brain._what = &""; e.next_slice = 1e9
	var t0 := dir.now
	while dir.now - t0 < 12.0:
		dir.now += 0.05; e.senses.look(dir.now)
		if e.senses.visible: return dir.now - t0
	return INF
func _hearing() -> void:
	note("HEARING")
	var s := e.senses.last_sound; e.senses.awareness = 0.0; e.senses.visible = false
	var ask := func(from: Vector3, at: Vector3, loud: float) -> bool: e.global_position = at; e.gun._last_shot = -1e6; return e.senses.hear(from, loud, &"step", player)
	check(ask.call(Vector3(-4, 0, 0), Vector3(-10, 0, 0), 9.0), "step 6 m away in the same corridor (way %.1f, error %.1f)" % [s.way, s.error])
	check(not ask.call(Vector3(2, 0, 0), Vector3(-10, 0, 0), 9.0), "step 12 m away not")
	var door: Door = map.doors[0]; var dp := door.global_position; var a := dp + Vector3(0, 0, -2.0); var c := dp + Vector3(0, 0, 2.0)
	c.z = 0.6; var shut: bool = ask.call(a, c, 9.0); var way_shut: float = s.way; door.request_open(null); await settle(1.6); var opened: bool = ask.call(a, c, 9.0); var way_open: float = s.way; var err_open: float = s.error
	check(not shut and opened, "step behind a closed door not heard (way %.1f), with the door open heard (way %.1f)" % [way_shut, way_open])
	door.request_close(null); await settle(1.6); check(ask.call(a, c, 60.0), "a shot behind the closed door is heard (error %.1f, open door %.1f)" % [s.error, err_open]); check(s.error > err_open, "and is located worse")
	# straight distance small, walkable way long: next room through the wall
	var x := Vector3(-4.8, 0, -8); var y := Vector3(-3.2, 0, -8); check(not ask.call(x, y, 7.0), "step in the next room behind a wall 1.6 m away not heard (way %.1f)" % s.way)
	var errs: Array[float] = []
	for d: float in [3.0, 9.0, 18.0]:
		var sum := 0.0
		for i in 60: ask.call(Vector3(-10 + d, 0, 0), Vector3(-10, 0, 0), 60.0); sum += (s.estimate as Vector3).distance_to(Vector3(-10 + d, 0, 0))
		errs.append(sum / 60.0)
	check(errs[0] < errs[1] and errs[1] < errs[2], "error of the estimate grows with distance: %.1f %.1f %.1f m at 3, 9, 18 m" % errs)
	e.senses.deaf_until = dir.now + 5.0; check(not ask.call(Vector3(-8, 0, 0), Vector3(-10, 0, 0), 60.0), "deafened: hears nothing"); e.senses.deaf_until = -1.0
