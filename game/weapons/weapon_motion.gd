class_name WeaponMotion
extends RefCounted
## Layered procedural motion of the weapon in camera space. Each layer is additive and independent; all
## rotations turn around the shoulder pivot of the weapon, never around the middle of the screen.
const DEG := PI / 180.0
## Large poses per weapon class: [offset of the grip, euler degrees around it]. Pitch up, yaw left, roll left are positive.
const SPRINT := {
	&"WCLASS_PISTOL": [Vector3(-0.015, -0.060, 0.075), Vector3(-24, 30, 9)],
	&"WCLASS_SHOTGUN": [Vector3(-0.045, -0.085, 0.07), Vector3(26, 33, 13)],
	&"": [Vector3(-0.055, -0.030, 0.035), Vector3(-9, 37, -13)],
}
const LOWERED := [Vector3(0.004, -0.045, 0.025), Vector3(-12, 5, -3)]
const CROUCHED := [Vector3(-0.012, 0.006, 0.018), Vector3(0.6, 0, 4.0)]
const STOWED := [Vector3(0.05, -0.28, 0.08), Vector3(-46, 12, 22)]
var view: WeaponView
var data: WeaponData
var who := WeaponRecoil.Character.new()
# --- inputs written by the rig every tick
var camera_rate := Vector2.ZERO           ## rad/s, x = yaw left, y = pitch up
var move := Vector3.ZERO                  ## velocity in the yaw frame of the player, m/s
var step_phase := 0.0                     ## radians, one foot contact every PI
var lean := 0.0
var crouch := false
var sprinting := false
var lowered := false
var aside := false                        ## hands needed elsewhere, during a vault
var away := 0.0
var focus := 9.0                          ## metres to whatever the player looks at, for hip convergence
var bob_scale := 1.0
var motion_scale := 1.0                   ## reduced_motion lowers this
var shake := 0.5
# --- aim
var aim_t := 0.0                          ## linear progress
var aim := 0.0                            ## eased, 0 hip .. 1 sight at the eye
# --- presentation
var stow := 1.0                           ## 1 holstered .. 0 in hand
var work_pos := Vector3.ZERO              ## manipulation pose of reload, throw and similar
var work_rot := Vector3.ZERO
var wall := WeaponWall.new()
var free_aim := Vector2.ZERO
var exertion := 0.0
var pose := Transform3D()
var recoil := WeaponRecoil.new()
var _t := 0.0
var _breath := 0.0
var _rate := Vector2.ZERO
var _bob := 0.0
var _last_move := Vector3.ZERO
var _noise := FastNoiseLite.new()
var _inertia := Damped3.new(13.0, 0.5)    ## rotation lag
var _drag := Damped3.new(11.0, 0.55)      ## translation lag and stop reactions
var _knock := Damped3.new(16.0, 0.5)      ## rotation from landings, handling and part impacts
var _tilt := Damped3.new(9.0, 0.8)        ## x strafe roll, y lean, z forward shift
var _weights := Damped3.new(13.0, 0.92)   ## x sprint, y lowered, z crouch
var _zero := true
var frozen := false                       ## tests switch the living layers off

func _init() -> void:
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; _noise.frequency = 1.0; _noise.fractal_octaves = 2

func bind(v: WeaponView) -> void:
	view = v; data = v.data
	recoil.bind(data); who = recoil.who; var m := who.swing
	_inertia.omega = 14.5 / m; _inertia.zeta = 0.5; _drag.omega = 11.5 / m; _knock.omega = 17.0 / m
	aim_t = 0.0; aim = 0.0; free_aim = Vector2.ZERO; wall.clear()
	for s: Damped3 in [_inertia, _drag, _knock, _tilt]: s.reset()

func sprint_weight() -> float: return clampf(_weights.value.x, 0.0, 1.0)
func bump(offset: Vector3, euler_deg: Vector3) -> void:
	_drag.kick(offset * motion_scale); _knock.kick(euler_deg * DEG * motion_scale)

