class_name PlayerDeath
extends RefCounted
## The view of someone who drops: the knees give, the weight goes with the shot, the head meets the
## floor, bounces once and stays. Reduced motion keeps the horizon level and only sinks.
const REST := 0.17                   ## eye height above the floor when lying
var _pos: Vector3
var _vel := Vector3.ZERO
var _yaw: float; var _pitch: float; var _roll := 0.0; var _pitch0: float
var _floor: float; var _start: float
var _side := 1.0
var _spin := 0.0                     ## roll speed after contact
var _t := 0.0
var _calm: bool
var _p: Player
var _sphere := SphereShape3D.new()

func _init(p: Player, rig: CameraRig, info: DamageInfo, calm: bool) -> void:
	_p = p; _calm = calm; _pos = rig.global_position; _yaw = p.yaw; _pitch = p.pitch; _pitch0 = p.pitch; _sphere.radius = 0.14
	var push := (info.direction * Vector3(1, 0, 1)).normalized() if info else Vector3.ZERO
	var local := Basis(Vector3.UP, _yaw).inverse() * push
	_side = signf(local.x) if absf(local.x) > 0.15 else (1.0 if randf() < 0.5 else -1.0)
	_vel = push * 1.1 + Basis(Vector3.UP, _yaw) * Vector3(_side * 0.55, 0, 0) + p.velocity * Vector3(0.5, 0, 0.5)
	_floor = p.global_position.y; _start = maxf(_pos.y - _floor, 0.3)

func step(delta: float) -> void:
	_t += delta; var left := minf(delta, 0.1)
	while left > 0.0:
		var h := minf(left, 1.0 / 120.0); left -= h
		var floor_y := _ground() + (REST if not _calm else 0.55)
		var hold := smoothstep(0.0, 0.42, _t)                                    # the legs give way, they do not vanish
		_vel.y -= (6.6 if not _calm else 1.6) * hold * h
		if _calm: _vel.y = maxf(_vel.y, -0.7)
		_vel.x *= exp(-h * 1.3); _vel.z *= exp(-h * 1.3)
		_move(Vector3(_vel.x, 0, _vel.z) * h)
		_pos.y += _vel.y * h
		if _pos.y <= floor_y:
			_pos.y = floor_y
			if _vel.y < -0.5: _spin += _vel.y * -0.10 * _side; _vel.y *= -0.13
			else: _vel.y = 0.0
			_vel.x *= exp(-h * 9.0); _vel.z *= exp(-h * 9.0)
		if _calm: continue
		var down := clampf(1.0 - (_pos.y - floor_y) / maxf(_start - REST, 0.1), 0.0, 1.0); var goal := -_side * deg_to_rad(76.0) * pow(down, 1.35)
		_roll += (goal - _roll) * (1.0 - exp(-h * 13.0)) - _spin * h; _spin *= exp(-h * 7.0)
		_pitch = lerpf(_pitch0, deg_to_rad(7.0), smoothstep(0.0, 1.0, down))

func _move(motion: Vector3) -> void:
	if motion.length_squared() < 1e-10: return
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = _sphere; q.transform.origin = _pos; q.motion = motion; q.collision_mask = Layers.SOLID; q.exclude = [_p.get_rid()]
	var f := _p.get_world_3d().direct_space_state.cast_motion(q)[0]; _pos += motion * f
	if f < 0.99: _vel.x = 0.0; _vel.z = 0.0

func _ground() -> float:
	var q := PhysicsRayQueryParameters3D.create(_pos, _pos + Vector3.DOWN * 4.0, Layers.WORLD | Layers.GLASS, [_p.get_rid()])
	var r := _p.get_world_3d().direct_space_state.intersect_ray(q)
	return r.position.y if not r.is_empty() else _floor

func view() -> Transform3D: return Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, _roll), EULER_ORDER_YXZ), _pos)
