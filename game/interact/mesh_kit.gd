class_name MeshKit
extends RefCounted
## Small procedural modeller for doors, hardware and props: bevelled boxes, turned parts, swept bars and
## extruded plates, all with UVs in metres so grain and brushing keep their real scale.
class Part:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var i := PackedInt32Array()
var xf := Transform3D.IDENTITY           ## applied to everything added next
var grain := Vector3.UP                  ## texture V follows this axis
var wear_rect := Rect2(0, 0, 1, 1)       ## leaf area in XY mapped to UV2 0..1 (wear overlay)
var _parts: Dictionary = {}              ## Material -> Part
var _cur: Part

func use(m: Material) -> MeshKit:
	if not _parts.has(m): _parts[m] = Part.new()
	_cur = _parts[m]; return self

func _vert(p: Vector3, nrm: Vector3, uv: Vector2) -> int:
	var q := xf * p
	_cur.v.append(q); _cur.n.append((xf.basis * nrm).normalized()); _cur.uv.append(uv)
	_cur.uv2.append(Vector2((q.x - wear_rect.position.x) / wear_rect.size.x, 1.0 - (q.y - wear_rect.position.y) / wear_rect.size.y))
	return _cur.v.size() - 1

func _uv(p: Vector3, nrm: Vector3) -> Vector2:
	var a := nrm.abs(); var g := grain.abs()
	if a.dot(g) > 0.7: return Vector2(p.x, p.z) if a.y > 0.5 else (Vector2(p.z, p.y) if a.x > 0.5 else Vector2(p.x, p.y))
	var side := Vector3.ONE - g - Vector3(float(a.x >= a.y and a.x >= a.z), float(a.y > a.x and a.y >= a.z), float(a.z > a.x and a.z > a.y))
	return Vector2(p.dot(side), -p.dot(g))

func _tri(a: int, b: int, c: int) -> void:
	## Godot front faces wind clockwise; the order is fixed here from the vertex normals.
	var g := (_cur.v[b] - _cur.v[a]).cross(_cur.v[c] - _cur.v[a])
	if g.dot(_cur.n[a] + _cur.n[b] + _cur.n[c]) > 0.0: _cur.i.append_array([a, c, b])
	else: _cur.i.append_array([a, b, c])

## Box with rounded edges. seg 1 = one soft chamfer, 2 or 3 = visibly round.
func box(c: Vector3, s: Vector3, bevel := 0.002, seg := 1) -> MeshKit:
	var h := s * 0.5; var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.98)
	for ax in 3:
		for sg: float in [-1.0, 1.0]:
			var nv := Vector3.ZERO; nv[ax] = sg
			var u := Vector3.ZERO; u[(ax + 1) % 3] = 1.0
			var w := Vector3.ZERO; w[(ax + 2) % 3] = 1.0
			var k := (seg + 1) * 2; var ids := PackedInt32Array()
			for j in k:
				for i in k:
					var su := -1.0 if i <= seg else 1.0; var sw := -1.0 if j <= seg else 1.0
					var tu := tan(PI * 0.25 * float(seg - i if i <= seg else i - seg - 1) / seg); var tw := tan(PI * 0.25 * float(seg - j if j <= seg else j - seg - 1) / seg)
					var d := (nv + u * su * tu + w * sw * tw).normalized()
					var p := c + nv * (h[ax] - b) + u * su * (h.dot(u) - b) + w * sw * (h.dot(w) - b) + d * b
					ids.append(_vert(p, d, _uv(p, nv)))
			for j in k - 1:
				for i in k - 1:
					var q := j * k + i
					_tri(ids[q], ids[q + 1], ids[q + k]); _tri(ids[q + 1], ids[q + k + 1], ids[q + k])
	return self

## Surface of revolution around local +Z of `at`: profile points are (radius, z). Sharp corners stay sharp.
func lathe(at: Transform3D, profile: PackedVector2Array, sides := 24, crease := 0.6) -> MeshKit:
	var save := xf; xf = xf * at
	var m := profile.size(); var nr: Array[Vector2] = []
	for k in m - 1:
		var t := profile[k + 1] - profile[k]; nr.append(Vector2(t.y, -t.x).normalized() if t.length() > 1e-7 else Vector2.RIGHT)
	for k in m - 1:
		var n0 := nr[k]; var n1 := nr[k]
		if k > 0 and nr[k - 1].dot(nr[k]) > crease: n0 = (nr[k - 1] + nr[k]).normalized()
		if k < m - 2 and nr[k + 1].dot(nr[k]) > crease: n1 = (nr[k + 1] + nr[k]).normalized()
		var a := profile[k]; var b := profile[k + 1]; var ids := PackedInt32Array()
		for s in sides + 1:
			var ang := TAU * s / sides; var cs := cos(ang); var sn := sin(ang); var r := maxf(a.x, b.x)
			ids.append(_vert(Vector3(cs * a.x, sn * a.x, a.y), Vector3(cs * n0.x, sn * n0.x, n0.y), Vector2(ang * r, a.y - a.x)))
			ids.append(_vert(Vector3(cs * b.x, sn * b.x, b.y), Vector3(cs * n1.x, sn * n1.x, n1.y), Vector2(ang * r, b.y - b.x)))
		for s in sides:
			var q := s * 2
			if a.x > 1e-6: _tri(ids[q], ids[q + 1], ids[q + 2])
			if b.x > 1e-6: _tri(ids[q + 1], ids[q + 3], ids[q + 2])
	xf = save; return self

## Cylinder from a to b with chamfered ends.
func rod(a: Vector3, b: Vector3, r: float, sides := 20, bevel := 0.001) -> MeshKit:
	var l := a.distance_to(b)
	return lathe(Transform3D(frame(b - a), a), PackedVector2Array([Vector2(0, 0), Vector2(r - bevel, 0), Vector2(r, bevel), Vector2(r, l - bevel), Vector2(r - bevel, l), Vector2(0, l)]), sides)

