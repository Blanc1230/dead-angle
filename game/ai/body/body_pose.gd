extends RefCounted
## Turns the blended animation into the final pose: spine and head aim, breathing, hits, weapon, both arms, feet, eyes.
## Works in skeleton space. G holds model rotations, P model positions; the rest rotation of every bone is identity.
const R := preload("res://ai/body/body_rig.gd")
const Act := preload("res://ai/body/body_actions.gd")
const CORE := [0, 1, 2, 3, 4, 5, 32, 33, 34, 35, 57, 58, 59, 60]   ## bones that carry animation tracks, parents first
var s: Skeleton3D
var G: Array[Quaternion] = []
var P := PackedVector3Array()
var O := PackedVector3Array()                       ## joint offsets from the parent
var parent := PackedInt32Array()
var gun := Transform3D.IDENTITY                     ## weapon grip in skeleton space
var act := Act.new()
var chest_hit := Vector3.ZERO; var chest_vel := Vector3.ZERO     ## springs: rotation vectors
var head_hit := Vector3.ZERO; var head_vel := Vector3.ZERO
var hip_push := Vector3.ZERO; var hip_vel := Vector3.ZERO        ## metres
var kick := Vector2.ZERO; var kick_vel := Vector2.ZERO           ## recoil: metres back, radians up
var breath := 0.0; var effort := 0.0
var aim_w := 0.0
var look := Vector2.ZERO                            ## smoothed head yaw, pitch (body space)
var eyes := Vector2.ZERO
var pistol := false
var rise := 0.0                                     ## 1..0 while getting up from a chair: the trunk swings forward first
var hold: Dictionary = {}                           ## measurements of the weapon, see BodyWeapon
var _dir := Vector3.FORWARD                         ## smoothed barrel direction
var _chest_yaw := 0.0; var _chest_pitch := 0.0
var _knee := [Vector3.FORWARD, Vector3.FORWARD]
var _arm0: Array = []                               ## per side: arm dir, fore dir, inverse frames, lengths, hand frame
var _leg0: Array = []
var _gq := Quaternion.IDENTITY; var _gp := Vector3.ZERO; var _gset := false
var _blink := 1.5; var _sac := 0.5; var _sac_to := Vector2.ZERO; var _t := 0.0
var _rng := RandomNumberGenerator.new()
static func frame(d: Vector3, h: Vector3) -> Quaternion: var y := h.cross(d).normalized(); return Basis(d, y, d.cross(y)).get_rotation_quaternion()
static func arc(a: Vector3, b: Vector3) -> Quaternion:
	a = a.normalized(); b = b.normalized(); return Quaternion(a, b) if a.dot(b) > -0.9999 else Quaternion(Vector3.UP, PI)
func setup(k: Skeleton3D, sd: int) -> void:
	s = k; _rng.seed = sd; var n := k.get_bone_count(); G.resize(n); P.resize(n); O.resize(n); parent.resize(n); act.pose = self
	for i in n: G[i] = Quaternion.IDENTITY; O[i] = k.get_bone_rest(i).origin; parent[i] = k.get_bone_parent(i); P[i] = k.get_bone_global_rest(i).origin
	_arm0.clear(); _leg0.clear()
	for q in 2:
		var b: int = R.SIDE[q]; var a := O[b + R.FORE]; var f := O[b + R.HAND]; var h := a.cross(f).normalized(); var m := O[b + R.MIDDLE].normalized(); var nb := m.cross(O[b + R.PINKY] - O[b + R.INDEX]).normalized()
		if nb.y < 0.0: nb = -nb
		var ff := Basis(nb.cross(-m).normalized(), nb, -m).get_rotation_quaternion(); _arm0.append([a.normalized(), f.normalized(), frame(a.normalized(), h).inverse(), frame(f.normalized(), h).inverse(), a.length(), f.length(), ff.inverse(), m * 0.078 - nb * 0.022, h])
		_leg0.append([O[b + R.CALF].normalized(), O[b + R.FOOT].normalized(), O[b + R.CALF].length(), O[b + R.FOOT].length()])