func step(dt: float, want_aim: bool) -> void:
	if dt <= 0.0: return
	_t += dt * who.flutter
	_step_aim(dt, want_aim)
	away = lerpf(away, 1.0 if aside else 0.0, 1.0 - exp(-dt * (14.0 if aside else 7.0)))
	_weights.target = Vector3(1.0 if sprinting else 0.0, 1.0 if lowered and not want_aim else 0.0, 1.0 if crouch else 0.0); _weights.step(dt)
	# turning: the muzzle trails the view by a time that grows with mass, then swings through
	_rate = _rate.lerp(camera_rate.limit_length(14.0), 1.0 - exp(-dt * 38.0))
	var lag := 0.041 * who.swing * lerpf(1.0, 0.24, aim) * motion_scale
	var lim := lerpf(5.4, 1.0, aim) * DEG * sqrt(who.swing)
	_inertia.omega = lerpf(14.5, 21.0, aim) / who.swing; _inertia.zeta = lerpf(0.5, 0.62, aim)
	_inertia.target = Vector3(_soft(-_rate.y * lag, lim * 0.7), _soft(-_rate.x * lag, lim), _soft(_rate.x * lag * 0.8, lim)); _inertia.step(dt)
	# free aim: at the hip the weapon leads slowly into the direction of the last movement
	free_aim += _rate * dt * 0.10 * (1.0 - aim); free_aim *= exp(-dt * lerpf(0.75, 9.0, aim))
	free_aim = Vector2(_soft(free_aim.x, 1.5 * DEG), _soft(free_aim.y, 1.0 * DEG))
	# starts, stops and direction changes push the weapon against the body's acceleration
	var dv := move - _last_move; _last_move = move
	var loose := lerpf(1.0, 0.22, aim) * motion_scale
	_drag.velocity -= dv.limit_length(4.0) * 0.042 * loose
	_knock.velocity += Vector3(dv.z, 0, -dv.x).limit_length(4.0) * 0.055 * loose
	_drag.target = Vector3(_soft(_rate.x * 0.0022, 0.012), _soft(-_rate.y * 0.0020, 0.010), 0.0) * loose; _drag.step(dt); _knock.step(dt)
	_tilt.target = Vector3(clampf(-move.x / 2.6, -1.3, 1.3), lean, clampf(-move.z / 3.0, -1.0, 1.3)); _tilt.step(dt)
	var speed := Vector2(move.x, move.z).length()
	_bob = lerpf(_bob, clampf(speed / 2.4, 0.0, 1.45), 1.0 - exp(-dt * 7.0))
	exertion = lerpf(exertion, 1.0 if sprinting and speed > 2.5 else 0.0, 1.0 - exp(-dt * (0.35 if sprinting else 0.16)))
	_breath += dt * TAU * lerpf(0.23, 0.52, exertion)

func _step_aim(dt: float, want: bool) -> void:
	var was := aim_t
	aim_t = clampf(aim_t + dt / maxf(data.ads_time, 0.05) * (1.0 if want else -1.15), 0.0, 1.0)
	aim = _ease_aim(aim_t)
	if aim_t >= 1.0 and was < 1.0: bump(Vector3(0, 0.0011, 0.0016), Vector3(0.10, -0.05, 0.35) * who.swing)
	elif aim_t <= 0.0 and was > 0.0: bump(Vector3(0, -0.003, 0.001), Vector3(-0.5, 0, 0.4))

static func _ease_aim(t: float) -> float:   # fast lift, long soft arrival
	var u := 1.0 - pow(1.0 - t, 1.7); return u * u * u * (u * (u * 6.0 - 15.0) + 10.0)
static func _soft(v: float, limit: float) -> float: return limit * tanh(v / limit)

## Exact pose with the sight on the optical axis of the eye.
func aimed_pose() -> Transform3D:
	return Transform3D(Basis(), Vector3(0, 0, -data.sight_eye_distance)) * view.sight.affine_inverse()
## Resting pose. The bore converges with the line of sight at the distance the player looks at.
func hip_pose() -> Transform3D:
	var origin := data.hip_position
	var f := clampf(focus, 2.4, 25.0) + origin.z          # the weapon turns around the grip, so measure from there
	var b := Basis.from_euler(Vector3(atan2(-(origin.y + view.muzzle.origin.y), f), atan2(origin.x, f), 0.0) + data.hip_rotation_deg * DEG)
	return Transform3D(b, origin)

func base_pose() -> Transform3D:
	var a := hip_pose()
	if aim <= 0.0: return a
	var b := aimed_pose()
	# the path sags below the straight line and swings in, so the sight rises into the eye line
	var c := a.origin.lerp(b.origin, 0.42) + Vector3(0.010, -0.030, 0.022)
	var u := aim; var p := a.origin * ((1.0 - u) * (1.0 - u)) + c * (2.0 * u * (1.0 - u)) + b.origin * (u * u)
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, u))
	var hump := sin(PI * u); return Transform3D(Basis(q) * Basis.from_euler(Vector3(1.6, 0.0, 5.5) * DEG * hump), p)