static func frame(dir: Vector3) -> Basis:
	var z := dir.normalized(); var up := Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT; var x := up.cross(z).normalized(); return Basis(x, z.cross(x), z)

## Bar with an elliptic section (rx sideways, ry along `up`) swept along a path, ends rounded.
func sweep(path: PackedVector3Array, rx: float, ry: float, up := Vector3.UP, sides := 14) -> MeshKit:
	var rings: Array = []; var m := path.size(); var run := 0.0
	for k in m:
		var t := (path[mini(k + 1, m - 1)] - path[maxi(k - 1, 0)]).normalized(); var x := up.cross(t).normalized(); var y := t.cross(x)
		if k == 0:
			for e in 4: var a0 := PI * 0.5 * e / 4.0; rings.append([path[0] - t * cos(a0) * minf(rx, ry), x, y, t, sin(a0), -cos(a0), run])
		if k > 0: run += path[k].distance_to(path[k - 1])
		rings.append([path[k], x, y, t, 1.0, 0.0, run])
		if k == m - 1:
			for e in 4: var a1 := PI * 0.5 * (e + 1) / 4.0; rings.append([path[k] + t * sin(a1) * minf(rx, ry), x, y, t, cos(a1), sin(a1), run])
	var prev := PackedInt32Array()
	for r: Array in rings:
		var ids := PackedInt32Array()
		for s in sides + 1:
			var a := TAU * s / sides; var c := cos(a); var sn := sin(a)
			var nrm: Vector3 = ((r[1] * c / rx + r[2] * sn / ry).normalized() * maxf(r[4], 0.001) + r[3] * r[5]).normalized()
			ids.append(_vert(r[0] + (r[1] * c * rx + r[2] * sn * ry) * r[4], nrm, Vector2(a * (rx + ry) * 0.5, r[6])))
		if not prev.is_empty():
			for s in sides: _tri(prev[s], ids[s], prev[s + 1]); _tri(ids[s], ids[s + 1], prev[s + 1])
		prev = ids
	return self

## Flat plate from a convex or simple outline in the XY plane, extruded along Z with a chamfer on the front edge.
func plate(outline: PackedVector2Array, z0: float, z1: float, bevel := 0.0008) -> MeshKit:
	var pts := outline.duplicate()
	if not Geometry2D.is_polygon_clockwise(pts): pts.reverse()
	var front := pts
	if bevel > 0.0:
		var inner := Geometry2D.offset_polygon(pts, -bevel)
		if inner.size() == 1 and inner[0].size() == pts.size(): front = inner[0]
	var sg := signf(z1 - z0); var nf := Vector3(0, 0, sg)
	for face: Array in [[front, z1, nf], [pts, z0, -nf]]:
		var idx := Geometry2D.triangulate_polygon(face[0]); var ids := PackedInt32Array()
		for p: Vector2 in face[0]: ids.append(_vert(Vector3(p.x, p.y, face[1]), face[2], _uv(Vector3(p.x, p.y, face[1]), face[2])))
		for t in idx.size() / 3: _tri(ids[idx[t * 3]], ids[idx[t * 3 + 1]], ids[idx[t * 3 + 2]])
	for k in pts.size():
		var a := pts[k]; var b := pts[(k + 1) % pts.size()]; var t := b - a
		if t.length() < 1e-6: continue
		var o := Vector2(-t.y, t.x).normalized(); var n3 := Vector3(o.x, o.y, 0); var zs := z1 - bevel * sg
		var q := [_vert(Vector3(a.x, a.y, z0), n3, Vector2(0, z0)), _vert(Vector3(b.x, b.y, z0), n3, Vector2(t.length(), z0)), _vert(Vector3(a.x, a.y, zs), n3, Vector2(0, zs)), _vert(Vector3(b.x, b.y, zs), n3, Vector2(t.length(), zs))]
		_tri(q[0], q[1], q[2]); _tri(q[1], q[3], q[2])
	return self

static func circle(c: Vector2, r: float, sides := 24, from := 0.0, to := TAU) -> PackedVector2Array:
	var o := PackedVector2Array(); var full := is_equal_approx(to - from, TAU)
	for k in sides + (0 if full else 1): var a := from + (to - from) * k / sides; o.append(c + Vector2(cos(a), sin(a)) * r)
	return o

static func round_rect(c: Vector2, s: Vector2, r: float, sides := 5) -> PackedVector2Array:
	var o := PackedVector2Array(); var h := s * 0.5 - Vector2(r, r)
	for q in 4:
		var cc := c + Vector2(h.x * [1, -1, -1, 1][q], h.y * [1, 1, -1, -1][q]); o.append_array(circle(cc, r, sides, PI * 0.5 * q, PI * 0.5 * (q + 1)))
	return o

func build() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for m: Material in _parts:
		var p: Part = _parts[m]
		if p.i.is_empty(): continue
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p.v; a[Mesh.ARRAY_NORMAL] = p.n; a[Mesh.ARRAY_TEX_UV] = p.uv; a[Mesh.ARRAY_TEX_UV2] = p.uv2; a[Mesh.ARRAY_INDEX] = p.i
		var st := SurfaceTool.new(); st.create_from_arrays(a); st.generate_tangents(); st.set_material(m); st.commit(mesh)
	return mesh

static func instance(mesh: Mesh, parent: Node, at := Transform3D.IDENTITY, shadows := true, far := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.transform = at; mi.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	if not shadows: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if far > 0.0: mi.visibility_range_end = far; mi.visibility_range_end_margin = far * 0.1
	parent.add_child(mi); return mi
