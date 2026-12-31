class_name EnemyBody
extends Node3D
## Visual rig and hitboxes of an opponent. No decisions here: Enemy says how it moves, where it aims and what it does.
## Pooling: EnemyBody.obtain() instead of new(), recycle() instead of queue_free(). build() may be called again at any time.
## Places: the origin is the floor between the feet. Sitting puts the hips above the origin at 0.59 m: a seat 0.46 to 0.48 m high whose front
## edge is about 0.3 m ahead of the origin; leaning needs a wall 0.30 m behind the origin; open_door reaches to a handle 1.05 m high, 0.6 m ahead.
signal footstep(left: bool)
signal came_to_rest                                  ## the body lies still after dying
const Rig := preload("res://ai/body/body_rig.gd")
const Anim := preload("res://ai/body/body_anim.gd")
const Pose := preload("res://ai/body/body_pose.gd")
const Feet := preload("res://ai/body/body_feet.gd")
const Weapon := preload("res://ai/body/body_weapon.gd")
const Boxes := preload("res://ai/body/body_boxes.gd")
const Fall := preload("res://ai/body/body_fall.gd")
static var _spare: Array = []
var skeleton: Skeleton3D
var look := 0
var alive := true
var weapon_id: StringName
var anim := Anim.new()
var pose := Pose.new()
var feet := Feet.new()
var boxes := Boxes.new()
var fall: Fall = null
var weapon: Node3D
var rng := RandomNumberGenerator.new()
var velocity := Vector3.ZERO                         ## body space, smoothed
var stance: StringName = &"stand"
var alertness := -1.0                                ## set 0..1 to override the automatic calm / ready posture
var interval := 0.0                                  ## seconds between updates, from set_quality
var cost_usec := 0                                   ## time of the last update, for the performance test
var _want_v := Vector3.ZERO; var _turn := 0.0
var _aim_point := Vector3.FORWARD; var _aim_w := 0.0; var _aimed_at := -100.0
var _look_point := Vector3.FORWARD; var _look_w := 0.0
var _clock := 0.0; var _now := 0.0; var _meshes: Array[MeshInstance3D] = []; var _seen: VisibleOnScreenNotifier3D
var _data: WeaponData; var _distance := 5.0; var _skip := 0; var _built := false
var _hands_free := false
var _magazine: Node3D
var _sag := 0.0
var _was_at := Vector3.ZERO
var _ankles := [Vector3.ZERO, Vector3.ZERO]; var _foot := [Quaternion.IDENTITY, Quaternion.IDENTITY]; var _yaw := [0.0, 0.0]; var _con := [1.0, 1.0]
static func obtain() -> EnemyBody:
	while not _spare.is_empty():
		var b: Variant = _spare.pop_back()
		if is_instance_valid(b):
			if (b as Node).get_parent(): (b as Node).get_parent().remove_child(b)
			return b
	return EnemyBody.new()
## `tree` is needed when the body has just left it together with its owner.
func recycle(tree: SceneTree = null) -> void:
	if fall: fall.abort(); fall = null
	visible = false; set_process(false); boxes.enable(false)
	if tree == null and is_inside_tree(): tree = get_tree()
	var h := Fall.holder(tree) if tree else null
	if get_parent(): get_parent().remove_child(self)
	if h: h.add_child(self)
	for c in footstep.get_connections(): footstep.disconnect(c.callable)
	for c in came_to_rest.get_connections(): came_to_rest.disconnect(c.callable)
	if not _spare.has(self): _spare.append(self)
static func drain() -> void:
	for b: Variant in _spare: if is_instance_valid(b): (b as Node).free()
	_spare.clear()
# ---------------------------------------------------------------- building
func build(p_look: int, _personality: StringName, p_weapon: StringName, p_rng: RandomNumberGenerator) -> void:
	rng.seed = p_rng.randi() if p_rng else randi(); look = posmod(p_look, BodyLook.LOOKS.size()); weapon_id = p_weapon; _data = Game.weapons.get(p_weapon); process_priority = 20
	if skeleton == null:
		skeleton = Rig.make_skeleton(); add_child(skeleton); _seen = VisibleOnScreenNotifier3D.new(); _seen.aabb = AABB(Vector3(-0.9, -0.2, -0.9), Vector3(1.8, 2.3, 1.8)); add_child(_seen); anim.setup(self, skeleton); feet.placed.connect(func(l: bool) -> void: footstep.emit(l))
	if fall: fall.abort(); fall = null
	alive = true; visible = true; _built = true; _want_v = Vector3.ZERO; velocity = Vector3.ZERO; _aim_w = 0.0; _look_w = 0.0; _aimed_at = -100.0; _clock = 0.0; _now = 0.0; _sag = 0.0; stance = &"stand"; alertness = -1.0; interval = 0.0
	var tall := BodyLook.dress(skeleton, look, rng, _meshes); skeleton.scale = Vector3.ONE * tall; anim.scale = tall; feet.size = tall; pose.setup(skeleton, rng.randi()); pose.reset(); feet.reset()
	if weapon: weapon.queue_free(); remove_child(weapon)
	weapon = Weapon.make(weapon_id); add_child(weapon); _magazine = weapon.get_node_or_null(^"Magazine") as Node3D; pose.hold = Weapon.measure(weapon, weapon_id); pose.pistol = pose.hold.pistol; BodyLook.fingers(skeleton, pose, weapon)
	boxes.setup(skeleton, get_parent(), BodyLook.LOOKS[look].get("vest", false)); anim.reset(rng, stance); set_process(true); _update(0.0, true)
