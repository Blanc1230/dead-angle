class_name PlayerMotor
extends Node
## Movement. The collider is an upright cylinder that floats STEP_CLEAR above the feet; a sphere probe
## finds the ground below it. Stairs, thresholds and rubble therefore never touch the collider, walls
## always answer with a level normal, and the feet follow a smooth curve over every edge.
const RADIUS := 0.30
const STAND := 1.80
const CROUCHED := 1.25
const STEP_CLEAR := 0.34             ## obstacles below this are walked over
const STEP_DOWN := 0.38              ## drops below this are followed instead of fallen
const PROBE := 0.285
const WALK := 2.5
const SPRINT := 4.7
const CROUCH := 1.3
const BACK := 0.85
const STRAFE := 0.92
const ACCEL := 14.0
const BRAKE := 18.0
const SPRINT_TURN := 8.5             ## sideways grip while sprinting, m/s^2: about 105 degrees per second
const EASE := 1.1                    ## speed difference below which acceleration fades out
const SPRINT_BUILD := 0.55           ## seconds to full sprint
const SPRINT_STOP := 0.22
const CROUCH_TIME := 0.30
const LEAN_TIME := 0.24
const LEAN_REACH := 0.42
const HEAD_RADIUS := 0.15
const GRAVITY := 9.81
const WALKABLE := 0.70               ## cosine of the steepest floor, 45 degrees
const MARGIN := 0.004
const TOUCH := 0.012                 ## a wall this close still counts as touched
const LIGHT_PROP := 25.0             ## kg; anything lighter is pushed and never stood on

var crouch := 0.0                    ## 0 standing .. 1 crouched, eased
var lean := 0.0                      ## -1 .. 1 after collision
var sprint := 0.0                    ## 0 .. 1 build-up
var grounded := true
var ground: Object                   ## collider under the feet
var ground_point := Vector3.ZERO
var fall_speed := 0.0
var travelled := 0.0                 ## metres really covered on the ground in the last tick
var crouch_before := 0.0; var lean_before := 0.0
var vaulting: bool:
	get: return vault.active
var vault := PlayerVault.new()

var _p: Player
var _shape: CylinderShape3D
var _node: CollisionShape3D
var _cmd := PlayerCommand.new()
var _want_vault := false
var _crouch_line := 0.0              ## linear progress; crouch is its eased value
var _lean_line := 0.0
var _walls: Array[Vector3] = []
var _hit := KinematicCollision3D.new()
var _probe := SphereShape3D.new()
var _probe_q := PhysicsShapeQueryParameters3D.new()
var _head := SphereShape3D.new()
var _head_q := PhysicsShapeQueryParameters3D.new()
var _foot := CylinderShape3D.new()
var _foot_q := PhysicsShapeQueryParameters3D.new()
var _ray := PhysicsRayQueryParameters3D.new()

func setup(p: Player) -> void:
	_p = p; _node = p.get_node("Shape"); _shape = CylinderShape3D.new(); _shape.radius = RADIUS; _node.shape = _shape
	_probe.radius = PROBE; _head.radius = HEAD_RADIUS; _foot.radius = RADIUS + 0.03; _foot.height = STEP_CLEAR
	var me: Array[RID] = [p.get_rid()]
	for q: PhysicsShapeQueryParameters3D in [_probe_q, _head_q, _foot_q]: q.exclude = me; q.collision_mask = Layers.SOLID
	_probe_q.shape = _probe; _head_q.shape = _head; _foot_q.shape = _foot; _foot_q.collision_mask = Layers.PROP
	_ray.exclude = me; _ray.collision_mask = Layers.SOLID
	vault.setup(p, self); _fit(STAND)

func reset() -> void:
	sprint = 0.0; fall_speed = 0.0; grounded = true; lean = 0.0; _lean_line = 0.0; lean_before = 0.0
	crouch = 0.0; _crouch_line = 0.0; crouch_before = 0.0; vault.cancel(); _want_vault = false; _walls.clear(); _fit(STAND)

