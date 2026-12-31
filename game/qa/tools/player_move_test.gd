extends "res://qa/tools/player_common.gd"
## Movement on a purpose-built course: speed curves, sliding, crouch, lean, vault, stairs.
## tools/gd tool res://qa/tools/player_move_test.gd
var noises: Array = []
func run() -> void:
	box(Vector3(0, -0.5, 0), Vector3(80, 1, 80)); await spawn(Vector3.ZERO)
	Events.noise.connect(func(_pos: Vector3, l: float, k: StringName, _s: Node) -> void: noises.append([k, l]))
	for part: String in String(QA.args.get("part", "speeds,reversal,walls,crouch,lean,vault,stairs,slope,fall,props,doors")).split(","): await call("_" + part)
	print("RESULT failures=", bad)
func _speeds() -> void:
	for t: Array in [["walk", Vector2(0, 1), false, false, 2.5], ["sprint", Vector2(0, 1), true, false, 4.7], ["crouch", Vector2(0, 1), false, true, 1.3], ["back", Vector2(0, -1), false, false, 2.125], ["strafe", Vector2(1, 0), false, false, 2.3], ["diagonal", Vector2(1, 1), false, false, 2.4]]:
		place(Vector3(0, 0, 20)); d.still(); d.cmd.crouch = t[3]; await seconds(0.6); noises.clear()
		var x0 := p.global_position; d.cmd.move = t[1]; d.cmd.sprint = t[2]; var curve := PackedStringArray(); var first := 0.0; var t90 := -1.0
		for i in 240:
			await ticks(1)
			if i == 1: first = p.speed()
			if i % 12 == 11 and i < 120: curve.append("%.2f" % p.speed())
			if t90 < 0 and p.speed() > 0.9 * t[4]: t90 = (i + 1) / 120.0
		var top := p.speed(); var x1 := p.global_position; d.cmd.move = Vector2.ZERO; d.cmd.sprint = false; var stop := 0
		while p.speed() > 0.02 and stop < 240: await ticks(1); stop += 1
		ok("speed " + t[0], absf(top - t[4]) < 0.06, "top %.2f, first ticks %.3f, 90%% in %.2fs, stop %.2fs %.2fm, steps %d, loudness %.1f m, curve %s" % [top, first, t90, stop / 120.0, p.global_position.distance_to(x1), noises.size(), noises[-2][1] if noises.size() > 1 else -1.0, ",".join(curve)])
		d.still(); await seconds(0.5)
func _reversal() -> void:
	place(Vector3.ZERO); d.cmd.move = Vector2(1, 0); await seconds(1); var v := p.velocity; d.cmd.move = Vector2(-1, 0); await ticks(2); var turned := (p.velocity - v).length(); var n := 2
	while p.velocity.x > -2.0 and n < 200: await ticks(1); n += 1
	ok("reversal", turned > 0.12 and n < 60, "answer after 2 ticks %.2f m/s, complete in %.2fs" % [turned, n / 120.0]); d.still(); await seconds(0.5)