## Full pose. Called after the springs advanced; also gives the muzzle direction for a shot.
func compose() -> Transform3D:
	var hip := 1.0 - aim
	var x := base_pose()
	x = _apply(x, work_pos, work_rot, 1.0)
	var w := _weights.value; var sp := clampf(w.x, 0.0, 1.15) * hip
	x = _apply(x, CROUCHED[0], CROUCHED[1], clampf(w.z, 0.0, 1.1) * hip)
	x = _apply(x, LOWERED[0], LOWERED[1], clampf(w.y, 0.0, 1.1) * hip)
	if sp > 0.001: var s: Array = SPRINT.get(data.class_key, SPRINT[&""]); x = _apply(x, s[0], s[1], sp)
	if away > 0.001: x = _apply(x, STOWED[0], STOWED[1], away * 0.72)
	if stow > 0.0:
		var e := stow * stow * (3.0 - 2.0 * stow); x = _apply(x, STOWED[0] * e + Vector3(-0.03, 0.02, 0.0) * sin(PI * stow), STOWED[1], e)
	if not frozen: x = _living(x, hip, sp)
	x = _turned(x, _drag.value, _inertia.value + _knock.value + Vector3(free_aim.y, free_aim.x, 0.0) * hip)
	x = _turned(x, recoil.offset(), recoil.rotation())
	pose = wall.apply(x, view); return pose

func _living(x: Transform3D, hip: float, sprint: float) -> Transform3D:
	var p := Vector3.ZERO; var r := Vector3.ZERO
	var k := lerpf(0.17, 1.0, hip) * motion_scale * (0.72 if crouch else 1.0) * who.sway
	# breathing
	var b := (1.0 + 1.6 * exertion) * k
	p.y += sin(_breath) * 0.0021 * b; p.z += cos(_breath) * 0.0008 * b
	r.x += sin(_breath - 0.6) * 0.23 * DEG * b; r.z += sin(_breath * 0.5) * 0.18 * DEG * b
	# drift of muscles that never hold perfectly still
	var n := _t * 0.42; var j := _t * 1.7; var d := k * (1.0 + 0.8 * exertion)
	r += Vector3(_noise.get_noise_2d(n, 1.7) * 0.62 + _noise.get_noise_2d(j, 9.1) * 0.10, _noise.get_noise_2d(n, 23.5) * 0.78 + _noise.get_noise_2d(j, 31.0) * 0.10, _noise.get_noise_2d(n, 47.0) * 0.75) * DEG * d
	p += Vector3(_noise.get_noise_2d(n, 61.0), _noise.get_noise_2d(n, 83.0), 0.0) * 0.0032 * d
	# walk cycle: one lateral sway per stride, two vertical beats, which draws a lying eight
	var a := _bob * bob_scale * motion_scale * lerpf(0.17, 1.0, hip) * who.step; var s1 := sin(step_phase); var s2 := sin(2.0 * step_phase)
	var big := 1.0 + 1.5 * sprint
	p += Vector3(s1 * 0.0070, -s2 * 0.0050, cos(2.0 * step_phase) * 0.0022) * a * big
	r += Vector3(-sin(2.0 * step_phase + 0.7) * 0.42, s1 * 0.55, -s1 * 0.95 * who.cant) * DEG * a * big
	# strafe, lean and forward travel
	var t := _tilt.value; var h := lerpf(0.3, 1.0, hip) * motion_scale
	r.z += (t.x * 2.3 - t.y * 3.2 * hip) * DEG * h; r.y += t.x * -0.5 * DEG * h
	p += Vector3(-t.x * -0.003 + t.y * 0.006 * hip, -0.0035 * absf(t.x) - 0.003 * maxf(t.z, 0.0), 0.005 * t.z) * h * hip
	return _turned(x, p, r)

func _apply(x: Transform3D, offset: Vector3, euler_deg: Vector3, w: float) -> Transform3D:
	return x if absf(w) < 0.0005 else Transform3D(Basis.from_euler(euler_deg * DEG * w) * x.basis, x.origin + offset * w)
## Rotation in camera axes around the shoulder pivot, then an offset.
func _turned(x: Transform3D, offset: Vector3, euler: Vector3) -> Transform3D:
	var p := x * view.pivot; var b := Basis.from_euler(euler); return Transform3D(b * x.basis, p + b * (x.origin - p) + offset)
func land(speed: float) -> void:
	var s := clampf(speed / 4.0, 0.0, 1.4) * lerpf(1.0, 0.45, aim); bump(Vector3(0, -0.028, 0.006) * s, Vector3(-3.4, 0.4, 1.4) * s)
func calm() -> bool: return _inertia.velocity.length() < 0.02 and _drag.velocity.length() < 0.004
