class_name Enemy
extends CharacterBody3D
## One opponent: a body with health and the published interface. The parts of the mind live in their own files:
## senses (perception.gd), mind (memory.gd), nav (navigator.gd), tac (tactics.gd), gun (combat.gd), brain (brain.gd).
## AIDirector calls move_tick, slice and drive_body; an Enemy does nothing on its own.
signal died(enemy: Enemy)
const STATES: Array[StringName] = [&"idle", &"routine", &"suspicious", &"investigating", &"alert", &"searching", &"engaging", &"repositioning", &"taking_cover", &"retreating", &"recovering", &"returning", &"stunned", &"dead"]
const MAX_HEALTH := 100.0                 ## the same on every difficulty
const REACTION_FLOOR := 0.22              ## seconds, no human is faster
const TURN_SPEED := deg_to_rad(200.0)
const HEAD_SPEED := deg_to_rad(320.0)
const HEAD_REACH := deg_to_rad(78.0)
const BOOTS := 2.5                        ## how much further his steps carry than those of the player at the same speed
const FLOAT := 0.27                       ## the collider starts this high, so stairs and thresholds never block it

var alive := true
var health := MAX_HEALTH
var state: StringName = &"idle"
var last_known_player: Vector3:           ## the belief, not the truth
	get: return mind.pos if mind else Vector3.ZERO
var personality: StringName = &""
var weapon_id: StringName = &""
var difficulty: DifficultyData
var spawn: EnemySpawn
var dir: AIDirector
var world: AIMap
var rng := RandomNumberGenerator.new()
var who: Personality
var body: Node3D                          ## EnemyBody contract; loaded by path so tests can swap in a bare stand-in
var senses: Perception
var mind: EnemyMemory
var nav: Navigator
var tac: Tactics
var gun: EnemyCombat
var brain: EnemyBrain
var pace := 1                             ## body updates run every `pace` physics ticks
var order := 0                            ## unique number: who gives way to whom
var stance: StringName = &"stand"
var look_dir := Vector3.FORWARD
var look_to := Vector3.INF                ## point of interest, INF looks along the way
var next_slice := 0.0
var last_spoke := -1e6
var ghost_until := -1.0                   ## ignores props and doors while freeing itself
var home := Vector3.ZERO
var home_yaw := 0.0
var home_stance: StringName = &"stand"
var stun_until := -1.0

var _ready_to_start := false
var _slice_time := 0.0
var _turn := 0.0
var _turning := false
var _yaw := 0.0
var _pitch := 0.0
var _ahead := Vector3.FORWARD
var _rise_until := -1.0
var _stagger_until := -1.0
var _shape: CapsuleShape3D
var _collider: CollisionShape3D
var _still := 0
var _lod_time := 0.0
var _barrel := 0.9                     ## metres from the chest to the muzzle with the weapon up
var _cramped := false
var _ready_pose := 0.6
var _seat := Vector3.INF                  ## exact place of a chair or a wall to lean on
var _grounded := false
var _ground: Object                       ## what he stands on, for the sound of the steps
var _fall := 0.0
static var _count := 0
static var body_script: GDScript

# ---------------------------------------------------------------- published interface
## Call once, before or after adding the node to the tree.
func setup(at: EnemySpawn, d: DifficultyData, source_rng: RandomNumberGenerator, want: StringName = &"") -> void:
	spawn = at; difficulty = d; rng.seed = source_rng.randi() if source_rng else randi()
	who = Personality.make(want, rng); personality = who.id; _ready_to_start = true
	if is_inside_tree(): _start()

func take_damage(info: DamageInfo) -> void:
	if not alive or not brain: return
	health -= info.amount
	if health <= 0.0: _die(info); return
	if body.has_method(&"react"): body.react(info)
	else: act(_flinch(info))
	_stagger_until = now() + clampf(info.amount * 0.012, 0.15, 0.6) * (2.0 if info.zone == &"leg" else 1.0)
	gun.shaken(2.5 + info.amount * 0.09); brain.on_damage(info.direction, info.amount)

