class_name WeaponUtilities
extends RefCounted
## Left-hand equipment: flash device, decoy noisemaker and field dressing, with the hand work that goes with each.
## The weapon stays in the right hand for a throw and hangs on its sling while a wound is dressed.
const DEFS := {
	&"flash": {name = &"UTIL_FLASH", desc = &"UTILDESC_FLASH", time = 1.16},
	&"decoy": {name = &"UTIL_DECOY", desc = &"UTILDESC_DECOY", time = 1.10},
	&"dressing": {name = &"UTIL_DRESSING", desc = &"UTILDESC_DRESSING", time = 3.1},
}
const HEAL := 45.0
const THROW_SPEED := 10.5
const DEG := PI / 180.0
## Left hand path in camera space: [seconds, palm position, euler degrees, finger pose]
const THROW := [
	[0.00, Vector3.INF, Vector3.ZERO, &"open"], [0.20, Vector3(-0.14, -0.44, -0.16), Vector3(20, -10, 40), &"mag_hold"],
	[0.40, Vector3(-0.085, -0.135, -0.33), Vector3(38, -32, 58), &"mag_hold"], [0.50, Vector3(-0.115, -0.125, -0.31), Vector3(42, -30, 62), &"mag_hold"],
	[0.68, Vector3(-0.27, 0.015, -0.17), Vector3(66, -8, 40), &"mag_hold"], [0.80, Vector3(-0.10, 0.045, -0.50), Vector3(8, -8, 30), &"open"],
	[0.90, Vector3(-0.035, -0.10, -0.50), Vector3(-34, -14, 34), &"open"], [1.16, Vector3.INF, Vector3.ZERO, &""]]
const PIN_AT := 0.46
const RELEASE_AT := 0.775
var rig: WeaponRig
var id: StringName = &""
var t := 0.0
var hand := Transform3D()
var finger_pose: StringName = &"open"
var work_pos := Vector3.ZERO
var work_rot := Vector3.ZERO
var hand_r := Transform3D()               ## right palm while right_busy
var right_busy := false
var elbow_out := 0.0                      ## 1 lifts the left elbow to the side, forearm level in front of the chest
var pose_r: StringName = &"rifle_grip"
var _held: Node3D
var _band: MeshInstance3D
var _spent := false
var _pinned := false
var _wraps := 0
var _pool: Array[UtilityDevice] = []
func begin(utility: StringName) -> bool:
	if not DEFS.has(utility): push_error("Unknown utility %s" % utility); return false
	if utility == &"dressing" and _missing_health() < 1.0: rig.motion.bump(Vector3(0, -0.004, 0), Vector3(-1.0, 1.5, 1.5)); rig.sound(&"empty_pouch"); return false
	id = utility; t = 0.0; _spent = false; _pinned = false; _wraps = 0
	_held = UtilityModels.make(utility); rig.add_child(_held); _held.visible = false
	for m: MeshInstance3D in _held.find_children("*", "MeshInstance3D", true, false): ViewShading.clip_safe(m)
	return true
func uses_hand() -> bool: return id != &""
func may_cancel() -> bool: return id == &"" or not _pinned
func cancel() -> void:
	if _held: _held.queue_free(); _held = null
	if _band: _band.queue_free(); _band = null
	id = &""; work_pos = Vector3.ZERO; work_rot = Vector3.ZERO; right_busy = false; elbow_out = 0.0
## Returns false when finished.
func step(dt: float) -> bool:
	if id == &"": return false
	t += dt; var end: float = DEFS[id].time
	if id == &"dressing": _dress(dt)
	else: _throw()
	if t >= end: cancel(); return false
	return true

func _throw() -> void:
	var u := smoothstep(0.0, 0.32, t) * (1.0 - smoothstep(0.86, 1.14, t))
	work_pos = Vector3(0.035, -0.045, 0.045) * u; work_rot = Vector3(-7, -9, -13) * u
	_sample(THROW)
	if _held: _held.visible = t > 0.17 and not _spent; _held.transform = hand * _in_palm()
	if not _pinned and t >= PIN_AT:
		_pinned = true; rig.sound(&"pin"); var p := _held.find_child("Pin", false, false) as Node3D
		if p: p.visible = false
	if not _spent and t >= RELEASE_AT: _spent = true; _release()

