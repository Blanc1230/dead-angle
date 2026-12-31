class_name Door
extends Node3D
## Hinged door. OWNER: interact. Origin at floor level in the middle of the opening; -Z is the side it opens towards.
## leaf_width x leaf_height is the structural opening; the frame lining and the clearances are taken from it.
## A short press opens or closes, holding the key eases the leaf and stops where it is released (peeking).
@export var leaf_width := 0.95
@export var leaf_height := 2.1
@export var wall_thickness := 0.16
@export_enum("walnut", "office_wood", "steel_fire", "hospital", "hospital_double", "glass_office", "garage_side", "restroom") var style: String = "walnut"
@export var hinge_left := true
@export_enum("away", "front", "back") var swing: String = "away"   ## away: from whoever opens it; front: only towards -Z; back: only towards +Z
@export_enum("auto", "long_pull", "lever_rose", "lever_return", "lever_plate", "lever_black", "push_plate", "tube_pull") var hardware: String = "auto"
@export var locked := false
@export_range(0.0, 1.0) var start_openness := 0.0
signal unlocked
const PUSH_THROUGH := 1.25            ## 72 degrees. From further open than that everybody walks past the leaf; with 40 a half open door stopped every opponent
const HOLD_TIME := 0.24               ## longer than this is a slow, deliberate opening
const EASE_SPEED := 0.42              ## rad/s while easing
const REACH := 2.3
var openness := 0.0                   ## 0 latched .. 1 fully open, mean of the leaves
var usable := true                    ## false once a glass leaf is gone
var weight := 1.0
var leaves: Array[DoorLeaf] = []
var spec: Dictionary
var frame_body: StaticBody3D
var _by: Node                         ## who moved it last
## A leaf still swings after the person who pushed it is gone; signals must not carry somebody who no longer exists.
func _mover() -> Node: return _by if is_instance_valid(_by) else null
var _user: Node                       ## player currently holding the use key
var _user_time := 0.0
var _user_leaf: DoorLeaf
var _easing := 0.0                    ## direction of a slow movement, 0 when none
var _quiet := false
var _ease_noise := 0.0
var _arms: Array[Node3D] = []
var _announced := false
var _idle_for := 0.0
var _handle_x := 0.0

func _ready() -> void:
	spec = DoorStyle.of(StringName(style)); weight = spec.weight
	var b := DoorBuilder.new(StringName(style), Vector3(leaf_width, leaf_height, wall_thickness), swing == "away", StringName(hardware)); var hand := 1.0 if hinge_left else -1.0; var mz := -1.0 if swing == "back" and not b.both_ways else 1.0
	var flip := Transform3D(Basis.from_scale(Vector3(hand, 1, mz)), Vector3.ZERO); _handle_x = b.x1 - 0.062
	MeshKit.instance(b.frame_mesh(), self, flip)
	frame_body = StaticBody3D.new(); frame_body.name = "Frame"; frame_body.collision_layer = Layers.WORLD; frame_body.collision_mask = 0; frame_body.set_meta(&"surface", spec.surface if not spec.has("glass") else &"metal"); add_child(frame_body)
	for s: float in [-1.0, 1.0]: _frame_box(Vector3(s * (leaf_width - b.fj) * 0.5, leaf_height * 0.5, 0), Vector3(b.fj, leaf_height, wall_thickness))
	_frame_box(Vector3(0, leaf_height - b.fj * 0.5, 0), Vector3(leaf_width, b.fj, wall_thickness))
	for side: float in ([hand, -hand] if spec.has("double") else [hand]):
		var l := DoorLeaf.new(); add_child(l); l.setup(self, b, side, mz); leaves.append(l)
		var top := deg_to_rad(88.5) if b.both_ways else deg_to_rad(108.0)
		l.limit_front = top if swing != "back" else 0.0; l.limit_back = top if swing != "front" else 0.0
	if spec.has("closer") and wall_thickness >= 0.11 and b.both_ways: _add_closer(b)
	if start_openness > 0.0:
		for l in leaves: l.angle = start_openness * (l.limit_front if l.limit_front > 0.0 else -l.limit_back); l.goal = l.angle; l.rotation.y = l.hand * l.angle
	_refresh(); set_physics_process(false)
	if start_openness > 0.0: _announced = true