func reset() -> void:
	chest_hit = Vector3.ZERO; chest_vel = Vector3.ZERO; head_hit = Vector3.ZERO; head_vel = Vector3.ZERO; hip_push = Vector3.ZERO; hip_vel = Vector3.ZERO; kick = Vector2.ZERO; kick_vel = Vector2.ZERO; aim_w = 0.0; rise = 0.0; look = Vector2.ZERO; _gset = false; breath = _rng.randf() * TAU; effort = 0.0; act.stop(); _chest_yaw = 0.0; _chest_pitch = 0.0; _blink = _rng.randf_range(0.5, 4.0)
# ---------------------------------------------------------------- impulses
## dir: direction the bullet travels (skeleton space); strength 1 = pistol round to the chest
func hit(dir: Vector3, strength: float, zone: StringName) -> void:
	var d := Vector3(dir.x, dir.y * 0.4, dir.z).normalized(); var ax := Vector3.UP.cross(d) * strength; var twist := Vector3.UP * _rng.randf_range(-1.0, 1.0) * strength
	match zone:
		&"head": head_vel += ax * 11.0 + twist * 3.0; chest_vel += ax * 2.6
		&"leg": hip_vel += Vector3(d.x * 0.6, -1.9, d.z * 0.5) * strength; chest_vel += -ax * 2.2 + twist * 1.6
		&"arm": chest_vel += ax * 3.0 + twist * 6.0; head_vel += ax * 1.5
		_: chest_vel += ax * 6.6 + twist * 2.6; head_vel += -ax * 4.2; hip_vel += Vector3(d.x, -0.55, d.z) * strength * 0.75
func recoil(back: float, up: float) -> void: kick_vel += Vector2(back * 34.0, up * 26.0); chest_vel += Vector3(0.55, _rng.randf_range(-0.12, 0.12), 0.0) * minf(back * 14.0, 0.8)
func _springs(dt: float) -> void:
	var left := minf(dt, 0.1)
	while left > 0.0:
		var h := minf(left, 0.0125); left -= h
		chest_vel += (-chest_hit * 95.0 - chest_vel * 11.5) * h; chest_hit += chest_vel * h; head_vel += (-head_hit * 120.0 - head_vel * 12.0) * h; head_hit += head_vel * h
		hip_vel += (-hip_push * 60.0 - hip_vel * 10.0) * h; hip_push += hip_vel * h; kick_vel += (-kick * 420.0 - kick_vel * 27.0) * h; kick += kick_vel * h
static func rv(v: Vector3) -> Quaternion: var l := v.length(); return Quaternion(v / l, l) if l > 0.0005 else Quaternion.IDENTITY
# ---------------------------------------------------------------- per update
func read() -> void:
	G[0] = s.get_bone_pose_rotation(0); P[0] = s.get_bone_pose_position(0)
	for k in range(1, 14): var i: int = CORE[k]; var p := parent[i]; G[i] = G[p] * s.get_bone_pose_rotation(i); P[i] = P[p] + G[p] * O[i]
