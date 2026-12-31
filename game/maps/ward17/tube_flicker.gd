extends Node3D
## One failing fluorescent tube. It burns steadily for a while, stumbles a few times, now and then stays dark for a moment.
## The rhythm is random but never fast: at most six changes in a stumble. With reduced flashing the lamp only dims slowly.
@export var lamp: Light3D
@export var tube: MeshInstance3D
@export var steady := Vector2(5.0, 16.0)          ## seconds between stumbles
@export var dark := Vector2(0.6, 3.2)
var _full := 1.0
var _wait := 2.0
var _left := 0
var _lit := true
var _glow := {}
func _ready() -> void:
	if lamp: _full = lamp.light_energy
	if tube:
		for i in tube.mesh.get_surface_count():
			var m := tube.get_active_material(i) as BaseMaterial3D
			if m and m.emission_enabled: var off := m.duplicate() as BaseMaterial3D; off.emission_energy_multiplier = m.emission_energy_multiplier * 0.035; _glow[i] = [m, off]
	_wait = randf_range(1.0, steady.y)
func _process(delta: float) -> void:
	_wait -= delta
	if Settings.get_value(&"access/reduced_flash"):
		if not _lit: _switch_to(true)
		lamp.light_energy = _full * (0.82 + 0.12 * sin(Time.get_ticks_msec() * 0.0004)); return
	if _wait > 0.0: return
	if _left <= 0: _left = 2 * randi_range(1, 3); _wait = 0.0
	_switch_to(not _lit); _left -= 1
	if _left <= 0:                                      # as a block: in one line the elif would belong to the inner if
		_wait = randf_range(steady.x, steady.y)
		if not _lit: _switch_to(true)
	elif not _lit:
		_wait = randf_range(dark.x, dark.y) if randf() < 0.16 else randf_range(0.05, 0.16)
		if _wait > 0.4: AudioDirector.lamp_hum(global_position, false)      # it stays dark, so its hum ends as well
	else: _wait = randf_range(0.06, 0.42)
func _switch_to(on: bool) -> void:
	_lit = on; var k := randf_range(0.82, 1.0)
	if lamp: lamp.light_energy = _full * (k if on else 0.015)
	for i: int in _glow: tube.set_surface_override_material(i, _glow[i][0 if on else 1])
	AudioDirector.ballast(global_position, on, 0.9 if on else 0.6)
	if on: AudioDirector.lamp_hum(global_position, true)
