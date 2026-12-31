class_name DoorBuilder
extends RefCounted
## Models a door to fit its opening. Everything is drawn for a hinge on -X and mirrored for the other hand.
## Meshes are cached by style and size, so a corridor of equal doors shares its geometry.
static var _meshes := {}
var st: Dictionary
var handle: StringName
var w: float            ## opening
var h: float
var d: float            ## wall thickness
var both_ways: bool
var t: float
var fj: float
var pivot: Vector3      ## canonical hinge position in door space
var x0: float           ## leaf extent from the pivot
var x1: float
var y0 := 0.006
var y1: float
var zc: float           ## leaf centre plane relative to the pivot
var _key: String

func _init(style: StringName, size: Vector3, two_way: bool, hardware: StringName) -> void:
	st = DoorStyle.of(style); handle = st.handle if hardware == &"auto" else hardware; w = size.x; h = size.y; d = size.z; both_ways = two_way or st.has("double"); t = st.t; fj = st.fj
	y1 = h - fj - DoorStyle.GAP; var far := (-DoorStyle.GAP * 0.5) if st.has("double") else w * 0.5 - fj - DoorStyle.GAP
	if both_ways: pivot = Vector3(-w * 0.5 + fj + DoorStyle.GAP + t * 0.5, 0, 0); x0 = -t * 0.5; zc = 0.0
	else: pivot = Vector3(-w * 0.5 + fj + DoorStyle.GAP * 0.5, 0, -d * 0.5 - 0.008); x0 = DoorStyle.GAP * 0.5; zc = 0.008 + t * 0.5
	x1 = far - pivot.x; _key = "%s|%.3f|%.3f|%.3f|%s|%s" % [style, w, h, d, both_ways, handle]

func _mesh(part: String, make: Callable) -> ArrayMesh:
	var k := _key + part
	if not _meshes.has(k): var mk := MeshKit.new(); make.call(mk); _meshes[k] = mk.build()
	return _meshes[k]
static func _mirror(sx: float, sz := 1.0) -> Transform3D: return Transform3D(Basis.from_scale(Vector3(sx, 1, sz)), Vector3.ZERO)

