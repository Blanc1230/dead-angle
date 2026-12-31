extends RefCounted
## Assembler part 1: GLB meshes, materials, colliders, occluder and bake blockers.
const TEMP := {"concrete": Color(0.42, 0.41, 0.39), "plaster_dark": Color(0.05, 0.05, 0.055), "plaster": Color(0.72, 0.69, 0.63), "walnut": Color(0.16, 0.085, 0.045), "oak": Color(0.45, 0.32, 0.2), "marble_dark": Color(0.035, 0.034, 0.033), "marble_light": Color(0.62, 0.6, 0.57),
	"tile": Color(0.55, 0.54, 0.52), "steel_black": Color(0.02, 0.02, 0.021), "steel_brushed": Color(0.5, 0.5, 0.5), "paving": Color(0.06, 0.062, 0.065), "asphalt": Color(0.03, 0.03, 0.032), "gravel": Color(0.1, 0.1, 0.095), "carpet": Color(0.045, 0.043, 0.042), "leather": Color(0.09, 0.045, 0.025), "fabric": Color(0.07, 0.066, 0.062), "plastic_white": Color(0.8, 0.8, 0.79), "plastic": Color(0.3, 0.3, 0.3), "soil": Color(0.05, 0.035, 0.025)}
const ROUGH := {"marble": 0.18, "steel_brushed": 0.35, "steel_black": 0.45, "paving": 0.25, "asphalt": 0.35, "walnut": 0.45, "leather": 0.5, "tile": 0.3}
## Names used by the map scripts that the shared library may publish under another name.
const ALIAS := {"fabric_wall": ["fabric_wall", "fabric_wool_dark", "fabric_charcoal", "fabric_grey", "fabric_dark"], "plaster_dark": ["plaster_dark", "arch_plaster_dark"], "leather_brown": ["leather_brown", "leather_cognac", "leather_black"], "oak_light": ["oak_light", "wood_oak_desk", "wood_oak", "wood_light"], "plastic_grey": ["plastic_grey", "plastic_gray", "plastic_black"], "gravel": ["gravel", "arch_gravel"]}
var cache := {}
var missing := {}

func material(n: String) -> Material:
	if cache.has(n): return cache[n]
	for c: String in ALIAS.get(n, [n]):
		var p := "res://materials/%s.tres" % c
		if ResourceLoader.exists(p):
			var r := load(p) as Material
			if r: cache[n] = r; return r
	missing[n] = true
	var m := StandardMaterial3D.new(); m.resource_name = "temp_" + n; m.albedo_color = Color(0.4, 0.4, 0.4); m.roughness = 0.8
	for k: String in TEMP: if n.begins_with(k): m.albedo_color = TEMP[k]; break
	for k: String in ROUGH: if n.begins_with(k): m.roughness = ROUGH[k]; break
	if n.begins_with("steel_brushed"): m.metallic = 1.0
	if n.begins_with("glass"): m.albedo_color = Color(0.6, 0.65, 0.65, 0.12); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.05
	cache[n] = m; return m

## name -> ArrayMesh with tangents, UV2 kept as authored and named materials applied
func meshes(glb: String, info: Dictionary) -> Dictionary:
	var doc := GLTFDocument.new(); var st := GLTFState.new(); var out := {}
	if doc.append_from_file(glb, st) != OK: push_error("cannot read " + glb); return out
	for node: GLTFNode in st.get_nodes():
		if node.mesh < 0: continue
		var im: ImporterMesh = (st.get_meshes()[node.mesh] as GLTFMesh).mesh; var n: String = node.original_name; var am := ArrayMesh.new()
		for i in im.get_surface_count():
			var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); _tangents(s, im.get_surface_arrays(i)); s.commit(am)
			var mn: String = im.get_surface_material(i).resource_name; am.surface_set_name(i, mn); am.surface_set_material(i, material(mn))
		var lm: Variant = info[n].lm if info.has(n) else null
		if lm: am.lightmap_size_hint = Vector2i(int(lm[0]), int(lm[1]))
		out[n] = am
	return out

