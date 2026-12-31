class_name Hitbox
extends Area3D
## A damageable body zone. owner_body must implement take_damage(info: DamageInfo).
@export var zone: StringName = &"torso"
@export var multiplier := 1.0
var owner_body: Node = null
func _init() -> void:
	collision_layer = Layers.HITBOX; collision_mask = 0; monitoring = false; monitorable = true
	set_meta(&"surface", &"flesh")
func hit(info: DamageInfo) -> void:
	if owner_body and owner_body.has_method(&"take_damage"):
		info.zone = zone; info.amount *= multiplier; owner_body.take_damage(info)
