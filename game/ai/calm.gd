class_name CalmBehaviour
extends RefCounted
## Ordinary life before anything happened, and the way back to it afterwards.
var e: Enemy
var b: EnemyBrain
var _patrol := 0
var _stops := 0
var _next_glance := 0.0
var _next_move := 0.0
var _arrived := false
var _pace := 1.2
var _restless := false
var _facing := Vector3.INF

func _init(owner: Enemy, brain: EnemyBrain) -> void:
	e = owner; b = brain
	_pace = e.rng.randf_range(1.05, 1.35)
	_restless = e.spawn != null and (not e.spawn.patrol.is_empty() or (e.home_stance in [&"stand", &"guard"] and e.rng.randf() < 0.45))

## At the post.
func settle() -> void:
	b.set_state(&"idle"); e.gun.lower(); e.nav.stop(); e.take_post(); e.look_to = _ahead(0.0)
	_next_glance = e.now() + e.rng.randf_range(1.5, 7.0); _next_move = e.now() + e.rng.randf_range(4.0, 26.0)

func go_home() -> void:
	b.set_state(&"returning"); e.gun.lower(); e.set_stance(&"stand"); e.look_to = Vector3.INF; e.dir.squad.forget(e); e.tac.release_cover(); _arrived = false; _next_move = e.now() + e.rng.randf_range(0.6, 2.4)

func think(t: float, _dt: float) -> void:
	if not e.gun.reloading() and e.gun.ammo < e.gun.data.magazine and b.vigilance < 0.9: e.gun.start_reload()
	match e.state:
		&"idle":
			_glance(t)
			if _restless and t > _next_move: _stroll(t)
		&"routine":
			if e.nav.moving(): _walk_glance(t); return
			if not _arrived:
				_arrived = true; _stops += 1; e.look_to = _facing if _facing != Vector3.INF else _ahead(0.6); _next_glance = t + e.rng.randf_range(1.0, 3.0); _next_move = t + e.rng.randf_range(4.0, 14.0)
			_glance(t)
			if t > _next_move:
				if e.spawn.patrol.is_empty() and _stops >= 2 + e.order % 3: _stops = 0; go_home()
				else: _stroll(t)
		&"returning":
			if e.nav.moving(): _walk_glance(t); return
			if e.global_position.distance_to(e.home) < (1.3 if e.resting() else 0.6):
				e.look_to = _home_view()
				if b.alarmed > 0.25: b.hunt.guard()
				elif absf(angle_difference(e.rotation.y, e.home_yaw)) < 0.6 or t - _next_move > 12.0: settle()
			elif t > _next_move:
				if e.nav.failed or not e.nav.go(e.home, _pace): e.home = e.world.snap(e.global_position); e.home_yaw = e.rotation.y; e.home_stance = &"stand"

func _stroll(t: float) -> void:
	b.set_state(&"routine"); e.set_stance(&"stand"); _arrived = false; e.look_to = Vector3.INF; _facing = Vector3.INF; var to := e.home
	if not e.spawn.patrol.is_empty():
		var m := e.spawn.patrol[_patrol % e.spawn.patrol.size()]; _patrol += 1
		if is_instance_valid(m): to = m.global_position; _facing = to - m.global_basis.z * 4.0 + Vector3.UP * 1.45
	else:
		var z := e.world.zone_at(e.home)
		if z >= 0 and e.rng.randf() < 0.4 and not e.world.zone_links[z].is_empty(): z = e.world.zone_links[z][e.rng.randi() % e.world.zone_links[z].size()]
		if z >= 0: to = e.world.zone_samples[z][e.rng.randi() % e.world.zone_samples[z].size()]
	if not e.nav.go(to, _pace): _arrived = true; _next_move = t + e.rng.randf_range(5.0, 12.0)

## Small looks around. A seated or leaning person only turns the head.
func _glance(t: float) -> void:
	if t < _next_glance: return
	var turned := e.look_to != Vector3.INF and _facing == Vector3.INF
	if turned and e.rng.randf() < 0.45: e.look_to = _ahead(0.12); _next_glance = t + e.rng.randf_range(3.0, 11.0); return
	var wide := e.stance in [&"stand", &"guard"] and e.rng.randf() < 0.35
	if wide: e.look_to = e.tac.interesting_point(e.rng)
	else: e.look_to = _ahead(0.62)
	_facing = Vector3.INF; _next_glance = t + e.rng.randf_range(1.2, 4.5)
	if e.rng.randf() < 0.05: e.dir.squad.say(e, &"idle")

func _walk_glance(t: float) -> void:
	if t < _next_glance: return
	if e.look_to != Vector3.INF: e.look_to = Vector3.INF; _next_glance = t + e.rng.randf_range(2.5, 7.0)
	else: e.look_to = e.nav.look_ahead(3.0) + e.global_basis.x * e.rng.randf_range(-2.2, 2.2); _next_glance = t + e.rng.randf_range(0.7, 1.6)

func _ahead(spread: float) -> Vector3:
	var yaw := (e.home_yaw if e.state == &"idle" else e.rotation.y) + e.rng.randf_range(-spread, spread)
	return e.global_position + Vector3(-sin(yaw), 0, -cos(yaw)) * 5.0 + Vector3.UP * e.rng.randf_range(1.15, 1.5)

func _home_view() -> Vector3: return e.global_position + Vector3(-sin(e.home_yaw), 0, -cos(e.home_yaw)) * 5.0 + Vector3.UP * 1.45
