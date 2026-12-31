extends Node
## Measures foot sliding of every gait in simulated time and draws side-view strips. --shot=1 for pictures, --fps=60, --only=name
const CASES := [["calm 0.5", 0.5, 0, 0.0, &"stand"], ["calm 0.9", 0.9, 0, 0.0, &"stand"], ["calm 1.3", 1.3, 0, 0.0, &"stand"], ["alert 0.8", 0.8, 0, 1.0, &"stand"], ["alert 1.5", 1.5, 0, 1.0, &"stand"], ["alert 2.2", 2.2, 0, 1.0, &"stand"], ["run 3.0", 3.0, 0, 1.0, &"stand"], ["run 3.4", 3.4, 0, 1.0, &"stand"], ["back 0.8", 0.8, 180, 1.0, &"stand"], ["back 1.3", 1.3, 180, 1.0, &"stand"], ["right 0.6", 0.6, 90, 1.0, &"stand"], ["right 1.3", 1.3, 90, 1.0, &"stand"], ["left 0.6", 0.6, -90, 1.0, &"stand"], ["left 1.3", 1.3, -90, 1.0, &"stand"], ["diag 1.2", 1.2, 45, 1.0, &"stand"], ["crouch 0.8", 0.8, 0, 1.0, &"crouch"], ["crouch 1.4", 1.4, 0, 1.0, &"crouch"], ["crouch side 1.0", 1.0, 90, 1.0, &"crouch"], ["crouch back 0.8", 0.8, 180, 1.0, &"crouch"], ["turn 120", 0.0, 0, 0.0, &"stand"], ["start stop", 1.3, 0, 0.0, &"stand"]]
func run() -> void:
	var A: Dictionary = QA.args; var shots := A.has("shot"); var st := CharactersStage.new(); add_child(st); var h := Node3D.new(); h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; st.add_child(h); var b := EnemyBody.new(); h.add_child(b); var r := RandomNumberGenerator.new(); var dt := 1.0 / float(A.get("fps", "60")); var worst := 0.0; var rows: Array[Image] = []
	for q: Array in CASES:
		if A.has("only") and not String(q[0]).contains(String(A.only)): continue
		r.seed = 5; h.transform = Transform3D.IDENTITY; h.reset_physics_interpolation(); b.build(int(A.get("look", "3")), &"cautious", &"halden6", r); b.alertness = q[3]; b.set_process(false); var speed: float = q[1]; var dir := Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(float(q[2]))); var turning := String(q[0]).begins_with("turn"); var stop := String(q[0]).begins_with("start")
		var last := [null, null]; var slip := [0.0, 0.0]; var slips: Array[float] = []; var lift := 0.0; var sink := 0.0; var t := 0.0; var steps := 0; var ims := 0; var cyc := -1.0; var counted := [0]; var cb := func(_l: bool) -> void: counted[0] += 1
		b.footstep.connect(cb)
		while t < 7.0:
			t += dt; var v := speed
			if stop: v = speed * clampf(minf(t - 1.0, 4.0 - t) * 2.6, 0.0, 1.0)
			var w := deg_to_rad(120.0) if turning and fmod(t, 2.5) > 1.2 else 0.0
			h.rotation.y += w * dt; h.position += h.basis * dir * v * dt; b.locomotion(dir * v, q[4], w); b.look_at_point(h.position + h.basis * Vector3(0, 1.6, -9), 1.0); b.aim_at(h.position + h.basis * Vector3(0, 1.55, -8), 0.0); b._process(dt)
			for f in 2:
				var i: int = BodyRig.SIDE[f] + BodyRig.FOOT; var X := h.global_transform * b.skeleton.transform; var G := b.pose.G[i]; var a := X * b.pose.P[i]; var S := X.basis; var ball := a + S * (G * BodyPoint(true)); var heel := a + S * (G * BodyPoint(false)); var on: bool = b.feet.planted[f]; var c := heel if heel.y < ball.y else ball
				if minf(heel.y, ball.y) < sink and A.has("debug"): print("   sink %.3f t %.2f foot %d planted %s ankle %.3f anim %.3f pitch %.2f" % [minf(heel.y, ball.y), t, f, on, a.y, (b._ankles[f] as Vector3).y, asin((b._foot[f] * Vector3.FORWARD).y)])
				sink = minf(sink, minf(heel.y, ball.y))
				if on and t > 1.0:
					lift = maxf(lift, minf(heel.y, ball.y))
					if last[f] != null and (last[f][1] as bool) == (heel.y < ball.y): var d: Vector3 = c - last[f][0]; d.y = 0.0; slip[f] += d.length()
					last[f] = [c, heel.y < ball.y]
				else:
					if last[f] != null: slips.append(slip[f] * 100.0); steps += 1
					last[f] = null; slip[f] = 0.0
			if shots and t > 3.0 and ims < 8 and (speed > 0.0 or turning):
				if cyc < 0.0: cyc = b.anim.phase
				if (turning and t > 3.6 + ims * 0.12) or (not turning and fposmod(b.anim.phase - cyc, 1.0) >= ims / 8.0 and fposmod(b.anim.phase - cyc, 1.0) < ims / 8.0 + 0.2): var o := h.global_position; st.view(o + (Vector3(3.9, 1.0, 0) if absf(dir.z) > 0.8 or turning else Vector3(0, 1.0, -3.9)), o + Vector3(0, 0.86, 0), 30.0); rows.append(await st.shot(2)); ims += 1
		b.footstep.disconnect(cb); slips.sort(); var m := 0.0; for x in slips: m += x
		var top := slips[-1] if slips.size() else 0.0; worst = maxf(worst, top); print("GAIT %-16s steps %3d  footsteps %3d  slide cm/step mean %.2f max %.2f  float mm %.0f sink mm %.0f  rate %.2f/s" % [q[0], steps, counted[0], m / maxi(slips.size(), 1), top, lift * 1000.0, sink * 1000.0, b.anim.rate])
	print("GAIT worst slide %.2f cm" % worst)
	if shots: CharactersStage.sheet(rows, 8, String(A.get("out", "gait")) + ".png", Rect2i(620, 40, 680, 1040), 240)
func BodyPoint(ball: bool) -> Vector3: return Vector3(0, -0.100, -0.134) if ball else Vector3(0, -0.100, 0.055)
