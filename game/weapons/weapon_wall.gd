class_name WeaponWall
extends RefCounted
## Keeps the barrel out of walls. A sphere is cast along the barrel from beside the eye; the surface it meets
## becomes a plane the muzzle may not cross. The weapon is first drawn back, then brought to high ready
## (muzzle up, grip in front of the chest) or low ready (muzzle down, butt in the shoulder) by the smallest
## angle that fits. A second ray to the finished muzzle adds the other wall of a corner.
const RADIUS := 0.03
const MARGIN := 0.06                      ## free space kept in front of the muzzle
const PULL_MAX := 0.10
const QUICK := 15.0                       ## rad/s; the arms cannot bring the barrel up faster than this
const STEEP := 1.45                       ## 83 degrees
const PORT := Vector3(0.185, -0.300, -0.155)  ## grip at full high ready, camera space, and how the barrel leans there:
const TILT := Vector3(0.0, -0.10, -0.20)      ## outwards, so that the middle of the picture stays free
const PORT_IN := Vector3(0.105, -0.285, -0.150)  ## the same with a wall beside the right shoulder: close to the body, leaning inwards
const TILT_IN := Vector3(0.0, 0.16, 0.30)
const MASK := Layers.WORLD | Layers.GLASS | Layers.DOOR | Layers.PROP
var pull := 0.0
var angle := 0.0                          ## radians, always positive
var raise := true                         ## high ready or low ready
var pressed := false                      ## the barrel has not yet got out of the way
var limit := INF                          ## free distance from the eye along the barrel
var room := 1.0                           ## 0 a wall beside the right shoulder .. 1 free
var _planes: Array[Plane] = []            ## in camera space, normals towards the player
var _soon: Array[Plane] = []              ## the same after a tenth of a second of the present turn
var _axis := Vector3.RIGHT
var _dir := Vector3.FORWARD
var _q := PhysicsShapeQueryParameters3D.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _hit := PhysicsIntersectRayResult3D.new()
var _shape := SphereShape3D.new()
var _x := Transform3D()                   ## last pose before this layer
var _seen := false
func _init() -> void:
	_shape.radius = RADIUS; _q.shape = _shape; _q.collision_mask = MASK; _ray.collision_mask = MASK
func clear() -> void: pull = 0.0; angle = 0.0; limit = INF; room = 1.0; pressed = false; _seen = false; _planes.clear()
func blocked() -> float: return 1.0 if pressed else smoothstep(0.10, 0.42, angle)

func probe(space: PhysicsDirectSpaceState3D, eye: Transform3D, view: WeaponView, velocity: Vector3, turn: float, exclude: Array[RID], dt: float) -> void:
	if not _seen: return
	var m := _x * view.muzzle; _dir = -m.basis.z; _planes.clear(); _soon.clear(); _q.exclude = exclude; _ray.exclude = exclude
	# start beside the eye: always inside the player's own capsule, so never inside a wall
	var back := clampf(-m.origin.z / maxf(-_dir.z, 0.4), 0.05, 1.3)
	var from := m.origin - _dir * back; var wdir := (eye.basis * _dir).normalized(); var ahead := clampf(velocity.dot(wdir), 0.0, 5.5) * 0.085
	_axis = _dir.cross(Vector3.UP if absf(_dir.y) < 0.95 else Vector3.BACK).normalized(); limit = INF
	_ray.from = eye.origin; _ray.to = eye * from       # something beside the head already in the way of the shoulder
	if space.intersect_ray_into(_ray, _hit): _add(eye.affine_inverse(), _planes)
	var free := _cast(space, eye, from, back + MARGIN + ahead + 0.02, _planes)
	if free < INF: limit = from.dot(_dir) + free
	# a quick turn: look where the barrel will be in a moment, so that it starts to give way before it has to
	if absf(turn) > 0.6: _cast(space, Transform3D(Basis(Vector3.UP, clampf(turn * 0.12, -0.7, 0.7)) * eye.basis, eye.origin), from, back + MARGIN + 0.02, _soon)
	var beside := INF
	for h: float in [0.12, -0.10]:
		_ray.from = eye * Vector3(0.0, h, -0.10); _ray.to = eye * Vector3(0.62, h, -0.28)
		if space.intersect_ray_into(_ray, _hit): beside = minf(beside, _ray.from.distance_to(_hit.get_position()))
	var want_room := smoothstep(0.36, 0.56, beside); room = lerpf(room, want_room, 1.0 - exp(-dt * (30.0 if want_room < room else 7.0)))
	var want_pull := 0.0; var want := 0.0; var hard := 0.0
	if not _planes.is_empty() or angle > 0.0:
		var tip := _posed(view, angle, pull) * view.muzzle.origin; _ray.from = eye.origin; _ray.to = eye * (tip + (tip as Vector3).normalized() * MARGIN * 0.5)
		if space.intersect_ray_into(_ray, _hit): _add(eye.affine_inverse(), _planes)
	if not _planes.is_empty() or not _soon.is_empty():
		if angle < 0.05: _choose(space, eye, from, wdir, view)
		_soon.append_array(_planes); var short := _short(view, 0.0, 0.0, MARGIN + ahead, _soon); want_pull = clampf(short, 0.0, PULL_MAX)
		if short > PULL_MAX: want = _fit(view, MARGIN + ahead, want_pull, _soon)
		hard = _fit(view, MARGIN * 0.4, pull, _planes)
	pull = lerpf(pull, want_pull, 1.0 - exp(-dt * (20.0 if want_pull > pull else 8.0)))
	# when a spin is faster than the arms, the barrel is inside the wall for a few frames: the compressed depth of the
	# view model hides that, and no shot leaves meanwhile. A jump of the whole weapon would be seen.
	var next := maxf(lerpf(angle, want, 1.0 - exp(-dt * ((14.0 + minf(absf(turn), 6.0) * 2.0) if want > angle else 6.5))), hard)
	angle = minf(next, angle + QUICK * dt); pressed = next - angle > 0.02
	if angle < 0.0004 and want <= 0.0: angle = 0.0
	if pull < 0.0002 and want_pull <= 0.0: pull = 0.0