## Tangents that stay perpendicular to the normal everywhere inside a triangle. Generated ones can end up parallel to
## the interpolated normal on bevels, and the lighting of any material that declares TANGENT then returns NaN, which a
## reflection probe spreads over a whole room.
func _tangents(s: SurfaceTool, a: Array) -> bool:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var u2: Variant = a[Mesh.ARRAY_TEX_UV2]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t in range(0, ix.size(), 3):
		var q := [ix[t], ix[t + 1], ix[t + 2]]; var na := n[q[0]]; var nb := n[q[1]]; var nc := n[q[2]]; var ab := na.dot(nb) > 0.999; var bc := nb.dot(nc) > 0.999; var ca := nc.dot(na) > 0.999; var ta := []
		if ab and bc:
			var e := v[q[1]] - v[q[0]]; var f := v[q[2]] - v[q[0]]; var du := u[q[1]] - u[q[0]]; var dv := u[q[2]] - u[q[0]]; var g := (e * dv.y - f * du.y) * signf(du.x * dv.y - dv.x * du.y); g -= na * na.dot(g)
			if g.length() < 1e-7: g = na.cross(Vector3.UP if absf(na.y) < 0.9 else Vector3.RIGHT)
			g = g.normalized(); ta = [g, g, g]
		elif ab or bc or ca: var g := (na.cross(nc) if ab else (nb.cross(na) if bc else na.cross(nb))).normalized(); ta = [g, g, g]                    # one bevel: along its edge
		else:
			ta = [(nb - nc).normalized(), (na - nc).normalized(), (na - nb).normalized()]
			for k in 3: var m: Vector3 = [na, nb, nc][k]; ta[k] = ((ta[k] as Vector3) - m * m.dot(ta[k])).normalized()
		for k in 3:
			s.set_normal(n[q[k]]); s.set_uv(u[q[k]]); if u2 != null: s.set_uv2(u2[q[k]])
			var tg: Vector3 = ta[k]; s.set_tangent(Plane(tg.x, tg.y, tg.z, 1.0)); s.add_vertex(v[q[k]])
	s.index(); return true

static func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])

func colliders(root: Node, parent: Node3D, data: Dictionary, own: Callable) -> int:
	var bodies := {}; var n := 0
	var body := func(kind: String, surf: String) -> StaticBody3D:
		var key := kind + "_" + surf
		if not bodies.has(key):
			var b := StaticBody3D.new(); b.collision_layer = Layers.WORLD; b.collision_mask = 0; b.set_meta(&"surface", StringName(surf)); own.call(parent, b, "Col_" + key); bodies[key] = b
		return bodies[key]
	for s: Dictionary in data.solids:
		var lo := v3(s.lo); var hi := v3(s.hi); var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = (hi - lo).max(Vector3.ONE * 0.004); c.shape = bs; c.position = (lo + hi) * 0.5
		own.call(body.call(s.k, s.s), c, "S"); n += 1
	for h: Dictionary in data.hulls:
		var pts := PackedVector3Array(); for p: Array in h.p: pts.append(v3(p))
		var c := CollisionShape3D.new(); var cs := ConvexPolygonShape3D.new(); cs.points = pts; c.shape = cs; own.call(body.call(h.k, h.s), c, "H"); n += 1
	return n

static func _box(v: PackedVector3Array, ix: PackedInt32Array, lo: Vector3, hi: Vector3) -> void:
	var b := v.size()
	for i in 8: v.append(Vector3(hi.x if i & 1 else lo.x, hi.y if i & 2 else lo.y, hi.z if i & 4 else lo.z))
	for f: Array in [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]:
		for t in [0, 1, 2, 0, 2, 3]: ix.append(b + f[t])

## One occluder from all solid wall and slab cores, pulled 25 mm behind the visible faces.
func occluder(parent: Node3D, data: Dictionary, own: Callable) -> void:
	var v := PackedVector3Array(); var ix := PackedInt32Array(); var e := Vector3.ONE * 0.025
	for s: Dictionary in data.solids:
		if not s.o: continue
		var lo := v3(s.lo); var hi := v3(s.hi); var d := (hi - lo) * 0.5; _box(v, ix, lo + e.min(d * 0.8), hi - e.min(d * 0.8))
	var o := OccluderInstance3D.new(); var ao := ArrayOccluder3D.new(); ao.set_arrays(v, ix); o.occluder = ao; own.call(parent, o, "Occluder")

## Closed boxes inside walls and slabs. They exist only for the bake and remove themselves in the game.
func blockers(parent: Node3D, data: Dictionary, own: Callable) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var v := PackedVector3Array(); var ix := PackedInt32Array(); var e := 0.03
	for s: Dictionary in data.solids:
		if not s.b: continue
		var lo := v3(s.lo); var hi := v3(s.hi); var d := hi - lo; var t := d.min_axis_index(); var a := lo; var b := hi
		for i in 3:
			if i == t: a[i] = lo[i] + minf(e, d[i] * 0.4); b[i] = hi[i] - minf(e, d[i] * 0.4)
		_box(v, ix, a, b)
	for i in ix.size():
		st.set_normal(Vector3.UP); st.set_uv(Vector2.ZERO); st.set_uv2(Vector2(fmod(i * 0.013, 0.9) + 0.03, 0.03 + 0.03 * (i % 3))); st.add_vertex(v[ix[i]])
	var m := st.commit(); m.lightmap_size_hint = Vector2i(16, 16)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; mi.set_script(load("res://maps/_build/bake_only.gd")); own.call(parent, mi, "BakeBlocker")
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color.BLACK; mat.cull_mode = BaseMaterial3D.CULL_DISABLED; m.surface_set_material(0, mat)
