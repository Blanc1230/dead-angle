class_name WeaponReload
extends RefCounted
## Reload choreography. The magazine (or shell) is the driver, the left hand holds it, and the weapon is
## tilted into the work space. Ammunition changes only in _event(), at the moment the eye sees it happen.
enum Kind { NONE, PARTIAL, EMPTY, SHELLS, CYCLE }
const DEG := PI / 180.0
## One point of a hand or magazine path. `at` names an anchor that is resolved every frame, because it moves.
class Stop extends RefCounted:
	var t := 0.0; var at: StringName; var amount := 0.0; var pose: StringName; var arc := Vector3.ZERO
	func _init(time: float, anchor: StringName, f := 0.0, finger_pose: StringName = &"", bow := Vector3.ZERO) -> void:
		t = time; at = anchor; amount = f; pose = finger_pose; arc = bow
var rig: Node                             ## WeaponRig
var slot: WeaponSlot
var view: WeaponView
var kind := Kind.NONE
var t := 0.0
var length := 1.0
var hand := Transform3D()                 ## left palm, camera space
var finger_pose: StringName = &"handguard"
var work_pos := Vector3.ZERO
var work_rot := Vector3.ZERO
var charge := 0.0                         ## rearward travel of the handle drawn by the left hand, 0..1
var stop_after_shell := false
var _hand: Array[Stop] = []
var _mag: Array[Stop] = []
var _work: Array = []                     ## [time, offset, euler degrees]
var _events: Array = []                   ## [time, name], sorted
var _next := 0
var _mag_cam := Transform3D()
var _shell_t := 0.0
var _phase: StringName = &""              ## shells: start, shell, rack, end
var _grab := Transform3D()                ## palm in magazine space
var _mag_size := Vector3(0.024, 0.18, 0.05)
func active() -> bool: return kind != Kind.NONE
## Rounds are in and only the hand is still travelling: the trigger may end the animation.
func may_fire() -> bool:
	if kind == Kind.SHELLS: return slot.chambered
	return active() and slot.mag_in and slot.chambered and _next >= _events.size()

func begin(owner_rig: Node, s: WeaponSlot, k: Kind) -> void:
	rig = owner_rig; slot = s; view = s.view; kind = k; t = 0.0; _next = 0; charge = 0.0; stop_after_shell = false; _hand.clear(); _mag.clear(); _work.clear(); _events.clear()
	hand = rig.motion.pose * view.left_grip(); finger_pose = view.pose_l
	_measure_magazine(); var d := s.data
	match k:
		Kind.PARTIAL: length = d.reload_time; _plan_magazine(false, s.mag_in)
		Kind.EMPTY: length = d.reload_empty_time; _plan_magazine(true, s.mag_in)
		Kind.CYCLE: length = 0.95 if not view.has(&"Pump") else 0.62; _plan_cycle(0.0, length)
		Kind.SHELLS: _phase = &"start"; length = d.reload_time; _plan_shell_start()

func abort() -> void:
	## The ammunition stays exactly as it is; the next draw resumes from there.
	view.reset_part(&"Magazine"); view.show_part(&"Magazine", slot.mag_in); view.show_part(&"Round", slot.magazine > 0); view.show_part(&"Shell", false); view.set_charging(0.0); kind = Kind.NONE; charge = 0.0

func _finish() -> void:
	view.reset_part(&"Magazine"); view.show_part(&"Magazine", true); view.show_part(&"Round", slot.magazine > 0); view.show_part(&"Shell", false); view.set_charging(0.0); kind = Kind.NONE; charge = 0.0

func _measure_magazine() -> void:
	if view.has(&"Magazine"):
		var b := ViewShading.bounds(view.part[&"Magazine"])
		if b.size.y > 0.02: _mag_size = b.size
		var c := b.get_center() if b.size.y > 0.02 else Vector3(0, -_mag_size.y * 0.5, 0)
		var low := c.y - _mag_size.y * 0.5
		var pistol := view.has(&"Slide")
		var at := Vector3(c.x - _mag_size.x * 0.5 - 0.004, low + _mag_size.y * (0.16 if pistol else 0.34), c.z + _mag_size.z * 0.1)
		_grab = Transform3D(Basis.looking_at(Vector3(0.12, 0.62, -0.78).normalized(), Vector3(-1, 0.1, 0.0)), at)
	if view.has(&"Shell"):       # palm up, shell on the fingertips; written for the eye, then turned into the rolled weapon
		var rolled := Basis.from_euler((_style().b[1] as Vector3) * DEG); var reach := Vector3(0.50, 0.30, -0.81).normalized(); var back := Vector3(-0.10, -0.88, -0.35)
		_grab = Transform3D(rolled.inverse() * Basis.looking_at(reach, back), rolled.inverse() * (reach * -0.064 + back * 0.026))