## Sphere along the barrel. Returns the free distance and stores the surface as a plane in the space of `eye`.
func _cast(space: PhysicsDirectSpaceState3D, eye: Transform3D, from: Vector3, length: float, into: Array[Plane]) -> float:
	var wdir := (eye.basis * _dir).normalized(); _q.transform = Transform3D(Basis(), eye * from); _q.motion = wdir * length
	var f := space.cast_motion(_q)
	if f.size() < 2 or f[0] >= 1.0: return INF
	var free := f[0] * length; _ray.from = eye * from; _ray.to = _ray.from + wdir * (free + RADIUS * 2.5)
	if space.intersect_ray_into(_ray, _hit): _add(eye.affine_inverse(), into)
	else: into.append(Plane(-_dir, from + _dir * (free + RADIUS)))          # grazed an edge
	return free
func _add(inv: Transform3D, into: Array[Plane]) -> void:
	var n := (inv.basis * _hit.get_normal()).normalized(); var p := inv * _hit.get_position()
	if n.dot(p) > 0.0: n = -n                                # towards the eye
	for q in into: if q.normal.dot(n) > 0.99 and absf(q.distance_to(p)) < 0.01: return
	if into.size() < 3: into.append(Plane(n, p))

## Metres by which the muzzle misses the wanted clearance, for a trial posture.
func _short(view: WeaponView, a: float, drawn: float, clearance: float, planes: Array[Plane]) -> float:
	var tip := _posed(view, a, drawn) * view.muzzle.origin; var worst := -INF
	for p in planes: worst = maxf(worst, clearance - p.distance_to(tip))
	return worst
## Smallest angle that keeps the clearance.
func _fit(view: WeaponView, clearance: float, drawn: float, planes: Array[Plane]) -> float:
	if _short(view, 0.0, drawn, clearance, planes) <= 0.0: return 0.0
	var lo := 0.0; var hi := STEEP
	for i in 8:
		var mid := (lo + hi) * 0.5
		if _short(view, mid, drawn, clearance, planes) > 0.0: lo = mid
		else: hi = mid
	return hi

## High ready needs head room and a level view; under a low ceiling, a shelf or a lintel the muzzle goes down.
func _choose(space: PhysicsDirectSpaceState3D, eye: Transform3D, from: Vector3, wdir: Vector3, view: WeaponView) -> void:
	var look := -eye.basis.z.y; raise = look < 0.45
	if raise and look > -0.35:
		var a := eye * from; _ray.from = a; _ray.to = a + Vector3(wdir.x, 0, wdir.z).normalized() * 0.12 + Vector3.UP * 0.75
		raise = not space.intersect_ray_into(_ray, _hit)
	if _short(view, STEEP, PULL_MAX, MARGIN * 0.4, _soon if _planes.is_empty() else _planes) > 0.0:        # this side cannot clear the wall at all
		raise = not raise
		if _short(view, STEEP, PULL_MAX, MARGIN * 0.4, _soon if _planes.is_empty() else _planes) > 0.0: raise = not raise

func _posed(view: WeaponView, a: float, drawn: float) -> Transform3D:
	if raise:
		var w := smoothstep(0.0, 1.15, a)        # the grip travels down to the chest while the muzzle comes up
		var at := (_x.origin - _dir * drawn).lerp(PORT_IN.lerp(PORT, room), w)
		return Transform3D(Basis(_axis, a) * Basis.from_euler(TILT_IN.lerp(TILT, room) * w) * _x.basis, at)
	var p := _x * view.pivot; var b := Basis(_axis, -a); return Transform3D(b * _x.basis, p + b * (_x.origin - p) - _dir * drawn + Vector3(0, -0.015, 0) * sin(a))

func apply(x: Transform3D, view: WeaponView) -> Transform3D:
	_x = x; _seen = true
	return x if angle <= 0.0 and pull <= 0.0 else _posed(view, angle, pull)
