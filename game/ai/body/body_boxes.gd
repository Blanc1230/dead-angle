extends RefCounted
## Damageable zones that follow the bones.
const R := preload("res://ai/body/body_rig.gd")
var areas: Array[Hitbox] = []
var bone := PackedInt32Array()
func setup(s: Skeleton3D, owner_body: Node, vest: bool) -> void:
	if areas.is_empty():
		var J := func(i: int) -> Vector3: return s.get_bone_global_rest(i).origin
		_box(s, 5, &"head", 4.0, Vector3(0, 0.065, -0.012), Vector3(0, 0.125, 0.0), 0.095); _box(s, 3, &"torso", 1.0, Vector3(0, -0.10, 0.0), Vector3(0, 0.12, 0.012), 0.155); _box(s, 0, &"torso", 1.0, Vector3(0, 0.0, 0.0), Vector3(0, 0.15, 0.0), 0.150)
		for q in 2:
			var b: int = R.SIDE[q]; var o := func(a: int, c: int) -> Vector3: return J.call(b + c) - J.call(b + a)
			_box(s, b + R.ARM, &"arm", 0.55, Vector3.ZERO, o.call(R.ARM, R.FORE), 0.056); _box(s, b + R.FORE, &"arm", 0.55, Vector3.ZERO, o.call(R.FORE, R.HAND) * 1.28, 0.046); _box(s, b + R.THIGH, &"leg", 0.6, Vector3(0, -0.03, 0), o.call(R.THIGH, R.CALF), 0.086); _box(s, b + R.CALF, &"leg", 0.6, Vector3.ZERO, o.call(R.CALF, R.FOOT) * 1.12, 0.066)
	areas[1].zone = &"vest" if vest else &"torso"; areas[1].multiplier = 0.6 if vest else 1.0; areas[1].set_meta(&"surface", &"fabric" if vest else &"flesh")
	for a in areas: a.owner_body = owner_body
	enable(true)
func _box(s: Skeleton3D, b: int, zone: StringName, mult: float, p: Vector3, q: Vector3, r: float) -> void:
	var h := Hitbox.new(); h.zone = zone; h.multiplier = mult; h.name = "Hit_%s_%d" % [zone, areas.size()]; h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var c := CollisionShape3D.new(); var k := CapsuleShape3D.new(); k.radius = r; k.height = p.distance_to(q) + r * 1.6; c.shape = k; c.transform = Transform3D(Basis(Quaternion(Vector3.UP, (q - p).normalized()) if (q - p).normalized().y > -0.999 else Quaternion(Vector3.RIGHT, PI)), (p + q) * 0.5); h.add_child(c); s.add_child(h); areas.append(h); bone.append(b)
func enable(on: bool) -> void:
	for a in areas: a.collision_layer = Layers.HITBOX if on else 0
func follow(pose: RefCounted) -> void:
	var G: Array[Quaternion] = pose.G; var P: PackedVector3Array = pose.P
	for i in areas.size(): var b := bone[i]; areas[i].transform = Transform3D(Basis(G[b]), P[b])
