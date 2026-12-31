class_name UiPlan
extends Control
## Schematic floor plan with a moving observer. Whatever the observer cannot see is hatched; the share
## is measured, not invented. Stands in for a photograph until a map has its preview, previews the field
## of view in the settings and is the emblem of the title page.
const DATA := preload("res://ui/widgets/ui_plan_data.gd")
var plan := {}
var fov := 88.0
var speed := 0.45                    ## metres per second of the observer
var inset := Vector4(84, 76, 48, 84)  ## left, top, right, bottom space around the drawing
var show_axes := true
var unseen := 0.0
var steer := false                    ## the mouse turns the observer instead of the walk
var on_measured: Callable            ## called with the unseen share after each update
var _t := 0.0
var _acc := 1.0
var _eye := Vector2.ZERO
var _look := 0.0
var _poly := PackedVector2Array()
var _walls := PackedVector2Array()   ## segment pairs that block sight
var _swings: Array = []
var _length := 0.0
var _heading := 0.0
var _pending := 0.0
var _lag := 0.0

static func make(id: StringName) -> UiPlan:
	var p := UiPlan.new(); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.set_plan(id); return p

func set_plan(id: StringName) -> void:
	plan = DATA.get_plan(id); _walls.clear(); _swings.clear(); _length = 0.0
	for w: Array in plan.walls: _add_wall(Vector2(w[0], w[1]), Vector2(w[2], w[3]), w[4] if w.size() > 4 else [])
	for c: Array in plan.get("columns", []):
		var r := Rect2(c[0] - 0.3, c[1] - 0.3, 0.6, 0.6); var e := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4: _walls.append(e[i]); _walls.append(e[(i + 1) % 4])
	var p: Array = plan.path
	for i in p.size(): _length += Vector2(p[i][0], p[i][1]).distance_to(Vector2(p[(i + 1) % p.size()][0], p[(i + 1) % p.size()][1]))
	_acc = 1.0; _measure()

func _add_wall(a: Vector2, b: Vector2, gaps: Array) -> void:
	var d := (b - a).normalized(); var x := 0.0; var total := a.distance_to(b)
	for g: Array in gaps:
		var s: float = g[0] - g[1] * 0.5; var e: float = g[0] + g[1] * 0.5
		if s > x: _walls.append(a + d * x); _walls.append(a + d * s)
		if g[1] <= 1.3: _swings.append([a + d * s, d, g[1], (g[2] if g.size() > 2 else 1.0)])
		x = e
	if x < total: _walls.append(a + d * x); _walls.append(b)

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	if steer:
		var step := _pending * (1.0 - exp(-delta / (_lag * 0.055)) if _lag > 0.0 else 1.0); _pending -= step; _heading += step
	elif not Settings.get_value(&"access/reduced_motion"): _t += delta * speed
	_acc += delta
	if _acc >= 0.04: _acc = 0.0; _measure(); queue_redraw()

func steer_by(radians: float, smoothing: float) -> void: _pending += radians; _lag = smoothing

func _along(s: float) -> Vector2:
	var p: Array = plan.path; s = fposmod(s, _length)
	for i in p.size():
		var a := Vector2(p[i][0], p[i][1]); var b := Vector2(p[(i + 1) % p.size()][0], p[(i + 1) % p.size()][1]); var l := a.distance_to(b)
		if s <= l: return a.lerp(b, s / maxf(l, 0.001))
		s -= l
	return Vector2(p[0][0], p[0][1])

func _measure() -> void:
	_eye = _along(_t); _look = (_along(_t + 1.6) - _along(_t - 0.6)).angle() + sin(_t * 0.7) * 0.42 if not steer else _heading
	var half := deg_to_rad(fov) * 0.5; var angles := PackedFloat32Array([-half, half])
	for i in range(0, _walls.size(), 1):
		var a := angle_difference(_look, (_walls[i] - _eye).angle())
		if absf(a) < half: angles.append(a - 0.0007); angles.append(a + 0.0007)
	angles.sort(); _poly = PackedVector2Array([_eye])
	for a in angles: _poly.append(_eye + Vector2.from_angle(_look + a) * _ray(Vector2.from_angle(_look + a)))
	var total := 0.0; var seen := 0.0
	for f: Array in plan.floors:
		var r := PackedVector2Array([Vector2(f[0], f[1]), Vector2(f[0] + f[2], f[1]), Vector2(f[0] + f[2], f[1] + f[3]), Vector2(f[0], f[1] + f[3])]); total += f[2] * f[3]
		for q in Geometry2D.intersect_polygons(_poly, r): seen += absf(_area(q))
	unseen = clampf(1.0 - seen / maxf(total, 0.01), 0.0, 1.0)
	if on_measured.is_valid(): on_measured.call(unseen)

func _ray(d: Vector2) -> float:
	var best := 60.0
	for i in range(0, _walls.size(), 2):
		var a := _walls[i]; var e := _walls[i + 1] - a; var den := d.x * e.y - d.y * e.x
		if absf(den) < 0.00001: continue
		var q := a - _eye; var t := (q.x * e.y - q.y * e.x) / den
		if t <= 0.0 or t >= best: continue
		var u := (q.x * d.y - q.y * d.x) / den
		if u >= 0.0 and u <= 1.0: best = t
	return best

func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size(): s += p[i].cross(p[(i + 1) % p.size()])
	return s * 0.5