# ---------------------------------------------------------------- frame
func frame_mesh() -> ArrayMesh: return _mesh("frame", _frame)
func _frame(k: MeshKit) -> void:
	var m := Hardware.get_mat(st.frame); var cw: float = st.cw; var ct: float = st.ct; var deep := d + 0.004
	k.use(m)
	for s: float in [-1.0, 1.0]: k.box(Vector3(s * (w * 0.5 - fj * 0.5), h * 0.5, 0), Vector3(fj, h, deep), 0.0015)
	k.grain = Vector3.RIGHT if st.has("grain") else Vector3.UP
	k.box(Vector3(0, h - fj * 0.5, 0), Vector3(w - fj * 2.0, fj, deep), 0.0015); k.grain = Vector3.UP
	var rev := fj * 0.4      # reveal: the casing starts a little back from the lining edge
	for z: float in [-1.0, 1.0]:
		var zz := z * (d * 0.5 + ct * 0.5)
		for s: float in [-1.0, 1.0]: k.box(Vector3(s * (w * 0.5 - rev + cw * 0.5), (h - rev + cw) * 0.5, zz), Vector3(cw, h - rev + cw, ct), 0.003)
		k.grain = Vector3.RIGHT if st.has("grain") else Vector3.UP
		k.box(Vector3(0, h - rev + cw * 0.5, zz), Vector3(w - rev * 2.0 - 0.0004, cw, ct * 0.96), 0.003); k.grain = Vector3.UP
	k.use(Hardware.get_mat(&"rubber"))
	var zs := 0.0 if both_ways else -d * 0.5 + t + 0.004      # brush seal, or gasket on the stop
	if not both_ways:
		k.use(m); var sd := d * 0.5 - (-d * 0.5 + t + 0.006); var cz := d * 0.5 - sd * 0.5
		for s: float in [-1.0, 1.0]: k.box(Vector3(s * (w * 0.5 - fj - 0.006), h * 0.5, cz), Vector3(0.012, h, sd), 0.0015)
		k.box(Vector3(0, h - fj - 0.006, cz), Vector3(w - fj * 2.0 - 0.024, 0.012, sd), 0.0015); k.use(Hardware.get_mat(&"rubber"))
	for s: float in [-1.0, 1.0]: k.box(Vector3(s * (w * 0.5 - fj - 0.001), h * 0.5, zs), Vector3(0.0028, h - fj * 2.0, 0.007), 0.0006)
	k.box(Vector3(0, h - fj - 0.001, zs), Vector3(w - fj * 2.0, 0.0028, 0.007), 0.0006)
	if DoorStyle.has_lever(handle):
		var sx := w * 0.5 - fj; var lz := pivot.z + zc
		k.use(Hardware.get_mat(st.metal)).box(Vector3(sx - 0.0004, DoorStyle.HANDLE_Y, lz), Vector3(0.0016, 0.085, 0.024), 0.0004)
		k.use(Hardware.get_mat(&"dark")).box(Vector3(sx - 0.0012, DoorStyle.HANDLE_Y, lz), Vector3(0.0006, 0.026, 0.013), 0.0001)
	if st.has("glass"):
		for s: float in ([-1.0] if not st.has("double") else [-1.0, 1.0]): k.use(Hardware.get_mat(&"steel")).box(Vector3(-s * (pivot.x + 0.06), 0.0015, 0), Vector3(0.24, 0.003, 0.10), 0.0008)
	if not both_ways:       # fixed halves of the butt hinges
		k.use(Hardware.get_mat(st.metal))
		for y: float in [0.22, h * 0.52, h - 0.24]:
			k.rod(pivot + Vector3(0, y - 0.05, 0), pivot + Vector3(0, y + 0.05, 0), 0.0068, 14, 0.0015)
			k.box(Vector3(pivot.x - 0.012, y, -d * 0.5 - ct - 0.0008), Vector3(0.022, 0.098, 0.002), 0.0006)

# ---------------------------------------------------------------- leaf
func leaf_mesh() -> ArrayMesh: return _mesh("leaf", _leaf)
func _holes() -> Array[Rect2]:
	var o: Array[Rect2] = []; var cx := x1 - 0.125
	if st.has("vision"):
		var v: Vector2 = st.vision; cx = (x0 + x1) * 0.5 if st.has("double") else x1 - 0.19 - v.x * 0.5
		o.append(Rect2(cx - v.x * 0.5, minf(st.vision_y, h - 0.55) - v.y * 0.5, v.x, v.y))
	if st.has("louvre"):
		var v: Vector2 = st.louvre; v.x = minf(v.x, x1 - x0 - 0.2); o.append(Rect2((x0 + x1) * 0.5 - v.x * 0.5, st.louvre_y - v.y * 0.5, v.x, v.y))
	return o