static func _in_palm() -> Transform3D:      # the body lies across the fingers, under the palm
	return Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, -0.028, -0.035))

func _release() -> void:
	var cam := rig.global_transform; var at := cam * hand * _in_palm(); var fwd := -cam.basis.z
	var space := rig.get_world_3d().direct_space_state; var q := PhysicsRayQueryParameters3D.create(cam.origin, at.origin + (at.origin - cam.origin).normalized() * 0.06, Layers.SOLID)
	if not space.intersect_ray(q).is_empty(): at.origin = cam.origin + fwd * 0.12       # never throw through a wall the hand reaches into
	var side := cam.basis.x; var arc := Vector3.UP * lerpf(2.6, 0.9, clampf(-fwd.y * 1.6, 0.0, 1.0)); var body: Vector3 = rig.host.velocity if rig.host else Vector3.ZERO
	# the hand is left of the eye: aim so that the arc crosses the line of sight about eight metres out
	var aim := (cam.origin + fwd * 8.0 - at.origin).normalized()
	_device().launch(id, at, aim * THROW_SPEED + arc + body * 0.7, side * randf_range(-14.0, -8.0) + Vector3(randf_range(-3, 3), randf_range(-3, 3), 0), rig.host)
	rig.sound(&"throw"); rig.utility_spent(); rig.motion.bump(Vector3(0.002, -0.004, 0.004), Vector3(-1.4, -1.0, 1.0))
func _device() -> UtilityDevice:
	for d in _pool:
		if is_instance_valid(d) and not d.busy: return d
	var n := UtilityDevice.new(); rig.debris.add_child(n); _pool.append(n); return n

## The weapon hangs on its sling, the left forearm comes up and the right hand wraps it.
func _dress(dt: float) -> void:
	var down := smoothstep(0.0, 0.42, t) * (1.0 - smoothstep(2.62, 3.05, t))
	work_pos = Vector3(0.06, -0.40, 0.10) * down; work_rot = Vector3(-48, 14, 20) * down
	var view := rig.slots[rig.active].view; var grip_l := rig.motion.pose * view.left_grip(); var grip_r := rig.motion.pose * view.grip_r
	# left arm across the chest, fist closed, forearm rising to the right
	var shown := Transform3D(Basis.looking_at(Vector3(0.93, 0.20, -0.30).normalized(), Vector3(-0.10, 0.78, 0.62)), Vector3(0.085, -0.070, -0.325) + Vector3(0, 0.004 * sin(t * 5.0), 0))
	if t < 0.55: hand = _mix(grip_l, shown, (t - 0.10) / 0.45)
	else: hand = _mix(shown, grip_l, (t - 2.55) / 0.42)
	finger_pose = &"pump" if t > 0.12 and t < 2.62 else view.pose_l
	elbow_out = smoothstep(0.1, 0.55, t) * (1.0 - smoothstep(2.55, 2.97, t))
	# right hand: pouch, two and a half turns towards the elbow, a firm press, back to the grip
	var arm := rig.arms.forearm_frame(rig.arms.left); var wrap := clampf((t - 0.86) / 1.36, 0.0, 1.0); var a := 1.1 - wrap * TAU * 2.5
	var centre := arm.origin + arm.basis.z * lerpf(-0.055, 0.025, wrap); var press := sin(PI * clampf((t - 2.26) / 0.26, 0.0, 1.0)) * 0.012
	var side := (arm.basis.x * cos(a) + arm.basis.y * sin(a)); var at := centre + side * Vector2(0.088 - press, 0.080 - press).length() * 0.74 + Vector3(0.012, -0.004, 0.008)
	var wobble := Vector3(0.30 * sin(a), 0.22 * cos(a), 0.35 * cos(a))
	var turning := Transform3D(Basis.looking_at(Vector3(-0.72, 0.12, -0.68).normalized(), Vector3(0.25, 0.88, 0.40)) * Basis.from_euler(wobble), at)
	var pouch := Transform3D(Basis.from_euler(Vector3(20, 14, -40) * DEG), Vector3(0.17, -0.46, -0.16))
	if t < 0.50: hand_r = _mix(grip_r, pouch, (t - 0.18) / 0.32)
	elif t < 0.86: hand_r = _mix(pouch, turning, (t - 0.50) / 0.36)
	elif t < 2.52: hand_r = turning
	else: hand_r = _mix(turning, grip_r, (t - 2.52) / 0.44)
	right_busy = t > 0.18 and t < 2.96; pose_r = &"mag_hold" if t < 2.2 else (&"flat" if t < 2.52 else view.pose_r)
	if _held: _held.visible = t > 0.44 and t < 2.24; _held.transform = hand_r * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.FORWARD, 0.4), Vector3(0, -0.030, -0.040)).scaled_local(Vector3.ONE * lerpf(1.0, 0.70, wrap))
	if _band == null: _band = UtilityModels.band(); rig.add_child(_band); ViewShading.clip_safe(_band)
	_band.visible = wrap > 0.02 and t < 3.02; var length := 0.082 * wrap + 0.004
	_band.transform = Transform3D(Basis(arm.basis.x, arm.basis.z, -arm.basis.y), arm.origin + arm.basis.z * -0.055).scaled_local(Vector3(1.075, length, 1.075))      # over the folds of the sleeve
	var turn := int(wrap * 2.5)
	if t > 0.86 and turn >= _wraps and _wraps < 3: _wraps += 1; rig.sound(&"wrap"); rig.motion.bump(Vector3(0.0, 0.002, 0.001), Vector3(0.6, -0.5, 0.8))
	if not _spent and t >= 2.26: _spent = true; _pinned = true; rig.sound(&"wrap_end"); rig.utility_spent()
	if _spent: _heal(HEAL * minf(dt, DEFS[id].time - t + dt) / (float(DEFS[id].time) - 2.26))
