class_name Fracture
## Splits a rectangular pane into shards that radiate from the point of impact. Pure geometry, safe on any thread.
static func build(size: Vector2, hit: Vector2, thickness: float, sd: int) -> Dictionary:
	var rng := RandomNumberGenerator.new(); rng.seed = sd; var seeds := PackedVector2Array(); var half := size * 0.5; var reach := size.length()
	var ring := 0.035; var spokes := rng.randi_range(8, 10); var twist := rng.randf() * TAU
	while ring < reach and seeds.size() < 90:        # rings grow geometrically; the spokes stay roughly aligned, which gives daggers
		for k in spokes:
			var a := twist + TAU * (k + rng.randf_range(-0.32, 0.32)) / spokes; var p := hit + Vector2(cos(a), sin(a)) * ring * rng.randf_range(0.78, 1.22)
			if absf(p.x) < half.x and absf(p.y) < half.y and seeds.size() < 90: seeds.append(p)
		ring *= rng.randf_range(1.75, 2.1); spokes = mini(spokes + rng.randi_range(1, 3), 18)
	var free := maxi(12, int(size.x * size.y * 14.0))
	while seeds.size() < mini(free, 60): seeds.append(Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y)))
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv2 := PackedVector2Array(); var c0 := PackedFloat32Array(); var idx := PackedInt32Array(); var centres := PackedVector3Array(); var borders := PackedByteArray(); var h := thickness * 0.5
	for i in seeds.size():
		var poly := PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]); var s := seeds[i]
		var order := range(seeds.size()); order.sort_custom(func(a: int, b: int) -> bool: return seeds[a].distance_squared_to(s) < seeds[b].distance_squared_to(s))
		for j: int in order:
			if j == i: continue
			var o := seeds[j]; var mid := (s + o) * 0.5; var nr := (o - s).normalized(); var far := 0.0
			for q in poly: far = maxf(far, s.distance_to(q))
			if s.distance_to(o) > far * 2.0: break
			poly = _clip(poly, mid, nr)
			if poly.size() < 3: break
		if poly.size() < 3 or _area(poly) < 2e-6: continue
		var c := Vector2.ZERO; var border := 0
		for q in poly:
			c += q / poly.size()
			if q.y < -half.y + 1e-4: border = 2
			elif border == 0 and (absf(q.x) > half.x - 1e-4 or q.y > half.y - 1e-4): border = 1
		var id := float(centres.size()); centres.append(Vector3(c.x, c.y, 0)); borders.append(border)
		for z: float in [h, -h]:
			var b := v.size()
			for q in poly: v.append(Vector3(q.x, q.y, z)); n.append(Vector3(0, 0, signf(z))); uv2.append(Vector2.ZERO); c0.append_array([c.x, c.y, 0.0, id])
			for t in range(1, poly.size() - 1): idx.append_array([b, b + t, b + t + 1] if z < 0.0 else [b, b + t + 1, b + t])
		for q in poly.size():
			var a := poly[q]; var e := poly[(q + 1) % poly.size()]; var o := (e - a).orthogonal().normalized(); var b := v.size()
			if o.dot(a - c) < 0.0: o = -o
			for w: Vector3 in [Vector3(a.x, a.y, h), Vector3(e.x, e.y, h), Vector3(a.x, a.y, -h), Vector3(e.x, e.y, -h)]: v.append(w); n.append(Vector3(o.x, o.y, 0)); uv2.append(Vector2.ONE); c0.append_array([c.x, c.y, 0.0, id])
			idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV2] = uv2; arr[Mesh.ARRAY_CUSTOM0] = c0; arr[Mesh.ARRAY_INDEX] = idx
	return {arrays = arr, centres = centres, borders = borders}
static func _clip(poly: PackedVector2Array, at: Vector2, nr: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array(); var m := poly.size()
	for i in m:
		var a := poly[i]; var b := poly[(i + 1) % m]; var da := (a - at).dot(nr); var db := (b - at).dot(nr)
		if da <= 0.0: out.append(a)
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0): out.append(a.lerp(b, da / (da - db)))
	return out
static func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size(): s += p[i].cross(p[(i + 1) % p.size()])
	return absf(s) * 0.5
