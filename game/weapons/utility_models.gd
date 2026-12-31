class_name UtilityModels
## Small thrown and used devices, modelled in code as turned and folded metal parts. Real size, +Y up.
static var _cache: Dictionary = {}
static var _mats: Dictionary = {}
static func make(id: StringName) -> Node3D:
	var n := Node3D.new(); n.name = String(id).capitalize()
	for p: Array in _parts(id):
		var m := MeshInstance3D.new(); m.mesh = p[0]; m.transform = p[1]; m.name = p[2]; n.add_child(m)
	return n
static func _parts(id: StringName) -> Array:
	if not _cache.has(id):
		match id:
			&"flash": _cache[id] = _flash()
			&"decoy": _cache[id] = _decoy()
			_: _cache[id] = _dressing()
	return _cache[id]
static func _at(x := 0.0, y := 0.0, z := 0.0, b := Basis()) -> Transform3D: return Transform3D(b, Vector3(x, y, z))

static func _flash() -> Array:
	var out := []; var body := [Vector2(0, -0.058), Vector2(0.0165, -0.058), Vector2(0.0185, -0.056), Vector2(0.0185, -0.046), Vector2(0.0172, -0.0445), Vector2(0.0172, 0.0325), Vector2(0.0185, 0.034), Vector2(0.0185, 0.044), Vector2(0.0165, 0.046), Vector2(0.009, 0.046), Vector2(0.009, 0.050), Vector2(0, 0.050)]
	out.append([lathe(body, 52, _mat("olive")), _at(), "Body"])
	for ring in 3:       # vent ports, staggered
		for i in 6:
			var a := TAU * i / 6.0 + (PI / 6.0 if ring % 2 else 0.0); var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5)
			out.append([lathe([Vector2(0, 0), Vector2(0.0036, 0), Vector2(0.0044, 0.0005), Vector2(0.0050, 0.0002), Vector2(0.0050, -0.001)], 14, _mat("bore")), Transform3D(b, Basis(Vector3.UP, a) * Vector3(0, -0.028 + ring * 0.022, 0.0172)), "Port"])
	out.append([lathe([Vector2(0, 0.050), Vector2(0.0078, 0.050), Vector2(0.0082, 0.0515), Vector2(0.0082, 0.063), Vector2(0.0068, 0.066), Vector2(0, 0.066)], 18, _mat("zinc")), _at(), "Fuze"])
	out.append([lathe([Vector2(0.0162, 0.0), Vector2(0.0190, 0.0), Vector2(0.0190, 0.004), Vector2(0.0162, 0.004)], 52, _mat("band")), _at(0, 0.0245), "Band"])
	# the lever follows the body from the fuze to the lower cap
	var strip := PackedVector3Array([Vector3(0.004, 0.0672, 0), Vector3(0.011, 0.0668, 0), Vector3(0.0178, 0.061, 0), Vector3(0.0212, 0.050, 0), Vector3(0.0216, 0.030, 0), Vector3(0.0212, 0.004, 0), Vector3(0.0228, -0.018, 0), Vector3(0.0262, -0.034, 0)])
	out.append([ribbon(strip, 0.0088, 0.0011, _mat("zinc")), _at(), "Lever"])
	var ring := TorusMesh.new(); ring.inner_radius = 0.0098; ring.outer_radius = 0.0116; ring.rings = 28; ring.ring_segments = 8; ring.material = _mat("zinc")
	out.append([ring, _at(-0.0195, 0.0565, 0, Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.FORWARD, 0.15)), "Pin"]); return out

