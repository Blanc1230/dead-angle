class_name CameraRig
extends Node3D
## Every motion of the view. Aim (yaw, pitch, recoil) is exact and immediate; everything else is a layer
## on top of it that a setting can remove. Only the body camera separates the picture from the aim: there
## the weapon answers the hand at once and the camera follows it.
const EYE_STAND := 1.66
const EYE_CROUCH := 1.10
const STAIR_RATE := 11.0             ## how quickly the eyes catch up with a step, 1/s
const LEAN_ROLL := deg_to_rad(11.0)
const ASPECT := 9.0 / 16.0           ## the field-of-view setting is horizontal at 16:9
const PROFILES := {
	&"tactical": {chest = 0.0, side = 0.0, wide = 0.0, trail = 0.0, roll = 0.35, inertia = 0.0, step = 0.0, breath = 1.0},
	&"cinematic": {chest = 0.0, side = 0.0, wide = 0.0, trail = 0.0, roll = 0.9, inertia = 1.0, step = 0.25, breath = 1.5},
	&"bodycam": {chest = 0.27, side = 0.055, wide = 10.0, trail = 1.0, roll = 1.3, inertia = 0.5, step = 1.0, breath = 1.8},
}
var exertion := 0.0                  ## 0 rested .. 1 out of breath
var angular_velocity := Vector3.ZERO ## rad/s in camera space, for motion blur
var trail := Vector2.ZERO            ## yaw and pitch by which the picture lags behind the aim
var zoom := 1.0                      ## current magnification relative to the hip view

var _p: Player
var _cam: Camera3D
var _profile: Dictionary = PROFILES[&"tactical"]
var _bob := 0.0; var _shake := 0.0; var _reduced := false; var _fov := 88.0
var _feet_y := 0.0; var _lift := 0.0; var _snap := true
var _tilt := Spring3.new(150.0, 15.0)      ## rotation layer: flinch, landing, recoil shake
var _push := Spring3.new(110.0, 14.0)      ## position layer: landing, stops, footfalls
var _sway := Spring3.new(60.0, 11.0)       ## slow body inertia, target driven
var _owed := Vector2.ZERO; var _since_kick := 1.0
var _breath := 0.0; var _last_v := Vector3.ZERO; var _last_basis := Basis.IDENTITY
var _death: PlayerDeath
var _clear_q := PhysicsShapeQueryParameters3D.new()
var _ball := SphereShape3D.new()

func setup(p: Player) -> void:
	_p = p; _cam = $Camera; _ball.radius = 0.12; _clear_q.shape = _ball; _clear_q.collision_mask = Layers.SOLID; _clear_q.exclude = [p.get_rid()]
	Settings.changed.connect(_on_setting); _read_settings()

func _exit_tree() -> void:
	if Settings.changed.is_connected(_on_setting): Settings.changed.disconnect(_on_setting)

func _on_setting(key: StringName, _v: Variant) -> void:
	if key.begins_with("camera/") or key == &"access/reduced_motion": _read_settings()

func _read_settings() -> void:
	_profile = PROFILES[StringName(Settings.get_value(&"camera/profile"))]; _fov = Settings.get_value(&"camera/fov")
	_reduced = Settings.get_value(&"access/reduced_motion")
	_bob = 0.0 if _reduced else float(Settings.get_value(&"camera/head_bob")); _shake = 0.0 if _reduced else float(Settings.get_value(&"camera/shake"))
	if _bob == 0.0: _sway.reset()
	if _shake == 0.0: _tilt.reset(); _push.reset()

## Forget all history: after spawning and teleporting.
func snap() -> void:
	_snap = true; _tilt.reset(); _push.reset(); _sway.reset(); _owed = Vector2.ZERO; _lift = 0.0; _last_v = Vector3.ZERO
	snap_view(); update(0.0)
func snap_view() -> void: trail = Vector2.ZERO

func breath_rate() -> float: return lerpf(0.26, 0.62, maxf(exertion, _hurt()))
func _hurt() -> float: return clampf(1.0 - _p.health / Player.LOW_HEALTH, 0.0, 1.0)

# ---------------------------------------------------------------- impulses
## Real aim change, applied at once. The weapon rig shapes its recoil over time and returns its own share,
## so nothing is given back here unless the caller asks for it.
func add_view_kick(pitch_rad: float, yaw_rad: float, recovery: float) -> void:
	var k := Vector2(yaw_rad, pitch_rad); _turn(k)
	if recovery > 0.0: _owed += k * recovery; _since_kick = 0.0

## The hand already pulled against the recoil: do not give that part back a second time.
func countered(look: Vector2) -> void:
	if look.y < 0.0 and _owed.y > 0.0: _owed.y = maxf(_owed.y + look.y, 0.0)
	var dx := -look.x
	if dx * _owed.x < 0.0: _owed.x = move_toward(_owed.x, 0.0, absf(dx))

