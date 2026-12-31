extends Node3D
## Eleven rigid bodies with cone and hinge limits that take over from the animation. A set belongs to a pool: it is borrowed for the
## few seconds of a fall and handed back when the body lies still. Muscles hold for a moment, then let go.
const R := preload("res://ai/body/body_rig.gd")
enum { PELVIS, CHEST, SKULL, ARM_L, FORE_L, ARM_R, FORE_R, THIGH_L, CALF_L, THIGH_R, CALF_R, COUNT }
const PARENTS := [-1, 0, 1, 1, 3, 1, 5, 0, 7, 0, 9]
const MASS := [13.0, 24.0, 5.0, 2.4, 2.0, 2.4, 2.0, 9.0, 4.6, 9.0, 4.6]
const LIMIT := 3.0
const SOLID := Layers.WORLD | Layers.PROP | Layers.DOOR | Layers.GLASS
const LIMBS := [[CHEST, ARM_L, FORE_L], [CHEST, ARM_R, FORE_R], [PELVIS, THIGH_L, CALF_L], [PELVIS, THIGH_R, CALF_R]]
static var _pool: Dictionary = {}                    ## skeleton proportions -> idle sets
var kind: StringName
signal settled
var parts: Array[RigidBody3D] = []
var bone := PackedInt32Array()
var centre: Array[Vector3] = []                      ## body origin relative to its bone, rest orientation
var age := 0.0
var active := false
var strength := 1.0
var _start: Array[Quaternion] = []                   ## local rotation against the parent when the fall began
var _goal: Array[Quaternion] = []
var _hold := PackedFloat32Array()                    ## seconds each joint resists
var _still := 0.0
var _through := false                                ## an arm begins on the other side of a wall
## The set never leaves the tree: joints measure their frames when they enter it, in the neutral pose.
static func obtain(host: Node, rest: PackedVector3Array, p_kind: StringName) -> Node3D:
	var idle: Array = _pool.get_or_add(p_kind, [])
	while not idle.is_empty():
		var q: Variant = idle.pop_back()
		if is_instance_valid(q): return q
	var r: Node3D = (load("res://ai/body/body_ragdoll.gd") as GDScript).new(); r.set(&"kind", p_kind); r.call(&"_make", rest); host.add_child(r); return r
func _make(J: PackedVector3Array) -> void:
	name = "Ragdoll"; top_level = true
	var L := R.SIDE[0]; var K := R.SIDE[1]; bone = PackedInt32Array([0, 3, 5, L + R.ARM, L + R.FORE, K + R.ARM, K + R.FORE, L + R.THIGH, L + R.CALF, K + R.THIGH, K + R.CALF])
	for i in COUNT:
		var b := RigidBody3D.new(); b.mass = MASS[i]; b.collision_layer = 0; b.collision_mask = SOLID; b.can_sleep = false; b.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC; b.freeze = true; b.linear_damp = 0.05; b.angular_damp = 1.6; b.continuous_cd = true
		var m := PhysicsMaterial.new(); m.friction = 0.85; m.bounce = 0.0; b.physics_material_override = m; var o := J[bone[i]]; var c := Vector3.ZERO
		match i:
			PELVIS: c = Vector3(0, 0.03, 0.0); _capsule(b, Vector3(-0.075, 0, 0), Vector3(0.075, 0, 0), 0.115)
			CHEST: c = Vector3(0, 0.0, 0.0); _capsule(b, Vector3(-0.10, 0.075, 0), Vector3(0.10, 0.075, 0), 0.115); _capsule(b, Vector3(-0.07, -0.09, 0), Vector3(0.07, -0.09, 0), 0.115)
			SKULL: c = Vector3(0, 0.09, -0.02); _capsule(b, Vector3(0, -0.02, 0.01), Vector3(0, 0.03, 0.0), 0.095)
			THIGH_L, THIGH_R: var e := J[bone[i] + 1] - o; c = e * 0.5; _capsule(b, -e * 0.36, e * 0.40, 0.07)
			CALF_L, CALF_R: var e := J[bone[i] + 1] - o; c = e * 0.5; _capsule(b, -e * 0.40, e * 0.42, 0.05); _box(b, e * 0.5 + Vector3(0, -0.055, -0.055), Vector3(0.085, 0.085, 0.25))
			ARM_L, ARM_R: var e := J[bone[i] + 1] - o; c = e * 0.5; _capsule(b, -e * 0.34, e * 0.42, 0.045)
			_: var h := J[bone[i] + 2] - o; c = h * 0.5; _capsule(b, -h * 0.42, h * 0.48, 0.036); _capsule(b, h * 0.6, h * 0.82, 0.038)
		centre.append(c); parts.append(b); b.transform = Transform3D(Basis.IDENTITY, o + c); add_child(b)
	# neutral poses, so that every cone is centred on the middle of the joint's real range
	for i in [ARM_L, ARM_R, THIGH_L, THIGH_R]:
		var m := -1.0 if i == ARM_L or i == THIGH_L else 1.0; var d := (J[bone[i] + 1] - J[bone[i]]).normalized(); var want := Vector3(m * 0.62, -0.62, -0.42) if i < THIGH_L else Vector3(m * 0.14, -0.86, -0.50); var q := Quaternion(d, want.normalized())
		for k in 2: var o := J[bone[i]]; var j: int = i + k; parts[j].transform = Transform3D(Basis(q), o + q * (J[bone[j]] + centre[j] - o))
	_cone(CHEST, J[2], Vector3.UP, 0.55, 0.42); _cone(SKULL, J[4], Vector3.UP, 0.70, 0.75)
	for i in [ARM_L, ARM_R]: _cone(i, J[bone[i]], parts[i].basis * (J[bone[i] + 1] - J[bone[i]]), 1.35, 0.8); var a: Vector3 = J[bone[i] + 1] - J[bone[i]]; var f: Vector3 = J[bone[i] + 3] - J[bone[i] + 1]; _hinge(i + 1, a.cross(f).normalized(), -0.45, 1.85)
	for i in [THIGH_L, THIGH_R]: _cone(i, J[bone[i]], parts[i].basis * (J[bone[i] + 1] - J[bone[i]]), 0.88, 0.40); _hinge(i + 1, Vector3.LEFT, 0.0, 2.35)