func _flinch(info: DamageInfo) -> StringName:
	if info.zone == &"leg": return &"flinch_leg"
	var local := global_basis.inverse() * info.direction
	if absf(local.z) > absf(local.x): return &"flinch_front" if local.z > 0.0 else &"flinch_back"
	return &"flinch_right" if local.x < 0.0 else &"flinch_left"

## Blinded and deafened. Repeated calls extend, they do not add up.
func stun(seconds: float) -> void:
	if not alive or not brain: return
	var until := now() + seconds
	senses.blind_until = maxf(senses.blind_until, until); senses.deaf_until = maxf(senses.deaf_until, until + 1.0)
	senses.visible = false; senses.awareness = 0.0; stun_until = maxf(stun_until, until); brain.on_stun(seconds)

func hear(at: Vector3, loudness_m: float, kind: StringName, source: Node) -> void:
	if alive and brain: senses.hear(at, loudness_m, kind, source)

func receive_report(at: Vector3, confidence: float, from: Node) -> void:
	if not alive or not brain: return
	# without a speaker it is only a hunch, and a hunch is never exact
	brain.on_report(at if from else world.snap(senses.blurred(at, 5.5 - clampf(confidence, 0.0, 1.0) * 2.5)), confidence, from)

## Part of the job: goes to look at something without suspecting anything.
func check_on(at: Vector3) -> void:
	if alive and brain and brain.calm(): brain.hunt.investigate(world.snap(at), 0.35)

## For somebody who comes in later: the bodies, open doors and dark rooms he finds are no news to him.
func take_as_it_is() -> void:
	for v in dir.evidence: senses.know(v.id)

## Survival waves: go there and hunt.
func assault(at: Vector3) -> void:
	if alive and brain: brain.on_order(at)

# ---------------------------------------------------------------- life cycle
func _ready() -> void:
	collision_layer = Layers.ENEMY; collision_mask = Layers.SOLID | Layers.PLAYER
	motion_mode = MOTION_MODE_FLOATING; wall_min_slide_angle = 0.0; max_slides = 4      # the capsule floats over steps; a ray finds the ground
	_collider = $Shape; _shape = _collider.shape.duplicate(); _collider.shape = _shape
	if _ready_to_start: _start()

func _start() -> void:
	if brain: return
	_count += 1; order = _count; dir = AIDirector.ensure(get_parent()); world = dir.world; difficulty = dir.level_for(difficulty)
	if world == null: push_error("Enemy needs a map: call AIDirector.setup(map) first"); return
	if spawn:
		home = spawn.global_position; home_yaw = spawn.global_rotation.y; home_stance = spawn.posture
		if not resting() or world.snap(home).distance_to(home) > 1.3: home = world.snap(home)      # chairs and walls are off the walkable mesh, and that is right
	else: home = world.snap(global_position); home_yaw = global_rotation.y
	global_transform = Transform3D(Basis(Vector3.UP, home_yaw), home); reset_physics_interpolation(); _yaw = home_yaw; look_dir = -global_basis.z; set_stance(home_stance);
	weapon_id = who.pick_weapon(Game.weapons, rng); body = _body_script().obtain() if _body_script().has_method(&"obtain") else _body_script().new(); body.name = "Body"; add_child(body); body.build(dir.deal_look(rng), who.id, weapon_id, rng); body.footstep.connect(_on_footstep)
	mind = EnemyMemory.new(self, world); senses = Perception.new(self, world); nav = Navigator.new(self, world); tac = Tactics.new(self, world)
	_barrel = {&"lode9": 0.66, &"tern9": 0.78, &"kitec": 0.86}.get(weapon_id, 0.98); gun = EnemyCombat.new(self, Game.weapons[weapon_id]); brain = EnemyBrain.new(self)
	var own: Array[RID] = []
	for h in body.find_children("*", "Area3D", true, false):
		if h is Hitbox: own.append((h as Hitbox).get_rid())
	gun.set_own_hitboxes(own); next_slice = dir.now + rng.randf() * 0.3; _slice_time = dir.now; dir.register(self); brain.start()

