extends RefCounted
## One-shot actions as short key lists layered on the pose: offsets for chest, hips, head and weapon, and places for the hands.
const NAMES := {&"reload": 2.3, &"open_door": 1.0, &"signal": 1.25, &"check_corner": 1.5, &"search_low": 2.4, &"startled": 0.55, &"stunned": 2.6, &"surrender_idle": 6.0, &"flinch_front": 0.5, &"flinch_back": 0.5, &"flinch_left": 0.5, &"flinch_right": 0.5, &"flinch_leg": 0.7}
var pose: RefCounted                                 ## BodyPose
var name: StringName = &""
var time := 0.0; var length := 0.0
var chest := Vector3.ZERO; var hips := Vector3.ZERO; var head := Vector3.ZERO; var shift := Vector3.ZERO
var gun_pos := Vector3.ZERO; var gun_rot := Vector3.ZERO
var left_w := 0.0; var right_w := 0.0; var squint := 0.0; var jaw := 0.0
var side := 1.0                                      ## random mirror of asymmetric actions
var magazine_out := false
var goal := Vector3(-0.14, 1.06, -0.60)             ## where the hand goes to open a door
var weapon_down := 0.0                               ## 1 = the weapon hangs from its sling
var _hand := []                                      ## [time, place] for the left hand
var _fade := 0.0
var _seed := 0.0
func stop() -> void: name = &""; time = 0.0; _clear()
func _clear() -> void: chest = Vector3.ZERO; hips = Vector3.ZERO; head = Vector3.ZERO; shift = Vector3.ZERO; gun_pos = Vector3.ZERO; gun_rot = Vector3.ZERO; left_w = 0.0; right_w = 0.0; squint = 0.0; jaw = 0.0; magazine_out = false; weapon_down = 0.0
func start(n: StringName, seconds: float, r: float) -> float:
	name = n; time = 0.0; length = seconds if seconds > 0.0 else float(NAMES.get(n, 0.5)); side = -1.0 if r < 0.5 else 1.0; _seed = r * 40.0; _clear()
	match n:
		&"reload": _hand = [[0.0, &"grip"], [0.16, &"mag"], [0.24, &"mag"], [0.42, &"pouch"], [0.50, &"pouch"], [0.68, &"mag"], [0.76, &"mag"], [0.86, &"bolt"], [0.91, &"bolt"], [1.0, &"grip"]]
		&"open_door": _hand = [[0.0, &"grip"], [0.34, &"door"], [0.62, &"door"], [1.0, &"grip"]]
		&"signal": _hand = [[0.0, &"grip"], [0.25, &"up"], [0.45, &"point"], [0.72, &"point"], [1.0, &"grip"]]
		&"stunned": _hand = [[0.0, &"grip"], [0.10, &"eyes"], [0.80, &"eyes"], [1.0, &"grip"]]
		&"startled": _hand = []
		&"surrender_idle": _hand = [[0.0, &"grip"], [0.10, &"high"], [1.0, &"high"]]
		_: _hand = []
	return length
static func bump(t: float, a: float, b: float) -> float: return smoothstep(0.0, a, t) * (1.0 - smoothstep(b, 1.0, t))
func tick(dt: float) -> void:
	if name == &"": return
	time += dt; var t := time / length
	if t >= 1.0 and name != &"surrender_idle": stop(); return
	var w := bump(t, 0.2, 0.75); left_w = 1.0 if not _hand.is_empty() else 0.0
	match name:
		&"reload": gun_rot = Vector3(0.28, 0.10, -0.42) * w; gun_pos = Vector3(-0.015, 0.035, 0.045) * w; chest = Vector3(-0.05, -0.05, 0) * w; head = Vector3(-0.30, 0.08, 0) * w; magazine_out = t > 0.24 and t < 0.68; gun_pos.y -= 0.014 * bump(clampf((t - 0.66) / 0.14, 0.0, 1.0), 0.4, 0.5)
		&"open_door": chest = Vector3(-0.10, -0.16, 0) * w; gun_rot = Vector3(-0.25, 0.0, 0.0) * w; shift = Vector3(0, -0.02, -0.03) * w
		&"signal": head = Vector3(0, 0.30 * w * sin(t * 5.0), 0); gun_rot = Vector3(-0.12, 0, 0) * w
		&"check_corner": var l := side * w; chest = Vector3(-0.06 * w, -0.10 * l, -0.26 * l); hips = Vector3(0, 0, -0.10 * l); head = Vector3(0, -0.10 * l, 0.16 * l); shift = Vector3(0.10 * l, -0.05 * w, 0)
		&"search_low": shift = Vector3(0, -0.24, 0.03) * w; chest = Vector3(-0.38, 0.22 * sin(t * 6.0) * side, 0) * w; hips = Vector3(-0.16, 0, 0) * w; head = Vector3(-0.10, 0.34 * sin(t * 7.5 + 0.6) * side, 0) * w; gun_rot = Vector3(0.12, 0, 0) * w
		&"startled": var u := bump(t, 0.16, 0.22); chest = Vector3(0.13, 0.06 * side, 0) * u; head = Vector3(-0.10, 0, 0) * u; shift = Vector3(0, -0.045, 0.045) * u; gun_pos = Vector3(0, 0.05, 0.03) * u; gun_rot = Vector3(0.22, 0, 0) * u; jaw = u * 0.5
		&"stunned": var a := time * 2.6 + _seed; chest = Vector3(-0.34 + sin(a) * 0.07, sin(a * 0.63) * 0.16, sin(a * 0.8) * 0.10) * w; hips = Vector3(-0.08, 0, sin(a * 0.71) * 0.05) * w; head = Vector3(-0.28, -0.25, 0.10) * w; shift = Vector3(sin(a * 0.71) * 0.04, -0.07, 0.03) * w; gun_rot = Vector3(-0.35, 0, 0) * w; gun_pos = Vector3(0.02, -0.10, 0.02) * w; squint = w; jaw = 0.5 * w
		&"surrender_idle": var u := smoothstep(0.0, 0.10, t); right_w = u; weapon_down = u; chest = Vector3(0.05, 0, 0) * u; head = Vector3(-0.08, 0, 0) * u
		_: jaw = bump(t, 0.1, 0.3) * 0.6; squint = bump(t, 0.08, 0.3)