static func mix_palm(a: Transform3D, b: Transform3D, f: float) -> Transform3D:
	var u := smoothstep(0.0, 1.0, f); return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), u)), a.origin.lerp(b.origin, u))
static func _mix(a: Transform3D, b: Transform3D, f: float) -> Transform3D:
	var u := clampf(f, 0.0, 1.0); u = u * u * (3.0 - 2.0 * u); return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), u)), a.origin.lerp(b.origin, u) + Vector3(-0.02, -0.02, 0) * sin(PI * u))
func _missing_health() -> float:
	var h: Variant = rig.host.get(&"health") if rig.host else null; var m: Variant = rig.host.get(&"max_health") if rig.host else null
	return float(m) - float(h) if h != null and m != null else 0.0
func _heal(amount: float) -> void:
	if amount <= 0.0 or rig.host == null: return
	if rig.host.has_method(&"heal"): rig.host.call(&"heal", amount)
	else: rig.host.set(&"health", minf(float(rig.host.get(&"health")) + amount, float(rig.host.get(&"max_health"))))

func _sample(keys: Array) -> void:
	var i := 0
	while i < keys.size() - 2 and t >= float(keys[i + 1][0]): i += 1
	var a: Array = keys[i]; var b: Array = keys[i + 1]; var f := clampf((t - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	var grip := rig.motion.pose * rig.slots[rig.active].view.left_grip()
	var x := _key(a, grip); var y := _key(b, grip); var before := _key(keys[i - 1], grip) if i > 0 else x; var after := _key(keys[i + 2], grip) if i + 2 < keys.size() else y
	hand = Transform3D(Basis(x.basis.get_rotation_quaternion().slerp(y.basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, f))), x.origin.cubic_interpolate(y.origin, before.origin, after.origin, f))
	finger_pose = b[3] if b[3] != &"" else rig.slots[rig.active].view.pose_l
static func _key(k: Array, grip: Transform3D) -> Transform3D:
	return grip if (k[1] as Vector3).x == INF else Transform3D(Basis.from_euler((k[2] as Vector3) * DEG), k[1])
