extends QAHands
## Hands of a person instead of a test tool. The view moves in small ballistic jumps that land beside the target and are corrected after
## a glance, moving targets are followed late, fear makes everything worse, and the trigger is pulled when it looks about right.
var skill: Dictionary
var stress := 0.0                      ## 0 calm .. 1 being shot at
var _plan := Vector2.ZERO              ## where this movement will really end
var _plan_for := Vector3.INF
var _replan := 0.0
var _seen_at := Vector3.INF            ## the target as the eye knew it a moment ago
var _wobble := Vector2.ZERO
var _rest := 0.0
var _hold := 0.0
var _lost := 0.0

func _init(b: QABot, s: Dictionary, seed_: int) -> void:
	super(b); skill = s; _rng.seed = seed_

func look_at(point: Vector3, delta: float, urgency := 1.0) -> void:
	if not point.is_finite() or (point - bot.eye()).length_squared() < 0.0004: return
	var fresh := _seen_at == Vector3.INF or _seen_at.distance_to(point) > 1.2
	_seen_at = point if fresh else _seen_at.lerp(point, 1.0 - exp(-delta / float(skill.lag)))
	var want := angles((_seen_at - bot.eye()).normalized()); var have := angles(bot.player.aim_direction())
	_replan -= delta
	if fresh or _replan <= 0.0:
		var gap := Vector2(wrapf(want.x - have.x, -PI, PI), want.y - have.y); var miss: float = gap.length() * float(skill.flick) * (1.0 + stress)
		_plan = want + Vector2(_rng.randfn(), _rng.randfn() * 0.7) * miss; _replan = _rng.randf_range(0.16, 0.30) / clampf(urgency, 0.5, 1.3)
	else: _plan += Vector2(wrapf(want.x - _plan.x, -PI, PI), want.y - _plan.y) * minf(delta * 3.0, 1.0)
	_wobble = _wobble.lerp(Vector2(_rng.randfn(), _rng.randfn()) * deg_to_rad(float(skill.wobble)) * 3.4 * (1.0 + 1.6 * stress), minf(delta * 5.0, 1.0))
	var e := Vector2(wrapf(_plan.x - have.x, -PI, PI), _plan.y - have.y) + _wobble * 0.5
	var goal := (e * float(skill.gain) * urgency).limit_length(float(skill.turn) * urgency)
	_speed = _speed.move_toward(goal, float(skill.turn) * 9.0 * delta); var turn := _speed * delta; bot.cmd.look = Vector2(-turn.x, turn.y)
	var real := angles((point - bot.eye()).normalized()); error_deg = rad_to_deg(Vector2(wrapf(real.x - have.x, -PI, PI), real.y - have.y).length())

## `steady`: seconds since he decided to shoot at this person.
func engage(point: Vector3, radius: float, steady: float, delta: float) -> void:
	var rig: WeaponRig = bot.rig; var range_m := bot.eye().distance_to(point); var clear := rig.muzzle_blocked() < 0.3
	look_at(point + _correction(point, range_m) * 0.8 if clear else point, delta, 1.15)
	bot.cmd.aim = range_m > float(skill.hip); _rest = maxf(_rest - delta, 0.0); _hold = maxf(_hold - delta, 0.0); _swap_wait = maxf(_swap_wait - delta, 0.0)
	if rig.is_reloading(): return
	if rig.ammo_in_magazine <= 0 and not rig.chambered:
		if _swap_wait <= 0.0: _swap_wait = 1.6; _switch()
		return
	if steady < 0.0: return
	if bot.cmd.aim and rig.aim_fraction < 0.8 and range_m > 5.0 and stress < 0.7: return
	var tolerance := rad_to_deg(atan2(radius, maxf(range_m, 1.2))) * float(skill.sloppy) * (1.0 + stress * 0.6) + 0.25
	var on := bore_error(point) < tolerance if range_m > 1.5 else error_deg < 14.0
	var auto: bool = rig.fire_mode() == WeaponData.Mode.AUTO
	if _hold > 0.0: bot.cmd.fire_held = true; return
	if not on or not clear or _rest > 0.0: return
	bot.cmd.fire_pressed = true; bot.cmd.fire_held = true; shots += 1
	_hold = _rng.randf_range(0.12, 0.34) if auto else 0.05; _rest = _hold + _rng.randf_range(0.8, 1.35) * float(skill.click)

func maintain(delta: float) -> void:
	_trigger = 0.0; _reload_wait -= delta; _swap_wait = maxf(_swap_wait - delta, 0.0); _rest = 0.0; _hold = 0.0
	var rig: WeaponRig = bot.rig
	if rig.is_reloading() or rig.current == null or _reload_wait > 0.0: return
	if rig.current.slot == 2 and bot.rounds.get(1, 0) > 0: bot.cmd.slot = 1; _reload_wait = 1.2; return
	if rig.ammo_spare > 0 and rig.ammo_in_magazine < rig.current.magazine * 0.6: bot.cmd.reload = true; _reload_wait = 1.0
	elif rig.ammo_spare == 0 and rig.ammo_in_magazine == 0 and rig.current.slot == 1: bot.cmd.slot = 2; _reload_wait = 1.0