func _draw() -> void:
	var b := Rect2(plan.bounds[0], plan.bounds[1], plan.bounds[2], plan.bounds[3]); var area := Rect2(inset.x, inset.y, size.x - inset.x - inset.z, size.y - inset.y - inset.w)
	var m := minf(area.size.x / b.size.x, area.size.y / b.size.y); var o := area.position + (area.size - b.size * m) * 0.5 - b.position * m
	var at := func(p: Vector2) -> Vector2: return o + p * m
	# unseen floor: hatching
	var hatch := PackedVector2Array(); var gap := roundf(maxf(8.0, m * 0.34))
	for f: Array in plan.floors:
		var r := Rect2(at.call(Vector2(f[0], f[1])), Vector2(f[2], f[3]) * m); var c := ceilf((r.position.x + r.position.y) / gap) * gap
		while c < r.end.x + r.end.y:
			hatch.append(Vector2(minf(r.end.x, c - r.position.y), c - minf(r.end.x, c - r.position.y))); hatch.append(Vector2(maxf(r.position.x, c - r.end.y), c - maxf(r.position.x, c - r.end.y))); c += gap
	draw_multiline(hatch, Color(UiStyle.ink, 0.11), UiStyle.hair)
	# seen floor
	var poly := PackedVector2Array()
	for p in _poly: poly.append(at.call(p))
	if poly.size() > 2 and not Geometry2D.triangulate_polygon(poly).is_empty(): draw_colored_polygon(poly, UiStyle.panel.lightened(0.07))
	var reach := deg_to_rad(fov) * 0.5
	for s: float in [-reach, reach]: draw_line(at.call(_eye), at.call(_eye + Vector2.from_angle(_look + s) * _ray(Vector2.from_angle(_look + s))), Color(UiStyle.ink, 0.5), UiStyle.hair)
	# fabric
	for g: Array in plan.get("glass", []):
		var p := Vector2(g[0], g[1]); var q := Vector2(g[2], g[3]); var n := (q - p).normalized().orthogonal() * 0.09
		draw_line(at.call(p + n), at.call(q + n), UiStyle.line_strong, UiStyle.hair); draw_line(at.call(p - n), at.call(q - n), UiStyle.line_strong, UiStyle.hair)
	for s: Array in plan.get("stairs", []):
		var r := Rect2(s[0], s[1], s[2], s[3]); var along_x := r.size.x > r.size.y; var n := int(maxf(r.size.x, r.size.y) / 0.3)
		for i in n + 1:
			var t := float(i) / n; var p := r.position + (Vector2(r.size.x * t, 0) if along_x else Vector2(0, r.size.y * t))
			draw_line(at.call(p), at.call(p + (Vector2(0, r.size.y) if along_x else Vector2(r.size.x, 0))), UiStyle.line_strong, UiStyle.hair)
		var c := r.get_center(); var h := Vector2(r.size.x * 0.44, 0) if along_x else Vector2(0, r.size.y * 0.44); var tip: Vector2 = at.call(c + h); var back := -h.normalized() * 7.0
		draw_line(at.call(c - h), tip, UiStyle.line_strong, UiStyle.hair); draw_line(tip, tip + back.rotated(0.5), UiStyle.line_strong, UiStyle.hair); draw_line(tip, tip + back.rotated(-0.5), UiStyle.line_strong, UiStyle.hair)
	for d: Array in _swings:
		var hinge: Vector2 = d[0]; var dir: Vector2 = d[1]; var leaf := dir.orthogonal() * float(d[3]); var a0 := dir.angle(); var a1 := a0 + angle_difference(a0, leaf.angle())
		draw_line(at.call(hinge), at.call(hinge + leaf * float(d[2])), UiStyle.line_strong, UiStyle.hair); draw_arc(at.call(hinge), float(d[2]) * m, a0, a1, 10, UiStyle.line_strong, UiStyle.hair)
	for i in range(0, _walls.size(), 2):
		var a := _walls[i]; var c := _walls[i + 1]; var e := (c - a).normalized() * 0.11
		draw_line(at.call(a - e), at.call(c + e), UiStyle.ink, maxf(2.0, 0.22 * m))
	for c: Array in plan.get("columns", []): draw_rect(Rect2(at.call(Vector2(c[0] - 0.3, c[1] - 0.3)), Vector2(0.6, 0.6) * m), UiStyle.ink)
	# observer
	var e: Vector2 = at.call(_eye); draw_line(e - Vector2(7, 0), e + Vector2(8, 0), UiStyle.focus, 1.0); draw_line(e - Vector2(0, 7), e + Vector2(0, 8), UiStyle.focus, 1.0); draw_rect(Rect2(e - Vector2(2, 2), Vector2(5, 5)), UiStyle.focus)
	if show_axes: _axes(at, b, m)

func _axes(at: Callable, b: Rect2, m: float) -> void:
	var f := UiStyle.font_of(&"Data"); var n := 0
	for x: float in plan.get("axes_x", []):
		var p: Vector2 = at.call(Vector2(x, b.position.y)); _dash(p - Vector2(0, 26), p - Vector2(0, 6)); draw_arc(p - Vector2(0, 38), 12, 0, TAU, 32, UiStyle.line_strong, 1.0, true)
		draw_string(f, p + Vector2(-12, -33), str(n + 1), HORIZONTAL_ALIGNMENT_CENTER, 24, 13, UiStyle.dim); n += 1
	n = 0
	for y: float in plan.get("axes_y", []):
		var p: Vector2 = at.call(Vector2(b.position.x, y)); _dash(p - Vector2(26, 0), p - Vector2(6, 0)); draw_arc(p - Vector2(38, 0), 12, 0, TAU, 32, UiStyle.line_strong, 1.0, true)
		draw_string(f, p + Vector2(-50, 5), char(65 + n), HORIZONTAL_ALIGNMENT_CENTER, 24, 13, UiStyle.dim); n += 1

func _dash(a: Vector2, b: Vector2) -> void: draw_line(a, b, UiStyle.line_strong, UiStyle.hair)