static func _decoy() -> Array:
	var out := []; var shell := [Vector2(0, -0.0135), Vector2(0.026, -0.0135), Vector2(0.0295, -0.0115), Vector2(0.0315, -0.008), Vector2(0.0315, -0.0022), Vector2(0.0305, -0.0014), Vector2(0.0305, 0.0014), Vector2(0.0315, 0.0022), Vector2(0.0315, 0.008), Vector2(0.0295, 0.0115), Vector2(0.026, 0.0135), Vector2(0.0205, 0.0135), Vector2(0.0195, 0.0122), Vector2(0, 0.0122)]
	out.append([lathe(shell, 72, _mat("polymer")), _at(), "Shell"])
	for r: float in [0.0045, 0.0085, 0.0125, 0.0165]: out.append([lathe([Vector2(r - 0.0011, 0.0122), Vector2(r - 0.0008, 0.0131), Vector2(r + 0.0008, 0.0131), Vector2(r + 0.0011, 0.0122)], 36, _mat("grille")), _at(), "Grille"])
	for i in 8:
		var a := TAU * i / 8.0; var b := BoxMesh.new(); b.size = Vector3(0.0085, 0.0165, 0.0028); b.material = _mat("rubber"); out.append([b, Transform3D(Basis(Vector3.UP, a), Basis(Vector3.UP, a) * Vector3(0, 0, 0.0318)), "Grip"])
	var led := SphereMesh.new(); led.radius = 0.0014; led.height = 0.0028; led.radial_segments = 10; led.rings = 6; led.material = _mat("led"); out.append([led, _at(0.0232, 0.0136, 0), "Led"]); return out

static func _dressing() -> Array:
	var out := []; var roll := [Vector2(0, -0.0355), Vector2(0.005, -0.0355), Vector2(0.0055, -0.034)]
	for i in 7: roll.append(Vector2(0.0075 + i * 0.0022, -0.0355)); roll.append(Vector2(0.0085 + i * 0.0022, -0.0342))      # visible layers at the end faces
	roll.append_array([Vector2(0.0228, -0.0350), Vector2(0.0234, -0.0335), Vector2(0.0234, 0.0335), Vector2(0.0228, 0.0350)])
	for i in 7: roll.append(Vector2(0.0085 + (6 - i) * 0.0022, 0.0342)); roll.append(Vector2(0.0075 + (6 - i) * 0.0022, 0.0355))
	roll.append_array([Vector2(0.0055, 0.034), Vector2(0.005, 0.0355), Vector2(0, 0.0355)])
	out.append([lathe(roll, 48, _mat("gauze")), _at(), "Roll"])
	var tail := PackedVector3Array([Vector3(0.0, 0, 0.0238), Vector3(0.012, 0, 0.0245), Vector3(0.026, 0, 0.021), Vector3(0.042, 0, 0.0225), Vector3(0.060, 0, 0.030)])
	out.append([ribbon(tail, 0.066, 0.0008, _mat("gauze"), Vector3.UP), _at(), "Tail"]); return out

## Finished turns on the forearm, axis along Y, one unit long so that scaling shows the progress.
static func band() -> MeshInstance3D:
	var p := [Vector2(0.0445, 0.0)]
	for i in 7: p.append_array([Vector2(0.0475 + 0.0008 * (i % 2), 0.01 + i * 0.14), Vector2(0.0488 + 0.0006 * ((i + 1) % 2), 0.07 + i * 0.14), Vector2(0.0470, 0.137 + i * 0.14)])
	p.append(Vector2(0.0445, 1.0)); var m := MeshInstance3D.new(); m.mesh = lathe(p, 48, _mat("gauze")); m.name = "Band"; return m