func _walls() -> void:
	var w := box(Vector3(0, 1.5, -30.1), Vector3(40, 3, 0.2)); place(Vector3(-8, 0, -29), 0.0); d.cmd.move = Vector2(0.7071, 0.7071); await seconds(1.5)
	var z0 := p.global_position.z; var wob := 0.0; var x0 := p.global_position.x
	for i in 120: await ticks(1); wob = maxf(wob, absf(p.global_position.z - z0))
	ok("wall slide", wob < 0.002 and p.global_position.x - x0 > 1.0, "gap %.3f m, wobble %.5f m, along %.2f m/s" % [absf(p.global_position.z + 30.0), wob, p.global_position.x - x0])
	d.cmd.move = Vector2(0, 1); await seconds(0.5); var a := p.global_position; wob = 0
	for i in 120: await ticks(1); wob = maxf(wob, p.global_position.distance_to(a))
	ok("wall head-on", wob < 0.002, "wobble %.5f m, speed %.3f" % [wob, p.speed()])
	var c := box(Vector3(5.1, 1.5, -25), Vector3(0.2, 3, 12)); place(Vector3(4, 0, -29)); d.cmd.move = Vector2(0.7071, 0.7071); await seconds(1); a = p.global_position; wob = 0
	for i in 120: await ticks(1); wob = maxf(wob, p.global_position.distance_to(a))
	ok("corner", wob < 0.002, "wobble %.5f m, speed %.3f" % [wob, p.speed()])
	c.rotation.y = 0.5; await ticks(2); place(Vector3(2.4, 0, -28)); d.cmd.move = Vector2(0.7071, 0.7071); d.cmd.sprint = true; await seconds(5); a = p.global_position; wob = 0
	for i in 120: await ticks(1); wob = maxf(wob, p.global_position.distance_to(a))
	ok("acute corner sprint", wob < 0.003 and p.global_position.y > -0.01, "wobble %.5f m at %s" % [wob, a]); d.still(); w.queue_free(); c.queue_free(); await ticks(3)
	# door frame, 0.95 clear, approached with the shoulder on the jamb
	var l := box(Vector3(-2.475, 1.5, -5), Vector3(4, 3, 0.16)); var r := box(Vector3(2.475, 1.5, -5), Vector3(4, 3, 0.16)); var h := box(Vector3(0, 2.55, -5), Vector3(0.95, 0.9, 0.16)); var through := 0; var slow := 0.0; var how := PackedStringArray()
	for off: float in [-0.35, -0.17, 0.0, 0.17, 0.35]:
		place(Vector3(off, 0, -3)); d.cmd.move = Vector2(-0.35 * signf(off), 1); var n := 0
		while p.global_position.z > -6.0 and n < 360: await ticks(1); n += 1
		through += int(n < 360); slow = maxf(slow, n / 120.0); how.append("%.2f:%.2fs" % [off, n / 120.0])
	ok("door frame", through == 5, "%d of 5 passes over 3 m, %s" % [through, " ".join(how)]); d.still()
	for n: Node in [l, r, h]: n.queue_free()
	await ticks(3)
func _crouch() -> void:
	place(Vector3(0, 0, 5)); d.cmd.crouch = true; await seconds(0.6); var low := box(Vector3(0, 1.8, 0), Vector3(3, 1.0, 3)); await ticks(2)
	d.cmd.move = Vector2(0, 1); await seconds(3.5); d.cmd.move = Vector2.ZERO; d.cmd.crouch = false; await seconds(0.8)
	ok("no headroom", p.crouch_fraction > 0.85 and p.stance == &"crouch", "clear 1.30, height %.2f, crouch %.2f at z %.2f" % [p.motor.height(), p.crouch_fraction, p.global_position.z])
	d.cmd.move = Vector2(0, 1); await seconds(3.0); ok("stands up outside", p.crouch_fraction < 0.01, "crouch %.2f at z %.2f" % [p.crouch_fraction, p.global_position.z]); d.still(); low.queue_free(); await ticks(3)
func _lean() -> void:
	place(Vector3.ZERO); d.cmd.lean = 1.0; await seconds(0.6); var free := p.camera.global_position.x; var w := box(Vector3(0.55, 1.5, 0), Vector3(0.1, 3, 4)); place(Vector3(0.15, 0, 0)); await seconds(0.6)
	var near := 0.5 - p.camera.global_position.x
	ok("lean", absf(free) > 0.38 and near > 0.11, "free offset %.3f, roll %.1f deg, distance kept to a wall %.3f" % [free, rad_to_deg(p.camera.global_rotation.z), near])
	var least := near
	for i in 90: d.cmd.look = Vector2(0.07, 0); await get_tree().process_frame; least = minf(least, 0.5 - p.camera.global_position.x)
	ok("lean while turning", least > 0.09, "closest %.3f" % least); d.still(); w.queue_free(); await ticks(3)
