extends Node3D
## A telephone left on a desk. It rings without sound, creeps a little over the wood, and stops; then somebody tries again.
@export var on_for := 9.0
@export var off_for := 14.0
var _t := 3.0
var _ringing := false
var _home := Vector3.ZERO
var _turn := 0.0
var _voice := 0                          ## the pulse that sounds now
var _buzzes := false
var _screen: MeshInstance3D
var _lit: Material
var _dark: Material
func _ready() -> void:
	_home = position; _turn = rotation.y
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count(): if String(m.mesh.surface_get_material(i).resource_name).contains("screen") or (m.mesh.surface_get_material(i) is BaseMaterial3D and (m.mesh.surface_get_material(i) as BaseMaterial3D).emission_enabled): _screen = m; set_meta(&"s", i); _lit = m.mesh.surface_get_material(i)
	if _lit: _dark = _lit.duplicate(); (_dark as BaseMaterial3D).emission_energy_multiplier = 0.0; _screen.set_surface_override_material(get_meta(&"s"), _dark)
func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_ringing = not _ringing; _t = on_for if _ringing else off_for * randf_range(0.7, 1.5)
		if _screen: _screen.set_surface_override_material(get_meta(&"s"), _lit if _ringing else _dark)
		if not _ringing: position = _home; rotation.y = _turn
	var on := _ringing and fmod(on_for - _t, 2.4) < 1.05
	if on != _buzzes:                    # once per pulse: too far away or behind walls nothing sounds, and then it need not be tried again in every frame
		_buzzes = on
		if on: _voice = AudioDirector.play_attached(&"phone_buzz", self, 0.0, Vector3.ZERO)
		else: AudioDirector.stop(_voice, 0.03)
	if on: var k := on_for - _t; position = _home + Vector3(sin(k * 171.0), 0, cos(k * 149.0)) * 0.0011; rotation.y = _turn + sin(k * 0.7) * 0.05 + sin(k * 160.0) * 0.004