func _frame_box(c: Vector3, s: Vector3) -> void:
	var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = s; cs.shape = b; cs.position = c; frame_body.add_child(cs)

# ---------------------------------------------------------------- published API
func is_open() -> bool: return openness > 0.6
func is_moving() -> bool: return is_physics_processing() and leaves.any(func(l: DoorLeaf) -> bool: return l.phase != DoorLeaf.REST)
## Middle of the free width when open: the open leaf stands at the hinge side of the opening.
func passage_centre() -> Vector3:
	var shift: float = 0.0 if spec.is_empty() or leaves.size() != 1 else (spec.t * 0.5 + 0.002) * leaves[0].hand
	return global_transform * Vector3(shift, 0.1, 0)
## quiet: slower, softer latch, audible only a few metres away.
func request_open(by: Node, quiet := false) -> void: _swing(by, 1.0, quiet)
func request_close(by: Node) -> void: _swing(by, 0.0, _is_quiet(by))
## Opens or closes to a fraction and leaves it there. Used for peeking.
func request_ajar(by: Node, fraction: float, quiet := true) -> void: _swing(by, clampf(fraction, 0.0, 1.0), quiet)
func unlock() -> void:
	if locked: locked = false; unlocked.emit()
## Where a hand meets the door, for animation and AI.
func handle_position() -> Vector3: return leaves[0].global_transform * Vector3(leaves[0].hand * _handle_x, DoorStyle.HANDLE_Y, 0) if not leaves.is_empty() else global_position + Vector3.UP

func prompt_for(_who: Node) -> StringName:
	if locked and openness < 0.02: return &"PROMPT_DOOR_LOCKED"
	if openness < 0.02: return &"PROMPT_DOOR_OPEN"
	return &"PROMPT_DOOR_CLOSE" if openness > 0.6 else &"PROMPT_DOOR_AJAR"

# ---------------------------------------------------------------- commands
func _swing(by: Node, fraction: float, quiet: bool) -> void:
	if not usable: return
	_by = by; _quiet = quiet; _easing = 0.0
	if locked and openness < 0.02:
		if fraction > 0.0: _refuse(by)
		return
	var side := _swing_side(by); var pace := (1.25 if quiet else 2.75) / sqrt(weight); var press := 0.34 if quiet else 0.15
	if fraction > 0.0 and openness < 0.02: _sound(&"handle", quiet)
	for i in leaves.size():
		var l := leaves[i]; var s := signf(l.angle) if absf(l.angle) > 0.02 else side
		if swing == "away" and fraction > 0.0 and s != side and absf(l.angle) < PUSH_THROUGH: s = side      # it stands towards the user: push it through the frame instead of into them
		l.drive(s * fraction * (l.limit_front if s > 0.0 else l.limit_back), pace * (1.0 if i == 0 else 0.93), quiet, press + i * 0.05)
	set_physics_process(true)

func _swing_side(by: Node) -> float:
	if swing == "front": return 1.0
	if swing == "back": return -1.0
	var n := by as Node3D
	return 1.0 if n == null or to_local(n.global_position).z >= 0.0 else -1.0

func _refuse(by: Node) -> void:
	leaves[0].rattle(); _sound(&"locked", false); Events.noise.emit(handle_position(), 5.0, &"door", by); set_physics_process(true)

func _is_quiet(by: Node) -> bool: return by != null and by.get(&"stance") == &"crouch"