func _leaf(k: MeshKit) -> void:
	k.wear_rect = Rect2(x0, y0, x1 - x0, y1 - y0); var m := Hardware.get_mat(st.leaf); var metal := Hardware.get_mat(st.metal)
	if st.has("glass"): _glass_fittings(k, metal); return
	k.use(m); _slab(k, _holes())
	var face := t * 0.5
	if st.has("edge"):     # steel lipping on the latch edge
		k.use(metal).box(Vector3(x1 - 0.0004, (y0 + y1) * 0.5, zc), Vector3(0.0018, y1 - y0 - 0.002, t - 0.008), 0.0004)
	if st.has("grooves"):
		for y: float in st.grooves:
			for s: float in [-1.0, 1.0]: k.use(Hardware.get_mat(&"steel_dark")).box(Vector3((x0 + x1) * 0.5 + t * 0.2, y, zc + s * (face - 0.0008)), Vector3(x1 - x0 - t * 0.45, 0.004, 0.0021), 0.0002)
	if st.has("seams"):
		for s: float in [-1.0, 1.0]:
			for x: float in [x0 + 0.060, x1 - 0.034]: k.use(Hardware.get_mat(&"dark")).box(Vector3(x, (y0 + y1) * 0.5, zc + s * (face - 0.0009)), Vector3(0.0016, y1 - y0 - 0.03, 0.002), 0.0002)
	if st.has("ribs"):
		k.use(m)
		for s: float in [-1.0, 1.0]:
			for i in 6: k.box(Vector3((x0 + x1) * 0.5 + 0.01, 0.80 + i * (y1 - 0.98) / 5.0, zc + s * (face + 0.001)), Vector3(x1 - x0 - 0.17, 0.030, 0.007), 0.0034)
	for hole in _holes(): _trim(k, hole, metal if st.has("vision") and hole.position.y > 0.7 else m, hole.position.y < 0.7)
	for s: float in [-1.0, 1.0]:
		var keep := k.xf; k.xf = Transform3D(Basis.from_scale(Vector3(1, 1, s)), Vector3(0, 0, zc + s * face))
		_face_hardware(k, metal, s); k.xf = keep
	if DoorStyle.has_lever(handle): k.use(metal).box(Vector3(x1 + 0.0002, DoorStyle.HANDLE_Y, zc), Vector3(0.0016, 0.165, 0.022), 0.0004)
	if not both_ways:
		k.use(metal)
		for y: float in [0.22, h * 0.52, h - 0.24]: k.box(Vector3(0.016, y, zc - t * 0.5 - 0.0008), Vector3(0.030, 0.098, 0.002), 0.0006)

