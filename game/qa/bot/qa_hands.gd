class_name QAHands
extends RefCounted
## The bot's arms and eyes: turns the view with human speed, acceleration and tremor, and pulls the trigger.
var gain := 13.0                   ## 1/s, how eagerly the error is removed
var max_speed := 9.0               ## rad/s; a fast flick by a practised player
const MAX_ACCEL := 90.0
const TREMOR_DEG := 0.28
const PRESS := 0.045
const REST_SEMI := 0.085
const RELOAD_AT := 0.34
var bot: QABot
var error_deg := 180.0             ## angle between the aim and the last requested point
var shots := 0
var _speed := Vector2.ZERO
var _tremor := Vector2.ZERO
var _trigger := 0.0
var _swap_wait := 0.0
var _reload_wait := 0.0
var _rng := RandomNumberGenerator.new()

func _init(b: QABot) -> void: bot = b; _rng.seed = 7

static func angles(d: Vector3) -> Vector2: return Vector2(atan2(-d.x, -d.z), asin(clampf(d.y, -1.0, 1.0)))

func look_at(point: Vector3, delta: float, urgency := 1.0) -> void:
	var to := point - bot.eye()
	if to.length_squared() < 0.0004: return
	var want := angles(to.normalized()); var have := angles(bot.player.aim_direction())
	_tremor = _tremor.lerp(Vector2(_rng.randfn(), _rng.randfn()) * deg_to_rad(TREMOR_DEG) * 3.0, minf(delta * 6.0, 1.0))
	var e := Vector2(wrapf(want.x - have.x, -PI, PI), want.y - have.y)
	error_deg = rad_to_deg(e.length())
	var goal := ((e + _tremor * 0.3) * gain * urgency).limit_length(max_speed * urgency)
	_speed = _speed.move_toward(goal, MAX_ACCEL * delta)
	var turn := _speed * delta
	bot.cmd.look = Vector2(-turn.x, turn.y)

## Aims at and shoots the visible target. `steady` is how long it has been in view.
func engage(point: Vector3, radius: float, steady: float, delta: float) -> void:
	var rig: WeaponRig = bot.rig; var range_m := bot.eye().distance_to(point); var clear := rig.muzzle_blocked() < 0.3
	look_at(point + _correction(point, range_m) if clear else point, delta, 1.25)
	bot.cmd.aim = range_m > 1.3
	_trigger = maxf(_trigger - delta, 0.0); _swap_wait = maxf(_swap_wait - delta, 0.0)
	if rig.is_reloading(): return
	if rig.ammo_in_magazine <= 0 and not rig.chambered:
		if _swap_wait <= 0.0: _swap_wait = 1.4; _switch()
		return
	if steady < bot.reaction: return
	if bot.cmd.aim and rig.aim_fraction < 0.75 and range_m > 5.0: return
	# beside the muzzle the angle of the barrel means nothing, farther out it is the only thing that counts
	var on_target := clear and error_deg < 12.0 if range_m < 1.5 else bore_error(point) < rad_to_deg(atan2(radius if range_m > 3.0 else 0.24, range_m)) * 1.05
	if not on_target and _trigger < REST_SEMI: return
	# short presses work in every fire mode
	if _trigger <= 0.0: _trigger = PRESS + REST_SEMI; bot.cmd.fire_pressed = true; shots += 1
	bot.cmd.fire_held = _trigger > REST_SEMI

## The sight still rides above the eye's line after a shot. A shooter drags it back onto the target, so does the bot.
func _correction(point: Vector3, range_m: float) -> Vector3:
	if bot.rig.aim_fraction < 0.5 or range_m < 2.0: return Vector3.ZERO
	var b := bot.rig.bore_ray(); return (point - (b[0] + b[1] * range_m)).limit_length(range_m * 0.08) * 0.75

## Angle between the barrel and the target, which is what decides a hit. The eye settles before the weapon does.
func bore_error(point: Vector3) -> float:
	var b := bot.rig.bore_ray(); return rad_to_deg(b[1].angle_to(point - b[0]))

## An empty weapon under fire: the sidearm is faster than a reload.
func _switch() -> void:
	var other := 2 if bot.rig.current and bot.rig.current.slot == 1 else 1
	if bot.rounds.get(other, 1) > 0: bot.cmd.slot = other
	else: bot.cmd.reload = true

## Between fights: back to the main weapon, top up the magazine.
func maintain(delta: float) -> void:
	_trigger = 0.0; _reload_wait -= delta; _swap_wait = maxf(_swap_wait - delta, 0.0)
	var rig: WeaponRig = bot.rig
	if rig.is_reloading() or rig.current == null or _reload_wait > 0.0: return
	var slot := rig.current.slot
	if slot == 2 and bot.rounds.get(1, 0) > 0: bot.cmd.slot = 1; _reload_wait = 1.0; return
	if rig.ammo_spare > 0 and rig.ammo_in_magazine < rig.current.magazine * RELOAD_AT: bot.cmd.reload = true; _reload_wait = 0.8
	elif rig.ammo_spare == 0 and rig.ammo_in_magazine == 0 and slot == 1: bot.cmd.slot = 2; _reload_wait = 1.0
func busy() -> bool: return bot.rig.is_reloading()
