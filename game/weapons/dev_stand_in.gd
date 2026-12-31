class_name DevStandIn
## Box models with the node names of the weapon and arms contracts. Used only while a real scene is missing.
const SHAPE := {  # muzzle z, stock z, bore y, sight y, sight z, magazine z, magazine height, support hand z, type
	&"tern9": {mz = -0.36, sz = 0.26, by = 0.055, sy = 0.112, oz = -0.05, gz = -0.075, gh = 0.19, lz = -0.21, bt = 0.05},
	&"halden6": {mz = -0.56, sz = 0.28, by = 0.055, sy = 0.115, oz = -0.06, gz = -0.095, gh = 0.2, lz = -0.31, bt = 0.07},
	&"kitec": {mz = -0.42, sz = 0.24, by = 0.06, sy = 0.125, oz = -0.08, gz = 0.12, gh = 0.18, lz = -0.2, bt = 0.06},
	&"orsk12": {mz = -0.62, sz = 0.3, by = 0.055, sy = 0.105, oz = -0.05, gz = -0.08, gh = 0.0, lz = -0.33, bt = 0.08},
	&"lode9": {mz = -0.14, sz = 0.045, by = 0.058, sy = 0.079, oz = 0.03, gz = 0.012, gh = 0.12, lz = -0.005, bt = 0.032},
}
static var _mats: Dictionary = {}
static func weapon(d: WeaponData) -> Node3D:
	var s: Dictionary = SHAPE.get(d.id, SHAPE[&"tern9"]); var r := Node3D.new(); r.name = "StandIn"
	var pistol := d.id == &"lode9"; var pump := d.id == &"orsk12"; var by: float = s.by
	var body := _group(r, "Body", Vector3.ZERO)
	if pistol:
		_box(body, Vector3(0.026, 0.024, 0.16), Vector3(0, by - 0.022, -0.05), "poly"); _box(body, Vector3(0.028, 0.11, 0.045), Vector3(0, -0.02, 0.01), "poly", -0.2)
		var slide := _group(r, "Slide", Vector3(0, by, 0)); _box(slide, Vector3(0.025, 0.028, 0.185), Vector3(0, 0, -0.048), "steel")
		_box(slide, Vector3(0.003, 0.006, 0.004), Vector3(0, 0.0175, -0.13), "dark")
		for x: float in [-0.0065, 0.0065]: _box(slide, Vector3(0.0085, 0.006, 0.005), Vector3(x, 0.0175, 0.033), "dark")
	else:
		_box(body, Vector3(0.042, 0.062, 0.24), Vector3(0, by - 0.01, -0.06), "steel"); _box(body, Vector3(0.034, 0.1, 0.045), Vector3(0, -0.045, 0.012), "poly", -0.28)
		_box(body, Vector3(0.045, 0.05, absf(s.mz) - 0.32 if not pump else 0.04), Vector3(0, by, -0.18 - (absf(s.mz) - 0.32) * 0.5), "poly")
		var stock := _group(r, "Stock", Vector3(0, by - 0.02, 0.06)); _box(stock, Vector3(0.036, 0.09, float(s.sz) - 0.06), Vector3(0, -0.015, (float(s.sz) - 0.06) * 0.5), "poly")
		var bolt := _group(r, "Bolt", Vector3(0.018, by + 0.008, -0.075)); _box(bolt, Vector3(0.012, 0.018, 0.07), Vector3.ZERO, "bright")
		var ch := _group(r, "ChargingHandle", Vector3(-0.03, by + 0.012, -0.13)); _box(ch, Vector3(0.024, 0.01, 0.014), Vector3.ZERO, "dark")
		var sg := _group(r, "Sight", Vector3(0, s.sy, s.oz))
		for x: float in [-0.017, 0.017]: _box(sg, Vector3(0.003, 0.03, 0.03), Vector3(x, 0, -0.015), "dark")
		_box(sg, Vector3(0.037, 0.003, 0.03), Vector3(0, 0.0165, -0.015), "dark"); _box(sg, Vector3(0.037, 0.012, 0.04), Vector3(0, -0.022, -0.015), "dark")
		var g := MeshInstance3D.new(); g.name = "SightGlass"; var q := QuadMesh.new(); q.size = Vector2(0.031, 0.03); g.mesh = q; sg.add_child(g); g.position = Vector3(0, 0, -0.02)
	_box(body, Vector3(0.012, 0.012, absf(s.mz) * (0.4 if not pistol else 0.2)), Vector3(0, by, float(s.mz) * (0.8 if not pistol else 0.9)), "dark")
	var tr := _group(r, "Trigger", Vector3(0, 0.022, -0.035)); _box(tr, Vector3(0.006, 0.022, 0.005), Vector3(0, -0.011, 0), "bright")
	if not pistol and not pump: var se := _group(r, "Selector", Vector3(-0.023, 0.032, -0.005)); _box(se, Vector3(0.004, 0.006, 0.02), Vector3(0, 0, -0.006), "bright")
	if pump:
		var p := _group(r, "Pump", Vector3(0, by - 0.03, s.lz)); _box(p, Vector3(0.05, 0.045, 0.15), Vector3.ZERO, "poly")
		_box(body, Vector3(0.026, 0.026, 0.38), Vector3(0, by - 0.03, -0.38), "dark")
		_group(r, "ShellLifter", Vector3(0, by - 0.045, s.gz)); var sh := _group(r, "Shell", Vector3(0, by - 0.045, s.gz)); _box(sh, Vector3(0.02, 0.02, 0.065), Vector3.ZERO, "red")
	else:
		var tilt := -0.2 if pistol else (0.12 if d.id != &"kitec" else -0.05)
		var m := _group(r, "Magazine", Vector3(0, 0.02 if not pistol else 0.02, s.gz)); m.rotation.x = tilt; _box(m, Vector3(0.024, s.gh, 0.036 if pistol else 0.058), Vector3(0, -float(s.gh) * 0.5, 0), "dark")
		_mark(r, "MagWell", m.position, m.basis)
	_mark(r, "Muzzle", Vector3(0, by, s.mz)); _mark(r, "Eject", Vector3(0.024, by + 0.008, -0.07 if not pistol else -0.04)); _mark(r, "SightLine", Vector3(0, s.sy, s.oz)); _mark(r, "LightMount", Vector3(0, by - 0.03, float(s.mz) * 0.7))
	# palms: -Z along the fingers, +Y out of the back of the hand
	_mark(r, "GripR", Vector3(0.021, -0.03, 0.022), _basis(Vector3(-0.1, 0.12, -1.0), Vector3(1, 0, 0.1)))
	if pistol: _mark(r, "GripL", Vector3(-0.026, -0.036, 0.004), _basis(Vector3(0.35, 0.05, -1.0), Vector3(-1, 0, 0)))
	else: _mark(r, "GripL", Vector3(-0.012, by - 0.048, s.lz), _basis(Vector3(0.55, 0.25, -0.8), Vector3(-0.35, -0.95, 0)))
	r.set_meta(&"bolt_travel", s.bt); r.set_meta(&"pump_travel", 0.085); r.set_meta(&"trigger_deg", 14.0); r.set_meta(&"mag_drop", Vector3(0, -0.2, 0))
	return r