func _vault() -> void:
	for t: Array in [[0.45, 0.4, true], [0.75, 1.0, true], [1.0, 0.8, true], [1.15, 0.3, true], [1.3, 0.3, false], [0.9, 2.2, false]]:
		place(Vector3(0, 0, 3)); var b := box(Vector3(0, t[0] * 0.5, 0), Vector3(3, t[0], t[1])); await ticks(2); d.cmd.move = Vector2(0, 1); await seconds(1.4); d.press("vault"); await get_tree().process_frame; await ticks(3)
		var began := p.is_vaulting(); var peak := 0.0; var n := 0; var eye := 0.0
		while p.is_vaulting() and n < 240: await ticks(1); n += 1; peak = maxf(peak, p.global_position.y); eye = maxf(eye, p.camera.global_position.y)
		await seconds(0.4); var over: bool = p.global_position.z < -t[1] * 0.5
		ok("vault h=%.2f d=%.2f" % [t[0], t[1]], began == t[2] and over == t[2] and absf(p.global_position.y) < 0.01, "%.2fs, feet %.2f, eye %.2f, ends z %.2f" % [n / 120.0, peak, eye, p.global_position.z]); d.still(); b.queue_free(); await ticks(3)
	place(Vector3(0, 0, 1.0)); var a := box(Vector3(0, 0.5, 0), Vector3(3, 1, 0.5)); var wall := box(Vector3(0, 1.5, -0.75), Vector3(3, 3, 0.2)); await ticks(2); d.press("vault"); await seconds(0.2)
	ok("vault refused, wall behind", not p.is_vaulting() and absf(p.global_position.z - 1.0) < 0.01); a.queue_free(); wall.queue_free(); await ticks(3)
	place(Vector3.ZERO); d.press("vault"); await seconds(0.1); ok("no jump", p.global_position.y < 0.001)
func _stairs() -> void:
	var parts: Array[Node] = []
	for i in 14: parts.append(box(Vector3(20, 0.085 + 0.17 * i, -0.14 - 0.28 * i), Vector3(1.4, 0.17, 0.28))); parts.append(box(Vector3(20, 0.0425 + 0.17 * i * 0.5, -0.14 - 0.28 * i), Vector3(1.38, 0.17 * i + 0.08, 0.27)))
	parts.append(box(Vector3(20, 2.33, -5.9), Vector3(1.4, 0.1, 4)))
	for run_: bool in [false, true]:
		place(Vector3(20, 0, 1.5)); await seconds(0.3); d.cmd.move = Vector2(0, 1); d.cmd.sprint = run_; var last := p.camera.global_position.y; var jerk := 0.0; var air := 0; var v0 := 0.0; var slow := 9.0; var n := 0
		while p.global_position.z > -4.6 and n < 600:
			await ticks(2); await get_tree().process_frame; n += 1; var y := p.camera.global_position.y; var v := (y - last) * 60.0
			last = y; jerk = maxf(jerk, absf(v)); air += int(not p.grounded)
			if p.global_position.z < -0.5 and p.global_position.z > -3.5: slow = minf(slow, p.speed())
		var top := p.global_position.y; d.still(); await seconds(0.4)
		var going := absf(top - 2.38) < 0.02 and air == 0
		p.set_look(PI, -0.3); d.cmd.move = Vector2(0, 1); d.cmd.sprint = run_; var drop := 0; n = 0; var fast := 0.0; last = p.camera.global_position.y
		while p.global_position.z < 1.0 and n < 900: await ticks(2); await get_tree().process_frame; n += 1; drop += int(not p.grounded); var y2 := p.camera.global_position.y; fast = maxf(fast, absf(y2 - last) * 60.0); last = y2
		ok("stairs " + ("sprint" if run_ else "walk"), going and drop == 0 and absf(p.global_position.y) < 0.01, "top %.2f, airborne frames up %d down %d, slowest %.2f m/s, eye speed up %.2f down %.2f m/s" % [top, air, drop, slow, jerk, fast]); d.still(); await seconds(0.3)
	for n2 in parts: n2.queue_free()
	await ticks(3)
func _slope() -> void:
	var r := box(Vector3(0, 0, -3), Vector3(4, 0.2, 8)); r.rotation.x = deg_to_rad(30); await ticks(2); place(Vector3(0, 1.6, -4)); await seconds(1.0); var a := p.global_position; await seconds(1.0)
	ok("30 deg slope holds", p.global_position.distance_to(a) < 0.001, "drift %.5f m, grounded %s" % [p.global_position.distance_to(a), p.grounded])
	r.rotation.x = deg_to_rad(60); r.position = Vector3(0, 0, -5); await ticks(2); place(Vector3(0, 0, 0)); d.cmd.move = Vector2(0, 1); await seconds(3); ok("60 deg slope refused", p.global_position.y < 0.45, "height reached %.2f" % p.global_position.y); d.still(); r.queue_free(); await ticks(3)
