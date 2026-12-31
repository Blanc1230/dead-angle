extends RefCounted
## Dying: the last animated pose becomes a ragdoll whose muscles resist for a moment and buckle, pushed by the bullet.
## When it lies still the bodies go back to the pool and the skeleton keeps its final pose at no cost.
const R := preload("res://ai/body/body_rig.gd")
const Doll := preload("res://ai/body/body_ragdoll.gd")
var b: EnemyBody
var doll: Doll
var gun_body: RigidBody3D
var time := 0.0
var _hands := [[], []]
var _resting := false
var _gun_offset := Transform3D.IDENTITY
static func holder(tree: SceneTree) -> Node:
	var n := tree.root.get_node_or_null(^"BodyPool")
	if n == null: n = Node3D.new(); n.name = "BodyPool"; tree.root.add_child(n)
	return n
func _init(body: EnemyBody, info: DamageInfo) -> void:
	b = body; var p := b.pose; var X := b._space(); var iq := X.basis.get_rotation_quaternion().inverse(); var rng := b.rng; var rest := PackedVector3Array()
	for i in p.O.size() - 2: rest.append(b.skeleton.get_bone_global_rest(i).origin)
	doll = Doll.obtain(holder(b.get_tree()), rest, &"f" if BodyLook.LOOKS[b.look].get("female", false) else &"m")
	for q in 2:
		var s: int = R.SIDE[q]; _hands[q] = [p.G[3].inverse() * p.G[s], p.G[s + R.FORE].inverse() * p.G[s + R.HAND], Quaternion(p._arm0[q][8], 0.25), p.G[s + R.CALF].inverse() * p.G[s + R.FOOT]]
	var d := iq * info.direction; d.y *= 0.3; d = d.normalized() if d.length_squared() > 0.01 else Vector3.BACK; var head := info.zone == &"head"; var X_ := func(a: float) -> Quaternion: return Quaternion(Vector3.RIGHT, a)
	var push := clampf(0.75 + info.impulse * 0.10 + info.amount * 0.006, 0.7, 1.9); var run := X.basis * b.velocity; var W := X.basis.orthonormalized(); var from_front := d.z; var side := -d.x
	var back := from_front > 0.35 and rng.randf() < 0.6                 # goes down backwards instead of folding
	var goal: Array[Quaternion] = []; goal.resize(Doll.COUNT); var hold := PackedFloat32Array(); hold.resize(Doll.COUNT); var j := func(a: float) -> float: return a * rng.randf_range(0.65, 1.3)
	var bend: float = -0.35 - maxf(-from_front, 0.0) * 0.25 + (0.42 if back else 0.0); goal[Doll.CHEST] = X_.call(j.call(bend)) * Quaternion(Vector3.BACK, side * 0.25) * Quaternion(Vector3.UP, rng.randf_range(-0.35, 0.35)); goal[Doll.SKULL] = X_.call(j.call(-0.45 if not head else 0.25 * signf(from_front))) * Quaternion(Vector3.UP, rng.randf_range(-0.5, 0.5))
	for q in 2:
		var m := -1.0 if q == 0 else 1.0; var a := Doll.ARM_L + q * 2; var t := Doll.THIGH_L + q * 2; var flex: float = j.call(0.50 if back else (0.95 if from_front > 0.0 else 0.60)); goal[t] = X_.call(flex) * Quaternion(Vector3.BACK, m * rng.randf_range(0.0, 0.22)); goal[t + 1] = X_.call(-flex - j.call(0.80))
		goal[a] = X_.call(j.call(0.35 if from_front > 0.2 else 0.75)) * Quaternion(Vector3.BACK, -m * rng.randf_range(0.1, 0.45)); goal[a + 1] = Quaternion(p._arm0[q][8], j.call(0.7)); hold[a] = 0.45; hold[a + 1] = 0.45; hold[t] = rng.randf_range(0.35, 0.55); hold[t + 1] = rng.randf_range(0.30, 0.50)
	hold[Doll.CHEST] = 0.65; hold[Doll.SKULL] = 0.40; var vel: Array[Vector3] = []; vel.resize(Doll.COUNT); var world_d := W * d; var low := info.zone == &"leg"
	for i in Doll.COUNT:
		var k := 0.30
		match i:
			Doll.CHEST: k = 0.95 if not head else 0.45
			Doll.SKULL: k = 0.9 if not head else 1.7
			Doll.PELVIS: k = 0.40 if not low else 0.7
			Doll.ARM_L, Doll.ARM_R, Doll.FORE_L, Doll.FORE_R: k = 0.55
			Doll.THIGH_L, Doll.THIGH_R: k = 0.18 if not low else 0.8
			_: k = 0.0
		if back and i <= Doll.SKULL: k *= 1.65
		vel[i] = run * (0.9 if i < Doll.THIGH_L else 0.6) + world_d * push * k + Vector3.DOWN * (0.55 if i == Doll.PELVIS else 0.3)
	doll.begin(p.G, p.P, X, vel, goal, hold, 0.30 if head else rng.randf_range(0.75, 1.0)); _drop(X, run + world_d * 0.4); _slack(); b.boxes.follow(p)
