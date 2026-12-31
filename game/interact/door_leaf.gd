class_name DoorLeaf
extends AnimatableBody3D
## One hinged leaf: collision, lever, latch bolt and the motion around its hinge. The leaf carries momentum,
## overshoots slightly and settles; it stops against bodies instead of pushing through them.
enum { REST, DRIVE, SETTLE }
const LEVER_ANGLE := deg_to_rad(38.0)
const PATIENCE := 1.6                 ## seconds of leaning on a body before the door gives up
var door: Door
var hand := 1.0                       ## +1 hinge on -X, -1 hinge on +X
var angle := 0.0                      ## radians, positive towards the door's -Z side
var velocity := 0.0
var goal := 0.0
var limit_front := 0.0                ## largest angle towards -Z
var limit_back := 0.0                 ## largest angle towards +Z, as a positive number
var speed := 2.4
var soft := false                     ## slow, controlled motion: no overshoot
var blocked := 0.0
var blocker: Node3D
var phase := REST
var lever: Node3D
var bolt: Node3D
var pane: BreakableGlass
var loose: Array[MeshInstance3D] = []  ## fittings that only the glass holds: pull bars, lock patch
var occluder: OccluderInstance3D
var _lever_goal := 0.0
var _lever := 0.0
var _press_left := 0.0                ## the lever turns before the leaf moves
var _bolt_rest := 0.0
var _span := 0.0
var _flip_z := 1.0
var _was_open := false
var _swings_through := false       ## double-acting ward doors swing past the middle and calm down
var _shape := BoxShape3D.new()
var _shape_at := Transform3D.IDENTITY
var _query := PhysicsShapeQueryParameters3D.new()
var _props_hit: Dictionary = {}

func setup(owner_door: Door, b: DoorBuilder, side_hand: float, mirror_z: float) -> void:
	door = owner_door; hand = side_hand; sync_to_physics = false; name = "Leaf" if hand > 0.0 else "LeafRight"
	collision_mask = 0; collision_layer = Layers.GLASS if b.st.has("glass") else Layers.DOOR
	set_meta(&"surface", &"metal" if b.st.has("glass") else b.st.surface)
	var flip := Transform3D(Basis.from_scale(Vector3(hand, 1, mirror_z)), Vector3.ZERO)
	position = flip * b.pivot; _span = b.x1 - b.x0; _flip_z = mirror_z; _swings_through = b.st.has("double")
	_shape.size = Vector3(_span - 0.03, b.y1 - b.y0 - 0.12, b.t + 0.006); _shape_at = flip * Transform3D(Basis.IDENTITY, Vector3((b.x0 + b.x1) * 0.5 + 0.012, (b.y0 + b.y1) * 0.5 + 0.03, b.zc)); _shape_at.basis = Basis.IDENTITY
	_query.shape = _shape; _query.collision_mask = Layers.PLAYER | Layers.ENEMY | Layers.PROP; _query.exclude = [get_rid()]
	MeshKit.instance(b.leaf_mesh(), self, flip)
	_colliders(b, flip)
	if DoorStyle.has_lever(b.handle):
		lever = MeshKit.instance(b.lever_mesh(), self, flip * Transform3D(Basis.IDENTITY, Vector3(b.x1 - 0.062, DoorStyle.HANDLE_Y, b.zc)), false, 22.0)
		_bolt_rest = b.x1 + 0.0035; bolt = MeshKit.instance(b.bolt_mesh(), self, flip * Transform3D(Basis.IDENTITY, Vector3(_bolt_rest, DoorStyle.HANDLE_Y, b.zc)), false, 8.0)
	if not b.st.has("glass") and not b.st.has("vision"):
		occluder = OccluderInstance3D.new(); var o := BoxOccluder3D.new(); o.size = Vector3(_span, b.y1 - b.y0, b.t * 0.5); occluder.occluder = o; occluder.transform = Transform3D(Basis.IDENTITY, _shape_at.origin); add_child(occluder)
	var focus := DoorFocus.new(); focus.door = door; focus.leaf = self; focus.name = "Focus"; add_child(focus)
	var fs := CollisionShape3D.new(); var fb := BoxShape3D.new(); fb.size = Vector3(_span, b.y1 - b.y0, b.t + 0.10); fs.shape = fb; fs.position = _shape_at.origin; focus.add_child(fs)