## Called every rendered frame. Presses are kept until the next physics tick so none is ever lost.
func latch(c: PlayerCommand) -> void:
	_cmd = c; _want_vault = _want_vault or c.vault

func height() -> float: return lerpf(STAND, CROUCHED, crouch)
func eye_height() -> float: return lerpf(CameraRig.EYE_STAND, CameraRig.EYE_CROUCH, crouch)
func lean_offset() -> float: return lean * LEAN_REACH

func tick(delta: float) -> void:
	crouch_before = crouch; lean_before = lean; travelled = 0.0
	if _want_vault and _p.alive and not vault.active and grounded: vault.try_start()
	_want_vault = false
	if vault.active: _stance(delta, true); _update_lean(0.0, delta); vault.tick(delta); return
	var live := _p.alive
	_stance(delta, _cmd.crouch if live else false)
	_update_sprint(delta)
	_update_lean(_cmd.lean * (1.0 - sprint) if live else 0.0, delta)
	var from := _p.global_position
	var v := Vector3(_p.velocity.x, 0, _p.velocity.z)
	_feel_walls()
	var wish := _wish() if live else Vector3.ZERO
	v = _accelerate(_clip(v, _walls), _around_jamb(wish, _clip(wish, _walls)), delta)
	v = _slide(v, wish, delta)
	v = _follow_ground(from, v, delta)
	_p.velocity = Vector3(v.x, 0.0 if grounded else -fall_speed, v.z)
	_tell_floor()
	if grounded: travelled = Vector2(_p.global_position.x - from.x, _p.global_position.z - from.z).length()
	_nudge_props(v)

# ---------------------------------------------------------------- intent
func _wish() -> Vector3:
	var m := _cmd.move.limit_length(1.0)
	if m.length_squared() < 0.0004: return Vector3.ZERO
	m.x *= 1.0 - 0.55 * sprint
	var n := m.normalized()
	var side := n.x * STRAFE; var along := n.y * (BACK if n.y < 0.0 else 1.0)
	var top := lerpf(lerpf(WALK, SPRINT, sprint * sprint * (3.0 - 2.0 * sprint)), CROUCH, crouch) * Vector2(side, along).length() * m.length()
	var w := _p.weapons
	if w and w.current: top *= w.current.move_speed_factor
	if w: top *= lerpf(1.0, 0.62, clampf(w.aim_fraction, 0.0, 1.0))
	top *= 1.0 - 0.35 * absf(lean)
	return Basis(Vector3.UP, _p.yaw) * Vector3(n.x, 0, -n.y) * top

func _update_sprint(delta: float) -> void:
	var on := _p.alive and _cmd.sprint and _cmd.move.y > 0.55 and not _cmd.aim and crouch < 0.35 and grounded and _p.speed() > 0.6 * WALK
	sprint = move_toward(sprint, 1.0 if on else 0.0, delta / (SPRINT_BUILD if on else SPRINT_STOP))

## Full force while the difference is large, fading as the wanted speed comes near: the first
## tick already turns the body, but speed settles instead of snapping.
func _accelerate(v: Vector3, wish: Vector3, delta: float) -> Vector3:
	if not grounded: return v.move_toward(wish, 1.5 * delta) if wish != Vector3.ZERO else v
	var gap := wish - v; var size := gap.length()
	if size < 0.0005: return wish
	var braking := wish == Vector3.ZERO or v.dot(wish) < 0.0 or wish.length() < v.length() - 0.05
	var push := (BRAKE if braking else ACCEL) * lerpf(0.28, 1.0, smoothstep(0.0, EASE, size)) * delta
	if sprint > 0.05 and v.length() > WALK:
		var dir := v.normalized(); var along := gap.dot(dir); var across := gap - dir * along
		var grip := lerpf(ACCEL, SPRINT_TURN, sprint) * delta
		return v + dir * clampf(along, -push, push) + across.limit_length(grip)
	return wish if size <= push else v + gap / size * push