func _slack() -> void:
	var s := b.skeleton; var open := b.rng.randf_range(0.0, 0.8); s.set_bone_pose_rotation(R.JAW, Quaternion(Vector3.RIGHT, -b.rng.randf_range(0.04, 0.16))); s.set_bone_pose_rotation(R.EYE_L, Quaternion(Vector3.RIGHT, 0.12)); s.set_bone_pose_rotation(R.EYE_R, Quaternion(Vector3.RIGHT, 0.12))
	for l: int in [R.LID_L, R.LID_R]: s.set_bone_pose_rotation(l, Quaternion(Vector3.RIGHT, -0.62 * (1.0 - open * 0.6)))
	BodyLook.bend(s, b.pose, 0, &"relaxed"); BodyLook.bend(s, b.pose, 1, &"relaxed")
func _drop(X: Transform3D, v: Vector3) -> void:
	var box: AABB = b.pose.hold.box
	if gun_body == null: gun_body = RigidBody3D.new(); var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); gun_body.add_child(c); gun_body.top_level = true; gun_body.collision_layer = 0; gun_body.collision_mask = Layers.WORLD | Layers.PROP | Layers.DOOR | Layers.GLASS; gun_body.mass = 3.0; gun_body.angular_damp = 1.0; b.add_child(gun_body)
	((gun_body.get_child(0) as CollisionShape3D).shape as BoxShape3D).size = (box.size * Vector3(0.9, 0.62, 0.95)).max(Vector3.ONE * 0.03); _gun_offset = Transform3D(Basis.IDENTITY, -box.get_center()); var t := (X * b.pose.gun).orthonormalized() * _gun_offset.affine_inverse(); t.origin += _out_of_wall((X * b.pose.gun).orthonormalized(), box); gun_body.freeze = false; gun_body.global_transform = t; gun_body.reset_physics_interpolation(); gun_body.linear_velocity = v * 0.6 + X.basis * Vector3(b.rng.randf_range(-0.3, 0.3), -0.1, b.rng.randf_range(-0.35, 0.1)); gun_body.angular_velocity = Vector3(b.rng.randf_range(-2, 2), b.rng.randf_range(-1.5, 1.5), b.rng.randf_range(-2, 2))
## A barrel that sticks through a door leaf or a wall is drawn back first, or the weapon would hang there.
func _out_of_wall(gun: Transform3D, box: AABB) -> Vector3:
	var tip := gun * Vector3(box.get_center().x, box.get_center().y, box.position.z); var q := PhysicsRayQueryParameters3D.create(b.chest_position(), tip, Doll.SOLID); var hit := b.get_world_3d().direct_space_state.intersect_ray(q)
	return gun.basis.z * minf((tip - (hit.position as Vector3)).length() + 0.08, box.size.z) if not hit.is_empty() else Vector3.ZERO
## False when nothing moves any more.
func tick(dt: float) -> bool:
	time += dt; var p := b.pose; var X := b._space(); var inv := X.affine_inverse()
	if doll:
		doll.read(p.G, p.P, p.O, inv, _hands, smoothstep(0.1, 0.7, time)); _positions(p); p.write(); b.boxes.follow(p)
		if not doll.active: doll.give_back(); doll = null
	if gun_body and not gun_body.freeze:
		b.weapon.global_transform = gun_body.get_global_transform_interpolated() * _gun_offset
		if time > 1.0 and (gun_body.linear_velocity.length() < 0.05 or time > 4.0): b.weapon.global_transform = gun_body.global_transform * _gun_offset; gun_body.freeze = true
	return doll != null or (gun_body != null and not gun_body.freeze)
func _positions(p: RefCounted) -> void:
	for i in range(1, 6): p.P[i] = p.P[p.parent[i]] + p.G[p.parent[i]] * p.O[i]
	for q in 2:
		var s: int = R.SIDE[q]
		for k: int in [R.CLAV, R.ARM, R.FORE, R.HAND, R.THIGH, R.CALF, R.FOOT, R.TOE]: var i := s + k; p.P[i] = p.P[p.parent[i]] + p.G[p.parent[i]] * p.O[i]
func abort() -> void:
	if doll: doll.give_back(); doll = null
	if gun_body: gun_body.queue_free(); gun_body = null
