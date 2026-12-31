class_name PlayerVault
extends RefCounted
## Contextual vault over an obstacle of 0.4 to 1.15 m with free room behind it. The way is planned and
## tested completely before the feet leave the floor, so a started vault can never end inside something.
const LOW := 0.40
const HIGH := 1.17
const REACH := 0.95                  ## farthest front edge, from the body's centre
const DEPTH := 1.25                  ## thickest obstacle
const DROP := 0.70                   ## how much lower the far side may be
const PASS_HEIGHT := 0.80            ## a folded body needs this much air above the obstacle

var active := false
var refusal := ""                    ## why the last attempt was not possible, for tests
var progress := 0.0
var top := 0.0                       ## obstacle height above the start
var _p: Player
var _m: PlayerMotor
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _time := 0.6
var _surface: StringName = &"wood"
var _ray := PhysicsRayQueryParameters3D.new()

func setup(p: Player, m: PlayerMotor) -> void:
	_p = p; _m = m; _ray.exclude = [p.get_rid()]; _ray.collision_mask = Layers.SOLID

func cancel() -> void: active = false; progress = 0.0

## Weight of the folded pose for the camera: 0 at both ends, 1 above the obstacle.
func hump() -> float: return pow(maxf(sin(PI * _ease(progress)), 0.0), 0.6) if active else 0.0

func try_start() -> bool:
	var plan := find()
	if plan.is_empty(): return false
	_from = _p.global_position; _to = plan.to; top = plan.top; _surface = plan.surface
	_time = lerpf(0.52, 0.80, inverse_lerp(LOW, HIGH, top)) + 0.16 * plan.depth
	active = true; progress = 0.0
	AudioDirector.play_first_person(&"player_vault", -4.0); AudioDirector.footstep(_surface, _from + Vector3.UP * top, 1.6, true)
	Events.noise.emit(_from, 5.0, &"step", _p)
	return true

## Straight ahead first; when that way is blocked, square to the obstacle, as anybody would turn to climb it.
func find() -> Dictionary:
	var ahead := Basis(Vector3.UP, _p.yaw) * Vector3.FORWARD; var plan := _plan(ahead)
	if not plan.is_empty(): return plan
	var from := _p.global_position + Vector3.UP * (LOW * 0.9); _ray.hit_from_inside = false; _ray.from = from; _ray.to = from + ahead * REACH
	var r := _p.get_world_3d().direct_space_state.intersect_ray(_ray)
	if r.is_empty(): return {}
	var square := Vector3(-r.normal.x, 0, -r.normal.z).normalized()
	return _plan(square) if square.dot(ahead) > 0.55 and square.dot(ahead) < 0.9995 else {}

func _plan(dir: Vector3) -> Dictionary:
	var space := _p.get_world_3d().direct_space_state; var feet := _p.global_position
	var front := -1.0; var far := 0.0; var height := 0.0; var surface: StringName = &"wood"
	var d := PlayerMotor.RADIUS - 0.02; var over := feet + Vector3.UP * (HIGH + 0.03)
	# March forward over the obstacle and read its height from above.
	while d < REACH + DEPTH:
		_ray.from = over + dir * d; _ray.to = feet + dir * d + Vector3.UP * (LOW - 0.02)
		_ray.hit_from_inside = true
		var r := space.intersect_ray(_ray)
		if not r.is_empty():
			if r.normal == Vector3.ZERO: return _no("too high")
			if r.normal.y < 0.7 or (r.collider is RigidBody3D and (r.collider as RigidBody3D).mass < 40.0): return _no("no firm top")
			if front < 0.0: front = d; surface = Surface.of(r.collider)
			height = maxf(height, r.position.y - feet.y); far = d
		elif front >= 0.0: break
		elif d > REACH: return _no("nothing in reach")
		d += 0.05
	if front < 0.0 or height < LOW or height > HIGH or far - front > DEPTH: return _no("height %.2f or depth %.2f" % [height, far - front])
	# Nothing may stand between the eyes and the far side.
	_ray.hit_from_inside = false
	_ray.from = feet + Vector3.UP * (height + 0.15); _ray.to = _ray.from + dir * (far + 0.5)
	if not space.intersect_ray(_ray).is_empty(): return _no("something behind it")
	var land := feet + dir * (far + PlayerMotor.RADIUS + 0.10)
	var floor_hit := _floor(space, land, feet.y + 0.3)
	if floor_hit.is_empty(): return _no("no floor behind")
	land.y = floor_hit.position.y
	if _blocked(space, land + Vector3.UP * PlayerMotor.STEP_CLEAR, PlayerMotor.CROUCHED - PlayerMotor.STEP_CLEAR, PlayerMotor.RADIUS + 0.01): return _no("no room behind")
	var steps := 4
	for i in steps + 1:
		if _blocked(space, feet.lerp(land, 0.2 + 0.6 * i / steps) * Vector3(1, 0, 1) + Vector3.UP * (feet.y + height + 0.05), PASS_HEIGHT, 0.24): return _no("no room above")
	return {to = land, top = height, depth = far - front, surface = surface}

func _no(why: String) -> Dictionary: refusal = why; return {}

func _floor(space: PhysicsDirectSpaceState3D, at: Vector3, from_y: float) -> Dictionary:
	_ray.from = Vector3(at.x, from_y, at.z); _ray.to = Vector3(at.x, from_y - 0.3 - DROP, at.z)
	var r := space.intersect_ray(_ray)
	return r if not r.is_empty() and r.normal.y >= PlayerMotor.WALKABLE else {}

func _blocked(space: PhysicsDirectSpaceState3D, bottom: Vector3, h: float, r: float) -> bool:
	var c := CylinderShape3D.new(); c.radius = r; c.height = h
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = c; q.exclude = [_p.get_rid()]; q.collision_mask = Layers.SOLID | Layers.ENEMY
	q.transform = Transform3D(Basis.IDENTITY, bottom + Vector3.UP * h * 0.5)
	return not space.intersect_shape(q, 1).is_empty()

func _ease(t: float) -> float: return lerpf(t, t * t * (3.0 - 2.0 * t), 0.7)

func tick(delta: float) -> void:
	progress = minf(progress + delta / _time, 1.0)
	var s := _ease(progress); var p := _from.lerp(_to, s); var before := _p.global_position
	p.y += (top - 0.12) * hump()                                  # the legs swing past the side, so the feet need not clear it fully
	_p.global_position = p
	_p.velocity = (p - before) / delta
	if progress < 1.0: return
	active = false; _p.global_position = _to
	var dir := (_to - _from) * Vector3(1, 0, 1)
	_p.velocity = dir.normalized() * PlayerMotor.WALK * 0.7; _m.grounded = true; _m.fall_speed = 0.0
	_p.rig.landed(2.4); _p.steps.landed(2.4)
