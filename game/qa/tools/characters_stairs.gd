extends Node
## Walks up and down real steps (0.17 x 0.28) and measures how well the soles meet the treads. --out=stairs
func height(z: float) -> float: return clampf(floorf((-z - 1.0) / 0.28) + 1.0, 0.0, 10.0) * 0.17
func run() -> void:
	var A: Dictionary = QA.args; var st := CharactersStage.new(); add_child(st)
	for k in 10: var s := StaticBody3D.new(); s.collision_layer = Layers.WORLD; var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(1.6, 0.17 * (k + 1), 0.28 if k < 9 else 3.0); c.shape = b; s.add_child(c); var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = b.size; m.mesh = bm; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.40, 0.39, 0.38); m.material_override = mt; s.add_child(m); s.position = Vector3(0, b.size.y * 0.5, -1.0 - 0.28 * k - b.size.z * 0.5); st.add_child(s)
	await get_tree().physics_frame; await get_tree().physics_frame
	var h := Node3D.new(); h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; st.add_child(h); var b := EnemyBody.new(); h.add_child(b); var r := RandomNumberGenerator.new(); var ims: Array[Image] = []; var dt := 1.0 / 60.0
	for up: bool in [true, false]:
		for speed: float in [0.8, 1.3]:
			r.seed = 6; h.rotation.y = 0.0 if up else PI; h.position = Vector3(0, 0.0 if up else 1.7, 0.4 if up else -4.6); b.build(4, &"cautious", &"tern9", r); b.set_process(false); var y := h.position.y; var t := 0.0; var gap: Array[float] = []; var shots := 0; var deep := 0.0; var pops := 0.0; var py := h.position.y + 1.6; var jerk := 0.0
			while t < 5.2 / speed:
				t += dt; h.position.z += (-1.0 if up else 1.0) * speed * dt; var z := h.position.z; var gy := maxf(height(z + 0.12), height(z - 0.12)) if up else maxf(height(z + 0.10), height(z - 0.10)); y = lerpf(y, gy, 1.0 - exp(-dt * 12.0)); h.position.y = y
				b.locomotion(Vector3(0, 0, -speed), &"stand", 0.0); b.look_at_point(h.position + h.basis * Vector3(0, 1.3, -4), 1.0); b.aim_at(h.position + h.basis * Vector3(0, 1.5, -8), 0.0); b._process(dt); var hy := b.head_position().y; jerk = maxf(jerk, absf(hy - py)) if t > 0.6 else 0.0; py = hy
				for f in 2:
					var i: int = BodyRig.SIDE[f] + BodyRig.FOOT; var X := h.global_transform * b.skeleton.transform; var a := X * b.pose.P[i]; var ball := a + X.basis * (b.pose.G[i] * Vector3(0, -0.1, -0.134)); var heel := a + X.basis * (b.pose.G[i] * Vector3(0, -0.1, 0.055)); var over := minf(ball.y - height(ball.z), heel.y - height(heel.z) if not up else ball.y - height(ball.z))
					if t > 0.6 and over < deep:
						deep = over
						if A.has("debug"): print("  cut %.3f t %.2f foot %d planted %s ball (%.2f %.2f) heel (%.2f %.2f) ground %.2f lift %.2f" % [over, t, f, b.feet.planted[f], ball.z, ball.y, heel.z, heel.y, b.feet._ground[f], b.feet._lift[f]])
					if b.feet.planted[f] and t > 0.6: gap.append(minf(ball.y, heel.y) - b.feet.spot[f].y)
				if t > 1.7 / speed and shots < 6 and fmod(t, 0.22) < dt: shots += 1; var o := h.global_position; st.view(Vector3(3.3, o.y + 0.9, o.z - (0.3 if up else -0.3)), o + Vector3(0, 0.75, 0), 34.0); ims.append(await st.shot(2))
			var worst := 0.0; for g in gap: worst = maxf(worst, absf(g))
			print("STAIRS %s %.1f m/s  planted sole off its tread max %.0f mm  deepest cut into a step %.0f mm  head move per frame max %.0f mm" % ["up  " if up else "down", speed, worst * 1000.0, deep * 1000.0, jerk * 1000.0])
	CharactersStage.sheet(ims, 6, String(A.get("out", "stairs")) + ".png", Rect2i(460, 40, 1000, 1040), 330)