static func _body_script() -> GDScript:
	if body_script == null: body_script = load("res://ai/body/enemy_body.gd")
	return body_script

func _exit_tree() -> void:
	if dir and is_instance_valid(dir): dir.unregister(self)
	if body and body.has_method(&"recycle"): body.recycle(get_tree()); body = null      # back to the pool instead of dying with this node

## The behaviours and the brain hold each other; without this they would never be freed.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and brain: brain.dispose()

func _die(info: DamageInfo) -> void:
	alive = false; health = 0.0; nav.stop(); tac.release_cover(); gun.lower(); velocity = Vector3.ZERO; collision_layer = 0; collision_mask = 0; _collider.set_deferred(&"disabled", true)
	brain.set_state(&"dead"); body.die(info); dir.on_enemy_died(self); died.emit(self); Events.enemy_died.emit(self, info)

# ---------------------------------------------------------------- helpers for the parts
## Sitting and leaning people belong to a piece of furniture or a wall.
func resting() -> bool: return home_stance == &"sit" or home_stance == &"lean"
## At the post: sits down or leans at the exact spot of the marker.
func take_post() -> void:
	set_stance(home_stance); _seat = home if resting() and home.distance_to(global_position) < 1.4 else Vector3.INF
func now() -> float: return dir.now
func stunned() -> bool: return dir.now < stun_until
func flat_velocity() -> Vector3: return Vector3(velocity.x, 0, velocity.z)
func turn_rate() -> float: return _turn
func flat_speed() -> float: return Vector2(velocity.x, velocity.z).length()
func act(what: StringName, seconds := 0.0) -> float: return body.action(what, seconds)
func muzzle() -> Vector3: return body.muzzle_transform().origin
func eye_position() -> Vector3:
	var p: Vector3 = body.head_position(); var q := global_position + Vector3.UP * (1.62 if stance in [&"stand", &"guard", &"lean"] else 1.12)
	return p if p.distance_squared_to(q) < 0.36 else q

## Angle from the front of the body to a point, positive to the left.
func bearing(p: Vector3) -> float: return angle_difference(rotation.y, atan2(-(p.x - global_position.x), -(p.z - global_position.z)))

## Seconds until this person can act on something new. Never below the human floor.
func reaction(factor := 1.0) -> float:
	return maxf(REACTION_FLOOR, (difficulty.reaction_mean + rng.randfn(0.0, difficulty.reaction_jitter)) * who.reaction * factor)

func set_stance(s: StringName) -> void:
	if s == stance: return
	if stance == &"sit": _rise_until = now() + 0.95; _leave_seat()
	stance = s; var low := s in [&"crouch", &"sit"]; _shape.height = (1.2 if low else 1.72) - FLOAT; _collider.position.y = FLOAT + _shape.height * 0.5

## The legs of a chair scrape and the clothes rustle; of a sofa or an armchair there is little more than the clothes.
func _leave_seat() -> void:
	var p := global_position; var soft := not world.clear(p + Vector3.UP * 0.9, p + Vector3.UP * 0.1, Layers.WORLD | Layers.PROP | Layers.ENEMY) and Surface.of(world._hit.collider) == &"fabric"
	AudioDirector.play_attached(&"chair", self, -8.0 if soft else 0.0, Vector3.UP * 0.3)

