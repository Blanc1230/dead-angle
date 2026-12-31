class_name EnemyCombat
extends RefCounted
## Handles one weapon the way a stressed person does: the aim starts wrong and settles, bursts shake it, moving targets
## lag, pain and near misses spoil it, magazines run out. The barrel really points where the bullets go.
const RAISE_TIME := 0.32
const PLAYER_HEAD := 0.55              ## a stray round to the head is bad luck, not the end: factor 2.2 instead of 4
var e: Enemy
var data: WeaponData
var ammo := 0
var raised := false
var raise := 0.0                       ## 0 lowered .. 1 on target
var want := Vector3.ZERO               ## point the shooter wants to hit
var at_player := false                 ## want follows what the eyes see
var firing := false                    ## allowed to pull the trigger
var suppress_left := 0                 ## blind rounds still to fire at `want`
var aim_dir := Vector3.FORWARD         ## barrel, error included
var error_deg := 0.0                   ## current amplitude
var blocked := 0                       ## times in a row that something stood in front of the muzzle
var suppression := 0.0                 ## 0..1, near misses
var reload_until := -1.0
var crowd := 0                         ## companions who aim at the same target and got there first, beyond those who do not mind
var shots := 0
var hits := 0
var first_shot_at := -1.0
var _aim := Vector3.FORWARD            ## barrel without error
var _err := Vector2.ZERO
var _err_to := Vector2.ZERO
var _err_time := 0.0
var _burst := 0
var _next_shot := 0.0
var _pause_until := 0.0
var _last_shot := -1e6
var _pump_at := INF                    ## when the hand works the pump of a shotgun after a shot
var _on_target := -1e6
var _ray := PhysicsRayQueryParameters3D.new()
var _hit := PhysicsIntersectRayResult3D.new()
var _own: Array[RID] = []
var _held := Vector3.INF               ## last point asked for, and what is visible of the way there
var _held_until := 0.0
var _corner := Vector3.ZERO

func _init(owner: Enemy, weapon: WeaponData) -> void:
	e = owner; data = weapon; ammo = weapon.magazine; error_deg = e.difficulty.aim_error_deg
	_ray.collide_with_areas = true; _ray.collision_mask = Layers.BULLET

func set_own_hitboxes(list: Array[RID]) -> void: _own = list; _own.append(e.get_rid())

func best_range() -> float: return 5.0 if data.pellets > 1 else (10.0 if data.damage >= 40.0 else 7.0)
func reloading() -> bool: return reload_until > e.now()
func fired_within(s: float) -> bool: return e.now() - _last_shot < s
## Degrees between the barrel and a point.
func off_target(p: Vector3) -> float: return rad_to_deg(aim_dir.angle_to(p - e.global_position - Vector3.UP * 1.38))
func low() -> bool: return ammo <= data.magazine * 0.34
func empty() -> bool: return ammo <= 0

## Points the weapon at the visible intruder. A new target starts with the full aiming error.
func target_player(may_fire: bool) -> void:
	if not at_player or not raised: error_deg = maxf(error_deg, e.difficulty.aim_error_deg * e.rng.randf_range(0.85, 1.2) * (1.0 if e.now() - _on_target > 1.5 else 0.5))
	_on_target = e.now()
	raised = true; at_player = true; firing = may_fire; suppress_left = 0

## Holds an angle on a point, or on the corner from behind which somebody at that point would appear.
func hold(point: Vector3) -> void:
	raised = true; at_player = false; firing = false; suppress_left = 0
	if _held.distance_squared_to(point) > 0.06 or e.now() > _held_until: _held = point; _held_until = e.now() + 0.6; _corner = e.world.corner_towards(e.global_position, 1.45 if e.stance != &"crouch" else 1.05, point)
	want = _corner

## Fires `rounds` at a place without seeing anybody.
func suppress(point: Vector3, rounds: int) -> void:
	raised = true; at_player = false; want = point; suppress_left = rounds; firing = true
	error_deg = maxf(error_deg, e.difficulty.aim_error_deg * 0.7)

func lower() -> void: raised = false; firing = false; at_player = false; suppress_left = 0
func cease() -> void: firing = false; suppress_left = 0; _burst = 0

func start_reload() -> void:
	if reloading() or ammo >= data.magazine: return
	var t := data.reload_empty_time if ammo == 0 else data.reload_time
	if data.per_shell_reload: t += data.shell_time * (data.magazine - ammo)
	reload_until = e.now() + t; _burst = 0; suppress_left = 0; e.act(&"reload", t); e.dir.squad.say(e, &"reload")
	AudioDirector.play_on(StringName("reload_" + String(data.id)), e)

