extends RefCounted
## The weapon an opponent carries: the light world model when the armoury has one, a plain stand-in until then.
## Measures what the arms need: grips, sight height, butt, magazine, bolt, muzzle.
static var _scenes: Dictionary = {}
static func make(id: StringName) -> Node3D:
	if not _scenes.has(id):
		var p := "res://assets/weapons/%s/%s_world.tscn" % [id, id]; _scenes[id] = load(p) if ResourceLoader.exists(p) else null
	var n: Node3D = (_scenes[id] as PackedScene).instantiate() if _scenes[id] else _stand_in(id)
	n.name = "Weapon"; n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; return n
static func is_pistol(id: StringName) -> bool: var w: WeaponData = Game.weapons.get(id); return w != null and w.slot == 2
static func measure(n: Node3D, id: StringName) -> Dictionary:
	var pist := is_pistol(id); var h := {}
	var m := func(k: String, d: Transform3D) -> Transform3D: var c := n.get_node_or_null(k) as Node3D; return c.transform if c else d
	var up := Transform3D(Basis(Vector3(0, -0.993, 0.118), Vector3(1, 0, 0), Vector3(0, 0.118, 0.993)), Vector3(0.015, 0.004, 0.004)); h.grip_r = m.call("GripR", up)
	h.grip_l = m.call("GripL", Transform3D(Basis(Vector3(-0.69, 0, -0.72), Vector3(0, -1, 0), Vector3(-0.72, 0, 0.69)), Vector3(0, 0.044, -0.30)) if not pist else Transform3D(Basis(Vector3(-0.2, -0.95, 0.2).normalized(), Vector3(-0.98, 0.2, 0.0).normalized(), Vector3(0, 0, 1)).orthonormalized(), Vector3(-0.022, -0.012, -0.012)))
	h.mag = m.call("MagWell", Transform3D(Basis.IDENTITY, Vector3(0, 0.0 if pist else 0.055, 0.0 if pist else -0.133))); h.muzzle = m.call("Muzzle", Transform3D(Basis.IDENTITY, Vector3(0, 0.05 if pist else 0.078, -0.16 if pist else -0.5)))
	var sl: Transform3D = m.call("SightLine", Transform3D(Basis.IDENTITY, Vector3(0, 0.075 if pist else 0.146, 0))); h.sight = sl.origin.y; var e: Transform3D = m.call("Eject", Transform3D(Basis.IDENTITY, Vector3(0.02, 0.078, -0.095))); h.bolt = Vector3(-0.045, e.origin.y + 0.012, e.origin.z - 0.03)
	var box := AABB(); var first := true
	for c: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var t := c.transform; var p := c.get_parent()
		while p != n and p is Node3D: t = (p as Node3D).transform * t; p = p.get_parent()
		var b := t * c.get_aabb(); box = b if first else box.merge(b); first = false
	h.butt = Vector3(0, float(h.sight) - 0.095, maxf(box.end.z - 0.005, 0.16)); h.box = box; h.pistol = pist; h.tuck = 0.0 if pist else clampf(h.butt.z - (h.grip_l as Transform3D).origin.z - 0.50, 0.0, 0.12); return h
static func _stand_in(id: StringName) -> Node3D:
	var n := Node3D.new(); var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.035, 0.036, 0.038); mat.roughness = 0.5; mat.metallic = 0.4; var w: WeaponData = Game.weapons.get(id); var L := w.length_m if w else 0.75; var pist := is_pistol(id)
	var parts := [[Vector3(0.026, 0.034, 0.19), Vector3(0, 0.05, -0.065)], [Vector3(0.024, 0.10, 0.04), Vector3(0, -0.02, 0.008)]] if pist else [[Vector3(0.036, 0.06, 0.24), Vector3(0, 0.072, -0.09)], [Vector3(0.026, 0.10, 0.036), Vector3(0, -0.01, 0.012)], [Vector3(0.042, 0.046, 0.24), Vector3(0, 0.078, -0.32)], [Vector3(0.016, 0.016, L - 0.62), Vector3(0, 0.078, -0.44 - (L - 0.62) * 0.5)], [Vector3(0.03, 0.10, 0.18), Vector3(0, 0.045, 0.14)], [Vector3(0.024, 0.17, 0.058), Vector3(0, -0.02, -0.135)], [Vector3(0.034, 0.04, 0.07), Vector3(0, 0.13, -0.11)]]
	for q: Array in parts: var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = q[0]; b.material = mat; m.mesh = b; m.position = q[1]; n.add_child(m)
	return n