# ------------------------------------------------------------------ plans
## Work poses per type: where the weapon is held while hands are busy. Rolling right turns the well to the left hand.
func _style() -> Dictionary:
	match slot.data.class_key:
		&"WCLASS_PISTOL": return {a = [Vector3(-0.035, 0.035, 0.075), Vector3(13, 12, -20)], b = [Vector3(-0.03, 0.045, 0.07), Vector3(20, 9, -14)], c = [Vector3(-0.02, 0.03, 0.05), Vector3(9, 6, -7)]}
		&"WCLASS_COMPACT": return {a = [Vector3(-0.035, 0.085, -0.10), Vector3(10, 21, -35)], b = [Vector3(-0.035, 0.10, -0.11), Vector3(13, 19, -41)], c = [Vector3(-0.015, 0.03, -0.03), Vector3(7, 9, -14)]}
		&"WCLASS_SHOTGUN": return {a = [Vector3(-0.055, 0.055, 0.0), Vector3(13, 15, -64)], b = [Vector3(-0.055, 0.062, 0.0), Vector3(15, 16, -70)], c = [Vector3(-0.015, 0.015, 0.01), Vector3(5, 5, -14)]}      # rolled far enough to see the loading port
	return {a = [Vector3(-0.025, 0.025, 0.025), Vector3(9, 11, -17)], b = [Vector3(-0.02, 0.04, 0.02), Vector3(14, 9, -22)], c = [Vector3(-0.015, 0.015, 0.01), Vector3(5, 7, -11)]}

func _plan_magazine(empty: bool, had_mag: bool) -> void:
	var s := _style(); var T := length; var bow := Vector3(-0.03, -0.035, 0.0)
	var seat: float
	if empty or not had_mag:
		seat = 0.52 if empty else 0.70
		# the empty magazine falls by itself while the hand is already on its way to the pouch
		if had_mag: _events.append([0.085 * T, &"drop"])
		_hand = [Stop.new(0.0, &"grip"), Stop.new(0.055 * T, &"grip", 0.0, &"open"), Stop.new(0.235 * T, &"pouch", 0.0, &"mag_hold", bow), Stop.new(0.27 * T, &"mag", 0.0, &"mag_hold")]
		_mag = [Stop.new(0.0, &"pouch"), Stop.new(0.27 * T, &"pouch")]
		_work = [[0.0, Vector3.ZERO, Vector3.ZERO], [0.07 * T, (s.a as Array)[0], (s.a as Array)[1] + Vector3(5, 0, 7)], [0.16 * T, (s.a as Array)[0], (s.a as Array)[1]]]
	else:
		seat = 0.735
		_hand = [Stop.new(0.0, &"grip"), Stop.new(0.05 * T, &"grip", 0.0, &"open"), Stop.new(0.185 * T, &"mag", 0.0, &"mag_hold", bow), Stop.new(0.22 * T, &"mag", 0.0, &"mag_hold")]
		_events.append([0.225 * T, &"unlatch"]); _events.append([0.285 * T, &"out"]); _events.append([0.44 * T, &"stowed"])
		_mag = [Stop.new(0.0, &"well"), Stop.new(0.22 * T, &"well"), Stop.new(0.30 * T, &"well", 1.0), Stop.new(0.44 * T, &"pouch", 0.0, &"", Vector3(-0.01, -0.02, 0.02)), Stop.new(0.475 * T, &"pouch")]
		_work = [[0.0, Vector3.ZERO, Vector3.ZERO], [0.15 * T, (s.a as Array)[0], (s.a as Array)[1]], [0.24 * T, (s.a as Array)[0] + Vector3(0, -0.008, 0), (s.a as Array)[1] + Vector3(-2.0, 0, 2.0)], [0.42 * T, (s.a as Array)[0], (s.a as Array)[1]]]
	_mag.append_array([Stop.new((seat - 0.095) * T, &"well", 1.0, &"", Vector3(-0.025, 0.0, 0.015)), Stop.new((seat - 0.035) * T, &"well", 0.22), Stop.new(seat * T, &"well")])
	_events.append([(seat - 0.045) * T, &"guide"]); _events.append([seat * T, &"seat"])
	_work.append([(seat - 0.10) * T, (s.b as Array)[0], (s.b as Array)[1]]); _work.append([seat * T, (s.b as Array)[0] + Vector3(0, 0.004, 0), (s.b as Array)[1] + Vector3(1.5, 0, 1.0)])
	_hand.append(Stop.new((seat + 0.02) * T, &"mag", 0.0, &"mag_hold"))
	if not empty:
		_hand.append_array([Stop.new((seat + 0.045) * T, &"mag", 0.0, &"open"), Stop.new(0.955 * T, &"grip", 0.0, view.pose_l, Vector3(-0.03, -0.015, 0)), Stop.new(T, &"grip", 0.0, view.pose_l)])
		_work.append([(seat + 0.08) * T, (s.c as Array)[0], (s.c as Array)[1]]); _work.append([T, Vector3.ZERO, Vector3.ZERO]); return
	if view.has(&"Slide"):
		_hand.append_array([Stop.new((seat + 0.05) * T, &"mag", 0.0, &"open"), Stop.new(0.90 * T, &"grip", 0.0, view.pose_l, Vector3(-0.02, -0.01, 0)), Stop.new(T, &"grip", 0.0, view.pose_l)])
		_events.append([(seat + 0.15) * T, &"release"]); _work.append([(seat + 0.12) * T, (s.c as Array)[0], (s.c as Array)[1]]); _work.append([T, Vector3.ZERO, Vector3.ZERO]); return
	_work.append([(seat + 0.10) * T, (s.c as Array)[0], (s.c as Array)[1]])
	_plan_charge((seat + 0.02) * T, T); _work.append([T, Vector3.ZERO, Vector3.ZERO])