func _colliders(b: DoorBuilder, flip: Transform3D) -> void:
	var boxes: Array[AABB] = []; var y0 := b.y0; var x0 := b.x0; var x1 := b.x1; var hole := Rect2()
	if b.st.has("glass"):
		boxes = [AABB(Vector3(x0, y0, 0), Vector3(0.162, 0.054, 0)), AABB(Vector3(x0, b.y1 - 0.054, 0), Vector3(0.162, 0.054, 0)), AABB(Vector3(x1 - 0.106, y0, 0), Vector3(0.104, 0.078, 0))]
		pane = BreakableGlass.new(); pane.name = "Pane"; pane.moving = true; pane.size = Vector2(_span - 0.002, b.y1 - y0 - 0.002); pane.thickness = b.t; pane.band = Vector2(1.36, 1.44); pane.position = Vector3(_shape_at.origin.x, (y0 + b.y1) * 0.5, _shape_at.origin.z); add_child(pane)
		loose = [MeshKit.instance(b.pull_mesh(), self, flip * Transform3D(Basis.IDENTITY, b.pull_at())), MeshKit.instance(b.lock_patch_mesh(), self, flip)]
		pane.broken.connect(door._on_pane_broken.bind(self)); pane.broken.connect(_drop_fittings)
	else:
		for r in b._holes():
			if r.position.y > 0.7: hole = r
		if hole.size.x > 0.0:       # sight and bullets pass the wired panel, the rest of the leaf is opaque
			boxes = [AABB(Vector3(x0, y0, 0), Vector3(x1 - x0, hole.position.y - y0, 0)), AABB(Vector3(x0, hole.end.y, 0), Vector3(x1 - x0, b.y1 - hole.end.y, 0)), AABB(Vector3(x0, hole.position.y, 0), Vector3(hole.position.x - x0, hole.size.y, 0)), AABB(Vector3(hole.end.x, hole.position.y, 0), Vector3(x1 - hole.end.x, hole.size.y, 0))]
			var g := BreakableGlass.new(); g.name = "Vision"; g.moving = true; g.wired = true; g.size = hole.size; g.thickness = 0.007; g.transform = Transform3D(Basis.IDENTITY, flip * Vector3(hole.get_center().x, hole.get_center().y, b.zc)); add_child(g)
		else: boxes = [AABB(Vector3(x0, y0, 0), Vector3(x1 - x0, b.y1 - y0, 0))]
	for a in boxes:
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(a.size.x, a.size.y, b.t); cs.shape = bs; cs.position = flip * Vector3(a.get_center().x, a.get_center().y, b.zc); add_child(cs)

func _drop_fittings() -> void:
	for m in loose: m.visible = false
	collision_layer = 0; var p := PhysicsProp.new(); p.kind = "custom"; p.mesh = loose[0].mesh; p.surface = &"metal"; p.mass = 2.6; door.add_child(p); p.global_transform = loose[0].global_transform.orthonormalized(); p.reset_physics_interpolation(); p.sleeping = false; p.angular_velocity = global_basis.x * randf_range(-1.5, 1.5); p.linear_velocity = Vector3(randfn(0, 0.2), 0, randfn(0, 0.2))

# ---------------------------------------------------------------- commands
func is_latched() -> bool: return absf(angle) < 0.004 and phase == REST and is_zero_approx(goal)
func fraction() -> float:
	var limit := limit_front if angle > 0.0 else limit_back
	return clampf(absf(angle) / limit, 0.0, 1.0) if limit > 0.0 else 0.0
func drive(to: float, max_speed: float, gentle: bool, press := 0.0) -> void:
	goal = clampf(to, -limit_back, limit_front); speed = max_speed; soft = gentle; blocked = 0.0
	if absf(angle) < 0.004 and not is_zero_approx(goal): _press_left = press; press_lever(1.0)
	phase = DRIVE; _wake()
func hold_here() -> void: goal = angle; phase = SETTLE; soft = true
func press_lever(amount: float) -> void: _lever_goal = amount; _wake()
func rattle() -> void: velocity = 0.32 if limit_front > 0.0 else -0.32; press_lever(0.45); phase = SETTLE; goal = 0.0; soft = false
func _wake() -> void: door.set_physics_process(true)
func tip() -> Vector3: return global_transform * Vector3(hand * _span, 1.0, 0)
func centre() -> Vector3: return global_transform * _shape_at.origin
## +1 when the point is on the -Z face of the leaf in its present position.
func side_of(p: Vector3) -> float: return -signf((global_transform.affine_inverse() * p).z - _shape_at.origin.z)