## First the pelvis (hits, actions), so that legs and torso agree on where it is.
func hips(dt: float) -> void: _t += dt; rise = maxf(0.0, rise - dt * 1.25); _springs(dt); act.tick(dt); G[0] = rv(chest_hit * 0.22 + act.hips) * G[0]; P[0] += hip_push + act.shift
## Upper body. aim/lk: directions in skeleton space, w weights, v velocity in body space.
func upper(dt: float, aim: Vector3, aw: float, lk: Vector3, lw: float, v: Vector3, alert: float, stance: StringName, phase: float, detail: bool) -> void:
	aim_w = aw; var sm := aw * aw * (3.0 - 2.0 * aw); var speed := Vector2(v.x, v.z).length()
	effort = lerpf(effort, clampf(speed / 3.0, 0.0, 1.0), 1.0 - exp(-dt * (0.7 if speed > 1.8 else 0.16))); breath += dt * lerpf(1.45, 3.6, effort)
	var br := sin(breath) * lerpf(0.010, 0.026, effort); var ay := atan2(-aim.x, -aim.z); var ap := asin(clampf(aim.y, -0.95, 0.95)); var run := smoothstep(1.9, 2.8, -v.z) * (1.0 - sm)
	# --- chest: faces the target, bladed for a long gun, leaning into it
	var k := 1.0 - exp(-dt * 11.0); var blade := 0.06 if pistol else 0.40
	_chest_yaw = lerp_angle(_chest_yaw, clampf(ay, -1.2, 1.2) * 0.92 - blade, k); _chest_pitch = lerpf(_chest_pitch, -0.21 + ap * 0.55 - (0.05 if stance == &"crouch" else 0.0), k)
	var want := Quaternion(Vector3.UP, _chest_yaw) * Quaternion(Vector3.RIGHT, _chest_pitch); var base := G[3]; var W := sm * 0.86 if stance != &"sit" else sm * 0.75
	var D := want * base.inverse()
	if D.w < 0.0: D = -D
	var calm_yaw := clampf(look.x, -0.9, 0.9) * 0.22 * (1.0 - sm); var extra := rv(chest_hit * 0.78 + act.chest + Vector3(br - 0.62 * sin(PI * rise) * rise - 0.16 * run - 0.05 * alert * (1.0 - sm), calm_yaw, 0.0))
	var f := [0.0, 0.28, 0.62, 1.0]
	for i in range(1, 4): G[i] = Quaternion.IDENTITY.slerp(extra, f[i]) * Quaternion.IDENTITY.slerp(D, W * f[i]) * G[i]; P[i] = P[parent[i]] + G[parent[i]] * O[i]
	# --- head: looks where he looks, within the reach of a neck
	var f3 := G[3] * Vector3.FORWARD; var cy := atan2(-f3.x, -f3.z); var ly := atan2(-lk.x, -lk.z); var lp := asin(clampf(lk.y, -0.95, 0.95))
	if stance == &"lean" or absf(angle_difference(cy, ly)) > 2.2: ly = cy + clampf(angle_difference(cy, ly), -1.2, 1.2)
	var kh := 1.0 - exp(-dt * 9.0); look.x = lerp_angle(look.x, cy + clampf(angle_difference(cy, ly), -1.22, 1.22), kh); look.y = lerpf(look.y, clampf(lp, -0.85, 0.7), kh)
	var cheek := sm * (0.0 if pistol else 1.0); var head_to := Quaternion(Vector3.UP, look.x + 0.02 * cheek) * Quaternion(Vector3.RIGHT, look.y - 0.04 * cheek) * Quaternion(Vector3.BACK, -0.17 * cheek)
	P[4] = P[3] + G[3] * O[4]; var hw := lw * 0.88; var h0 := (G[3] * base.inverse()) * G[5]; var hq := rv(head_hit + act.head) * h0.slerp(head_to, hw); G[4] = Quaternion(G[3] * Vector3.RIGHT, -0.24 * cheek - 0.05 * sm) * G[3].slerp(hq, 0.42); P[5] = P[4] + G[4] * O[5]; G[5] = hq
	# --- weapon and arms
	_weapon(dt, aim, ay, ap, sm, alert, run, stance, v, phase)
	var right := gun * (hold.grip_r as Transform3D); var left := gun * (hold.grip_l as Transform3D); var lt := left
	if pistol: lt = left if sm + alert * 0.6 > 0.5 else _loose(0, phase, speed)
	if act.left_w > 0.0: lt = act.left(lt, act.left_w)
	if act.right_w > 0.0: right = act.right(right, act.right_w)
	_arm(1, right, Vector3(0.62, -0.72, 0.30).lerp(Vector3(0.75, -0.55, 0.35), sm)); _arm(0, lt, Vector3(-0.30, -0.95, 0.10))
	if detail: _face(dt, lk)