# ---------------------------------------------------------------- driving
func locomotion(local_velocity: Vector3, p_stance: StringName, turn_rate: float) -> void:
	if _now == 0.0 and p_stance != stance: anim.reset(rng, p_stance)
	if stance == &"sit" and p_stance != &"sit": pose.rise = 1.0
	_want_v = local_velocity; stance = p_stance; _turn = turn_rate
func aim_at(point: Vector3, weight: float) -> void:
	_aim_point = point; _aim_w = clampf(weight, 0.0, 1.0)
	if weight > 0.05: _aimed_at = _now
func look_at_point(point: Vector3, weight: float) -> void: _look_point = point; _look_w = clampf(weight, 0.0, 1.0)
## seconds overrides the default duration, e.g. for a slow shell-by-shell reload.
func action(what: StringName, seconds := 0.0) -> float:
	if not alive: return 0.0
	match what:
		&"flinch_front": pose.hit(Vector3.BACK, rng.randf_range(0.85, 1.2), &"torso")
		&"flinch_back": pose.hit(Vector3.FORWARD, rng.randf_range(0.85, 1.2), &"torso")
		&"flinch_left": pose.hit(Vector3.RIGHT, rng.randf_range(0.85, 1.2), &"torso")
		&"flinch_right": pose.hit(Vector3.LEFT, rng.randf_range(0.85, 1.2), &"torso")
		&"flinch_leg": pose.hit(Vector3(rng.randf_range(-0.5, 0.5), 0, 0.6), 1.0, &"leg")
		&"reload": if seconds <= 0.0 and _data: seconds = _data.reload_time if not _data.per_shell_reload else _data.reload_time + _data.shell_time * 3.0
	if String(what).begins_with("flinch") and pose.act.name != &"": return 0.5        # a hit never cancels what the hands are doing
	var length := pose.act.start(what, seconds, rng.randf()); BodyLook.free_hands(skeleton, pose, weapon, what); _hands_free = true; return length
## The next action that touches a door takes its hand to this place in the world, as far as the arm goes.
func reach_for(point: Vector3) -> void:
	var p := _space().affine_inverse() * point; var from := Vector3(-0.19, 1.40, -0.12); pose.act.goal = from + (p - from).limit_length(0.62)
## Exact reaction to a bullet: direction and zone from the hit. Use it instead of the flinch actions when the DamageInfo is at hand.
func react(info: DamageInfo) -> void:
	if alive and _built: pose.hit(_space().basis.get_rotation_quaternion().inverse() * info.direction, clampf(0.55 + info.amount * 0.014, 0.6, 1.6), info.zone)
func fire() -> void:
	if not alive: return
	var k := _data.kick_back if _data else 0.025; var u := deg_to_rad(_data.kick_up_deg if _data else 1.5); pose.recoil(k, u); Fx.muzzle(muzzle_transform(), _data.suppressed if _data else false, false)
func muzzle_transform() -> Transform3D: return (global_transform * skeleton.transform * pose.gun * (pose.hold.muzzle as Transform3D)).orthonormalized() if _built else global_transform
func head_position() -> Vector3: return global_transform * skeleton.transform * (pose.P[5] + pose.G[5] * Vector3(0, 0.09, -0.03)) if _built else global_position + Vector3.UP * 1.62
func chest_position() -> Vector3: return global_transform * skeleton.transform * (pose.P[3] + pose.G[3] * Vector3(0, 0.02, -0.03)) if _built else global_position + Vector3.UP * 1.3
func die(info: DamageInfo) -> void:
	if not alive or not _built: return
	alive = false; pose.act.stop(); fall = Fall.new(self, info); set_process(true)
## Lowers the update rate when far or unseen. Call it a few times a second.
func set_quality(distance: float) -> void:
	_distance = distance; var seen := _seen.is_on_screen()
	if not seen: interval = 0.033 if distance < 9.0 else (0.066 if distance < 18.0 else 0.15)
	else: interval = 0.0 if distance < 11.0 else (0.024 if distance < 20.0 else (0.04 if distance < 32.0 else 0.066))
	feet.rays = distance < 26.0; for m in _meshes: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if distance < 34.0 and not m.has_meta(&"no_shadow") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _process(dt: float) -> void:
	if not _built: return
	if not alive:
		if fall and not fall.tick(dt): set_process(false); came_to_rest.emit()
		return
	_clock += dt; _now += dt
	if _clock < interval: return
	var t := Time.get_ticks_usec(); _update(minf(_clock, 0.2), false); _clock = 0.0; cost_usec = Time.get_ticks_usec() - t