## Leaf body with rectangular cut-outs. The hinge edge is a half round when the leaf swings both ways.
func _slab(k: MeshKit, holes: Array[Rect2]) -> void:
	var f := t * 0.5; var b := 0.0025; var xa := x0 + f if both_ways else x0 + b; var xb := x1 - b; var ya := y0 + b; var yb := y1 - b
	var xs := [xa, xb]; var ys := [ya, yb]
	for r in holes: xs.append_array([r.position.x, r.end.x]); ys.append_array([r.position.y, r.end.y])
	xs.sort(); ys.sort()
	for s: float in [-1.0, 1.0]:
		var n := Vector3(0, 0, s)
		for j in ys.size() - 1:
			for i in xs.size() - 1:
				if xs[i + 1] - xs[i] < 1e-5 or ys[j + 1] - ys[j] < 1e-5: continue
				var c := Vector2((xs[i] + xs[i + 1]) * 0.5, (ys[j] + ys[j + 1]) * 0.5)
				if holes.any(func(r: Rect2) -> bool: return r.has_point(c)): continue
				quad(k, [Vector3(xs[i], ys[j], zc + s * f), Vector3(xs[i + 1], ys[j], zc + s * f), Vector3(xs[i], ys[j + 1], zc + s * f), Vector3(xs[i + 1], ys[j + 1], zc + s * f)], [n, n, n, n])
	for r in holes:
		var p := [Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			var a: Vector2 = p[i]; var c: Vector2 = p[(i + 1) % 4]; var e := (c - a).normalized(); var n := Vector3(-e.y, e.x, 0)
			quad(k, [Vector3(a.x, a.y, zc - f), Vector3(c.x, c.y, zc - f), Vector3(a.x, a.y, zc + f), Vector3(c.x, c.y, zc + f)], [n, n, n, n])
	# outline cross-section in XZ from the -Z face round the edge to the +Z face
	var latch := [[Vector2(xb, -f), Vector2(0, -1)], [Vector2(x1, -f + b), Vector2(1, 0)], [Vector2(x1, f - b), Vector2(1, 0)], [Vector2(xb, f), Vector2(0, 1)]]
	var hinge := []
	if both_ways:
		for i in 9: var a := -PI * 0.5 - PI * i / 8.0; hinge.append([Vector2(xa + cos(a) * f, sin(a) * f), Vector2(cos(a), sin(a))])
	else: hinge = [[Vector2(xa, -f), Vector2(0, -1)], [Vector2(x0, -f + b), Vector2(-1, 0)], [Vector2(x0, f - b), Vector2(-1, 0)], [Vector2(xa, f), Vector2(0, 1)]]
	for prof: Array in [latch, hinge]:
		for i in prof.size() - 1:
			var p: Vector2 = prof[i][0]; var q: Vector2 = prof[i + 1][0]; var n0: Vector2 = prof[i][1]; var n1: Vector2 = prof[i + 1][1]
			quad(k, [Vector3(p.x, ya, zc + p.y), Vector3(q.x, ya, zc + q.y), Vector3(p.x, yb, zc + p.y), Vector3(q.x, yb, zc + q.y)], [Vector3(n0.x, 0, n0.y), Vector3(n1.x, 0, n1.y), Vector3(n0.x, 0, n0.y), Vector3(n1.x, 0, n1.y)])
	for e: Array in [[ya, y0, -1.0], [yb, y1, 1.0]]:       # top and bottom: chamfer and cap
		var n := Vector3(0, e[2], 0)
		for s: float in [-1.0, 1.0]: quad(k, [Vector3(xa, e[0], zc + s * f), Vector3(xb, e[0], zc + s * f), Vector3(xa, e[1], zc + s * (f - b)), Vector3(xb, e[1], zc + s * (f - b))], [Vector3(0, 0, s), Vector3(0, 0, s), n, n])
		quad(k, [Vector3(x0 + b, e[1], zc - f + b), Vector3(xb, e[1], zc - f + b), Vector3(x0 + b, e[1], zc + f - b), Vector3(xb, e[1], zc + f - b)], [n, n, n, n])

static func quad(k: MeshKit, p: Array, n: Array) -> void:
	var ids := PackedInt32Array()
	for i in 4: ids.append(k._vert(p[i], n[i], k._uv(p[i], (n[0] + n[3]).normalized())))
	k._tri(ids[0], ids[1], ids[2]); k._tri(ids[1], ids[3], ids[2])

func _trim(k: MeshKit, r: Rect2, m: Material, louvre: bool) -> void:
	var tw := 0.018; var c := r.get_center(); k.use(m)
	for s: float in [-1.0, 1.0]:
		var z := zc + s * (t * 0.5 + 0.0018)
		for sx: float in [-1.0, 1.0]: k.box(Vector3(c.x + sx * (r.size.x * 0.5 + tw * 0.5 - 0.004), c.y, z), Vector3(tw, r.size.y + tw * 2.0 - 0.008, 0.0055), 0.0018)
		for sy: float in [-1.0, 1.0]: k.box(Vector3(c.x, c.y + sy * (r.size.y * 0.5 + tw * 0.5 - 0.004), z), Vector3(r.size.x + 0.0078, tw, 0.0053), 0.0018)
	if louvre:
		var n := int(r.size.y / 0.026); k.use(m)
		for i in n: k.xf = Transform3D(Basis(Vector3.RIGHT, 0.82), Vector3(c.x, r.position.y + (i + 0.5) * r.size.y / n, zc)); k.box(Vector3.ZERO, Vector3(r.size.x, 0.0014, t * 0.98), 0.0005); k.xf = Transform3D.IDENTITY

## Plates and roses fixed to one face. Local space: face plane at z = 0, outwards +Z.
func _face_hardware(k: MeshKit, metal: Material, side: float) -> void:
	var hy := DoorStyle.HANDLE_Y; var hx := x1 - 0.062; var kx := (x0 + x1) * 0.5 + 0.008; var wide := x1 - x0 - t - 0.012; var base := k.xf
	if st.has("kick"):
		var kh: float = st.kick; k.use(metal); k.grain = Vector3.RIGHT; k.box(Vector3(kx, y0 + 0.012 + kh * 0.5, 0.0006), Vector3(wide, kh, 0.0014), 0.0005); k.grain = Vector3.UP
		for i in 4:
			for y: float in [y0 + 0.024, y0 + kh]: _screw(k, base, Vector2(kx - wide * 0.5 + 0.02 + (wide - 0.04) * i / 3.0, y), metal)
	if st.has("bumper"): k.use(Hardware.get_mat(&"grey_plastic")).box(Vector3(kx, st.bumper, 0.007), Vector3(wide, 0.13, 0.014), 0.006, 2)
	match handle:
		&"lever_rose", &"lever_return":
			_rose(k, base, Vector3(hx, hy, 0), metal, 0.026)
			if side > 0.0 or st.has("sign"): _rose(k, base, Vector3(hx, hy - 0.085, 0), metal, 0.024); _keyhole(k, base, Vector3(hx, hy - 0.085, 0), side)
		&"lever_plate", &"lever_black":
			var pm := metal if handle == &"lever_plate" else Hardware.get_mat(&"steel_dark"); k.use(pm); k.xf = base * Transform3D(Basis.IDENTITY, Vector3(hx, hy - 0.055, 0)); k.plate(MeshKit.round_rect(Vector2.ZERO, Vector2(0.046, 0.215), 0.006), 0.0, 0.008, 0.0014); k.xf = base
			_keyhole(k, base * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0)), Vector3(hx, hy - 0.085, 0.0), side)
			for y: float in [0.040, -0.150]: _screw(k, base, Vector2(hx, hy + y), metal, 0.008)
		&"push_plate":
			k.use(metal); k.xf = base * Transform3D(Basis.IDENTITY, Vector3(x1 - 0.10, 1.14, 0)); k.plate(MeshKit.round_rect(Vector2.ZERO, Vector2(0.10, 0.30), 0.008), 0.0, 0.0016, 0.0006); k.xf = base
			for y: float in [1.005, 1.275]:
				for x: float in [-0.036, 0.036]: _screw(k, base, Vector2(x1 - 0.10 + x, y), metal, 0.0016)
		&"long_pull":
			var top := minf(1.70, h - 0.34); k.use(metal).rod(Vector3(x1 - 0.075, 0.58, 0.056), Vector3(x1 - 0.075, top, 0.056), 0.0125, 24, 0.0016)
			for y: float in [0.76, top - 0.18]: k.rod(Vector3(x1 - 0.075, y, 0.0), Vector3(x1 - 0.075, y, 0.052), 0.0082, 16, 0.0004); k.rod(Vector3(x1 - 0.075, y, 0.0), Vector3(x1 - 0.075, y, 0.003), 0.0135, 20, 0.0008)
	if st.has("sign") and side > 0.0: _pictogram(k, base * Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5 + 0.01, 1.56, 0)))
	k.xf = base

