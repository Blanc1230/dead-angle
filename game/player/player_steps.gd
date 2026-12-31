class_name PlayerSteps
extends Node
## Footfalls by distance walked. One phase drives sound, noise for the AI and the camera's body motion,
## so what is heard always matches what is felt.
const HARDNESS := {&"concrete": 1.0, &"stone": 1.0, &"tile": 1.1, &"metal": 1.35, &"wood": 0.95, &"vinyl": 0.8, &"plastic": 0.9, &"plaster": 1.0,
	&"glass": 1.4, &"wet": 1.1, &"soil": 0.6, &"paper": 0.9, &"carpet": 0.5, &"fabric": 0.45, &"flesh": 0.5}
var phase := 0.0
var phase_before := 0.0
var gait := 0.0                      ## 0 standing .. 1 walking rhythm fully established
var gait_before := 0.0
var _p: Player
var _still := 0.0

func setup(p: Player) -> void: _p = p
func reset() -> void: phase = 0.0; phase_before = 0.0; gait = 0.0; gait_before = 0.0

## How far a footfall carries, in metres of open air.
static func loudness(speed: float, crouch: float, surface: StringName) -> float:
	return 1.83 * pow(maxf(speed, 0.0), 1.4) * lerpf(1.0, 0.75, crouch) * float(HARDNESS.get(surface, 1.0))

static func step_length(speed: float) -> float: return 0.38 + 0.19 * speed

func _physics_process(delta: float) -> void:
	if _p == null: return
	phase_before = phase; gait_before = gait
	var m := _p.motor; var v := m.travelled / delta
	gait = move_toward(gait, clampf(v / 1.1, 0.0, 1.0), delta / 0.28)
	if v < 0.25:
		_still += delta
		# The trailing foot is set down beside the other one when the walk ends.
		if _still > 0.12 and fposmod(phase, 1.0) > 0.35 and _p.alive and m.grounded: phase = ceilf(phase); phase_before = phase; _fall(0.7)
		elif _still > 0.12: phase = roundf(phase); phase_before = phase if gait <= 0.0 else phase_before
		return
	_still = 0.0
	var was := floorf(phase); phase += m.travelled / step_length(v)
	if floorf(phase) > was: _fall(v)

func landed(impact: float) -> void:
	if impact < 0.6: return
	_fall(clampf(impact * 0.9, 1.2, 6.0)); phase = ceilf(phase)

func _fall(v: float) -> void:
	var s: StringName = &"glass" if BreakableGlass.underfoot(_p.global_position) else Surface.of(_p.motor.ground)
	AudioDirector.footstep(s, _p.global_position, v * lerpf(1.0, 0.75, _p.motor.crouch), true)
	Events.noise.emit(_p.global_position, loudness(v, _p.motor.crouch, s), &"step", _p)
	_p.rig.footfall(int(phase) % 2 == 0, v)