## Surface of revolution around +Y with sharp edges where the profile turns by more than 35 degrees.
static func lathe(profile: Array, seg: int, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(mat); var n := profile.size(); var normals: Array[Vector2] = []
	for i in n - 1: var d: Vector2 = profile[i + 1] - profile[i]; normals.append(Vector2(d.y, -d.x).normalized())
	for i in n - 1:
		var a: Vector2 = profile[i]; var b: Vector2 = profile[i + 1]
		if a.distance_to(b) < 1e-6: continue
		var na := normals[i]; var nb := normals[i]
		if i > 0 and normals[i - 1].dot(na) > 0.82: na = (na + normals[i - 1]).normalized()
		if i < n - 2 and normals[i + 1].dot(nb) > 0.82: nb = (nb + normals[i + 1]).normalized()
		for k in seg:
			var c0 := TAU * k / seg; var c1 := TAU * (k + 1) / seg; var q := []
			for e: Array in [[a, na, c0], [a, na, c1], [b, nb, c1], [b, nb, c0]]:
				var p: Vector2 = e[0]; var m: Vector2 = e[1]; var t: float = e[2]
				q.append([Vector3(p.x * cos(t), p.y, p.x * sin(t)), Vector3(m.x * cos(t), m.y, m.x * sin(t)), Vector2(t / TAU, p.y * 12.0)])
			for j: int in [0, 1, 2, 0, 2, 3]: st.set_normal(q[j][1]); st.set_uv(q[j][2]); st.add_vertex(q[j][0])
	st.generate_tangents(); return st.commit()
## Bent strip of sheet along a path.
static func ribbon(path: PackedVector3Array, width: float, thick: float, mat: Material, across := Vector3.BACK) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(mat); var n := path.size(); var outer: Array[Vector3] = []
	for i in n: var d := (path[mini(i + 1, n - 1)] - path[maxi(i - 1, 0)]).normalized(); outer.append(across.cross(d).normalized())
	for i in n - 1:
		var w := across * width * 0.5; var o0 := outer[i] * thick; var o1 := outer[i + 1] * thick; var a := path[i]; var b := path[i + 1]
		_quad(st, a + o0 - w, a + o0 + w, b + o1 + w, b + o1 - w, outer[i], outer[i + 1]); _quad(st, a + w, a - w, b - w, b + w, -outer[i], -outer[i + 1])
		_quad(st, a + o0 + w, a + w, b + w, b + o1 + w, across, across); _quad(st, a - w, a + o0 - w, b + o1 - w, b - w, -across, -across)
	st.generate_tangents(); return st.commit()
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n0: Vector3, n1: Vector3) -> void:
	var face := (b - a).cross(c - a); var flip := face.dot(n0) > 0.0        # clockwise front faces
	var order := [[a, n0, 0], [b, n0, 1], [c, n1, 2], [a, n0, 0], [c, n1, 2], [d, n1, 3]] if not flip else [[a, n0, 0], [c, n1, 2], [b, n0, 1], [a, n0, 0], [d, n1, 3], [c, n1, 2]]
	for v: Array in order: st.set_normal(v[1]); st.set_uv([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)][v[2]]); st.add_vertex(v[0])
static func _mat(n: String) -> StandardMaterial3D:
	if _mats.has(n): return _mats[n]
	var m := StandardMaterial3D.new()
	var t: Array = {"olive": [Color(0.155, 0.165, 0.125), 0.62, 0.15], "zinc": [Color(0.46, 0.46, 0.44), 0.42, 0.95], "bore": [Color(0.012, 0.012, 0.012), 0.8, 0.2], "band": [Color(0.42, 0.30, 0.10), 0.55, 0.1],
		"polymer": [Color(0.062, 0.064, 0.062), 0.58, 0.0], "grille": [Color(0.10, 0.10, 0.10), 0.4, 0.7], "rubber": [Color(0.03, 0.03, 0.03), 0.85, 0.0], "led": [Color(0.25, 0.12, 0.02), 0.3, 0.0], "gauze": [Color(0.70, 0.67, 0.60), 0.95, 0.0]}[n]
	m.albedo_color = t[0]; m.roughness = t[1]; m.metallic = t[2]
	if n in ["gauze", "olive", "polymer"]:         # fine surface break-up, so large flat areas do not look like plastic
		var f := FastNoiseLite.new(); f.frequency = 0.09 if n == "gauze" else 0.05; f.fractal_octaves = 3
		var nt := NoiseTexture2D.new(); nt.width = 256; nt.height = 256; nt.seamless = true; nt.as_normal_map = true; nt.bump_strength = 5.0 if n == "gauze" else 1.6; nt.noise = f
		m.normal_enabled = true; m.normal_texture = nt; m.normal_scale = 0.8 if n == "gauze" else 0.25; m.uv1_scale = Vector3(6, 2, 1)
	if n == "gauze": m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if n == "led": m.emission_enabled = true; m.emission = Color(1.0, 0.45, 0.08); m.emission_energy_multiplier = 0.0
	_mats[n] = m; return m