func _stance(delta: float, want: bool) -> void:
	var target := 1.0 if want else 0.0
	if is_equal_approx(_crouch_line, target): return
	var line := move_toward(_crouch_line, target, delta / CROUCH_TIME); var eased := line * line * (3.0 - 2.0 * line)
	var h := lerpf(STAND, CROUCHED, eased)
	if h > height() and _p.test_move(_p.global_transform, Vector3.UP * (h - height() + 0.02), null, MARGIN): return   # no headroom: stay down
	if _crouch_line == 1.0 - target: AudioDirector.rustle(true)
	_crouch_line = line; crouch = eased; _fit(h)

func _fit(h: float) -> void:
	_shape.height = h - STEP_CLEAR; _node.position.y = STEP_CLEAR + _shape.height * 0.5

func _update_lean(target: float, delta: float) -> void:
	if _lean_line != target and _lean_line in [0.0, 1.0, -1.0]: AudioDirector.rustle(false)
	_lean_line = move_toward(_lean_line, clampf(target, -1.0, 1.0), delta / LEAN_TIME)
	var eased := signf(_lean_line) * smoothstep(0.0, 1.0, absf(_lean_line))
	lean = eased * lean_room(signf(eased), absf(eased)) if absf(eased) > 0.001 else 0.0

## Share of a wished lean that is free. The head sphere keeps the camera's near plane out of walls.
func lean_room(side: float, amount: float) -> float:
	var head := _p.global_position + Vector3.UP * (eye_height() - 0.02)
	_head_q.transform = Transform3D(Basis.IDENTITY, head); _head_q.motion = Basis(Vector3.UP, _p.yaw) * Vector3(side * LEAN_REACH * amount, -0.05 * amount, 0)
	return _p.get_world_3d().direct_space_state.cast_motion(_head_q)[0]

# ---------------------------------------------------------------- walls
## Walls touched in the last tick are looked at again before accelerating. The part of the wish that
## points into them is dropped, so leaning on a wall produces no push, no rebound and no jitter.
func _feel_walls() -> void:
	var still: Array[Vector3] = []
	for n in _walls:
		if _p.test_move(_p.global_transform, -n * TOUCH, _hit, MARGIN):
			var m := _hit.get_normal(); m.y = 0.0
			if m.length_squared() > 0.01 and _hit.get_collider() is not RigidBody3D: _add_wall(still, m.normalized())
	_walls = still

## Rounding a corner turns the normal a little every tick; only really different faces count twice.
static func _add_wall(list: Array[Vector3], n: Vector3) -> void:
	for i in list.size():
		if list[i].dot(n) > 0.985: list[i] = n; return
	list.append(n)

## Nearest velocity that points into none of the faces; zero when they leave no way out.
static func _clip(v: Vector3, faces: Array[Vector3]) -> Vector3:
	if faces.is_empty(): return v
	var want := v
	for pass_ in 6:
		var clean := true
		for n in faces:
			if v.dot(n) < -1e-6: v = v.slide(n); clean = false
		if clean: return v if v.dot(want) > 0.0 else Vector3.ZERO
	return Vector3.ZERO

## Shoulder caught on a door jamb: when the way is free a hand's width to one side, drift there instead
## of sticking. Costs a few tests and only while something really blocks the way.
func _around_jamb(wish: Vector3, free: Vector3) -> Vector3:
	if _walls.is_empty() or wish.length_squared() < 0.2 or free.length() > wish.length() * 0.45: return free
	var face := _walls[0]
	for n in _walls:
		if wish.dot(n) < wish.dot(face): face = n
	var side := Vector3(face.z, 0, -face.x); var here := _p.global_transform
	if side.dot(wish) < 0.0: side = -side
	for s: float in [0.14, -0.14, 0.28, -0.28, 0.42, -0.42]:
		if _p.test_move(here, side * s, null, MARGIN) or _p.test_move(here.translated(side * s), face * -0.45, null, MARGIN): continue
		return _clip(side * signf(s) * minf(wish.length(), 1.3), _walls)
	return free