func _capsule(b: RigidBody3D, p: Vector3, q: Vector3, r: float) -> void: var s := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = r; c.height = p.distance_to(q) + r * 2.0; s.shape = c; s.transform = Transform3D(Basis(Quaternion(Vector3.UP, (q - p).normalized())), (p + q) * 0.5); b.add_child(s)
func _box(b: RigidBody3D, p: Vector3, size: Vector3) -> void: var s := CollisionShape3D.new(); var c := BoxShape3D.new(); c.size = size; s.shape = c; s.position = p; b.add_child(s)
func _cone(i: int, at: Vector3, axis: Vector3, swing: float, twist: float) -> void:
	var j := ConeTwistJoint3D.new(); j.swing_span = swing; j.twist_span = twist; var x := axis.normalized(); var y := x.cross(Vector3.BACK if absf(x.z) < 0.9 else Vector3.UP).normalized(); j.transform = Transform3D(Basis(x, y, x.cross(y)), at); _attach(j, i)
func _hinge(i: int, axis: Vector3, lo: float, hi: float) -> void:
	## axis: turning around it (right-handed) bends the limb, in rest space
	var p: RigidBody3D = parts[PARENTS[i]]; var z := (p.basis * axis).normalized(); var x := z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).normalized(); var j := HingeJoint3D.new(); j.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true); j.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, lo); j.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, hi)
	j.transform = Transform3D(Basis(x, z.cross(x), z), parts[i].transform * -centre[i]); _attach(j, i)
func _attach(j: Joint3D, i: int) -> void: add_child(j); j.exclude_nodes_from_collision = true; j.node_a = j.get_path_to(parts[PARENTS[i]]); j.node_b = j.get_path_to(parts[i])
## G, P: model pose; X: skeleton to world; vel: world velocity per part; goal: local target rotations; hold: seconds of resistance
func begin(G: Array[Quaternion], P: PackedVector3Array, X: Transform3D, vel: Array[Vector3], goal: Array[Quaternion], hold: PackedFloat32Array, power: float) -> void:
	age = 0.0; _still = 0.0; strength = power; _goal = goal; _hold = hold; _start.clear(); global_transform = Transform3D.IDENTITY
	for i in COUNT:
		var b := parts[i]; var g := G[bone[i]]; var t := X * Transform3D(Basis(g), P[bone[i]] + g * centre[i]); t.basis = t.basis.orthonormalized(); b.global_transform = t; b.reset_physics_interpolation()
		_start.append(G[bone[PARENTS[i]]].inverse() * g if i > 0 else Quaternion.IDENTITY); PhysicsServer3D.body_set_state(b.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, t); b.freeze = false; b.linear_damp = 0.05; b.angular_damp = 4.5 if i >= ARM_L and i <= FORE_R else 1.8; b.linear_velocity = vel[i]; b.angular_velocity = Vector3.ZERO
	active = true; set_physics_process(true); _pull_out()