## Left hand works the charging handle between two moments.
func _plan_charge(from: float, to: float) -> void:
	var d := to - from
	_hand.append_array([Stop.new(from + d * 0.36, &"charge", 0.0, &"mag_hold", Vector3(-0.045, 0.015, 0.0)), Stop.new(from + d * 0.42, &"charge", 0.0, &"mag_hold"), Stop.new(from + d * 0.58, &"charge", 1.0, &"mag_hold"), Stop.new(from + d * 0.64, &"charge", 1.12, &"open"), Stop.new(from + d * 0.95, &"grip", 0.0, view.pose_l, Vector3(-0.03, -0.01, 0)), Stop.new(to, &"grip", 0.0, view.pose_l)])
	_events.append([from + d * 0.45, &"charge_back"]); _events.append([from + d * 0.60, &"release"])

func _plan_cycle(from: float, to: float) -> void:
	var s := _style(); var d := to - from
	if view.has(&"Pump"):
		_hand.append_array([Stop.new(from, &"grip", 0.0, view.pose_l), Stop.new(to, &"grip", 0.0, view.pose_l)])
		_events.append([from + d * 0.18, &"pump_back"]); _events.append([from + d * 0.62, &"pump_forward"])
	else:
		_hand.append(Stop.new(from, &"grip"))
		if view.has(&"Slide"): _events.append([from + d * 0.5, &"release"]); _hand.append(Stop.new(to, &"grip"))
		else: _plan_charge(from, to)
	_work = [[from, Vector3.ZERO, Vector3.ZERO], [from + d * 0.35, (s.c as Array)[0], (s.c as Array)[1]], [from + d * 0.65, (s.c as Array)[0], (s.c as Array)[1]], [to, Vector3.ZERO, Vector3.ZERO]]

func _plan_shell_start() -> void:
	var s := _style(); var T := length
	_hand = [Stop.new(0.0, &"grip"), Stop.new(0.12 * T, &"grip", 0.0, &"open"), Stop.new(T, &"pouch", 0.0, &"shell_hold", Vector3(-0.03, -0.02, 0))]
	_work = [[0.0, Vector3.ZERO, Vector3.ZERO], [0.8 * T, (s.a as Array)[0], (s.a as Array)[1]], [T, (s.a as Array)[0], (s.a as Array)[1]]]
func _plan_shell() -> void:
	var s := _style(); var T := slot.data.shell_time; length = T; t = maxf(t, 0.0)
	_hand = [Stop.new(0.0, &"mag", 0.0, &"shell_hold"), Stop.new(0.60 * T, &"mag", 0.0, &"shell_hold"), Stop.new(T, &"pouch", 0.0, &"shell_hold", Vector3(-0.02, -0.015, 0.01))]
	_mag = [Stop.new(0.0, &"pouch"), Stop.new(0.36 * T, &"port", 1.0, &"", Vector3(-0.02, 0, 0.01)), Stop.new(0.56 * T, &"port", 0.0), Stop.new(T, &"port", 0.0)]
	_events = [[0.40 * T, &"shell_touch"], [0.56 * T, &"shell_in"]]; _next = 0
	_work = [[0.0, (s.a as Array)[0], (s.a as Array)[1]], [0.45 * T, (s.b as Array)[0], (s.b as Array)[1]], [0.60 * T, (s.b as Array)[0] + Vector3(0, 0.003, -0.004), (s.b as Array)[1] + Vector3(1.2, 0, 1.5)], [T, (s.a as Array)[0], (s.a as Array)[1]]]
