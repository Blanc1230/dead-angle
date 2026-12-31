class_name ArmsRig
extends Node3D
## First-person arms: analytic two-bone IK to palm targets plus blended finger poses. OWNER: weapons.
## Independent of bone axes: every frame of reference is measured from the rest pose of the skeleton.
const POSE_FILE := "res://assets/weapons/arms/poses.json"
const FINGERS: Array[String] = ["thumb", "index", "middle", "ring", "pinky"]
## Curl in degrees per joint, used for any pose the arms asset does not provide.
const CURL := {
	&"rifle_grip": {thumb = [18, 22, 18], index = [14, 26, 18], middle = [58, 72, 40], ring = [62, 74, 42], pinky = [64, 72, 40]},
	&"pistol_grip": {thumb = [8, 12, 10], index = [12, 24, 18], middle = [60, 74, 42], ring = [64, 76, 42], pinky = [64, 74, 40]},
	&"handguard": {thumb = [10, 24, 24], index = [34, 48, 30], middle = [36, 50, 30], ring = [38, 50, 30], pinky = [38, 48, 28]},
	&"c_clamp": {thumb = [4, 14, 16], index = [30, 46, 28], middle = [36, 50, 30], ring = [40, 52, 30], pinky = [42, 50, 28]},
	&"pistol_support": {thumb = [6, 10, 8], index = [44, 58, 34], middle = [48, 60, 34], ring = [50, 60, 34], pinky = [50, 58, 32]},
	&"pump": {thumb = [12, 24, 22], index = [36, 50, 30], middle = [38, 52, 30], ring = [40, 52, 30], pinky = [40, 50, 28]},
	&"mag_hold": {thumb = [16, 22, 18], index = [22, 34, 22], middle = [40, 50, 30], ring = [44, 52, 30], pinky = [44, 50, 28]},
	&"shell_hold": {thumb = [28, 34, 26], index = [40, 44, 26], middle = [44, 48, 28], ring = [54, 60, 34], pinky = [58, 62, 36]},
	&"open": {thumb = [2, 6, 6], index = [6, 10, 6], middle = [8, 10, 6], ring = [10, 12, 8], pinky = [10, 12, 8]},
	&"relaxed": {thumb = [12, 16, 12], index = [20, 28, 16], middle = [26, 34, 20], ring = [30, 38, 22], pinky = [32, 38, 22]},
	&"flat": {thumb = [0, 0, 0], index = [0, 2, 2], middle = [0, 2, 2], ring = [0, 2, 2], pinky = [0, 2, 2]},
}
class Arm extends RefCounted:
	var sign := 1.0                       ## +1 right, -1 left
	var upper := -1; var fore := -1; var hand := -1
	var upper_rest: Transform3D; var fore_rest: Transform3D; var hand_rest: Transform3D; var parent_rest: Transform3D
	var l1 := 0.3; var l2 := 0.27
	var bend: Vector3                     ## direction the elbow points to in the rest pose
	var palm: Transform3D                 ## palm frame in hand space: -Z fingers, +Y back of the hand
	var hang: Vector3                     ## where the elbow likes to hang
	var pole: Vector3                     ## the same with whatever the hand is doing at the moment
	var shoulder: Vector3                 ## carried forward of the rest pose, as behind a raised weapon
	var ease := 0.10                      ## metres; how strongly the elbow prefers `pole` over a straight wrist
	var drop := 0.0                       ## the same added by free movements, a throw for example, where no weapon ties the hand
	var bones: PackedInt32Array = []      ## finger bones, three per finger
	var axis: PackedVector3Array = []     ## curl axis of each finger bone in its own rest space
	var rest: Array[Quaternion] = []
	var from: Array[Quaternion] = []; var to: Array[Quaternion] = []
	var pose: StringName = &""; var blend := 1.0; var speed := 8.0
	var trigger := 0.0
	var elbow_at := Vector3.ZERO; var wrist_at := Vector3.ZERO
	var dirty := true
var skeleton: Skeleton3D
var right := Arm.new()
var left := Arm.new()
var ready_to_use := false
var _poses: Dictionary = {}

func _ready() -> void: setup()

func setup() -> bool:
	if ready_to_use: return true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	skeleton = find_children("*", "Skeleton3D", true, false).front() as Skeleton3D
	if skeleton == null: return false
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		ViewShading.clip_safe(m); m.extra_cull_margin = 0.5
	_load_poses()
	ready_to_use = _index(right, "R", 1.0) and _index(left, "L", -1.0)
	stance(false)
	if ready_to_use: set_pose(right, &"rifle_grip", 99.0); set_pose(left, &"handguard", 99.0)
	else: push_error("Arms skeleton does not follow the bone contract")
	return ready_to_use

