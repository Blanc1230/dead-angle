class_name MapLightning
extends DirectionalLight3D
## Distant lightning: groups of two to four pulses at long, irregular intervals. The strike is reported to
## AudioDirector, which returns it as `lightning` and lets the thunder follow after the real delay.
@export var environment: Environment
@export var pause_min := 26.0
@export var pause_max := 75.0
@export var peak := 1.1
var _wait := 14.0
var _pulses: Array[Vector3] = []      ## x start, y length, z strength
var _t := 0.0
var _sky := 1.0
var _force := 1.0
var _rng := RandomNumberGenerator.new()
func _ready() -> void:
	visible = false; light_energy = 0.0; AudioDirector.lightning.connect(flash)
	if environment: _sky = environment.background_energy_multiplier
func flash(strength: float, direction: Vector3) -> void:
	_pulses.clear(); _t = 0.0; _force = clampf(strength, 0.25, 1.0); var at := 0.0
	for i in _rng.randi_range(2, 4): _pulses.append(Vector3(at, _rng.randf_range(0.05, 0.16), _rng.randf_range(0.35, 1.0))); at += _rng.randf_range(0.06, 0.22)
	var flat := Vector3(direction.x, 0, direction.z).normalized() if Vector2(direction.x, direction.z).length() > 0.01 else Vector3(0, 0, 1); global_basis = Basis.looking_at((-flat + Vector3.DOWN * 0.42).normalized())
func _process(delta: float) -> void:
	if _pulses.is_empty():
		_wait -= delta
		if _wait <= 0.0: _wait = _rng.randf_range(pause_min, pause_max); AudioDirector.strike(Vector3(_rng.randf_range(-0.8, 0.8), 0.3, 1.0).normalized(), _rng.randf_range(900.0, 3200.0))
		return
	_t += delta; var e := 0.0
	for p in _pulses: if _t > p.x: e = maxf(e, p.z * exp(-(_t - p.x) / p.y))
	e *= _force * (0.3 if Settings.get_value(&"access/reduced_flash") else 1.0)
	light_energy = e * peak; visible = e > 0.004
	if environment: environment.background_energy_multiplier = _sky * (1.0 + e * 7.0)
	if _t > _pulses[-1].x + 0.9: _pulses.clear(); visible = false; if environment: environment.background_energy_multiplier = _sky
func _exit_tree() -> void: if environment: environment.background_energy_multiplier = _sky
