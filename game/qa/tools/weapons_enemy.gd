extends Node
## The light world weapons in the hands of an opponent, seen from two metres: ready, aimed, and four moments of a reload.
## tools/gd tool -w res://qa/tools/weapons_enemy.gd [--weapon=a,b] [--look=4]
## --reach (headless): how far the supporting hand stays away from the fore-end when the arm is at full stretch, for some places of GripL. --butt=0.1: with the stock drawn past the shoulder.
func run() -> void:
	(load("res://qa/tools/weapons_lib.gd") as GDScript).call(&"in_front", get_window())
	if QA.args.has("reach"): await _reach(); return
	var st := CharactersStage.new(false); add_child(st); var h := Node3D.new(); st.add_child(h); var b := EnemyBody.new(); h.add_child(b); var r := RandomNumberGenerator.new(); var dt := 1.0 / 60.0; get_viewport().msaa_3d = Viewport.MSAA_4X
	for id in str(QA.args.get("weapon", "tern9,halden6,kitec,orsk12,lode9")).split(","):
		var ims: Array[Image] = []
		for q: Array in [["ready", 0.0, -1.0], ["aim", 1.0, -1.0], ["reload", 0.0, 0.20], ["reload", 0.0, 0.46], ["reload", 0.0, 0.72], ["reload", 0.0, 0.89]]:
			r.seed = 11; b.build(str(QA.args.get("look", "4")).to_int(), &"cautious", StringName(id), r); b.alertness = 1.0; b.set_process(false); b.set_quality(2.0); var t := 0.0; var started := -1.0; var length := 0.0
			while t < 6.0:
				b.locomotion(Vector3.ZERO, &"stand", 0.0); b.aim_at(Vector3(0, 1.55, -8), q[1]); b.look_at_point(Vector3(0.3, 1.55, -8), 1.0); b._process(dt); t += dt
				if q[2] >= 0.0 and started < 0.0 and t > 1.5: started = t; length = b.action(&"reload")
				if started >= 0.0 and t - started >= length * float(q[2]): break
				if started < 0.0 and t > 2.2: break
			var c := b.weapon.global_position; var m := b.weapon.get_node_or_null(^"Magazine") as Node3D; print("ENEMY %s %s %.2f of %.1f s, magazine %s" % [id, q[0], q[2], length, "none" if m == null else ("in" if m.visible else "out")])
			for from: Vector3 in [Vector3(-1.45, 0.35, -1.35), Vector3(1.3, 0.3, -1.5)]: st.view(c + from, c + Vector3(0, 0.06, -0.12), 34.0); ims.append(await st.shot(3))
		CharactersStage.sheet(ims, 4, "world_%s.png" % id, Rect2i(240, 0, 1440, 1080), 960)
func _reach() -> void:
	var st := CharactersStage.new(false); add_child(st); var h := Node3D.new(); st.add_child(h); var b := EnemyBody.new(); h.add_child(b); var r := RandomNumberGenerator.new()
	for id in str(QA.args.get("weapon", "tern9,halden6,kitec,orsk12")).split(","):
		for back: float in [0.0, 0.03, 0.06, 0.09]:
			var line := "REACH %s GripL %.2f m further back:" % [id, back]
			for q: Array in [["calm", 0.0, -1.0, &"stand"], ["ready", 0.0, 1.0, &"stand"], ["aim", 1.0, 1.0, &"stand"], ["crouch aim", 1.0, 1.0, &"crouch"], ["crouch", 0.0, 1.0, &"crouch"]]:
				var worst := 0.0
				for look in [0, 4, 9]:
					r.seed = 11; b.build(look, &"cautious", StringName(id), r); b.alertness = q[2]; b.set_process(false); b.set_quality(2.0); var g: Transform3D = b.pose.hold.grip_l; g.origin.z += back; b.pose.hold.grip_l = g; b.pose.hold.butt = (b.pose.hold.butt as Vector3) - Vector3(0, 0, str(QA.args.get("butt", "0")).to_float())
					for i in 90: b.locomotion(Vector3.ZERO, q[3], 0.0); b.aim_at(Vector3(0, 1.55, -8), q[1]); b.look_at_point(Vector3(0.3, 1.55, -8), 1.0); b._process(1.0 / 60.0)
					var a: Array = b.pose._arm0[0]; var want: Transform3D = b.pose.gun * g; var wrist := want.origin - want.basis.get_rotation_quaternion() * (a[6] as Quaternion) * (a[7] as Vector3); worst = maxf(worst, wrist.distance_to(b.pose.P[BodyRig.SIDE[0] + BodyRig.HAND]))
				line += "  %s %.0f mm" % [q[0], worst * 1000.0]
			print(line)