func _screw(k: MeshKit, base: Transform3D, p: Vector2, metal: Material, z := 0.0014) -> void:
	k.use(metal).lathe(Transform3D(Basis.IDENTITY, Vector3(p.x, p.y, z)), PackedVector2Array([Vector2(0.0042, 0), Vector2(0.0032, 0.0010), Vector2(0.0014, 0.0014), Vector2(0.0012, 0.0007), Vector2(0, 0.0007)]), 10)
	k.xf = base
func _rose(k: MeshKit, base: Transform3D, p: Vector3, metal: Material, r: float) -> void:
	k.xf = base; k.use(metal).lathe(Transform3D(Basis.IDENTITY, p), PackedVector2Array([Vector2(r, 0), Vector2(r, 0.0062), Vector2(r - 0.0006, 0.0074), Vector2(r - 0.0018, 0.008), Vector2(0, 0.008)]), 32)
func _keyhole(k: MeshKit, base: Transform3D, p: Vector3, side: float) -> void:
	k.xf = base; k.use(Hardware.get_mat(&"brass" if st.surface == &"metal" else &"steel")).lathe(Transform3D(Basis.IDENTITY, p), PackedVector2Array([Vector2(0.0085, 0.006), Vector2(0.0085, 0.0112), Vector2(0.0078, 0.0118), Vector2(0, 0.0118)]), 18)
	if side > 0.0: k.use(Hardware.get_mat(&"dark")).box(p + Vector3(0, 0, 0.0118), Vector3(0.0016, 0.0085, 0.0005), 0.0001)
	else: k.use(Hardware.get_mat(st.metal)).box(p + Vector3(0, 0, 0.0165), Vector3(0.007, 0.024, 0.011), 0.003, 2)      # thumb turn inside
