extends RefCounted
## Keeps the feet on the ground. A planted foot rolls over heel and ball around one fixed spot in the world, so it cannot slide;
## a standing person who turns or drifts takes small steps. Works in world space, metres.
const ANKLE := 0.102                      ## ankle height above the sole
const BALL := Vector3(0.0, -0.100, -0.134)
const HEEL := Vector3(0.0, -0.100, 0.055)
const SPACING := 0.10
signal placed(left: bool)
var spot := [Vector3.ZERO, Vector3.ZERO]  ## planted: world point of the ankle with the foot flat (y = floor)
var spot_yaw := [0.0, 0.0]
var planted := [true, true]
var ankle := [Vector3.ZERO, Vector3.ZERO] ## result: world ankle positions
var yaw := [0.0, 0.0]                     ## result: extra yaw of each foot against the animation
var drop := 0.0                           ## result: pelvis offset (negative = lower)
var rays := true
var size := 1.0                           ## body scale
var slope := [Vector3.UP, Vector3.UP]
var _off := [Vector3.ZERO, Vector3.ZERO]  ## swing correction, fades
var _off_yaw := [0.0, 0.0]
var _ground := [0.0, 0.0]
var _lift := [0.0, 0.0]
var _glide := [Vector3.ZERO, Vector3.ZERO] ## last centimetres onto a tread
var _ride := 0.0; var _ride_v := 0.0      ## smoothed height of the body
var stairs := 0.0                         ## 0..1, the treads under the feet differ in height
var _step := [-1.0, -1.0]                 ## progress of a corrective step, -1 = none
var _from := [Vector3.ZERO, Vector3.ZERO]
var _from_yaw := [0.0, 0.0]
var _step_time := [0.34, 0.34]
var _pause := 0.0
var _q := PhysicsRayQueryParameters3D.new()
var _fresh := true
func _init() -> void: _q.collision_mask = Layers.WORLD | Layers.PROP
func reset() -> void: _fresh = true; drop = 0.0; _step = [-1.0, -1.0]; _off = [Vector3.ZERO, Vector3.ZERO]; _off_yaw = [0.0, 0.0]; planted = [true, true]; _pause = 0.0
## Where the ankle goes when a foot whose flat position is known is tilted (r: world rotation): the lower end of the sole stays put.
static func roll(r: Quaternion, y: float, k: float) -> Vector3:
	var b := r * BALL; var h := r * HEEL; var w := smoothstep(-0.012, 0.012, b.y - h.y); var p := BALL.lerp(HEEL, w); return (p.rotated(Vector3.UP, y) - r * p) * k
func floor_at(p: Vector3, base: float, space: PhysicsDirectSpaceState3D, i: int) -> float:
	if not rays or space == null: return base
	_q.from = Vector3(p.x, base + 0.55, p.z); _q.to = Vector3(p.x, base - 0.6, p.z); var h := space.intersect_ray(_q)
	if h.is_empty(): return base
	var n: Vector3 = h.normal; slope[i] = n if n.y > 0.75 else Vector3.UP; return (h.position as Vector3).y
