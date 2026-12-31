extends Node
## Eyes open, looking left, looking right, half and fully closed, mouth open. --look=0,4,7
func run() -> void:
	var st := CharactersStage.new(false); add_child(st); var h := Node3D.new(); h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; st.add_child(h); var ims: Array[Image] = []; var b := EnemyBody.new(); h.add_child(b); var r := RandomNumberGenerator.new()
	for l: String in String(QA.args.get("look", "0,4,7")).split(","):
		r.seed = 3; b.build(int(l), &"cautious", &"tern9", r); b.set_process(false)
		for i in 60: b.locomotion(Vector3.ZERO, &"stand", 0.0); b.look_at_point(Vector3(0, 1.62, -8), 1.0); b.aim_at(Vector3(0, 1.55, -8), 0.0); b._process(1.0 / 60.0)
		var c := b.head_position(); var s := b.skeleton; st.view(c + Vector3(-0.10, 0.0, -0.50), c + Vector3(0, -0.02, 0), 30.0)
		for q: Array in [[0.0, 0.0, 0.0], [0.45, 0.0, 0.0], [-0.45, 0.0, 0.0], [0.0, 0.5, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]:
			for e: int in [7, 8]: s.set_bone_pose_rotation(e, Quaternion(Vector3.UP, q[0]))
			for e: int in [9, 10]: s.set_bone_pose_rotation(e, Quaternion(Vector3.RIGHT, -0.62 * float(q[1])))
			s.set_bone_pose_rotation(6, Quaternion(Vector3.RIGHT, 0.012 - 0.22 * float(q[2]))); ims.append(await st.shot(5))
	CharactersStage.sheet(ims, 6, "face.png", Rect2i(520, 60, 880, 960), 340)