# ---------------------------------------------------------------- called by the director
func slice(t: float) -> void:
	var dt := clampf(t - _slice_time, 0.001, 1.0); _slice_time = t
	nav.near.clear()
	for o in dir.enemies:
		if o != self and o.alive and o.global_position.distance_squared_to(global_position) < 6.0: nav.near.append(o)
	nav.in_doorway = world.in_doorway(global_position)
	if nav.moving(): world.open_doors_near(global_position, nav.leaves)
	senses.look(t); senses.look_for_evidence(); senses.look_for_beam(t, dt)
	mind.fade(dt, t); brain.think(t, dt)
	# with a wall, a pillar or a door leaf in front of the barrel the weapon is held low until there is room
	if gun.raised: var from := global_position + Vector3.UP * (1.38 if stance != &"crouch" else 0.95); _cramped = not world.clear(from, from + gun.aim_dir * _barrel, Layers.WORLD | Layers.DOOR | Layers.GLASS)
	else: _cramped = false
	if nav.moving() and look_to == Vector3.INF: _ahead = nav.look_ahead()
	var busy := brain.urgency(); var far := senses.lod_distance if dir.lod else 12.0; var gap := 0.07 if busy > 1 else (0.11 if busy == 1 else (0.15 if far < 26.0 else 0.3))
	next_slice = t + gap * rng.randf_range(0.85, 1.2)
	# 60 updates per second are enough for a walk, 30 for somebody at rest; a firing weapon needs its exact rhythm
	var active := nav.moving() or gun.raised or absf(_turn) > 0.01 or velocity.length_squared() > 0.001
	pace = 1 if gun.firing or (active and far < 6.0) else (2 if active else 4)

func move_tick(dt: float) -> void:
	if not alive: return
	var t := dir.now; var want := nav.tick(dt); gun.tick(dt, t)
	if stance == &"sit" and nav.moving(): set_stance(&"stand")
	if t < _rise_until or t < _stagger_until or stunned(): want = want * (0.0 if t < _rise_until else 0.25)
	if _seat != Vector3.INF:
		if nav.moving(): _seat = Vector3.INF
		elif global_position.distance_squared_to(_seat) > 1e-5: global_position = global_position.move_toward(_seat, dt * 0.7)
		else: _face(dt, Vector3.ZERO, -global_basis.z); return
	var v := Vector3(velocity.x, 0, velocity.z); var fwd := -global_basis.z; var heading := want
	if want != Vector3.ZERO and not gun.raised and nav.moving():                         # turn first, then walk
		var facing := fwd.dot(want.normalized())
		if facing < 0.6 and want.length_squared() > 0.3: want *= clampf(0.25 + facing * 0.9, 0.12, 1.0)
	elif want != Vector3.ZERO: want *= 0.62 + 0.38 * clampf(fwd.dot(want.normalized()) + 0.35, 0.0, 1.0)     # sideways and backwards is slower
	if stance == &"crouch": want = want.limit_length(1.5)
	v = v.move_toward(want, (3.6 if want.length_squared() > v.length_squared() else 6.0) * dt)
	_face(dt, heading, fwd)
	if want == Vector3.ZERO and v.length_squared() < 1e-4 and _grounded:
		_still += 1; velocity = Vector3.ZERO
		if _still > 30: return                                                   # standing people cost nothing
	else: _still = 0
	var p := global_position; _grounded = not world.clear(p + Vector3.UP * 0.36, p + Vector3.DOWN * 0.7, Layers.WORLD)
	if _grounded: _ground = world._hit.collider; _fall = clampf((world._hit.position.y - p.y) * 11.0, -2.6, 2.6)       # steps become a smooth rise
	else: _fall = maxf(_fall - 9.8 * dt, -12.0)
	var mask := Layers.SOLID | Layers.PLAYER
	if t < ghost_until: mask = Layers.WORLD | Layers.GLASS
	elif nav.in_doorway or (nav.door >= 0 and nav.door_step == 4): mask &= ~(Layers.DOOR | Layers.GLASS)      # the open leaf is at the side; do not catch on it
	if mask != collision_mask: collision_mask = mask
	velocity = Vector3(v.x, _fall, v.z) * pace                                  # move_and_slide always assumes one tick
	move_and_slide(); velocity /= pace
	for i in get_slide_collision_count():
		var rb := get_slide_collision(i).get_collider() as RigidBody3D
		if rb: rb.apply_central_impulse(-get_slide_collision(i).get_normal() * Vector3(1, 0, 1) * minf(rb.mass, 12.0) * 0.12)