## Called by the focus volume when somebody presses use.
func use(by: Node, leaf: DoorLeaf) -> void:
	var c: Variant = by.get(&"command") if by else null
	if not (c is PlayerCommand) or (locked and openness < 0.02): _tap(by); return
	_user = by; _user_leaf = leaf; _user_time = 0.0
	if openness < 0.02: leaf.press_lever(0.8)
	set_physics_process(true)

func _tap(by: Node) -> void:
	if openness > 0.6: request_close(by)
	else: request_open(by, _is_quiet(by))

func _track_user(delta: float) -> void:
	if not is_instance_valid(_user): _user = null; _easing = 0.0; return
	var c: PlayerCommand = _user.get(&"command"); _user_time += delta
	var near := (_user as Node3D).global_position.distance_to(global_position) < REACH + leaf_width * 0.5
	if c.interact_held and near:
		if _user_time < HOLD_TIME: return
		if _easing == 0.0: _begin_easing()
		return
	var who := _user; _user = null
	if _easing == 0.0: _tap(who); return
	_easing = 0.0
	if _user_time < HOLD_TIME + 0.2 and openness < 0.06 and not _announced_before_hold: _tap(who); return      # a slightly long press still means "open"
	for l in leaves: l.hold_here()

var _announced_before_hold := false
func _begin_easing() -> void:
	_by = _user; _quiet = true; _announced_before_hold = _announced; var opening := openness < 0.02; _easing = 1.0 if opening else -1.0; var side := _swing_side(_user)
	var moving: Array[DoorLeaf] = [_user_leaf] if opening and leaves.size() > 1 else leaves
	for l in moving: l.drive(side * (l.limit_front if side > 0.0 else l.limit_back) if opening else 0.0, EASE_SPEED / sqrt(weight), true, 0.3)
	if opening: _sound(&"handle", true)
	_ease_noise = 0.4

# ---------------------------------------------------------------- simulation
func _physics_process(delta: float) -> void:
	if _user: _track_user(delta)
	var busy := _user != null
	if _easing != 0.0:
		_ease_noise -= delta
		if _ease_noise <= 0.0 and absf(leaves[0].velocity) > 0.05: _ease_noise = randf_range(1.1, 2.2); _sound(&"creak", true); Events.noise.emit(global_position, 1.6, &"door", _mover())
	for l in leaves: busy = l.step(delta) or busy
	if openness > 0.02: busy = _lean(delta) or busy
	_refresh()
	_idle_for = 0.0 if busy else _idle_for + delta
	if _idle_for > 0.25 and not _somebody_near(): set_physics_process(false); set_process_watch(true)

func _refresh() -> void:
	var sum := 0.0
	for l in leaves:
		sum += l.fraction()
		if l.occluder and l.occluder.visible != (absf(l.angle) < 0.004): l.occluder.visible = absf(l.angle) < 0.004
	openness = sum / maxi(leaves.size(), 1)
	if not usable: openness = 1.0
	if not _arms.is_empty(): _pose_closer()

## People who walk against a leaf that stands ajar push it, so an open door can never hold anyone in place.
func _lean(delta: float) -> bool:
	var moved := false; var p := Game.player as CharacterBody3D
	if p and p.global_position.distance_squared_to(global_position) < 4.0:
		var c: Variant = p.get(&"command"); var wish := p.velocity
		if c is PlayerCommand: wish = p.global_basis * Vector3(c.move.x, 0, -c.move.y) * 1.8
		for l in leaves: moved = l.yield_to(p, wish, delta) or moved
	return moved
func _somebody_near() -> bool:
	var p := Game.player as Node3D
	return openness > 0.02 and p != null and p.global_position.distance_squared_to(global_position) < 4.0

## While a door stands open it only checks a few times per second whether the player came close.
var _watch: Timer
func set_process_watch(on: bool) -> void:
	if openness < 0.02: on = false
	if on and _watch == null:
		_watch = Timer.new(); _watch.wait_time = 0.15; _watch.process_callback = Timer.TIMER_PROCESS_PHYSICS; add_child(_watch); _watch.timeout.connect(func() -> void:
			if _somebody_near(): _idle_for = 0.0; set_physics_process(true); _watch.stop())
	if _watch == null: return
	if on: _watch.start()
	else: _watch.stop()