static func _basis(forward: Vector3, up: Vector3) -> Basis: return Basis.looking_at(forward.normalized(), up)
static func _group(r: Node3D, n: String, p: Vector3) -> Node3D:
	var g := Node3D.new(); g.name = n; g.position = p; r.add_child(g); return g
static func _mark(r: Node3D, n: String, p: Vector3, b := Basis()) -> void:
	var m := Marker3D.new(); m.name = n; m.transform = Transform3D(b, p); r.add_child(m)
static func _box(p: Node3D, size: Vector3, at: Vector3, mat: String, pitch := 0.0) -> void:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; b.material = _mat(mat); m.mesh = b; m.position = at; m.rotation.x = pitch; p.add_child(m)
static func _mat(n: String) -> StandardMaterial3D:
	if _mats.has(n): return _mats[n]
	var m := StandardMaterial3D.new()
	match n:
		"poly": m.albedo_color = Color(0.1, 0.1, 0.095); m.roughness = 0.75
		"steel": m.albedo_color = Color(0.16, 0.165, 0.17); m.roughness = 0.45; m.metallic = 0.8
		"dark": m.albedo_color = Color(0.05, 0.05, 0.05); m.roughness = 0.6
		"bright": m.albedo_color = Color(0.45, 0.45, 0.45); m.roughness = 0.3; m.metallic = 1.0
		"red": m.albedo_color = Color(0.4, 0.06, 0.05); m.roughness = 0.6
		"glove": m.albedo_color = Color(0.13, 0.13, 0.12); m.roughness = 0.9
		"sleeve": m.albedo_color = Color(0.2, 0.21, 0.18); m.roughness = 0.95
	m.use_z_clip_scale = true; m.z_clip_scale = ViewShading.Z_SCALE
	_mats[n] = m; return m
## Straight arms pointing along -Z with palms down.
static func arms() -> Node3D:
	var root := ArmsRig.new(); root.name = "Arms"; var sk := Skeleton3D.new(); sk.name = "Skeleton3D"; root.add_child(sk)
	for side: Array in [["R", 1.0], ["L", -1.0]]:
		var x: float = side[1]; var t := "." + String(side[0])
		var ua := _bone(sk, "upper_arm" + t, -1, Vector3(0.19 * x, -0.2, 0.06), Vector3(0.085, 0.085, 0.28), "sleeve")
		var fa := _bone(sk, "forearm" + t, ua, Vector3(0, 0, -0.29), Vector3(0.07, 0.065, 0.25), "sleeve")
		var h := _bone(sk, "hand" + t, fa, Vector3(0, 0, -0.27), Vector3(0.085, 0.028, 0.09), "glove")
		var i := 0
		for f: String in ["index", "middle", "ring", "pinky"]:
			var p := h; var at := Vector3(x * (-0.033 + i * 0.022), 0, -0.095 + absf(i - 1) * 0.004); var l: float = [0.045, 0.05, 0.046, 0.036][i]
			for k in 3:
				p = _bone(sk, "%s.0%d%s" % [f, k + 1, t], p, at, Vector3(0.019, 0.019, l * (1.0 - k * 0.22) - 0.003), "glove"); at = Vector3(0, 0, -l * (1.0 - k * 0.22))
			i += 1
		var tp := h; var ta := Vector3(-x * 0.036, -0.006, -0.02)
		for k in 3: tp = _bone(sk, "thumb.0%d%s" % [k + 1, t], tp, ta, Vector3(0.022, 0.022, 0.037), "glove", Basis(Vector3.UP, x * 0.7) if k == 0 else Basis()); ta = Vector3(0, 0, -0.04)
	return root
static func _bone(sk: Skeleton3D, n: String, parent: int, at: Vector3, size: Vector3, mat: String, b := Basis()) -> int:
	var i := sk.add_bone(n); sk.set_bone_parent(i, parent); sk.set_bone_rest(i, Transform3D(b, at)); sk.reset_bone_pose(i)
	var a := BoneAttachment3D.new(); a.bone_name = n; sk.add_child(a); _box(a, size, Vector3(0, 0, -size.z * 0.5), mat); return i