func flinch(info: DamageInfo) -> void:
	var d := Basis(Vector3.UP, _p.yaw).inverse() * info.direction.normalized(); var s := clampf(info.amount / 34.0, 0.35, 1.3) * _shake
	_tilt.impulse(Vector3(d.z * 0.95, -d.x * 0.45, -d.x * 1.15) * s); _push.impulse(d * Vector3(0.55, 0.0, 0.55) * s + Vector3.DOWN * 0.2 * s)

func landed(impact: float) -> void:
	if impact < 0.6: return
	var s := clampf(impact / 6.0, 0.12, 1.0) * _shake
	_push.impulse(Vector3.DOWN * 1.9 * s); _tilt.impulse(Vector3(-0.75 * s, 0, 0.12 * s))

func footfall(left: bool, v: float) -> void:
	var s: float = _profile.step * _shake * clampf(v / PlayerMotor.SPRINT, 0.15, 1.0)
	if s > 0.0: _push.impulse(Vector3(0.05 if left else -0.05, -0.30, 0.0) * s); _tilt.impulse(Vector3(-0.10, 0.03 if left else -0.03, 0.10 if left else -0.10) * s)

func fall(info: DamageInfo) -> void: _death = PlayerDeath.new(_p, self, info, _reduced)

# ---------------------------------------------------------------- one frame
func update(delta: float) -> void:
	_recoil(delta)
	var f := Engine.get_physics_interpolation_fraction()
	var feet := _p.global_position if _snap else _p.get_global_transform_interpolated().origin
	_filter_ground(feet.y, delta)
	if _death:
		_death.step(delta); global_transform = _death.view(); _finish(delta); return
	var m := _p.motor; var crouch := lerpf(m.crouch_before, m.crouch, f); var lean := lerpf(m.lean_before, m.lean, f)
	var level := Basis(Vector3.UP, _p.yaw)
	_breathing(delta)
	_inertia(level, delta)
	var off := _body_motion(f); var turn := Vector3.ZERO                  # turn: pitch, yaw, roll
	turn += _bob_turn(f) + _tilt.step(delta) + _sway.value * Vector3(1, 0, 1)
	off += _push.step(delta)
	turn.z -= lean * LEAN_ROLL
	off.x += lean * PlayerMotor.LEAN_REACH; off.y -= absf(lean) * 0.05
	var eye := lerpf(EYE_STAND, EYE_CROUCH, crouch)
	eye -= _profile.chest * lerpf(1.0, 0.62, crouch); off.x += _profile.side * (1.0 - absf(lean))
	eye -= m.vault.hump() * 0.36; turn.z += m.vault.hump() * 0.09 * (0.0 if _reduced else 1.0); turn.x -= m.vault.hump() * 0.05 * (0.0 if _reduced else 1.0)
	_follow_aim(delta); _p.weapons.basis = weapon_turn()
	var base := Vector3(feet.x, feet.y + _lift + eye, feet.z)
	global_position = _keep_clear(base, base + level * off)
	basis = Basis.from_euler(Vector3(clampf(_p.pitch - trail.y + turn.x, -1.55, 1.55), _p.yaw - trail.x + turn.y, turn.z), EULER_ORDER_YXZ)
	_finish(delta)

func _finish(delta: float) -> void:
	_lens(delta)
	if _snap or delta <= 0.0: angular_velocity = Vector3.ZERO
	else:
		var q := (_last_basis.inverse() * basis).get_rotation_quaternion()
		angular_velocity = angular_velocity.lerp(q.get_axis() * wrapf(q.get_angle(), -PI, PI) / delta if absf(q.get_angle()) > 1e-6 else Vector3.ZERO, 0.7)
	_last_basis = basis
	if _snap and delta > 0.0: _snap = false

## The direction bullets take: the picture's own orientation plus whatever the body camera still trails.
func aim_basis() -> Basis: return global_basis * weapon_turn() if trail != Vector2.ZERO else global_basis
func weapon_turn() -> Basis: return Basis.from_euler(Vector3(trail.y, trail.x, 0), EULER_ORDER_YXZ)

func _recoil(delta: float) -> void:
	_since_kick += delta
	if _since_kick > 0.07 and _owed != Vector2.ZERO:
		var g := _owed * (1.0 - exp(-delta * 7.5)); _owed -= g; _turn(-g)
		if _owed.length_squared() < 1e-9: _owed = Vector2.ZERO
func _turn(a: Vector2) -> void:
	_p.yaw = wrapf(_p.yaw + a.x, -PI, PI); _p.pitch = clampf(_p.pitch + a.y, -Player.PITCH_LIMIT, Player.PITCH_LIMIT)

## Steps move the feet at once and the eyes a moment later. In the air there is nothing to smooth.
func _filter_ground(y: float, delta: float) -> void:
	if _snap: _feet_y = y; _lift = 0.0; return
	if _p.motor.grounded and not _p.motor.vaulting: _lift = clampf(_lift - (y - _feet_y), -0.45, 0.45)
	_feet_y = y; _lift *= exp(-delta * STAIR_RATE)