# ---------------------------------------------------------------- called by the leaves
func _on_unlatched(_l: DoorLeaf) -> void:
	if not _announced: _announced = true; Events.door_changed.emit(self, true, _mover())
	if _l != leaves[0] and leaves[0].phase != DoorLeaf.REST: return
	if _easing != 0.0: Events.noise.emit(global_position, 1.8, &"door", _mover()); return
	_sound(&"open", _quiet); Events.noise.emit(global_position, (3.0 if _quiet else 9.0) * sqrt(weight), &"door", _mover())
func _on_closed(l: DoorLeaf, impact: float) -> void:
	var hard := impact > 0.55; _sound(&"slam" if hard and not _quiet else &"close", _quiet or impact < 0.3)
	Events.noise.emit(global_position, (12.0 if hard else (2.0 if _quiet else 6.5)) * sqrt(weight), &"door", _mover())
	for o in leaves:
		if o != l and absf(o.angle) > 0.02: return
	if _announced: _announced = false; Events.door_changed.emit(self, false, _mover())
	if impact > 0.4 and not _quiet and weight > 1.2: _shed_dust()
## A steel leaf that falls shut shakes a little dust out of the joint above its frame, under a ceiling that has some to give.
func _shed_dust() -> void:
	var c := get_viewport().get_camera_3d(); if c == null: return
	var at := global_transform * Vector3(0, leaf_height + 0.02, (wall_thickness * 0.5 + 0.03) * (1.0 if to_local(c.global_position).z >= 0.0 else -1.0))
	if Fx.crumbling_above(at, 1.6).is_finite(): Fx.dust(at, 0.8)
func _on_gave_up(l: DoorLeaf) -> void: l.hold_here(); l.blocked = 0.0
func _on_pane_broken(_leaf: DoorLeaf) -> void:
	if not leaves.all(func(l: DoorLeaf) -> bool: return l.pane == null or l.pane.is_broken()): return
	usable = false; locked = false; _user = null; openness = 1.0
	for l in leaves: l.get_node("Focus").set(&"enabled", false)
	Events.door_changed.emit(self, true, _mover())
func _sound(what: StringName, quiet: bool) -> void:
	AudioDirector.play(StringName("door_%s_%s" % [spec.sound, what]), handle_position(), -14.0 if quiet else 0.0)

# ---------------------------------------------------------------- closer arm
var _closer_at := Vector3.ZERO
func _add_closer(b: DoorBuilder) -> void:
	var hand := leaves[0].hand; _closer_at = Vector3(hand * 0.17, b.y1 - 0.042, b.t * 0.5 + 0.024); MeshKit.instance(b.closer_mesh(), leaves[0], Transform3D(Basis.IDENTITY, _closer_at), true, 30.0)
	for i in 2: _arms.append(MeshKit.instance(b.arm_mesh(), self, Transform3D.IDENTITY, false, 22.0))
	_pose_closer()
func _pose_closer() -> void:
	var l := leaves[0]; var a := l.transform * (_closer_at + Vector3(0, 0.036, 0)); var e := Vector3(-l.hand * (leaf_width * 0.5 - 0.30), a.y + 0.004, 0.070); var flat := e - a; flat.y = 0.0
	var gap := clampf(flat.length(), 0.03, 0.4199); var bend := acos(gap * 0.5 / 0.21); var dir := atan2(-flat.z, flat.x) - bend * l.hand; var k := a + Vector3(cos(dir), 0, -sin(dir)) * 0.21; var back := k - e
	_arms[0].transform = Transform3D(Basis(Vector3.UP, dir), a); _arms[1].transform = Transform3D(Basis(Vector3.UP, atan2(-back.z, back.x)), e)
