extends Node3D
## The bare body contract for headless AI tests: hitboxes and a muzzle, no skeleton. Tests with --body=real use the real one.
signal footstep(left: bool)
var _aim := Vector3.FORWARD
var actions := {}
func build(_look: int, _personality: StringName, _weapon_id: StringName, _rng: RandomNumberGenerator) -> void:
	for z: Array in [[&"head", 4.0, 0.13, 0.26, 1.64], [&"torso", 1.0, 0.24, 0.72, 1.18], [&"leg", 0.6, 0.2, 0.86, 0.43]]:
		var h := Hitbox.new(); h.zone = z[0]; h.multiplier = z[1]; h.owner_body = get_parent()
		var s := CollisionShape3D.new(); var cs := CapsuleShape3D.new(); cs.radius = z[2]; cs.height = maxf(z[3], z[2] * 2.0); s.shape = cs; s.position.y = z[4]; h.add_child(s); add_child(h)
func locomotion(_local_velocity: Vector3, _stance: StringName, _turn_rate: float) -> void: pass
func aim_at(point: Vector3, _weight: float) -> void: _aim = (point - chest_position()).normalized()
func look_at_point(_point: Vector3, _weight: float) -> void: pass
func action(what: StringName, _seconds := 0.0) -> float: actions[what] = int(actions.get(what, 0)) + 1; return 0.5
func fire() -> void: pass
func _height() -> float: return 0.7 if get_parent().get(&"stance") in [&"crouch", &"sit"] else 1.0
func muzzle_transform() -> Transform3D: return Transform3D(Basis.looking_at(_aim if absf(_aim.y) < 0.98 else Vector3.FORWARD), chest_position() + _aim * 0.6)
func head_position() -> Vector3: return global_position + Vector3.UP * 1.62 * _height()
func chest_position() -> Vector3: return global_position + Vector3.UP * 1.38 * _height()
func die(_info: DamageInfo) -> void: rotation.x = PI * 0.5
func set_quality(_distance: float) -> void: pass
func reach_for(_point: Vector3) -> void: pass