## Place of a hand as a palm frame in skeleton space (-Z along the fingers, +Y out of the back of the hand).
func place(n: StringName, grip: Transform3D, mirror := 1.0) -> Transform3D:
	var P: PackedVector3Array = pose.P; var G: Array[Quaternion] = pose.G; var gun: Transform3D = pose.gun; var hold: Dictionary = pose.hold; var C := G[3]
	match n:
		&"grip": return grip
		&"mag": var m: Transform3D = hold.mag; return Transform3D((gun.basis * (hold.grip_l as Transform3D).basis).orthonormalized(), gun * (m.origin + Vector3(0, -0.10, 0)))
		&"bolt": return Transform3D((gun.basis * _frame(Vector3(0.6, 0.25, -0.75), Vector3(-0.75, 0.6, -0.2))).orthonormalized(), gun * (hold.bolt as Vector3))
		&"pouch": return Transform3D(Basis(G[0]) * _frame(Vector3(0.25, -0.95, -0.15), Vector3(-0.85, -0.1, -0.5)), P[0] + G[0] * Vector3(-0.135, 0.10, -0.175))
		&"door": return Transform3D(_frame(Vector3(0.12, 0.1, -0.98), Vector3(-0.25, 0.95, 0.05)), goal)
		&"up": return Transform3D(Basis(C) * _frame(Vector3(-0.1, 0.98, -0.1), Vector3(-0.2, 0.1, 0.97)), P[3] + C * Vector3(-0.32, 0.26, -0.24))
		&"point": return Transform3D(Basis(C) * _frame(Vector3(-0.25, 0.25, -0.93), Vector3(-0.35, 0.92, 0.1)), P[3] + C * Vector3(-0.34, 0.14, -0.42))
		&"eyes": return Transform3D(Basis(G[5]) * _frame(Vector3(0.94, 0.30, -0.12), Vector3(0.05, 0.15, -0.98)), P[5] + G[5] * Vector3(-0.035, 0.105, -0.175))
		&"high": return Transform3D(Basis(C) * _frame(Vector3(0.06 * mirror, 0.99, -0.05), Vector3(0.25 * mirror, 0.05, 0.96)), P[3] + C * Vector3(0.36 * mirror, 0.33 + sin(time * 1.3 + mirror) * 0.008, -0.13))
	return grip
static func _frame(fingers: Vector3, back: Vector3) -> Basis: var z := -fingers.normalized(); var x := back.cross(z).normalized(); return Basis(x, z.cross(x), z)
func left(grip: Transform3D, _w: float) -> Transform3D:
	if _hand.is_empty(): return grip
	var t := clampf(time / length, 0.0, 1.0); var i := 0
	while i < _hand.size() - 2 and t > float(_hand[i + 1][0]): i += 1
	var a: Array = _hand[i]; var b: Array = _hand[i + 1]; var u := smoothstep(float(a[0]), float(b[0]), t); var A := place(a[1], grip, -1.0); var B := place(b[1], grip, -1.0); var o := A.origin.lerp(B.origin, u)
	if a[1] != b[1]: o += (pose.G[3] as Quaternion) * Vector3(-0.05, -0.02, -0.05) * sin(PI * u)
	return Transform3D(Basis(A.basis.get_rotation_quaternion().slerp(B.basis.get_rotation_quaternion(), u)), o)
func right(grip: Transform3D, w: float) -> Transform3D: var B := place(&"high", grip, 1.0); return Transform3D(Basis(grip.basis.get_rotation_quaternion().slerp(B.basis.get_rotation_quaternion(), w)), grip.origin.lerp(B.origin, w))