func _pictogram(k: MeshKit, at: Transform3D) -> void:
	k.xf = at; k.use(Hardware.get_mat(&"white_plastic")).plate(MeshKit.circle(Vector2.ZERO, 0.075, 48), 0.0, 0.003, 0.0006); k.use(Hardware.get_mat(&"black_plastic"))
	for s: float in [-1.0, 1.0]:
		k.plate(MeshKit.circle(Vector2(s * 0.030, 0.037), 0.0088, 18), 0.003, 0.0036, 0.0002)
		if s < 0.0: k.plate(MeshKit.round_rect(Vector2(-0.030, 0.0045), Vector2(0.027, 0.041), 0.005), 0.003, 0.0036, 0.0002); k.plate(MeshKit.round_rect(Vector2(-0.030, -0.030), Vector2(0.0165, 0.042), 0.002), 0.003, 0.00355, 0.0002)
		else: k.plate(PackedVector2Array([Vector2(0.0245, 0.025), Vector2(0.0355, 0.025), Vector2(0.0475, -0.022), Vector2(0.0125, -0.022)]), 0.003, 0.0036, 0.0002); k.plate(MeshKit.round_rect(Vector2(0.030, -0.034), Vector2(0.015, 0.034), 0.002), 0.003, 0.00355, 0.0002)
	k.use(Hardware.get_mat(&"black_plastic")).plate(MeshKit.round_rect(Vector2.ZERO, Vector2(0.0016, 0.088), 0.0006), 0.003, 0.0035, 0.0)

## Corner patches that stay on the pivots.
func _glass_fittings(k: MeshKit, metal: Material) -> void:
	k.use(metal)
	for s: float in [-1.0, 1.0]:
		var z := zc + s * (t * 0.5 + 0.006); k.box(Vector3(x0 + 0.082, y0 + 0.028, z), Vector3(0.160, 0.052, 0.012), 0.0018, 2); k.box(Vector3(x0 + 0.082, y1 - 0.028, z), Vector3(0.160, 0.052, 0.012), 0.0018, 2)
	k.box(Vector3(x0 + 0.082, y0 + 0.010, zc), Vector3(0.158, 0.018, t), 0.001); k.box(Vector3(x0 + 0.082, y1 - 0.010, zc), Vector3(0.158, 0.018, t), 0.001)
## Lock patch and pull bars are carried by the glass alone and leave with it. The pull has its origin at its middle.
func lock_patch_mesh() -> ArrayMesh:
	return _mesh("patch", func(k: MeshKit) -> void:
		k.use(Hardware.get_mat(st.metal))
		for s: float in [-1.0, 1.0]:
			var z := zc + s * (t * 0.5 + 0.006); k.box(Vector3(x1 - 0.054, y0 + 0.040, z), Vector3(0.104, 0.076, 0.012), 0.0018, 2)
			k.lathe(Transform3D(Basis.from_scale(Vector3(1, 1, s)), Vector3(x1 - 0.054, y0 + 0.040, z + s * 0.006)), PackedVector2Array([Vector2(0.009, 0), Vector2(0.009, 0.003), Vector2(0.008, 0.0036), Vector2(0, 0.0036)]), 18))