func _slide(v: Vector3, wish: Vector3, delta: float) -> Vector3:
	var motion := v * delta; var met: Array[Vector3] = []
	for i in 5:
		if motion.length_squared() < 1e-9: break
		var y := _p.global_position.y
		var hit := _p.move_and_collide(motion, false, MARGIN)
		_p.global_position.y = y                 # depenetration may only act sideways, the ground probe owns the height
		if hit == null: break
		var n := hit.get_normal(); n.y = 0.0
		if n.length_squared() < 0.01: break
		n = n.normalized()
		_push(hit, v, n)
		_add_wall(met, n); _add_wall(_walls, n)
		v = _clip(v, met); motion = hit.get_remainder(); motion.y = 0.0; motion = _clip(motion, met)
		if v.dot(wish) < 0.0 and met.size() + _walls.size() > 2: return Vector3.ZERO      # a wedge must not throw the body back out
	return v

## Transfers momentum to loose objects by what they weigh; doors get the contact so they can swing.
func _push(hit: KinematicCollision3D, v: Vector3, n: Vector3) -> void:
	var c := hit.get_collider(); var closing := -v.dot(n)
	if closing <= 0.0: return
	if c is RigidBody3D:
		var b := c as RigidBody3D
		if b.freeze: return
		var gain := maxf(closing - b.linear_velocity.dot(-n), 0.0)
		b.apply_impulse(-n * gain * minf(b.mass, 14.0) * 0.55, hit.get_position() - b.global_position)
	elif c is Node and (c as Node).has_method(&"pushed_by_player"): c.call(&"pushed_by_player", _p, hit.get_position(), -n * closing)

## Things lower than the step height pass under the collider, so the feet move them aside.
func _nudge_props(v: Vector3) -> void:
	if v.length_squared() < 0.02: return
	_foot_q.transform = Transform3D(Basis.IDENTITY, _p.global_position + Vector3.UP * (STEP_CLEAR * 0.5 + 0.02))
	for r in _p.get_world_3d().direct_space_state.intersect_shape(_foot_q, 6):
		var b := r.collider as RigidBody3D
		if b == null or b.freeze or b.mass > LIGHT_PROP: continue
		var away := b.global_position - _p.global_position; away.y = 0.0
		away = (away.normalized() + v.normalized()).normalized() if away.length_squared() > 1e-5 else v.normalized()
		var gain := v.length() * 0.8 - b.linear_velocity.dot(away)
		if gain > 0.0: b.apply_central_impulse((away + Vector3.UP * 0.12) * gain * minf(b.mass, 6.0) * 0.5)

# ---------------------------------------------------------------- ground
## Puts the feet on whatever carries them. `from` is the position before this tick's sideways move.
func _follow_ground(from: Vector3, v: Vector3, delta: float) -> Vector3:
	if not grounded: fall_speed = minf(fall_speed + GRAVITY * delta, 22.0)
	var drop := STEP_DOWN if grounded else fall_speed * delta + 0.01
	var g := _find_ground(_p.global_position, drop)
	if g.is_empty():
		if grounded: grounded = false; fall_speed = 0.0; ground = null
		else: _fall(fall_speed * delta)
		return v
	if g.steep:
		# A slope nobody can stand on: refuse to climb it, slip off when already above it.
		var n: Vector3 = g.normal; n.y = 0.0; n = n.normalized()
		if g.y > from.y + 0.002 and grounded:
			_p.global_position = from; return v.slide(n) if v.dot(n) < 0.0 else v
		_p.move_and_collide(n * maxf(fall_speed, 1.0) * delta, false, MARGIN)
		if grounded: grounded = false; fall_speed = 1.0
		else: _fall(fall_speed * delta * 0.6)
		return v
	var rise: float = g.y - _p.global_position.y
	if rise > 0.0002 and _p.test_move(_p.global_transform, Vector3.UP * rise, null, MARGIN):
		_p.global_position = from; return Vector3.ZERO                                    # the ceiling is too low up there
	_p.global_position.y = g.y; ground = g.collider; ground_point = g.point
	if not grounded:
		grounded = true; _p.rig.landed(fall_speed); _p.steps.landed(fall_speed); _p.fall_damage(fall_speed)
		v *= clampf(1.0 - fall_speed * 0.07, 0.3, 1.0); fall_speed = 0.0
	return v