func _breathing(delta: float) -> void:
	var effort := _p.motor.sprint
	exertion = clampf(exertion + (effort * 0.16 - (1.0 - effort) * 0.09) * delta, 0.0, 1.0)
	_breath = fmod(_breath + delta * breath_rate(), 2.0)

func _body_motion(f: float) -> Vector3:
	if _bob == 0.0: return Vector3.ZERO
	var s := _p.steps; var ph := lerpf(s.phase_before, s.phase, f); var g := lerpf(s.gait_before, s.gait, f) * _bob
	var run := _p.motor.sprint; var low := 1.0 - 0.45 * _p.motor.crouch; var steady := lerpf(1.0, 0.35, _p.weapons.aim_fraction)
	var up := lerpf(0.024, 0.048, run) * low; var side := lerpf(0.017, 0.030, run)
	var b: float = sin(TAU * _breath) * (0.0022 + 0.0065 * maxf(exertion, _hurt())) * _profile.breath * _bob
	return Vector3(sin(PI * (ph - 0.08)) * side * g * steady, -cos(TAU * (ph - 0.09)) * up * g * steady + b, 0.0)

func _bob_turn(f: float) -> Vector3:
	if _bob == 0.0: return Vector3.ZERO
	var s := _p.steps; var ph := lerpf(s.phase_before, s.phase, f); var run := _p.motor.sprint
	var g := lerpf(s.gait_before, s.gait, f) * _bob * lerpf(1.0, 0.15, _p.weapons.aim_fraction); var tired := maxf(exertion, _hurt())
	var b: float = sin(TAU * _breath - 0.7) * (0.0006 + 0.0052 * tired) * _profile.breath * _bob
	return Vector3(cos(TAU * (ph - 0.02)) * lerpf(0.0012, 0.0050, run) * g + b, 0.0, sin(PI * (ph - 0.08)) * lerpf(0.0045, 0.0125, run) * g)

## Starting, stopping and side-stepping tilt the body: a slow spring whose target is the acceleration.
func _inertia(level: Basis, delta: float) -> void:
	if _bob == 0.0 or delta <= 0.0: return
	var v := level.inverse() * Vector3(_p.velocity.x, 0, _p.velocity.z)
	if not _p.motor.vaulting:
		var a := ((v - _last_v) / delta).limit_length(20.0); var k: float = (0.35 + _profile.inertia) * _bob
		_sway.target = Vector3(clampf(a.z, -18.0, 18.0) * 0.00085 * k, 0.0, -v.x / PlayerMotor.WALK * deg_to_rad(1.25) * _profile.roll * _bob - a.x * 0.0005 * k)
		if _profile.inertia > 0.0: _sway.target.z -= clampf(_p.look_rate.x, -4.0, 4.0) * 0.0055 * _profile.inertia * _bob
	_last_v = v; _sway.step(delta)

## Body camera: the picture is dragged along behind the aim and catches up; aiming tightens the leash.
func _follow_aim(delta: float) -> void:
	var share: float = _profile.trail
	if share <= 0.0 or _reduced: trail = Vector2.ZERO; return
	var tight := clampf(_p.weapons.aim_fraction, 0.0, 1.0); var most := lerpf(deg_to_rad(4.2), deg_to_rad(0.5), tight) * share
	trail += Vector2(-_p.look_rate.x, _p.look_rate.y) * delta * share * lerpf(0.55, 0.12, tight)
	trail = (trail * exp(-delta * lerpf(6.5, 14.0, tight))).limit_length(most)

## The view may leave the body's axis only as far as nothing solid is in the way.
func _keep_clear(from: Vector3, to: Vector3) -> Vector3:
	if from.distance_squared_to(to) < 0.0009: return to
	_clear_q.transform.origin = from; _clear_q.motion = to - from
	return from + (to - from) * _p.get_world_3d().direct_space_state.cast_motion(_clear_q)[0]

# ---------------------------------------------------------------- lens
func _lens(_delta: float) -> void:
	var hip := tan(deg_to_rad(clampf(_fov + _profile.wide, 50.0, 125.0)) * 0.5)
	var w := _p.weapons; var target := 1.0
	if w and w.current: target = lerpf(1.0, w.current.ads_fov_factor, smoothstep(0.0, 1.0, w.aim_fraction))
	zoom = 1.0 / target
	# Lens distortion magnifies the centre; widening the view by the same amount keeps the chosen framing.
	var t := hip * target * _p.fx.lens_compensation(hip * target)
	var v := rad_to_deg(2.0 * atan(t * ASPECT))
	if absf(_cam.fov - v) > 0.001: _cam.fov = v

## Look speed that keeps the hand-to-image ratio constant while zoomed in, times the player's own factor.
func aim_sensitivity() -> float:
	var a := clampf(_p.weapons.aim_fraction, 0.0, 1.0) if _p.weapons else 0.0
	return lerpf(1.0, float(Settings.get_value(&"controls/ads_sensitivity")) / zoom, a)