func _weapon(dt: float, aim: Vector3, ay: float, ap: float, sm: float, alert: float, run: float, stance: StringName, v: Vector3, phase: float) -> void:
	if stance == &"crouch": alert = maxf(alert, 0.85)                        # nothing in the way of the knees
	var C := G[3]; var cp := P[3]; var bob := Vector3(sin(phase * TAU) * 0.010, absf(sin(phase * TAU)) * 0.012, 0.0) * clampf(Vector2(v.x, v.z).length(), 0.0, 2.0); var q: Quaternion; var p: Vector3
	if pistol:
		var qa := _aimed(Vector3(-0.25, -0.9, -0.35)); var qr := _aimed(C * Vector3(-0.12, -0.72, -0.68)); var qc := _aimed(C * Vector3(0.05, -0.97, -0.24), C * Vector3(0, 0.25, -0.97)); var pr := cp + C * Vector3(0.03, -0.06, -0.33); var pc := cp + C * Vector3(0.29, -0.50, -0.03 + sin(phase * TAU + PI) * 0.0) + bob
		if stance == &"sit": pc = P[0] + Vector3(0.17, 0.10, -0.30); qc = _aimed(Vector3(-0.35, -0.15, -0.9))
		var al := maxf(alert, 0.0); q = qc.slerp(qr, al); p = pc.lerp(pr, al); qa = _aimed(aim); var eye := P[5] + G[5] * ((O[7] + O[8]) * 0.5); q = q.slerp(qa, sm); p = p.lerp(eye + aim * 0.47 - (qa * Vector3.UP) * float(hold.sight) + bob * 0.3, sm)
	else:
		var qr := _aimed(C * Vector3(-0.16, -0.54, -0.83)); var pr := cp + C * Vector3(0.115, 0.06, -0.115) - qr * ((hold.butt as Vector3) - Vector3(0, 0, float(hold.tuck) * (1.0 - act.left_w))); var qc := _aimed(C * Vector3(-0.66, -0.56, -0.50), Vector3(0.12, 0.92, -0.36)); var pc := cp + C * Vector3(0.155, -0.255, -0.205)
		if stance == &"sit": pc = P[0] + Vector3(0.17, 0.135, -0.235); qc = _aimed(Vector3(-0.86, 0.10, -0.50), Vector3(0.1, 0.9, -0.3))
		var al := alert if stance != &"sit" else 0.0; q = qc.slerp(qr, al); p = pc.lerp(pr, al) + bob
		if run > 0.0: var qx := _aimed(C * Vector3(-0.78, 0.36, -0.52), Vector3(0.1, 0.9, -0.4)); q = q.slerp(qx, run); p = p.lerp(cp + C * Vector3(0.165, -0.18, -0.20) + bob * 1.6, run)
		if sm > 0.0:
			var qa := _aimed(aim); var pa := cp + C * Vector3(0.118, 0.142, -0.100) - qa * (hold.butt as Vector3); var eye := P[5] + G[5] * O[8]; var e := qa.inverse() * (eye - pa); var fix := Vector3(clampf(e.x * 0.7, -0.05, 0.05), clampf((e.y - float(hold.sight)) * 0.75, -0.05, 0.075), 0.0)
			q = q.slerp(qa, sm); p = p.lerp(pa + qa * fix, sm)
	if act.weapon_down > 0.0: q = q.slerp(_aimed(C * Vector3(-0.22, -0.96, -0.16), C * Vector3(0, 0.2, -0.98)), act.weapon_down); p = p.lerp(cp + C * Vector3(0.07, -0.10, -0.175), act.weapon_down)
	# act offsets, recoil, then a little lag so that the arms have weight
	q = q * Quaternion.from_euler(act.gun_rot) * Quaternion(Vector3.RIGHT, kick.y) ; p += C * act.gun_pos + q * Vector3(0, 0, kick.x)
	if not _gset: _gq = q; _gp = p - cp; _gset = true
	var kg := 1.0 - exp(-dt * lerpf(13.0, 30.0, sm)); _gq = _gq.slerp(q, kg); _gp = _gp.lerp(p - cp, kg); gun = Transform3D(Basis(_gq), cp + _gp)
