class_name DamageInfo
extends RefCounted
var amount := 0.0
var position := Vector3.ZERO
var direction := Vector3.FORWARD
var normal := Vector3.UP
var zone: StringName = &"torso"     ## head, torso, vest, arm, leg
var source: Node = null
var weapon_id: StringName = &""
var impulse := 0.0