func pull_at() -> Vector3: return Vector3(x1 - 0.085, 1.07, zc)
func pull_mesh() -> ArrayMesh:
	return _mesh("pull", func(k: MeshKit) -> void:
		var metal := Hardware.get_mat(st.metal)
		for s: float in [-1.0, 1.0]:
			var pz := s * (t * 0.5 + 0.052); k.use(metal).rod(Vector3(0, -0.35, pz), Vector3(0, 0.35, pz), 0.015, 24, 0.002)
			for y: float in [-0.23, 0.23]:
				k.use(metal).rod(Vector3(0, y, s * t * 0.5), Vector3(0, y, pz - s * 0.006), 0.0095, 16, 0.0004); k.rod(Vector3(0, y, s * (t * 0.5 + 0.001)), Vector3(0, y, s * (t * 0.5 + 0.005)), 0.0150, 20, 0.0008)
				k.use(Hardware.get_mat(&"rubber")).rod(Vector3(0, y, s * t * 0.5), Vector3(0, y, s * (t * 0.5 + 0.001)), 0.0155, 20, 0.0002))

# ---------------------------------------------------------------- moving parts
## Both grips of the lever around the spindle; canonical lever points at the hinge (-X).
func lever_mesh() -> ArrayMesh: return _mesh("lever", _lever)
func _lever(k: MeshKit) -> void:
	var m := Hardware.get_mat(st.metal if handle != &"lever_black" else &"steel_dark"); var z0 := t * 0.5 + 0.007; var reach := 0.118
	for s: float in [-1.0, 1.0]:
		k.xf = Transform3D(Basis.from_scale(Vector3(1, 1, s)), Vector3.ZERO); k.use(m).rod(Vector3(0, 0, z0), Vector3(0, 0, z0 + 0.024), 0.0112, 20, 0.0008)
		var p := PackedVector3Array([Vector3(0, 0, z0 + 0.010), Vector3(0, 0, z0 + 0.034)]); var r := 0.015
		for i in range(1, 7): var a := PI * 0.5 * i / 6.0; p.append(Vector3(-r * (1.0 - cos(a)), 0, z0 + 0.034 + r * sin(a)))
		if handle == &"lever_return" or handle == &"lever_plate":
			p.append(Vector3(-reach + r, 0, z0 + 0.034 + r))
			for i in range(1, 7): var a := PI * 0.5 * i / 6.0; p.append(Vector3(-reach - r * sin(a) + r, 0, z0 + 0.034 + r * cos(a)))
			p.append(Vector3(-reach, 0, z0 + 0.012)); k.sweep(p, 0.0085, 0.0095)
		else: p.append(Vector3(-reach - 0.01, 0, z0 + 0.034 + r)); k.sweep(p, 0.0062, 0.0105)
func bolt_mesh() -> ArrayMesh: return _mesh("bolt", func(k: MeshKit) -> void: k.use(Hardware.get_mat(&"steel")).box(Vector3.ZERO, Vector3(0.022, 0.018, 0.011), 0.0018))
func closer_mesh() -> ArrayMesh:
	return _mesh("closer", func(k: MeshKit) -> void:
		k.use(Hardware.get_mat(&"alu")).box(Vector3.ZERO, Vector3(0.235, 0.054, 0.046), 0.006, 2); k.use(Hardware.get_mat(&"steel_dark")).rod(Vector3(0, 0.02, 0), Vector3(0, 0.038, 0), 0.010, 16)
		for s: float in [-1.0, 1.0]: k.use(Hardware.get_mat(&"grey_plastic")).box(Vector3(s * 0.117, 0, 0), Vector3(0.006, 0.050, 0.042), 0.002))
func arm_mesh() -> ArrayMesh:
	return _mesh("arm", func(k: MeshKit) -> void:
		k.use(Hardware.get_mat(&"alu")).box(Vector3(0.105, 0, 0), Vector3(0.21, 0.005, 0.017), 0.002, 2)
		for x: float in [0.0, 0.21]: k.rod(Vector3(x, -0.006, 0), Vector3(x, 0.006, 0), 0.0115, 18, 0.0012))