func shaken(amount: float) -> void: error_deg = minf(error_deg + amount, 16.0)
func near_miss(amount: float) -> void: suppression = minf(1.0, suppression + amount * (1.25 - e.who.nerve)); shaken(amount * 1.6)

func tick(dt: float, now: float) -> void:
	suppression = maxf(0.0, suppression - dt * 0.22)
	if reload_until > 0.0 and now >= reload_until: ammo = data.magazine; reload_until = -1.0
	if now >= _pump_at:
		_pump_at = INF
		if not reloading(): AudioDirector.play_on(&"pump_far", e)      # one pair of hands: after the last shell they reload at once
	var up := raised and not reloading()
	raise = move_toward(raise, 1.0 if up else 0.0, dt / RAISE_TIME)
	var fwd := -e.global_basis.z
	if raise <= 0.0 and not raised: _aim = fwd; aim_dir = fwd; error_deg = maxf(error_deg, e.difficulty.aim_error_deg * 0.6); return
	if at_player and e.senses.visible: want = e.senses.predicted_spot(now)
	var from := e.global_position + Vector3.UP * (1.38 if e.stance != &"crouch" else 0.95); var to := want - from; var d := to.length()
	if d < 0.05: return
	to /= d
	# the arms follow with a lag and a top speed
	var angle := _aim.angle_to(to)
	if angle > 0.0005: _aim = _aim.slerp(to, minf(1.0, minf(1.0 - exp(-dt * 11.0), deg_to_rad(230.0) * dt / angle))).normalized()
	# error settles towards a floor set by movement, light on the target, fear
	var base := e.difficulty.aim_error_deg; var pace := e.flat_speed(); var floor_deg := base * 0.27 + pace * 0.6 + maxf(pace - 1.4, 0.0) * 1.6 + suppression * 2.4      # nobody shoots well while running
	if at_player:
		crowd = e.dir.squad.crowding(e); floor_deg += base * minf(crowd * 0.35, 1.05)
		var across := e.senses.seen_velocity - to * e.senses.seen_velocity.dot(to); floor_deg += rad_to_deg(across.length() / d) * 0.075 + (1.0 - e.senses.fraction) * 0.35
	if e.stunned(): floor_deg += 14.0
	error_deg = floor_deg + (error_deg - floor_deg) * exp(-dt / maxf(e.difficulty.aim_settle_time * e.who.settle, 0.05)) if error_deg > floor_deg else move_toward(error_deg, floor_deg, dt * 8.0)
	_err_time -= dt
	if _err_time <= 0.0: _err_time = e.rng.randf_range(0.14, 0.36); _err_to = Vector2(e.rng.randfn(0.0, 0.6), e.rng.randfn(0.0, 0.5)) * error_deg
	_err = _err.lerp(_err_to, 1.0 - exp(-dt * 9.0))
	var side := _aim.cross(Vector3.UP)
	if side.length_squared() < 0.01: side = e.global_basis.x
	side = side.normalized(); aim_dir = _aim.rotated(Vector3.UP, deg_to_rad(_err.x)).rotated(side, deg_to_rad(_err.y)).normalized()
	if firing and raise >= 1.0 and now >= _next_shot and now >= _pause_until: _trigger(now, to, d)

func _trigger(now: float, to: Vector3, distance: float) -> void:
	if ammo <= 0 or (at_player and not e.senses.visible) or (not at_player and suppress_left <= 0): return
	if _aim.angle_to(to) > deg_to_rad(4.5): return                                 # not on target yet
	var muzzle := e.muzzle()
	if not e.dir.squad.line_is_free(e, muzzle, aim_dir, distance): _pause_until = now + 0.15; return
	if at_player and not e.world.clear(muzzle, want, Layers.WORLD | Layers.PROP): _pause_until = now + 0.12; blocked += 1; return
	blocked = 0
	if _burst <= 0:
		_burst = e.rng.randi_range(e.who.burst.x, e.who.burst.y) if data.modes.has(WeaponData.Mode.AUTO) else 1
		if distance > 14.0: _burst = maxi(1, _burst / 2)
	_fire(muzzle, now); _burst -= 1
	if suppress_left > 0:
		suppress_left -= 1
		if suppress_left == 0: firing = false
	var gap := 60.0 / data.rounds_per_minute
	if data.modes.has(WeaponData.Mode.AUTO): _next_shot = maxf(_next_shot, now - 0.012) + gap       # keeps the rhythm between ticks
	else: _next_shot = now + maxf(gap, e.rng.randf_range(0.26, 0.55))
	if _burst <= 0: _pause_until = now + e.rng.randf_range(e.who.burst_pause.x, e.who.burst_pause.y) * (1.0 if data.pellets == 1 else 0.6) * (1.0 + 0.45 * mini(crowd, 3) * float(at_player))