func _space() -> Transform3D: return ((get_global_transform_interpolated() if is_physics_interpolated_and_enabled() else global_transform) if is_inside_tree() else transform) * skeleton.transform
func _update(dt: float, first: bool) -> void:
	velocity = velocity.lerp(Vector3(_want_v.x, 0, _want_v.z), 1.0 - exp(-dt * 12.0)) if not first else Vector3.ZERO
	var want := alertness
	if want < 0.0: want = 1.0 if _now - _aimed_at < 5.0 and _aimed_at > -1.0 else (0.45 if stance == &"guard" else 0.0)
	var X := _space(); var S := skeleton.scale.x
	if first or X.origin.distance_squared_to(_was_at) > 0.36: feet.reset()                 # moved by somebody, not by his own legs
	_was_at = X.origin; var iq := X.basis.get_rotation_quaternion().inverse()
	anim.shorten = lerpf(1.0, 0.70, feet.stairs)
	anim.drive(dt, velocity, stance, want, func() -> float: return feet.start_phase(_ankles, X.basis * velocity)); pose.read()
	var eye := X * Vector3(0, 1.55, 0) if stance != &"crouch" and stance != &"sit" else X * Vector3(0, 1.15, 0); var ad := iq * (_aim_point - X * Vector3(0, 1.55, 0)); var ld := iq * (_look_point - eye); ad = ad.normalized() if ad.length_squared() > 0.01 else Vector3.FORWARD; ld = ld.normalized() if ld.length_squared() > 0.01 else Vector3.FORWARD
	# feet before the pelvis moves: the animated ankles are the wish, the ground has the last word
	var Y := X.basis.get_euler().y; var c := anim.contacts()
	for q in 2: var b: int = Rig.SIDE[q] + Rig.FOOT; _ankles[q] = X * pose.P[b]; var f := pose.G[b] * Vector3.FORWARD; _foot[q] = X.basis.get_rotation_quaternion() * pose.G[b]; _yaw[q] = Y + atan2(-f.x, -f.z); _con[q] = c.x if q == 0 else c.y
	var base := X.origin.y
	if anim.shorten < 0.99 and anim.gait > 0.0:                                     # shorter steps on stairs: pull the feet in along the way
		var way := X.basis * velocity; way.y = 0.0
		if way.length_squared() > 0.01:
			way = way.normalized()
			for q in 2: _ankles[q] -= way * ((_ankles[q] as Vector3) - X.origin).dot(way) * (1.0 - anim.shorten) * anim.gait
	if stance == &"sit" and anim.gait < 0.5: feet.rays = false
	feet.update(dt, base, _ankles, _foot, _yaw, _con, anim.gait, X.basis * velocity / S, _turn, get_world_3d().direct_space_state if is_inside_tree() else null)
	pose.hips(dt); pose.P[0].y += feet.drop / S; var inv := X.affine_inverse(); var A0: Vector3 = inv * (feet.ankle[0] as Vector3); var A1: Vector3 = inv * (feet.ankle[1] as Vector3); _reach(A0, A1, dt)
	pose.upper(dt, ad, _aim_w, ld, _look_w, velocity, anim.alert if stance != &"sit" else 0.0, stance, anim.phase, _distance < 14.0)
	for q in 2:
		var n: Vector3 = iq * (feet.slope[q] as Vector3); pose.leg(q, A0 if q == 0 else A1, feet.yaw[q], Quaternion(Vector3.UP, n.normalized()).slerp(Quaternion.IDENTITY, 0.0 if feet.planted[q] else 0.6) if n.y < 0.999 else Quaternion.IDENTITY)
	if _hands_free and pose.act.name == &"": _hands_free = false; BodyLook.fingers(skeleton, pose, weapon)
	pose.write(); weapon.transform = skeleton.transform * pose.gun; weapon.scale = Vector3.ONE
	if _magazine and _magazine.visible == pose.act.magazine_out: _magazine.visible = not pose.act.magazine_out
	if _distance < 60.0: boxes.follow(pose)
## Lowers the pelvis when a leg would have to stretch, so that the sole stays on the floor; softly, because heads must not jump.
func _reach(a: Vector3, b: Vector3, dt: float) -> void:
	var need := 0.0
	for q in 2:
		var i: int = Rig.SIDE[q] + Rig.THIGH; var h := pose.P[0] + pose.G[0] * pose.O[i]; var t := a if q == 0 else b; var L := (float(pose._leg0[q][2]) + float(pose._leg0[q][3])) * 0.997; var flat := Vector2(t.x - h.x, t.z - h.z).length_squared(); var top := t.y + sqrt(maxf(L * L - flat, 0.01))
		need = maxf(need, h.y - top)
	_sag = move_toward(_sag, lerpf(_sag, need, 1.0 - exp(-dt * (22.0 if need > _sag else 8.0))), dt * 2.0); pose.P[0].y -= _sag
