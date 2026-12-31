extends Node
## One body in a chosen state from several sides. --looks=0,1 --weapon=halden6 --stance=stand --aim=1 --secs=1.2 --out=pose
func run() -> void:
	var st := CharactersStage.new(); add_child(st); var ims: Array[Image] = []; var A: Dictionary = QA.args; var aim := float(A.get("aim", "0"))
	for l: String in String(A.get("looks", "0")).split(","):
		var h := Node3D.new(); st.add_child(h); var b := EnemyBody.new(); h.add_child(b); var r := RandomNumberGenerator.new(); r.seed = 7; b.build(int(l), &"cautious", StringName(A.get("weapon", "halden6")), r); var sp := float(A.get("speed", "0")); var t := 0.0; var act := String(A.get("action", "")); var done := false
		if A.has("alert"): b.alertness = float(A.alert)
		while t < float(A.get("secs", "1.5")):
			b.locomotion(Vector3(0, 0, -sp), StringName(A.get("stance", "stand")), 0.0); b.aim_at(h.global_position + Vector3(0, 1.5 + float(A.get("pitch", "0")) * 8.0, -8.0), aim); b.look_at_point(h.global_position + Vector3(float(A.get("lookx", "0")), 1.6, -8), 1.0)
			if act != "" and not done and t > 0.6: done = true; b.action(StringName(act))
			await get_tree().process_frame; t += get_process_delta_time()
		b.set_process(false); print("POSE hips ", b.pose.P[0], " drop ", b.feet.drop, " sag ", b._sag, " ankles ", b.feet.ankle, " anim ", b._ankles, " spot ", b.feet.spot, " step ", b.feet._step, " gait ", b.anim.gait, " low ", b.anim.low)
		for v: Array in [[Vector3(0, 1.15, -3.6), Vector3(0, 0.95, 0), 32.0], [Vector3(-3.6, 1.15, 0), Vector3(0, 0.95, -0.1), 32.0], [Vector3(3.6, 1.15, -0.3), Vector3(0, 0.95, -0.1), 32.0], [Vector3(-1.0, 1.65, -1.35), Vector3(0, 1.36, -0.12), 34.0]]: st.view(v[0], v[1], v[2]); ims.append(await st.shot(5))
		h.queue_free()
	CharactersStage.sheet(ims, 4, String(A.get("out", "pose")) + ".png", Rect2i(560, 0, 800, 1080), 500)