func _fall() -> void:
	var b := box(Vector3(0, 1.0, 0), Vector3(2, 2, 2)); place(Vector3(0, 2.0, 0)); await ticks(3); var hp := p.health; d.cmd.move = Vector2(0, 1); var on := p.is_on_floor(); var air := 0
	for i in 290: await ticks(1); air += int(not p.is_on_floor() and not p.grounded)
	ok("steps off a 2 m ledge", absf(p.global_position.y) < 0.01 and p.health == hp and on and p.is_on_floor() and air > 50, "y %.3f, health %.0f, %.2fs in the air, engine floor state agrees" % [p.global_position.y, p.health, air / 120.0]); d.still()
	place(Vector3(8, 5.0, 0)); await seconds(2); ok("5 m fall hurts", p.health < hp and p.alive, "health %.0f, y %.3f" % [p.health, p.global_position.y]); p.health = 100.0; b.queue_free(); await ticks(3)
func _props() -> void:
	var out := []
	for m: Array in [[0.4, 0.12], [6.0, 0.45], [60.0, 0.7]]:
		place(Vector3(0, 0, 2)); var r := RigidBody3D.new(); r.mass = m[0]; r.collision_layer = Layers.PROP; r.collision_mask = Layers.SOLID; var s := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3.ONE * m[1]; s.shape = bs; r.add_child(s); r.position = Vector3(0, m[1] * 0.5 + 0.01, 0); add_child(r); await seconds(0.3)
		d.cmd.move = Vector2(0, 1); var top := 0.0; var high := 0.0
		for i in 240: await ticks(1); top = maxf(top, r.linear_velocity.length()); high = maxf(high, p.global_position.y)
		out.append("%.1f kg: moved %.2f m, max %.2f m/s, player z %.2f y %.2f" % [m[0], r.position.length(), top, p.global_position.z, high]); d.still(); r.queue_free(); await ticks(3)
	ok("props", true, "; ".join(out))
## Real doors of the training map: pushing against a closed one, walking through one that stands ajar, being closed on.
func _doors() -> void:
	var m := await load_map(); m.position = Vector3(0, 0, 200); await ticks(6); Game.player = p; var door := m.doors[0] as Door; var z := door.global_basis.z; var c := door.passage_centre(); c.y = 0.0; var yaw := atan2(z.x, z.z)
	place(c + z * 1.5, yaw); d.cmd.move = Vector2(0, 1); await seconds(1.2); var a := p.global_position; var wob := 0.0
	for i in 120: await ticks(1); wob = maxf(wob, p.global_position.distance_to(a))
	ok("closed door", wob < 0.002 and door.openness < 0.01, "wobble %.5f m, %.2f m from the leaf plane" % [wob, (p.global_position - c).dot(z)]); d.still()
	place(c + z * 1.5, yaw); door.request_ajar(p, 0.25, false); await seconds(1.5); d.cmd.move = Vector2(0, 1); var n := 0
	while (p.global_position - c).dot(z) > -1.2 and n < 600: await ticks(1); n += 1
	ok("ajar door gives way", n < 600, "%.2fs for 2.7 m, leaf now at %.2f" % [n / 120.0, door.openness]); d.still()
	door.request_open(p); await seconds(2.0); place(c, yaw); await seconds(0.2); a = p.global_position; door.request_close(p); var step := 0.0; var last := a
	for i in 360: await ticks(1); step = maxf(step, p.global_position.distance_to(last)); last = p.global_position
	ok("closed on", step < 0.03 and p.global_position.distance_to(a) < 0.5 and absf(p.global_position.y) < 0.01, "moved %.2f m, largest step %.3f m, leaf stopped at %.2f" % [p.global_position.distance_to(a), step, door.openness]); d.cmd.move = Vector2(0, 1); await seconds(1.5); ok("free afterwards", (p.global_position - a).dot(-z) > 1.0, "%.2f m" % (p.global_position - a).dot(-z)); d.still(); m.queue_free(); await ticks(3)