# ---------------------------------------------------------------- motion
## Returns true while the leaf still needs updates.
func step(delta: float) -> bool:
	var turn := delta / (0.13 if not soft else 0.34)
	if lever:
		_lever = move_toward(_lever, _lever_goal, turn if _lever_goal > _lever else delta / 0.16)
		lever.basis = Basis(Vector3.BACK, hand * LEVER_ANGLE * smoothstep(0.0, 1.0, _lever)) * Basis.from_scale(Vector3(hand, 1, _flip_z))
		bolt.position.x = hand * (_bolt_rest - 0.0085 * _bolt_in())
	if _press_left > 0.0:
		_press_left -= delta
		if _press_left > 0.0 and (lever == null or _lever < 0.98): return true
		_press_left = 0.0; door._on_unlatched(self)
	if phase == REST: return lever != null and not is_equal_approx(_lever, _lever_goal)
	var was := angle
	match phase:
		DRIVE:
			var err := goal - angle; var brake := 2.2 if soft else 5.2
			var want := signf(err) * minf(speed, sqrt(2.0 * brake * absf(err)) + 0.05)
			velocity = move_toward(velocity, want, (3.5 if soft else 9.0) / door.weight * delta)
			if absf(err) < (0.012 if soft else 0.12): phase = SETTLE
		SETTLE:
			var k := 60.0; var c := 14.0 if soft else (6.0 if absf(goal) > 0.01 else 9.0)
			if _swings_through and absf(goal) < 0.01: k = 22.0; c = 2.6
			velocity += ((goal - angle) * k - velocity * c) * delta
			if absf(goal - angle) < 0.0015 and absf(velocity) < 0.012:
				angle = goal; phase = REST
				if absf(goal) < 0.001: _meet_frame()
				velocity = 0.0; rotation.y = hand * angle; return true
	var next := angle + velocity * delta
	if absf(next - was) > 1e-6 and _obstructed(next, delta): next = angle; velocity = -velocity * 0.12
	var stop_at := clampf(next, -limit_back, limit_front)
	if not is_equal_approx(stop_at, next): next = stop_at; velocity *= -0.22      # end stop
	if absf(goal) < 0.001 and absf(was) > 1e-5 and was * next <= 0.0 and (not _swings_through or limit_front * limit_back == 0.0):
		_meet_frame(); next = 0.0; velocity *= -0.12
		if lever: phase = REST; velocity = 0.0
	angle = next; rotation.y = hand * angle
	if absf(angle) > 0.03: _was_open = true
	if absf(angle) > 0.16: _lever_goal = 0.0
	return true
func _meet_frame() -> void:
	_lever_goal = 0.0
	if _was_open: _was_open = false; door._on_closed(self, absf(velocity))
func _bolt_in() -> float: return maxf(_lever, clampf(1.0 - absf(absf(angle) - 0.02) / 0.02, 0.0, 1.0) if phase != REST else 0.0)

## Tests the leaf at its next angle. Bodies on the leading side stop it, loose objects are nudged away.
func _obstructed(next: float, delta: float) -> bool:
	var dir := signf(next - angle); var hinge := door.global_transform * Transform3D(Basis(Vector3.UP, hand * (next + dir * 0.012)), position)
	_query.transform = hinge * _shape_at
	var hits := get_world_3d().direct_space_state.intersect_shape(_query, 8); var stop := false; var here := global_transform.affine_inverse()
	for r in hits:
		var body := r.collider as Node3D
		if body == null: continue
		var l := here * body.global_position; var lead := -signf(l.z - _shape_at.origin.z)
		if lead != dir and absf(l.z - _shape_at.origin.z) > 0.04: continue         # it is being left behind
		if body is RigidBody3D:
			var rb := body as RigidBody3D; var t: float = _props_hit.get(rb, 0.0) + delta; _props_hit[rb] = t
			var push := global_basis * Vector3(0, 0, -dir) * absf(velocity) * clampf(absf(l.x), 0.1, 1.2)
			rb.sleeping = false; rb.apply_central_impulse((push - rb.linear_velocity * 0.5).limit_length(2.5) * minf(rb.mass, 6.0) * 0.35)
			velocity *= 0.90
			if t > 0.45 and rb.linear_velocity.length() < 0.12: stop = true
		else: stop = true; blocker = body
	if hits.is_empty(): _props_hit.clear(); blocker = null; blocked = maxf(blocked - delta, 0.0)
	if stop:
		blocked += delta
		if blocked > PATIENCE: door._on_gave_up(self)
	return stop

## Reported by the player's movement on contact: the door starts to listen, yield_to does the rest.
func pushed_by_player(_who: Node3D, _at: Vector3, _push_velocity: Vector3) -> void:
	if absf(angle) > 0.02: _wake()

## A person leaning into a door that is ajar moves it. Returns true when the leaf was moved.
func yield_to(body: Node3D, wish: Vector3, delta: float) -> bool:
	if phase == DRIVE and not soft or absf(angle) < 0.02 or wish.length_squared() < 0.04: return false
	var l := global_transform.affine_inverse() * body.global_position; var x := l.x * hand
	if x < 0.12 or x > _span + 0.2 or absf(l.z - _shape_at.origin.z) > 0.30 + _shape.size.z * 0.5 + 0.055: return false
	var away := signf(l.z - _shape_at.origin.z); var into := (global_basis.inverse() * wish).z * -away
	if into < 0.25: return false
	var spin := away * into / maxf(x, 0.3) * 0.75; velocity = move_toward(velocity, spin, 7.0 * delta); soft = false
	var next := clampf(angle + velocity * delta, -limit_back, limit_front)
	if _obstructed(next, 0.0): velocity = 0.0; return true
	goal = clampf(next + velocity * 0.12, -limit_back, limit_front); phase = SETTLE; return true