## The door leaf that the last step ran into, if any.
func touches_door() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider() as CollisionObject3D
		if c and c.collision_layer & Layers.DOOR: return true
	return false

func _face(dt: float, heading: Vector3, fwd: Vector3) -> void:
	var target := look_to if look_to != Vector3.INF else _ahead; var eye := global_position + Vector3.UP * 1.55; var to := target - eye
	if gun.raised: to = gun.want - eye
	elif look_to == Vector3.INF and not nav.moving(): to = fwd
	var body_yaw := rotation.y; var want_yaw := body_yaw; var has := Vector2(to.x, to.z).length_squared() > 0.02
	var look_yaw := atan2(-to.x, -to.z) if has else body_yaw; var off := angle_difference(body_yaw, look_yaw)
	if gun.raised:
		if absf(off) > deg_to_rad(24.0) or heading != Vector3.ZERO: _turning = true
		elif absf(off) < deg_to_rad(4.0): _turning = false
		if _turning: want_yaw = look_yaw
	elif heading.length_squared() > 0.02 and nav.moving(): want_yaw = atan2(-heading.x, -heading.z); _turning = false
	elif has:
		if absf(off) > deg_to_rad(42.0): _turning = true                      # the head goes first, the feet follow when it is uncomfortable
		elif absf(off) < deg_to_rad(6.0): _turning = false
		if _turning and stance != &"sit": want_yaw = look_yaw
	var top := TURN_SPEED * (1.0 if brain.urgency() > 0 else 0.6); var rate := clampf(angle_difference(body_yaw, want_yaw) * 6.5, -top, top)
	_turn = move_toward(_turn, rate, dt * 14.0)
	if absf(_turn) > 0.0005: rotation.y = wrapf(body_yaw + _turn * dt, -PI, PI)
	if stunned(): look_yaw = body_yaw + sin(dir.now * 3.0 + order) * 0.6
	var rel := clampf(angle_difference(rotation.y, look_yaw), -HEAD_REACH, HEAD_REACH); var rel_now := angle_difference(rotation.y, _yaw)
	rel_now += clampf((rel - rel_now) * 9.0, -HEAD_SPEED, HEAD_SPEED) * dt; _yaw = rotation.y + clampf(rel_now, -HEAD_REACH, HEAD_REACH)
	var pitch := clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.95, 0.8) if has else 0.0
	_pitch += clampf((pitch - _pitch) * 8.0, -HEAD_SPEED, HEAD_SPEED) * dt
	var c := cos(_pitch); look_dir = Vector3(-sin(_yaw) * c, sin(_pitch), -cos(_yaw) * c)

## Once per rendered frame: poses only.
func drive_body(dt: float) -> void:
	if not alive: return
	body.locomotion(global_basis.inverse() * Vector3(velocity.x, 0, velocity.z), stance, _turn)
	var eye := global_position + Vector3.UP * 1.55
	# at low ready while nobody is in view, fully up in a fight
	_ready_pose = move_toward(_ready_pose, 1.0 if gun.at_player or gun.firing or brain.fighting() and not _cramped else (0.2 if _cramped else 0.62), dt * 3.5)
	body.aim_at(eye + gun.aim_dir * 8.0, gun.raise * _ready_pose); body.look_at_point(eye + look_dir * 6.0, 1.0)
	_lod_time -= dt
	if _lod_time <= 0.0: _lod_time = 0.25; body.set_quality(senses.lod_distance)

func _on_footstep(_left: bool) -> void:
	if not alive: return
	var under: StringName = &"glass" if BreakableGlass.underfoot(global_position) else Surface.of(_ground if is_instance_valid(_ground) else null); AudioDirector.footstep(under, global_position, flat_speed(), false)
	Events.overheard.emit(global_position + Vector3.UP * 0.12, minf(PlayerSteps.loudness(flat_speed(), 0.0, under) * BOOTS, 12.0), &"step", self)
