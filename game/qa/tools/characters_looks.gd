extends Node
## Contact sheets of every look in the game pose: front, side, back; faces at 1.5 m. --seed=1 --only=3
func run() -> void:
	var st := CharactersStage.new(); add_child(st); var ims: Array[Image] = []; var faces: Array[Image] = []; var A: Dictionary = QA.args; var h := Node3D.new(); h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; st.add_child(h); var b := EnemyBody.new(); h.add_child(b); var r := RandomNumberGenerator.new()
	for l in BodyLook.LOOKS.size():
		if A.has("only") and not String(A.only).split(",").has(str(l)): continue
		r.seed = int(A.get("seed", "1")) + l; b.build(l, &"cautious", [&"halden6", &"tern9", &"kitec", &"orsk12", &"lode9"][l % 5], r); b.set_process(false); b.set_quality(3.0)
		for i in 90: b.locomotion(Vector3.ZERO, &"guard" if l % 2 == 0 else &"stand", 0.0); b.look_at_point(Vector3(0, 1.62, -8), 1.0); b.aim_at(Vector3(0, 1.55, -8), 0.0); b._process(1.0 / 60.0)
		for v: Array in [[Vector3(-0.5, 1.15, -3.9), Vector3(0, 0.92, 0)], [Vector3(3.9, 1.15, -0.5), Vector3(0, 0.92, 0)], [Vector3(0.8, 1.3, 3.9), Vector3(0, 0.92, 0)]]: st.view(v[0], v[1], 28.0); ims.append(await st.shot(4))
		for v: Array in [[Vector3(-0.55, 1.68, -1.5), Vector3(0.0, 1.50, 0), 26.0]]: st.view(v[0], v[1], v[2]); faces.append(await st.shot(5))
	CharactersStage.sheet(ims, 9, String(A.get("out", "looks")) + ".png", Rect2i(600, 0, 720, 1080), 230); CharactersStage.sheet(faces, 5, String(A.get("out", "looks")) + "_faces.png", Rect2i(420, 0, 1080, 1080), 420)
