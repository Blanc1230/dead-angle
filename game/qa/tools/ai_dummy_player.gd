extends CharacterBody3D
## Stand-in for Player in AI tests: same interface, moved by a script. Lets tests decide exactly what there is to see.
var health := 100.0
var max_health := 100.0
var alive := true
var stance: StringName = &"stand"
var lean := 0.0
var light := false
var light_level := -1.0            ## -1: from the map
var aim := Vector3.FORWARD
var immortal := false
var damage_taken := 0.0
var hits := 0
var hit_log: Array = []
var _boxes: Array[Hitbox] = []
func _init() -> void:
	collision_layer = Layers.PLAYER; collision_mask = Layers.SOLID
	var cs := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.3; c.height = 1.8; cs.shape = c; cs.position.y = 0.9; add_child(cs)
	for z: Array in [[&"head", 4.0, 0.11, 0.24, 1.66], [&"torso", 1.0, 0.2, 0.72, 1.2], [&"leg", 0.6, 0.17, 0.86, 0.43]]:
		var h := Hitbox.new(); h.zone = z[0]; h.multiplier = z[1]; h.owner_body = self; var s := CollisionShape3D.new(); var k := CapsuleShape3D.new(); k.radius = z[2]; k.height = z[3]; s.shape = k; s.position.y = z[4]; h.add_child(s); add_child(h); _boxes.append(h)
func height() -> float: return 1.25 if stance == &"crouch" else 1.8
func eye_position() -> Vector3: return global_position + Vector3.UP * (1.10 if stance == &"crouch" else 1.66)
func aim_direction() -> Vector3: return aim
func speed() -> float: return Vector2(velocity.x, velocity.z).length()
func is_light_on() -> bool: return light
func exposure() -> float:
	var l := light_level if light_level >= 0.0 else (Game.map.light_level(global_position + Vector3.UP) if Game.map else 0.5)
	var e := l * (0.78 if stance == &"crouch" else 1.0) * (1.0 + 0.18 * clampf(speed() / 4.0, 0.0, 1.0))
	return clampf(maxf(e + 0.25, 0.85) if light else e, 0.0, 1.0)
func set_stance(s: StringName) -> void:
	stance = s
	for i in 3: (_boxes[i].get_child(0) as Node3D).position.y = [1.66, 1.2, 0.43][i] * (0.68 if s == &"crouch" else 1.0)
func teleport(xf: Transform3D) -> void: global_transform = xf; velocity = Vector3.ZERO
func take_damage(info: DamageInfo) -> void:
	if not alive: return
	hits += 1; damage_taken += info.amount; hit_log.append([info.zone, info.amount]); Events.player_damaged.emit(info, health)
	if immortal: return
	health -= info.amount
	if health <= 0.0: alive = false; Events.player_died.emit(info)
