class_name WeaponRecoil
extends RefCounted
## Recoil as separately simulated parts: slide of the weapon into the shoulder, rotation around the stock,
## the slower answer of arms and shoulder, and the push on the head. Peaks are the values in WeaponData.
const DEG := PI / 180.0
const Character := preload("res://weapons/weapon_character.gd")
var data: WeaponData
var who := Character.new()
var heat := 0.0                           ## 0..1 length of the current burst
var shots := 0
var _back := Damped3.new(30.0, 0.62)      ## translation, metres
var _turn := Damped3.new(18.0, 0.58)      ## pitch, yaw, roll, radians
var _body := Damped3.new(7.5, 0.72)       ## slow rocking of the shoulder: x pitch, y drop, z back
var _jolt := Damped3.new(27.0, 0.45)      ## head jolt without net aim change
var _jolt_last := Vector3.ZERO
var _climb := Vector2.ZERO                ## aim change still to be delivered to the view, x yaw, y pitch
var _settle := Vector2.ZERO               ## share of it that comes back
var _since := 9.0
var _late: Array[Vector4] = []            ## delayed hand answers: seconds left, pitch, yaw, back
var _side := 0.0
var _rng := RandomNumberGenerator.new()
func bind(d: WeaponData) -> void:
	data = d; who = Character.of(d); var w := sqrt(d.spring_stiffness); var z := clampf(d.spring_damping / (2.0 * w), 0.3, 0.95)
	_back.omega = w * 1.9; _back.zeta = maxf(z, 0.5); _turn.omega = w * 1.2; _turn.zeta = z; _body.omega = who.shoulder; _jolt.omega = clampf(w * 1.75, 16.0, 40.0)
	for s: Damped3 in [_back, _turn, _body, _jolt]: s.reset()
	_jolt_last = Vector3.ZERO; _climb = Vector2.ZERO; _settle = Vector2.ZERO; _late.clear(); heat = 0.0; _since = 9.0; shots = 0
func seed_with(s: int) -> void: _rng.seed = s
## control: 1 is the data value, above is harder to hold. open: seconds until the action reaches the rear, 0 for a pump.
func fire(control: float, shake: float, aim: float, open := 0.0) -> void:
	shots += 1; _since = 0.0
	# sideways force follows its own past a little, so strings wander instead of alternating
	_side = clampf(_side * 0.45 + _rng.randfn(who.drift, who.wander), -1.25, 1.25)
	var force := clampf(_rng.randfn(1.0, 0.085), 0.8, 1.22); var up := force * _rng.randf_range(0.92, 1.09)
	var grip := lerpf(1.12, 0.66, aim) * lerpf(1.0, control, 0.4)
	var pitch := data.kick_up_deg * DEG * up * grip; var yaw := -_side * data.kick_side_deg * DEG * grip
	var roll := (_rng.randf_range(0.35, 1.0) * (1.0 if _side >= 0.0 else -0.75)) * -data.kick_roll_deg * who.roll * DEG * grip
	# the head rests on the stock while aiming and rides back with it, so the sight comes only part of the way towards the eye
	var near := lerpf(1.0, who.cheek, aim); _back.kick(Vector3(_side * 0.0010, data.kick_back * 0.05, data.kick_back * force) * near)
	_turn.kick(Vector3(pitch, yaw, roll))
	_body.kick(Vector3(pitch * 0.30, -data.kick_back * 0.10 * near, data.kick_back * who.push * force * near))
	# the hands push back a reaction time later, never quite the same; a braced weapon is held down harder as a string goes on
	_late.append(Vector4(_rng.randf_range(who.answer.x, who.answer.y), -pitch * (_rng.randf_range(who.hold.x, who.hold.y) + heat * 0.24 + (0.18 + heat * 0.16) * aim), -yaw * _rng.randf_range(0.2, 0.5), -data.kick_back * 0.12 * near))
	if open > 0.0:      # the moving mass of the action, in time with what the eye sees and the ear hears
		var m := _rng.randf_range(0.85, 1.15) * lerpf(1.0, 0.8, aim)
		_late.append(Vector4(open, who.rear.x * DEG * m, 0.0, who.rear.y * m)); _late.append(Vector4(open * 2.35, who.shut.x * DEG * m, 0.0, who.shut.y * m))
	_climb += Vector2(-_side * data.camera_side_deg, data.camera_climb_deg * up) * DEG * control
	_jolt.kick(Vector3(data.camera_climb_deg * 0.55 * force, -_side * data.camera_climb_deg * 0.22, 0.0) * DEG * shake)
	heat = minf(heat + 0.085, 1.0)
func step(dt: float) -> void:
	if dt <= 0.0 or data == null: return
	_since += dt; var left := dt
	while left > 0.0:           # up to the next answer of hands or action, so that it lands on its own time at any frame rate
		var next := -1; var h := left
		for i in _late.size():
			if _late[i].x <= h: h = maxf(_late[i].x, 0.0); next = i
		if h > 0.0: _back.step(h); _turn.step(h); _body.step(h); _jolt.step(h)
		for i in _late.size(): var q := _late[i]; q.x -= h; _late[i] = q
		if next >= 0: var l := _late[next]; _turn.kick(Vector3(l.y, l.z, 0.0)); _back.kick(Vector3(0, 0, l.w)); _late.remove_at(next)
		left -= h
		if next < 0: break
	if _since > 0.16: heat = maxf(heat - dt * 1.9, 0.0)
## Aim change to hand to the player this tick: x yaw, y pitch in radians. counter is the player's own look movement in the same axes.
func take_view_kick(dt: float, counter: Vector2) -> Vector2:
	var part := _climb * (1.0 - exp(-dt * 30.0)); _climb -= part; _settle += part * data.recovery
	# what the player already pulled back by hand is not returned a second time
	if _settle.y > 0.0 and counter.y < 0.0: _settle.y = maxf(_settle.y + counter.y, 0.0)
	if _settle.x * counter.x < 0.0: _settle.x = move_toward(_settle.x, 0.0, absf(counter.x))
	if _since > 0.11: var back := _settle * (1.0 - exp(-dt * 5.5)); _settle -= back; part -= back
	var j := _jolt.value - _jolt_last; _jolt_last = _jolt.value
	return part + Vector2(j.y, j.x)
func offset() -> Vector3: return _back.value + Vector3(0, _body.value.y, _body.value.z)
func rotation() -> Vector3: return _turn.value + Vector3(_body.value.x, 0, 0)
func idle() -> bool: return _since > 1.2
