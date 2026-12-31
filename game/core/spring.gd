class_name Spring3
extends RefCounted
## Semi-implicit damped spring. Frame-rate independent through fixed sub-steps.
var value := Vector3.ZERO
var velocity := Vector3.ZERO
var target := Vector3.ZERO
var stiffness: float
var damping: float
func _init(k := 120.0, d := 14.0) -> void:
	stiffness = k; damping = d
func impulse(v: Vector3) -> void:
	velocity += v
func step(delta: float) -> Vector3:
	var left := minf(delta, 0.1)
	while left > 0.0:
		var h := minf(left, 1.0 / 240.0)
		velocity += ((target - value) * stiffness - velocity * damping) * h
		value += velocity * h
		left -= h
	return value
func reset(v := Vector3.ZERO) -> void:
	value = v; target = v; velocity = Vector3.ZERO