## a: animated ankles (world), foot/ay: animated foot rotation and yaw (world), contact: 0..1, gait: 0 standing .. 1 walking, v: world velocity.
func update(dt: float, base: float, a: Array, foot: Array, ay: Array, contact: Array, gait: float, v: Vector3, turn: float, space: PhysicsDirectSpaceState3D) -> void:
	if _fresh:
		_fresh = false; _ride = base; _ride_v = 0.0; _glide = [Vector3.ZERO, Vector3.ZERO]; stairs = 0.0
		for i in 2: _ground[i] = floor_at(a[i], base, space, i); var r := roll(foot[i], ay[i], size); spot[i] = Vector3(a[i].x - r.x, _ground[i], a[i].z - r.z); spot_yaw[i] = ay[i]; planted[i] = true
	var walking := gait > 0.5; _pause = maxf(0.0, _pause - dt)
	for i in 2:
		var p: Vector3 = a[i]; var lift := p.y - base; var s: Vector3 = spot[i]
		if walking:
			if _step[i] >= 0.0: _off[i] = ankle[i] - p; _off[i].y = 0.0; _off_yaw[i] = yaw[i]; _step[i] = -1.0; planted[i] = false
			if contact[i] > 0.5:
				if not planted[i]:
					planted[i] = true; var w := p + (_off[i] as Vector3) - roll(Quaternion(Vector3.UP, _off_yaw[i]) * (foot[i] as Quaternion), ay[i] + _off_yaw[i], size); _ground[i] = floor_at(w, base, space, i); var g0 := foothold(w, ay[i] + _off_yaw[i], base, space, i) if rays and stairs > 0.02 else w; _glide[i] = w - g0; w = g0; _ground[i] = floor_at(w, base, space, i); spot[i] = Vector3(w.x, _ground[i], w.z); spot_yaw[i] = ay[i] + _off_yaw[i]; s = spot[i]
					if v.length_squared() > 0.02: placed.emit(i == 0)
				var r := roll(Quaternion(Vector3.UP, angle_difference(ay[i], spot_yaw[i])) * (foot[i] as Quaternion), spot_yaw[i], size); var e := s + r - p; e.y = 0.0
				if e.length_squared() > 0.09: planted[i] = false; _off[i] = e; _off_yaw[i] = angle_difference(ay[i], spot_yaw[i])
				else:
					var hy: float = _ground[i] + (ANKLE * size) + r.y; var y0 := ankle_y(i); var gl: Vector3 = _glide[i] * exp(-dt * 22.0); gl.y = 0.0; _glide[i] = gl; ankle[i] = Vector3(s.x + r.x + gl.x, lerpf(y0, hy, 1.0 - exp(-dt * 40.0)) if absf(y0 - hy) < 0.4 else hy, s.z + r.z + gl.z); yaw[i] = angle_difference(ay[i], spot_yaw[i]); continue
			elif planted[i]: planted[i] = false; _off[i] = ankle[i] - p; _off[i].y = 0.0; _off_yaw[i] = yaw[i]
			var k := exp(-dt * 8.5); _off[i] *= k; _off_yaw[i] *= k; var w2 := p + (_off[i] as Vector3); var g := floor_at(w2 + v * 0.14, base, space, i); _ground[i] = move_toward(_ground[i], g, dt * (3.6 if g > float(_ground[i]) else 1.6)); w2.y = _ground[i] + lift
			if rays and (absf(g - base) > 0.03 or stairs > 0.05):        # clear the edge of a step with toe and heel
				var q := Quaternion(Vector3.UP, _off_yaw[i]) * (foot[i] as Quaternion); var up := 0.0
				for e: Vector3 in [BALL * 1.35, HEEL]: var c := w2 + q * e * size; up = maxf(up, floor_at(c, base, space, i) + 0.012 - c.y)
				_lift[i] = maxf(up, float(_lift[i]) - dt * 0.9)
			else: _lift[i] = maxf(0.0, float(_lift[i]) - dt * 0.9)
			w2.y += float(_lift[i]); ankle[i] = w2; yaw[i] = _off_yaw[i]
		else:
			if not planted[i] and _step[i] < 0.0: _begin(i, 0.26)
			if _step[i] >= 0.0:
				_step[i] += dt / float(_step_time[i]); var t := clampf(_step[i], 0.0, 1.0); var u := t * t * (3.0 - 2.0 * t); var to := p + v * (1.0 - t) * 0.1; var ty: float = ay[i] + turn * (1.0 - t) * float(_step_time[i]) * 0.8
				var rr := roll(Quaternion(Vector3.UP, angle_difference(ay[i], ty)) * (foot[i] as Quaternion), ty, size); var f: Vector3 = _from[i]; var w := f.lerp(Vector3(to.x, f.y, to.z), u); var g := floor_at(to, base, space, i); var h: float = 0.035 + minf(0.05, Vector2(to.x - f.x, to.z - f.z).length() * 0.22) + maxf(0.0, g - f.y + (ANKLE * size)) * 0.5
				w.y = lerpf(f.y, g + (ANKLE * size) + rr.y, u) + sin(PI * t) * h; ankle[i] = w; yaw[i] = lerp_angle(angle_difference(ay[i], _from_yaw[i]), angle_difference(ay[i], ty), u); _ground[i] = g
				if t >= 1.0: _step[i] = -1.0; planted[i] = true; spot[i] = Vector3(w.x - rr.x, g, w.z - rr.z); spot_yaw[i] = ay[i] + yaw[i]; _pause = 0.04; placed.emit(i == 0)
			else:
				var r := roll(Quaternion(Vector3.UP, angle_difference(ay[i], spot_yaw[i])) * (foot[i] as Quaternion), spot_yaw[i], size); ankle[i] = Vector3(s.x + r.x, _ground[i] + (ANKLE * size) + r.y, s.z + r.z); yaw[i] = angle_difference(ay[i], spot_yaw[i])
	if not walking and _step[0] < 0.0 and _step[1] < 0.0 and _pause <= 0.0:
		var worst := -1; var bad := 1.0
		for i in 2:
			var e: Vector3 = a[i] - spot[i] - roll(foot[i], spot_yaw[i], size); var c := maxf(Vector2(e.x, e.z).length() / SPACING, absf(yaw[i]) / 0.42)
			if c > bad: bad = c; worst = i
		if worst >= 0: _begin(worst, clampf(0.36 - absf(turn) * 0.045 - v.length() * 0.12, 0.20, 0.36))
	# the pelvis follows the lower foot on a critically damped spring, so that steps never jolt the upper body
	var apart := absf(float(_ground[0]) - float(_ground[1])) > 0.06; var low := minf(float(_ground[0]) - base, float(_ground[1]) - base); stairs = lerpf(stairs, 1.0 if apart else 0.0, 1.0 - exp(-dt * (6.0 if apart else 1.2)))
	var lo := 0 if float(_ground[0]) < float(_ground[1]) else 1; var down: bool = (a[lo] - a[1 - lo]).dot(v) > 0.0; var to_y := base + clampf(low * lerpf(1.0, 1.0 if down else 0.72, stairs), -0.36, 0.06); var o := 15.0; var left := minf(dt, 0.2)
	if absf(_ride - to_y) > 0.9: _ride = to_y; _ride_v = 0.0
	while left > 0.0: var h := minf(left, 0.0167); left -= h; _ride_v += ((to_y - _ride) * o * o - _ride_v * 2.0 * o) * h; _ride += _ride_v * h
	drop = clampf(_ride - base, -0.42, 0.25)
## A place near w where heel and ball share one tread.
func foothold(w: Vector3, y: float, base: float, space: PhysicsDirectSpaceState3D, i: int) -> Vector3:
	var fwd := Vector3.FORWARD.rotated(Vector3.UP, y)
	for d: float in [0.0, -0.04, 0.04, -0.08, 0.08, -0.12, 0.12, 0.16, -0.16]:
		var c := w + fwd * d; var a := floor_at(c + fwd * 0.165 * size, base, space, i); var b := floor_at(c - fwd * 0.078 * size, base, space, i)
		if absf(a - b) < 0.03: return c
	return w
func ankle_y(i: int) -> float: return (ankle[i] as Vector3).y
func _begin(i: int, time: float) -> void: _step[i] = 0.0; _step_time[i] = time; _from[i] = ankle[i]; _from_yaw[i] = spot_yaw[i]; planted[i] = false
## Phase at which a gait should start so that the foot that is behind swings first.
func start_phase(a: Array, v: Vector3) -> float: return 0.08 if (a[1] - a[0]).dot(v) < 0.0 else 0.58
