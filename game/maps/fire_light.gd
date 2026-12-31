extends OmniLight3D
## Gas fire flicker: three detuned waves, never periodic to the eye. The light never moves, so its shadow map stays cached.
@export var strength := 0.22
var _t := randf() * 50.0
var _base := 1.0
func _ready() -> void: _base = light_energy
func _process(delta: float) -> void:
	_t += delta; var n := sin(_t * 7.3) * 0.45 + sin(_t * 12.7 + 1.1) * 0.3 + sin(_t * 3.1 + 0.4) * 0.5
	light_energy = _base * (1.0 + n * strength * (0.35 if Settings.get_value(&"access/reduced_flash") else 1.0))