func _plan_shell_end() -> void:
	var s := _style(); var rack := not slot.chambered; var hold := slot.data.reload_empty_time - slot.data.reload_time if rack else 0.0
	var T := 0.30 + hold; length = T; _mag.clear(); _events.clear(); _next = 0
	_hand = [Stop.new(0.0, &"pouch", 0.0, &"open"), Stop.new(0.27, &"grip", 0.0, view.pose_l, Vector3(-0.03, 0, 0)), Stop.new(T, &"grip", 0.0, view.pose_l)]
	_work = [[0.0, (s.a as Array)[0], (s.a as Array)[1]], [0.27, (s.c as Array)[0], (s.c as Array)[1]], [T, Vector3.ZERO, Vector3.ZERO]]
	if rack: _events = [[0.30, &"pump_back"], [0.30 + hold * 0.5, &"pump_forward"]]

# ------------------------------------------------------------------ running
func step(dt: float) -> void:
	if not active(): return
	t += dt
	while _next < _events.size() and t >= float(_events[_next][0]): _next += 1; _event(_events[_next - 1][1])
	if kind == Kind.SHELLS and t >= length: _advance_shells()
	elif t >= length and active(): _finish()

func _advance_shells() -> void:
	t -= length
	var more := slot.spare > 0 and slot.magazine < slot.data.magazine and not stop_after_shell
	if _phase == &"start" or _phase == &"shell":
		if more: _phase = &"shell"; _plan_shell()
		else: _phase = &"end"; view.show_part(&"Shell", false); _plan_shell_end()
	else: _finish()

func _event(e: StringName) -> void:
	match e:
		&"unlatch": rig.sound(&"mag_release"); rig.motion.bump(Vector3(0, -0.002, 0), Vector3(-0.5, 0, 0.8))
		&"out": view.show_part(&"Round", slot.pull_magazine() > 0); rig.sound(&"mag_out"); rig.motion.bump(Vector3(0, 0.004, 0), Vector3(1.3, 0, -0.9)); rig.ammo_dirty()
		&"stowed": view.show_part(&"Round", true); rig.sound(&"mag_pouch")      # from here on it is the fresh one
		&"drop":
			var left := slot.pull_magazine(); view.show_part(&"Magazine", false); rig.sound(&"mag_out"); rig.drop_magazine(left > 0); view.show_part(&"Round", true); rig.motion.bump(Vector3(0, 0.003, 0), Vector3(0.9, 0, 1.6)); rig.ammo_dirty()
		&"guide": rig.sound(&"mag_guide")
		&"seat": slot.seat_magazine(); rig.sound(&"mag_in"); rig.motion.bump(Vector3(0, 0.0075, 0.001), Vector3(1.9, -0.3, 1.0)); rig.ammo_dirty()
		&"charge_back": rig.sound(&"charge_back"); rig.motion.bump(Vector3(0, -0.001, 0.005), Vector3(0.5, 0.9, 0))
		&"release":
			slot.feed(); rig.close_action(); charge = 0.0; rig.sound(&"slide_release" if view.has(&"Slide") else &"bolt_release")
			rig.motion.bump(Vector3(0, 0, -0.0045), Vector3(-1.5, 0, 0.5)); rig.ammo_dirty()
		&"shell_touch": rig.sound(&"shell_touch"); view.show_part(&"Shell", true)
		&"shell_in": slot.load_shell(); view.show_part(&"Shell", false); rig.sound(&"shell_in"); rig.motion.bump(Vector3(0, 0.002, -0.003), Vector3(0.8, 0.2, 0.9)); rig.ammo_dirty()
		&"pump_back": rig.pump_stroke(true)
		&"pump_forward": rig.pump_stroke(false)