static func _aimed(d: Vector3, up := Vector3.UP) -> Quaternion: return Basis.looking_at(d, up if absf(d.normalized().dot(up.normalized())) < 0.985 else Vector3.BACK).get_rotation_quaternion()
## A free arm hanging and swinging with the steps. side 0 = left.
func _loose(side: int, phase: float, speed: float) -> Transform3D:
	var m := -1.0 if side == 0 else 1.0; var sw := sin(phase * TAU + (PI if side == 0 else 0.0)) * clampf(speed * 0.13, 0.0, 0.2); var C := Quaternion(Vector3.UP, G[3].get_euler().y); var d := C * Vector3(-m * 0.02, -0.97, -0.22 - sw).normalized(); var out := C * Vector3(m * 0.95, 0.0, -0.31)
	var x := out.cross(-d).normalized(); return Transform3D(Basis(x, (-d).cross(x), -d), P[3] + C * Vector3(m * 0.285, -0.565, -0.05 - sw))
func _arm(q: int, target: Transform3D, pole: Vector3) -> void:
	var b: int = R.SIDE[q]; var a: Array = _arm0[q]; var hq := target.basis.get_rotation_quaternion() * (a[6] as Quaternion); var w := target.origin - hq * (a[7] as Vector3)
	P[b] = P[3] + G[3] * O[b]; var rest := (O[b + R.ARM] as Vector3).normalized(); var to := (G[3].inverse() * (w - P[b])).normalized(); var c := Quaternion.IDENTITY.slerp(arc(rest, to), 0.17); G[b] = G[3] * c
	var sh := P[b] + G[b] * O[b + R.ARM]; var l1: float = a[4]; var l2: float = a[5]; var d := w - sh; var L := clampf(d.length(), 0.12, (l1 + l2) * 0.997); var u := d.normalized(); var pv := (G[3] * pole); pv = (pv - u * pv.dot(u)).normalized()
	var ca := clampf((l1 * l1 + L * L - l2 * l2) / (2.0 * l1 * L), -1.0, 1.0); var e := u * (l1 * ca) + pv * (l1 * sqrt(1.0 - ca * ca)); var n := pv.cross(u).normalized(); var d1 := e / l1; var d2 := (u * L - e) / l2
	G[b + R.ARM] = frame(d1, n) * (a[2] as Quaternion); G[b + R.FORE] = frame(d2.normalized(), n) * (a[3] as Quaternion); G[b + R.HAND] = hq; P[b + R.ARM] = sh; P[b + R.FORE] = sh + e; P[b + R.HAND] = sh + u * L
static func twist_of(q: Quaternion, ax: Vector3) -> Quaternion:
	var d := q.x * ax.x + q.y * ax.y + q.z * ax.z; var t := Quaternion(ax.x * d, ax.y * d, ax.z * d, q.w); return (t if q.w >= 0.0 else -t).normalized() if t.length_squared() > 1e-6 else Quaternion.IDENTITY