func _index(a: Arm, side: String, s: float) -> bool:
	a.sign = s; a.upper = _bone("upper_arm", side); a.fore = _bone("forearm", side); a.hand = _bone("hand", side)
	if a.upper < 0 or a.fore < 0 or a.hand < 0: return false
	a.upper_rest = skeleton.get_bone_global_rest(a.upper); a.fore_rest = skeleton.get_bone_global_rest(a.fore); a.hand_rest = skeleton.get_bone_global_rest(a.hand)
	var p := skeleton.get_bone_parent(a.upper); a.parent_rest = skeleton.get_bone_global_rest(p) if p >= 0 else Transform3D()
	var so := a.upper_rest.origin; var eo := a.fore_rest.origin; var wo := a.hand_rest.origin
	a.l1 = so.distance_to(eo); a.l2 = eo.distance_to(wo)
	var along := (wo - so).normalized(); var off := (eo - so) - along * (eo - so).dot(along)
	a.bend = off.normalized() if off.length() > 0.012 else _perp(Vector3(0.25 * s, -1, 0.35), along)
	a.shoulder = Vector3(0.24, -0.16, 0.34); a.ease = 0.25; a.hang = Vector3(0.6 * s, -1.0, 0.25); a.pole = a.hang
	var fwd := Vector3.ZERO; var root_at := {}
	for f: String in FINGERS:
		for k in 3:
			var b := _bone("%s.0%d" % [f, k + 1], side)
			if b < 0: return false
			a.bones.append(b); a.rest.append(skeleton.get_bone_rest(b).basis.get_rotation_quaternion())
			if k == 0: root_at[f] = a.hand_rest.affine_inverse() * skeleton.get_bone_global_rest(b).origin
	fwd = ((root_at.middle + root_at.ring) as Vector3) * 0.5
	var across: Vector3 = root_at.index - root_at.pinky; var back := fwd.normalized().cross(across.normalized()) * s
	back = back.normalized()
	a.palm = Transform3D(Basis.looking_at(fwd.normalized(), back), fwd * 0.62 - back * 0.02)
	var key := &"palm_r" if s > 0 else &"palm_l"
	if has_meta(key) and get_meta(key) is Transform3D: a.palm = get_meta(key)
	var curl_hand := fwd.normalized().cross(-back).normalized()          # in hand space
	for i in a.bones.size():
		var g := skeleton.get_bone_global_rest(a.bones[i]).basis.orthonormalized()
		var ax := (g.inverse() * a.hand_rest.basis.orthonormalized() * curl_hand).normalized()
		if i < 3:       # the thumb closes across the palm
			var thumb := (skeleton.get_bone_global_rest(a.bones[1]).origin - skeleton.get_bone_global_rest(a.bones[0]).origin).normalized()
			var inward := (a.hand_rest.basis.orthonormalized() * (-across.normalized() - back * 0.9)).normalized()
			ax = (g.inverse() * thumb.cross(inward)).normalized()
		a.axis.append(ax)
	a.from = a.rest.duplicate(); a.to = a.rest.duplicate(); return true

func _bone(n: String, side: String) -> int:
	for form: String in ["%s.%s", "%s_%s", "%s%s"]:
		var i := skeleton.find_bone(form % [n, side])
		if i >= 0: return i
	return skeleton.find_bone(("%s.%s" % [n, side]).replace(".", "_"))

func _load_poses() -> void:
	if not FileAccess.file_exists(POSE_FILE): return
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(POSE_FILE))
	if j is Dictionary: _poses = j

## Finger pose by name. rate is in blends per second.
func set_pose(a: Arm, pose: StringName, rate := 8.0) -> void:
	if a.pose == pose: return
	a.pose = pose; a.speed = rate; a.dirty = true
	var instant := rate >= 90.0; a.blend = 1.0 if instant else 0.0
	for i in a.bones.size():
		a.to[i] = _target(a, pose, i); a.from[i] = a.to[i] if instant else skeleton.get_bone_pose_rotation(a.bones[i])

func _target(a: Arm, pose: StringName, i: int) -> Quaternion:
	var finger: String = FINGERS[i / 3]; var k := i % 3
	var set_: Variant = _poses.get(String(pose))
	if set_ is Dictionary:
		var side := "R" if a.sign > 0 else "L"
		for key: String in ["%s.0%d.%s" % [finger, k + 1, side], "%s.0%d" % [finger, k + 1], skeleton.get_bone_name(a.bones[i])]:
			if (set_ as Dictionary).has(key): var q: Array = set_[key]; return Quaternion(q[0], q[1], q[2], q[3]).normalized()
	var c: Array = (CURL.get(pose, CURL[&"relaxed"]) as Dictionary)[finger]
	return a.rest[i] * Quaternion(a.axis[i], deg_to_rad(c[k]))

## Where the left shoulder is carried: square behind a pistol, turned forward behind a long weapon.
func stance(pistol: bool) -> void:
	if has_meta(&"trial"): return
	left.shoulder = Vector3(-0.20, -0.25, 0.12) if pistol else Vector3(-0.185, -0.23, 0.05); left.ease = 0.25 if pistol else 0.12; left.hang = Vector3(-0.60, -1.0, 0.2) if pistol else Vector3(-0.55, -1.0, 0.25); left.pole = left.hang

func set_trigger(f: float) -> void:
	if not is_equal_approx(f, right.trigger): right.trigger = f; right.dirty = true