## Arms and legs of the living reach through thin things now and then. A limb that begins on the other side of a leaf would hold the dead man
## upright on it, so this fall ignores whatever stands between his trunk and the hand; a wall only until the arm is out of it.
func _pull_out() -> void:
	var space := get_world_3d().direct_space_state; var q := PhysicsRayQueryParameters3D.new(); _through = false
	for b in parts: b.collision_mask = SOLID
	for l: Array in LIMBS:
		var arm: bool = l[0] == CHEST
		for part: int in [l[1], l[2]]:
			q.from = parts[l[0]].global_position; q.to = parts[part].global_transform * (centre[part] * (1.2 if part == l[2] else 1.0)); q.collision_mask = SOLID if arm else SOLID & ~Layers.WORLD
			var hit := space.intersect_ray(q)
			if hit.is_empty() or not hit.collider is CollisionObject3D: continue
			var what: int = (hit.collider as CollisionObject3D).collision_layer
			for k: int in [l[1], l[2]]: parts[k].collision_mask &= ~what
			_through = _through or what & Layers.WORLD
func _physics_process(dt: float) -> void:
	if not active: set_physics_process(false); return
	age += dt
	if _through and age > 0.7:
		_through = false
		for b in parts: b.collision_mask |= Layers.WORLD
	var calm := smoothstep(1.3, 2.7, age); var fastest := 0.0
	for i in COUNT:
		var b := parts[i]; var w := b.angular_velocity; var v := b.linear_velocity
		if i > 0 and age < _hold[i]:
			var p := parts[PARENTS[i]]; var u := smoothstep(0.0, 0.26, age); var want := p.global_basis.get_rotation_quaternion() * _start[i].slerp(_goal[i], u); var e := want * b.global_basis.get_rotation_quaternion().inverse()
			if e.w < 0.0: e = -e
			var fade := strength * (1.0 - age / _hold[i]); w = w.lerp(p.angular_velocity + Vector3(e.x, e.y, e.z) * 2.0 * 13.0, 0.30 * fade)
		if calm > 0.0: var k := 1.0 - calm * dt * 9.0; w *= k; v *= Vector3(k, 1.0, k)
		b.angular_velocity = w.limit_length(13.0); b.linear_velocity = v.limit_length(7.5); fastest = maxf(fastest, maxf(v.length(), w.length() * 0.12))
	_still = _still + dt if fastest < 0.12 else 0.0
	if (_still > 0.22 and age > 0.8) or age > LIMIT: finish()
func finish() -> void:
	if not active: return
	active = false
	for b in parts: b.freeze = true
	settled.emit()
func give_back() -> void:
	active = false; set_physics_process(false)
	for b in parts: b.freeze = true; b.global_position = Vector3(0, -500, 0)
	var idle: Array = _pool.get_or_add(kind, [])
	if not idle.has(self): idle.append(self)
## Writes the pose of the bodies back into model rotations. relax 0..1 loosens hands and feet.
func read(G: Array[Quaternion], P: PackedVector3Array, O: PackedVector3Array, inv: Transform3D, hands: Array, relax: float) -> void:
	var iq := inv.basis.get_rotation_quaternion()
	for i in COUNT: G[bone[i]] = iq * parts[i].get_global_transform_interpolated().basis.get_rotation_quaternion() if active else iq * parts[i].global_basis.get_rotation_quaternion()
	var t := parts[0].get_global_transform_interpolated() if active else parts[0].global_transform; P[0] = inv * (t * -centre[0]); G[1] = G[0]; G[2] = G[3]; G[4] = G[3].slerp(G[5], 0.5)
	for q in 2:
		var b: int = R.SIDE[q]; var h: Array = hands[q]; G[b] = G[3] * (h[0] as Quaternion); G[b + R.HAND] = G[b + R.FORE] * (h[1] as Quaternion).slerp(h[2], relax); G[b + R.FOOT] = G[b + R.CALF] * (h[3] as Quaternion).slerp(Quaternion(Vector3.RIGHT, -0.35), relax); G[b + R.TOE] = G[b + R.FOOT]
