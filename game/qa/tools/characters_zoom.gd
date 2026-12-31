extends Node
## Close pictures of one look. --look=5 --weapon=tern9 --aim=0
func run() -> void:
	var A: Dictionary = QA.args; var st := CharactersStage.new(false); add_child(st); var h := Node3D.new(); h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; st.add_child(h); var ims: Array[Image] = []; var b := EnemyBody.new(); h.add_child(b); var r := RandomNumberGenerator.new()
	for l: String in String(A.get("look", "5")).split(","):
		r.seed = 3 + int(l); b.build(int(l), &"cautious", StringName(A.get("weapon", "tern9")), r); b.set_process(false); b.set_quality(2.0)
		for i in 90: b.locomotion(Vector3.ZERO, StringName(A.get("stance", "stand")), 0.0); b.look_at_point(Vector3(-2, 1.62, -8), 1.0); b.aim_at(Vector3(0, 1.55, -8), float(A.get("aim", "0"))); b._process(1.0 / 60.0)
		var c := b.head_position()
		for v: Array in [[Vector3(-0.32, 0.02, -0.62), Vector3(0, -0.06, 0), 30.0], [Vector3(-0.75, 0.0, -1.1), Vector3(0, -0.40, 0), 32.0], [b.global_transform * b.pose.P[41 if A.has("right") else 16] - c + Vector3(-0.35, 0.25, -0.45), b.pose.P[41 if A.has("right") else 16] - c, 28.0]]: st.view(c + v[0], c + v[1], v[2]); ims.append(await st.shot(6))
	CharactersStage.sheet(ims, 3, String(A.get("out", "zoom")) + ".png", Rect2i(420, 0, 1080, 1080), 680)
