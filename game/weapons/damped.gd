class_name Damped3
extends RefCounted
## Damped spring advanced with its exact closed-form solution, so one step of 33 ms equals four of 8 ms.
## Core's Spring3 integrates numerically; weapon recoil has to land on the same frame at any frame rate.
var value := Vector3.ZERO
var velocity := Vector3.ZERO
var target := Vector3.ZERO
var omega: float            ## natural frequency, rad/s
var zeta: float             ## damping ratio, below 1 overshoots
func _init(w := 12.0, z := 0.7) -> void:
	omega = w; zeta = z
func step(dt: float) -> Vector3:
	if dt <= 0.0: return value
	var x := value - target
	if zeta < 0.999:
		var zw := zeta * omega; var wd := omega * sqrt(1.0 - zeta * zeta)
		var e := exp(-zw * dt); var c := cos(wd * dt); var s := sin(wd * dt) / wd
		value = target + (x * c + (velocity + x * zw) * s) * e
		velocity = (velocity * c - (x * (omega * omega) + velocity * zw) * s) * e
	else:
		var e := exp(-omega * dt); var a := velocity + x * omega
		value = target + (x + a * dt) * e
		velocity = (velocity - a * (omega * dt)) * e
	return value
## Adds the velocity that makes a resting spring peak at exactly `peak`.
func kick(peak: Vector3) -> void:
	velocity += peak * launch(omega, zeta)
static func launch(w: float, z: float) -> float:
	var q := minf(z, 0.995); return w * exp(q / sqrt(1.0 - q * q) * acos(q))
func reset(v := Vector3.ZERO) -> void:
	value = v; target = v; velocity = Vector3.ZERO