## Palm targets are given in the space of this node's parent (the weapon rig, which is camera space).
func solve(palm_r: Transform3D, palm_l: Transform3D, delta: float) -> void:
	if not ready_to_use: return
	var inv := (transform * _skeleton_offset()).affine_inverse()
	_arm(right, inv * palm_r); _arm(left, inv * palm_l)
	_fingers(right, delta); _fingers(left, delta)

## Middle of the forearm in rig space, +Z towards the elbow.
func forearm_frame(a: Arm) -> Transform3D:
	var s := transform * _skeleton_offset(); var w := s * a.wrist_at; var e := s * a.elbow_at
	return Transform3D(_frame(e - w, Vector3.UP), w.lerp(e, 0.45))

func _skeleton_offset() -> Transform3D:
	var t := Transform3D(); var n: Node3D = skeleton
	while n and n != self: t = n.transform * t; n = n.get_parent() as Node3D
	return t

func _arm(a: Arm, palm: Transform3D) -> void:
	var hand := palm.orthonormalized() * a.palm.affine_inverse()
	var wrist := hand.origin; var shoulder := a.shoulder
	var to_wrist := wrist - shoulder; var dist := to_wrist.length()
	var full := (a.l1 + a.l2) * 0.955; var soft := full * 0.80        # the shoulder follows long before the arm is straight, the hand never lets go
	if dist > soft: var d := soft + (full - soft) * (1.0 - exp(-(dist - soft) / (full - soft))); shoulder += to_wrist / dist * (dist - d); dist = d
	dist = maxf(dist, absf(a.l1 - a.l2) + 0.02)
	var dir := (wrist - shoulder).normalized()
	var along := (a.l1 * a.l1 - a.l2 * a.l2 + dist * dist) / (2.0 * dist)
	# on the circle left to the elbow, the point that brings the forearm in line with the hand, pulled towards where an elbow hangs
	var line := (wrist + (palm.basis.z.normalized()) * a.l2) - (shoulder + dir * along)
	var pole := _perp((line - dir * line.dot(dir)) + _perp(a.pole, dir) * (a.ease + a.drop), dir)
	var elbow := shoulder + dir * along + pole * sqrt(maxf(a.l1 * a.l1 - along * along, 0.0))
	a.elbow_at = elbow; a.wrist_at = wrist
	var ub := _aligned(a.upper_rest, a.fore_rest.origin - a.upper_rest.origin, a.bend, elbow - shoulder, pole)
	var fb := _aligned(a.fore_rest, a.hand_rest.origin - a.fore_rest.origin, a.bend, wrist - elbow, pole)
	# half of the wrist roll is taken by the forearm, as in a real arm
	var fdir := (wrist - elbow).normalized()
	var natural := fb * a.fore_rest.basis.orthonormalized().inverse() * a.hand_rest.basis.orthonormalized()
	var delta := (hand.basis * natural.inverse()).get_rotation_quaternion()
	var twist := 2.0 * atan2(Vector3(delta.x, delta.y, delta.z).dot(fdir), delta.w); twist = wrapf(twist, -PI, PI)
	fb = Basis(fdir, twist * 0.55) * fb
	var pinv := a.parent_rest.affine_inverse()
	skeleton.set_bone_pose_position(a.upper, pinv * shoulder)
	skeleton.set_bone_pose_rotation(a.upper, (pinv.basis.orthonormalized() * ub).get_rotation_quaternion())
	skeleton.set_bone_pose_rotation(a.fore, (ub.inverse() * fb).get_rotation_quaternion())
	skeleton.set_bone_pose_rotation(a.hand, (fb.inverse() * hand.basis).get_rotation_quaternion())

## Rotates a rest basis so that the bone axis follows `dir1` and the elbow side follows `pole1`.
func _aligned(rest: Transform3D, dir0: Vector3, pole0: Vector3, dir1: Vector3, pole1: Vector3) -> Basis:
	return _frame(dir1, pole1) * _frame(dir0, pole0).inverse() * rest.basis.orthonormalized()

static func _frame(dir: Vector3, pole: Vector3) -> Basis:
	var z := dir.normalized(); var y := _perp(pole, z); return Basis(y.cross(z), y, z)

static func _perp(v: Vector3, axis: Vector3) -> Vector3:
	var p := v - axis * v.dot(axis)
	if p.length_squared() < 1e-6: p = axis.cross(Vector3.RIGHT if absf(axis.x) < 0.8 else Vector3.UP)
	return p.normalized()

func _fingers(a: Arm, delta: float) -> void:
	if a.blend >= 1.0 and not a.dirty: return
	a.blend = minf(a.blend + delta * a.speed, 1.0); a.dirty = false
	var u := a.blend * a.blend * (3.0 - 2.0 * a.blend)
	for i in a.bones.size():
		var q := a.from[i].slerp(a.to[i], clampf(u * 1.25 - (i / 3) * 0.05, 0.0, 1.0))      # the fingers do not close as one block
		if a.trigger > 0.0 and i / 3 == 1: q = q * Quaternion(a.axis[i], deg_to_rad([3.0, 9.0, 5.0][i % 3]) * a.trigger)
		skeleton.set_bone_pose_rotation(a.bones[i], q)