## Resolves the magazine, the hand and the work pose for the finished weapon pose of this frame.
func present(pose: Transform3D) -> void:
	if not active(): return
	work_pos = _track(1); work_rot = _track(2)
	if not _mag.is_empty():
		_mag_cam = _path(_mag, pose, false); var n: StringName = &"Shell" if kind == Kind.SHELLS else &"Magazine"
		view.place(n, pose.affine_inverse() * _mag_cam)
		if kind == Kind.SHELLS: view.show_part(n, t < length * 0.56)
		elif _mag[0].at == &"pouch" and t < _mag[1].t: # the old magazine is still seated, or already gone
			view.reset_part(n); view.show_part(n, slot.mag_in)
		else: view.show_part(n, true)
	hand = _path(_hand, pose, true)

func _path(keys: Array[Stop], pose: Transform3D, is_hand: bool) -> Transform3D:
	var i := 0
	while i < keys.size() - 1 and t >= keys[i + 1].t: i += 1
	var a := keys[i]; var b := keys[mini(i + 1, keys.size() - 1)]
	var u := clampf((t - a.t) / maxf(b.t - a.t, 0.0001), 0.0, 1.0); u = u * u * u * (u * (u * 6.0 - 15.0) + 10.0)     # minimum-jerk reach
	if is_hand:
		if b.pose != &"": finger_pose = b.pose
		if a.at == &"charge" and b.at == &"charge": charge = clampf(lerpf(a.amount, b.amount, u), 0.0, 1.0) if t < _release_time() else 0.0
	var x := _anchor(a, pose, is_hand); var y := _anchor(b, pose, is_hand)
	return Transform3D(Basis(x.basis.get_rotation_quaternion().slerp(y.basis.get_rotation_quaternion(), u)), x.origin.lerp(y.origin, u) + b.arc * sin(PI * u))
func _release_time() -> float:
	for e: Array in _events:
		if e[1] == &"release": return e[0]
	return INF

func _anchor(k: Stop, pose: Transform3D, is_hand: bool) -> Transform3D:
	match k.at:
		&"grip": return pose * view.left_grip()
		&"mag": return _mag_cam * _grab
		&"pouch":
			var p := Transform3D(Basis.from_euler(Vector3(0.35, 0.25, 0.1)), Vector3(-0.13, -0.50, -0.20) if kind != Kind.SHELLS else Vector3(-0.07, -0.43, -0.20))
			return p * _grab if is_hand else p
		&"well":
			var w: Transform3D = view.home.get(&"Magazine", view.mag_well)      # the marker only gives the pull direction
			var out := -view.mag_well.basis.y * view.mag_drop.length() * 0.62 * k.amount
			return pose * Transform3D(w.basis * Basis(Vector3.RIGHT, -0.16 * k.amount), w.origin + out)
		&"port":
			var h: Transform3D = view.home.get(&"Shell", view.mag_well)        # up into the port in front of the trigger guard, then forward
			return pose * Transform3D(Basis(Vector3.RIGHT, 0.35 * k.amount), h.origin + Vector3(0, -0.012, 0) + Vector3(0, -0.062, 0.022) * k.amount)
		&"charge":
			var c: Transform3D = view.home.get(&"ChargingHandle", view.home.get(view.action(), view.mag_well)); var o := c.origin
			return pose * Transform3D(Basis.looking_at(Vector3(0.24, 0.60, -0.76).normalized(), Vector3(-0.96, 0.22, -0.1)), o + Vector3(-0.036, -0.044, 0.050 + view.bolt_travel * k.amount))
	return pose * view.left_grip()

## Weapon path through the work poses: cubic with shared tangents, so it never stops between keys.
func _track(col: int) -> Vector3:
	var n := _work.size()
	if n == 0: return Vector3.ZERO
	var i := 0
	while i < n - 1 and t >= float(_work[i + 1][0]): i += 1
	if i >= n - 1: return _work[n - 1][col]
	var p1: Vector3 = _work[i][col]; var p2: Vector3 = _work[i + 1][col]; var t1: float = _work[i][0]; var t2: float = _work[i + 1][0]; var h := maxf(t2 - t1, 0.0001)
	var m1 := Vector3.ZERO; var m2 := Vector3.ZERO
	if i > 0: m1 = (p2 - (_work[i - 1][col] as Vector3)) / maxf(t2 - float(_work[i - 1][0]), 0.0001) * 0.7
	if i < n - 2: m2 = ((_work[i + 2][col] as Vector3) - p1) / maxf(float(_work[i + 2][0]) - t1, 0.0001) * 0.7
	var u := clampf((t - t1) / h, 0.0, 1.0); var u2 := u * u; var u3 := u2 * u
	return p1 * (2.0 * u3 - 3.0 * u2 + 1.0) + m1 * h * (u3 - 2.0 * u2 + u) + p2 * (-2.0 * u3 + 3.0 * u2) + m2 * h * (u3 - u2)