func _face(dt: float, lk: Vector3) -> void:
	_blink -= dt; _sac -= dt
	if _sac <= 0.0: _sac = _rng.randf_range(0.25, 1.8); _sac_to = Vector2(_rng.randfn(0.0, 0.055), _rng.randfn(0.0, 0.03))
	var l := G[5].inverse() * lk; eyes = eyes.lerp(Vector2(clampf(atan2(-l.x, -l.z), -0.5, 0.5), clampf(asin(clampf(l.y, -1.0, 1.0)), -0.35, 0.3)) + _sac_to, 1.0 - exp(-dt * 28.0)); var q := Quaternion(Vector3.UP, eyes.x) * Quaternion(Vector3.RIGHT, eyes.y); s.set_bone_pose_rotation(R.EYE_L, q); s.set_bone_pose_rotation(R.EYE_R, q)
	var c := 0.0
	if _blink < 0.0: c = 1.0 - absf(_blink + 0.08) / 0.08; if _blink < -0.16: _blink = _rng.randf_range(1.6, 6.0); c = 0.0
	c = maxf(c, act.squint); var lid := Quaternion(Vector3.RIGHT, -0.76 * clampf(c, 0.0, 1.0) + eyes.y * 0.35); s.set_bone_pose_rotation(R.LID_L, lid); s.set_bone_pose_rotation(R.LID_R, lid); s.set_bone_pose_rotation(R.JAW, Quaternion(Vector3.RIGHT, 0.012 - act.jaw * 0.22 - effort * 0.05 * (0.5 + 0.5 * sin(breath))))
## ankle: skeleton-space targets, yaw: extra foot yaw, tilt: ground tilt
func leg(q: int, ankle: Vector3, yaw: float, tilt: Quaternion) -> void:
	var b: int = R.SIDE[q]; var a: Array = _leg0[q]; var t := b + R.THIGH; var h := P[0] + G[0] * O[t]; var l1: float = a[2]; var l2: float = a[3]; var d := ankle - h; var L := clampf(d.length(), 0.2, (l1 + l2) * 0.9988); var u := d.normalized()
	# knee: keep the animated knee plane, turned with the foot
	var kd := G[t] * (a[0] as Vector3); var cd := G[t + 1] * (a[1] as Vector3); var pv := kd * l1 - (kd * l1 + cd * l2) * 0.5; pv = (Quaternion(Vector3.UP, yaw * 0.6) * (pv + G[t] * Vector3(0, 0, -0.03))); pv = (pv - u * pv.dot(u)).normalized()
	var ca := clampf((l1 * l1 + L * L - l2 * l2) / (2.0 * l1 * L), -1.0, 1.0); var e := u * (l1 * ca) + pv * (l1 * sqrt(1.0 - ca * ca)); var g1 := arc(kd, e) * G[t]; var g2 := arc(cd, u * L - e) * G[t + 1]; var y := Quaternion(Vector3.UP, yaw)
	G[t] = g1; G[t + 1] = g2; var f := tilt * y * G[t + 2]; var toe := tilt * y * G[t + 3]; G[t + 2] = f; G[t + 3] = toe; P[t] = h; P[t + 1] = h + e; P[t + 2] = h + u * L; P[t + 3] = P[t + 2] + f * O[t + 3]
func write() -> void:
	s.set_bone_pose_position(0, P[0]); s.set_bone_pose_rotation(0, G[0])
	for k in range(1, 14): var i: int = CORE[k]; s.set_bone_pose_rotation(i, G[parent[i]].inverse() * G[i])
	for q in 2:
		var b: int = R.SIDE[q]; var a: Array = _arm0[q]; var arm := G[b].inverse() * G[b + R.ARM]; var hand := G[b + R.FORE].inverse() * G[b + R.HAND]; var tw := twist_of(arm, a[0]); s.set_bone_pose_rotation(b, G[3].inverse() * G[b]); s.set_bone_pose_rotation(b + R.ARM, arm); s.set_bone_pose_rotation(b + R.DELT, arm * tw.inverse() * Quaternion.IDENTITY.slerp(tw, 0.3))
		s.set_bone_pose_rotation(b + R.FORE, G[b + R.ARM].inverse() * G[b + R.FORE]); s.set_bone_pose_rotation(b + R.HAND, hand); s.set_bone_pose_rotation(b + R.TWIST, twist_of(hand, a[1]))