## This motor never calls move_and_slide, so the engine's own floor state is set by hand whenever it changes.
## Anyone may then use is_on_floor() on the player as on any other character.
func _tell_floor() -> void:
	if grounded == _p.is_on_floor(): return
	var at := _p.global_transform; var v := _p.velocity; _p.velocity = Vector3.ZERO
	_p.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; _p.move_and_slide(); _p.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	if grounded: _p.floor_snap_length = STEP_CLEAR + STEP_DOWN; _p.apply_floor_snap()
	_p.global_transform = at; _p.velocity = v

func _fall(distance: float) -> void:
	var hit := _p.move_and_collide(Vector3.DOWN * distance, false, MARGIN)
	if hit == null: return
	# The rim of the collider caught on something the feet are not above: ease away from it.
	var away := _p.global_position - hit.get_position(); away.y = 0.0
	if away.length_squared() < 1e-5: away = Basis(Vector3.UP, _p.yaw).z
	_p.move_and_collide(away.normalized() * 0.03, false, MARGIN); fall_speed = minf(fall_speed, 2.0)

## {y: height for the feet, normal, point, collider, steep} or empty when nothing is within `drop`.
func _find_ground(at: Vector3, drop: float) -> Dictionary:
	var space := _p.get_world_3d().direct_space_state
	var skipped: Array[RID] = [_p.get_rid()]
	for attempt in 4:
		_probe_q.exclude = skipped
		var start := at + Vector3.UP * (STEP_CLEAR + PROBE)
		_probe_q.transform = Transform3D(Basis.IDENTITY, start); _probe_q.motion = Vector3.DOWN * (STEP_CLEAR + drop)
		var f := space.cast_motion(_probe_q)
		if f[1] >= 1.0: return {}
		_probe_q.transform.origin = start + _probe_q.motion * f[1]; _probe_q.motion = Vector3.ZERO
		var rest := space.get_rest_info(_probe_q)
		if rest.is_empty(): return {}
		var body := instance_from_id(rest.collider_id) as Node3D
		if body is RigidBody3D and not (body as RigidBody3D).freeze and (body as RigidBody3D).mass <= LIGHT_PROP:
			skipped.append(rest.rid); continue
		# The cast is only good to millimetres; the exact height follows from the contact point.
		var p: Vector3 = rest.point; var off := Vector2(p.x - at.x, p.z - at.z).length(); var n: Vector3 = rest.normal
		var y := p.y + sqrt(maxf(PROBE * PROBE - off * off, 0.0)) - PROBE
		return {y = y, point = p, normal = n, collider = body, steep = n.y < WALKABLE and not _is_ledge(space, p, at)}
	return {}

## A steep contact is still fine when it is the edge of something flat, like a stair tread.
func _is_ledge(space: PhysicsDirectSpaceState3D, p: Vector3, at: Vector3) -> bool:
	var outward := Vector3(p.x - at.x, 0, p.z - at.z).normalized() * 0.02
	for o: Vector3 in [outward, -outward]:
		_ray.from = p + o + Vector3.UP * 0.08; _ray.to = p + o + Vector3.DOWN * 0.05
		var r := space.intersect_ray(_ray)
		if not r.is_empty() and r.normal.y >= WALKABLE: return true
	return false
