extends Node
## Death sequences: from four directions, head, leg, against a wall, on stairs, while running. Time frozen for every picture. --set=flat|hard --seed=3
const TIMES := [0.05, 0.2, 0.35, 0.55, 0.8, 1.2, 2.0, 3.2]
const FLAT := [["front", Vector3(0, 0, 1), &"torso", 0.0], ["back", Vector3(0, 0, -1), &"torso", 0.0], ["left", Vector3(1, 0, 0), &"torso", 0.0], ["right", Vector3(-1, 0, 0), &"torso", 0.0], ["head front", Vector3(0, 0, 1), &"head", 0.0], ["leg", Vector3(0.3, 0, 1), &"leg", 0.0]]
const HARD := [["wall", Vector3(0, 0, 1), &"torso", 0.0], ["wall side", Vector3(1, 0, 0), &"vest", 0.0], ["stairs down", Vector3(0, 0, 1), &"torso", 0.0], ["stairs back", Vector3(0, 0, -1), &"head", 0.0], ["running", Vector3(0.4, 0, 1), &"torso", 3.0], ["crouched", Vector3(0, 0, 1), &"torso", -1.0]]
func box(p: Node3D, at: Vector3, size: Vector3) -> void:
	var s := StaticBody3D.new(); s.collision_layer = Layers.WORLD; var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size; c.shape = b; s.add_child(c); var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; m.mesh = bm; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.42, 0.41, 0.40); m.material_override = mt; s.add_child(m); s.position = at; p.add_child(s)
func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; var A: Dictionary = QA.args; var st := CharactersStage.new(); st.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(st); var world := Node3D.new(); world.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(world); var set_ := HARD if A.get("set", "flat") == "hard" else FLAT; var bodies: Array[EnemyBody] = []; var spots: Array[Node3D] = []; var r := RandomNumberGenerator.new(); r.seed = int(A.get("seed", "3")); var rest: Array[float] = []; var top: Array[float] = []
	for i in set_.size():
		var q: Array = set_[i]; var h := Node3D.new(); h.position = Vector3(i * 7.0 - 18.0, 0, 0); world.add_child(h); spots.append(h); var n := String(q[0]); var y := 0.0
		if n == "wall": box(world, h.position + Vector3(0, 1.5, 0.45), Vector3(4, 3, 0.2))
		if n == "wall side": box(world, h.position + Vector3(0.5, 1.5, 0), Vector3(0.2, 3, 4))
		if n.begins_with("stairs"):
			for k in 9: box(world, h.position + Vector3(0, 0.085 * (k + 1) - 0.005, 0.9 - k * 0.28 - 0.0), Vector3(2.2, 0.17 * (k + 1), 0.28))
			y = 0.17 * 5
			h.position += Vector3(0, y, -0.22)
		var b := EnemyBody.new(); h.add_child(b); b.build(int(A.get("look", str(i + 1))), &"cautious", [&"halden6", &"lode9", &"tern9"][i % 3], r); bodies.append(b); b.alertness = 1.0; rest.append(-1.0); top.append(0.0); b.came_to_rest.connect(func() -> void: rest[i] = b.fall.time)
	var t := 0.0
	while t < 1.6:
		for i in bodies.size():
			var b := bodies[i]; var sp: float = set_[i][3]; b.locomotion(Vector3(0, 0, -maxf(sp, 0.0)), &"crouch" if sp < 0.0 else &"stand", 0.0); var o := spots[i].global_position; b.aim_at(o + Vector3(0, 1.5, -8), 1.0 if sp == 0.0 else 0.0); b.look_at_point(o + Vector3(0, 1.5, -8), 1.0)
			if sp > 0.0: spots[i].position.z = -sp * t; 
		await get_tree().process_frame; t += get_process_delta_time()
	for i in bodies.size():
		if A.has("debug"): print(set_[i][0], " hips ", bodies[i].pose.P[0], " drop ", bodies[i].feet.drop, " sag ", bodies[i]._sag, " ankles ", bodies[i].feet.ankle, " anim ", bodies[i]._ankles, " step ", bodies[i].feet._step, " low ", bodies[i].anim.low, " gait ", bodies[i].anim.gait, " ground ", bodies[i].feet._ground)
		var info := DamageInfo.new(); info.direction = (set_[i][1] as Vector3).normalized(); info.zone = set_[i][2]; info.amount = 40.0; info.impulse = 2.5; bodies[i].die(info)
	var ims: Array = []; for i in bodies.size(): ims.append([])
	t = 0.0; var next := 0; var shots := not A.has("noshot")
	while t < 4.2:
		await get_tree().physics_frame; t += get_physics_process_delta_time()
		for i in bodies.size():
			if bodies[i].fall.doll:
				for p: RigidBody3D in bodies[i].fall.doll.parts: top[i] = maxf(top[i], p.linear_velocity.length())
		if next < TIMES.size() and t >= TIMES[next]:
			next += 1
			if not shots: continue
			await get_tree().process_frame; get_tree().paused = true
			for i in bodies.size(): var o := spots[i].global_position; var a := (Vector3(3.4, 1.9, -2.7) if not String(set_[i][0]).begins_with("wall") else Vector3(-2.6, 1.9, -3.2)); st.view(o + a, o + Vector3(0, 0.62, 0), 36.0); (ims[i] as Array).append(await st.shot(2))
			get_tree().paused = false
	var flat_: Array[Image] = []
	for i in bodies.size():
		var lo := 9.0; var b := bodies[i]; var far := 0.0
		for k in [0, 3, 5, 14, 16, 34, 39, 41, 59]: var p := b.global_transform * b.skeleton.transform * b.pose.P[k]; lo = minf(lo, p.y - (b.global_position.y - (0.17 * 5 if String(set_[i][0]).begins_with("stairs") else 0.0))); far = maxf(far, Vector2(p.x - b.global_position.x, p.z - b.global_position.z).length())
		print("DEATH %-12s rest after %.2f s  top speed %.1f m/s  lowest joint %.3f  reach %.2f" % [set_[i][0], rest[i], top[i], lo, far])
		for k: Image in ims[i]: flat_.append(k)
	if shots: CharactersStage.sheet(flat_, TIMES.size(), String(A.get("out", "death")) + ".png", Rect2i(410, 40, 1100, 1000), 250)