func _fire(muzzle: Vector3, now: float) -> void:
	ammo -= 1; shots += 1; _last_shot = now
	if data.modes.has(WeaponData.Mode.PUMP): _pump_at = now + 0.35
	if first_shot_at < 0.0: first_shot_at = now
	e.body.fire(); AudioDirector.shot(data, muzzle, false); Events.weapon_fired.emit(data, e); Events.noise.emit(muzzle, data.loudness_m, &"shot", e)
	var right := aim_dir.cross(Vector3.UP).normalized()
	Fx.casing(Transform3D(e.global_basis, muzzle - aim_dir * minf(data.length_m * 0.55, 0.4)), right * 1.9 + Vector3.UP * 1.4 + e.velocity, &"shell" if data.pellets > 1 else (&"pistol" if data.slot == 2 or data.damage < 32.0 else &"rifle"))
	for i in data.pellets: _bullet(muzzle, _spread(aim_dir, 0.25 + data.pellet_spread_deg), i == 0 and e.rng.randf() < 0.4, i == 0)
	_err.y += 0.32 * data.kick_up_deg; _err.x += e.rng.randf_range(-1.0, 1.0) * data.kick_side_deg * 0.5; error_deg += 0.16 * data.kick_up_deg

func _spread(n: Vector3, deg: float) -> Vector3:
	var a := e.rng.randf() * TAU; var r := deg_to_rad(deg) * sqrt(e.rng.randf()); var side := n.cross(Vector3.UP).normalized(); var top := side.cross(n)
	return (n + side * cos(a) * r + top * sin(a) * r).normalized()

## One bullet: through glass, curtains and one door leaf, until something stops it. `traced` rounds are visible, `heard` ones crack past the ear.
func _bullet(from: Vector3, n: Vector3, traced: bool, heard: bool) -> void:
	var start := from; var power := 1.0; var end := from + n * 60.0; var struck_player := false; _ray.exclude = _own
	for pass_i in 5:
		_ray.from = start; _ray.to = from + n * 120.0
		if not e.world.space.intersect_ray_into(_ray, _hit): break
		var c := _hit.collider; var p := _hit.position; var normal := _hit.normal; var d := from.distance_to(p); end = p
		var damage := data.damage * lerpf(1.0, data.min_damage_factor, smoothstep(data.damage_falloff_start, data.damage_falloff_end, d)) * power
		if c is Hitbox: struck_player = _strike(c, p, normal, n, damage); break
		var layer := (c as CollisionObject3D).collision_layer if c is CollisionObject3D else Layers.WORLD
		if layer & Layers.SOFT: Fx.impact(p, normal, &"fabric", c as Node3D, power); start = p + n * 0.05; end = from + n * 60.0; continue
		Fx.impact(p, normal, Surface.of(c), c as Node3D, power, n)
		if c is RigidBody3D:
			if c.has_method(&"hit_by_bullet"): c.call(&"hit_by_bullet", p, n, _impulse(damage))
			else: (c as RigidBody3D).apply_impulse(n * _impulse(damage), p - (c as RigidBody3D).global_position)
		if layer & Layers.GLASS:
			var pane: Node = c as Node
			while pane and not pane.has_method(&"shatter"): pane = pane.get_parent()
			if pane: pane.call(&"shatter", p, n, e)
			start = p + n * 0.05; end = from + n * 60.0; continue
		if layer & Layers.DOOR and power > 0.99: power *= data.penetration; start = p + n * 0.1; end = from + n * 60.0; continue      # a leaf slows a bullet down
		break
	if traced: Fx.tracer(from, end)
	if heard and not struck_player: AudioDirector.pass_by(from, end, not data.suppressed)

## True when it was the player.
func _strike(box: Hitbox, p: Vector3, normal: Vector3, n: Vector3, damage: float) -> bool:
	var info := DamageInfo.new(); info.position = p; info.direction = n; info.normal = normal; info.source = e; info.weapon_id = data.id; info.impulse = _impulse(damage)
	info.amount = damage                                       # the player applies DifficultyData.damage_to_player
	var friend := box.owner_body as Enemy
	if friend:                                                 # a stray round hurts a friend but never kills him
		info.amount = minf(damage * 0.25, friend.health * 0.4 / maxf(box.multiplier, 1.0)); Fx.impact(p, normal, &"flesh", box, 0.6); Fx.blood(p, n)
	else:
		hits += 1
		if box.zone == &"head": info.amount *= PLAYER_HEAD
	box.hit(info); return friend == null

static func _impulse(damage: float) -> float: return clampf(damage * 0.055, 0.4, 3.2)
