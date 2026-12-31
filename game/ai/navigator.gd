class_name Navigator
extends RefCounted
## Walks a person through the building: path, wide careful corners, doors, giving way, and getting unstuck.
enum Mode { IDLE, WALK, DOOR }
const ARRIVE := 0.28
const BODY := 0.7                             ## distance people keep from each other
const HAND := 0.3                             ## seconds a hand needs to the handle before the leaf moves
const STAIRS := 0.74                          ## m/s along the floor on a flight of steps
const STAIRS_FIGHT := 1.15
var e: Enemy
var world: AIMap
var mode := Mode.IDLE
var goal := Vector3.ZERO
var speed := 1.2
var careful := false
var failed := false                           ## the last order could not be carried out
var path := PackedVector3Array()
var at := 0
var near: Array[Enemy] = []                   ## companions close by, refreshed in the thinking slice
var door := -1                                ## door being dealt with
var door_step := 0                            ## 0 approach, 1 listen, 2 opening, 3 look in, 4 through
var strikes := 0
var relocations := 0
var _rest := PackedFloat32Array()             ## way left from each path point
var _steep := PackedByteArray()               ## 1 where the way to this point leads over steps
var _via := PackedVector3Array()
var _via_at := 0
var _doors := PackedInt32Array()
var _door_at := 0
var _side := 0.0
var _timer := 0.0
var _tries := 0
var _asked := false                           ## the leaf has been told to move
var _mark := Vector3.ZERO
var _mark_time := 0.0
var _detour := 0.0                            ## time left of a sidestep
var _detour_to := Vector3.ZERO
var in_doorway := false                       ## standing in an opening whose door is not shut
var leaves: Array[Door] = []                  ## doors close by that stand open, refreshed in the thinking slice
var _was_closed := false
var _holding := false                         ## counted as one of those walking through `door`
var _waited := 0.0
var _spot := Vector3.ZERO
var _behind := false                          ## somebody in front sets the pace
var _round := Vector3.INF                     ## place beside the free edge of a leaf that stands in the way
var _round_left := 0.0
var _round_rest := 0.0
var _query := NavigationPathQueryParameters3D.new()
var _result := NavigationPathQueryResult3D.new()

func _init(owner: Enemy, w: AIMap) -> void:
	e = owner; world = w; _query.map = w.nav

func moving() -> bool: return mode != Mode.IDLE
func waiting_at_door() -> bool: return mode == Mode.DOOR and door_step in [1, 2, 3]
func queueing() -> bool: return mode == Mode.DOOR and (not _holding or door_step < 4)
func remaining() -> float: return (e.global_position.distance_to(path[at]) + _rest[at]) if moving() and at < path.size() else 0.0

## Starts walking. `shun` lists zones to avoid (flanking). False when there is no way.
func go(to: Vector3, at_speed: float, with_care := false, shun := PackedInt32Array()) -> bool:
	speed = at_speed; careful = with_care
	if moving() and goal.distance_squared_to(to) < 0.09 and shun.is_empty(): return true
	var target := _off_the_threshold(world.snap(to)); _release_door(); failed = false; strikes = 0; _detour = 0.0
	goal = target; _via.clear(); _via_at = 0
	if not shun.is_empty():
		_via = world.route(e.global_position, target, e.now(), shun)
		if _via.is_empty(): return _fail()
		if not _leg(_via[0]): return _fail()
		return true
	if not _leg(target): return _fail()
	for d in _doors:
		if world.door_usable(d, e.now()): continue
		_via = world.route(e.global_position, target, e.now())
		if _via.is_empty() or not _leg(_via[0]): return _fail()
		break
	return true

## Nobody chooses to stand in a doorway, where everybody can see him: the goal moves beside the opening.
func _off_the_threshold(to: Vector3) -> Vector3:
	if to.distance_squared_to(e.global_position) < 2.5: return to
	for d in world.doors.size():
		var off := to - world.door_pos[d]
		if off.length_squared() > 1.0: continue
		var n := world.door_normal[d]; var s := signf(off.dot(n)); var across := n.cross(Vector3.UP); var k := 1.0 if e.rng.randf() < 0.5 else -1.0
		for side: float in [k, -k]:
			var q := world.door_pos[d] + n * s * 1.2 + across * side * 1.05
			if world.walkable(q, 0.2): return world.snap(q)
	return to

func stop() -> void:
	_release_door(); mode = Mode.IDLE; path.clear(); _via.clear(); _detour = 0.0

func _fail() -> bool: stop(); failed = true; return false

static func _flat(v: Vector3) -> Vector3: return Vector3(v.x, 0.0, v.z)

func _leg(to: Vector3) -> bool:
	_round = Vector3.INF; _release_door(); _query.start_position = e.global_position; _query.target_position = to; NavigationServer3D.query_path(_query, _result); path = _result.path
	if path.size() == 0 or path[-1].distance_squared_to(to) > 0.8: return false
	if path.size() == 1: path.append(to)
	_straighten()
	var wide := 0.0 if strikes >= 2 else (0.5 if careful else 0.14)                      # swing wide, so a corner opens slowly
	for i in range(1, path.size() - 1):
		var a := (path[i] - path[i - 1]).normalized(); var c := (path[i] - path[i + 1]).normalized(); var out := a + c; out.y = 0.0
		if out.length_squared() < 0.12 or world._near_door(path[i], 1.0): continue
		var q := world.snap(path[i] + out.normalized() * wide)
		if q.distance_squared_to(path[i]) < 0.4: path[i] = q
	for i in range(path.size() - 2, 0, -1):                       # widened corners close together would make a zigzag
		if (path[i] - path[i - 1]).dot(path[i + 1] - path[i]) < 0.0 and world.walkable((path[i - 1] + path[i + 1]) * 0.5, 0.05): path.remove_at(i)
	_rest.resize(path.size()); _rest[-1] = 0.0; _steep.resize(path.size()); _steep[0] = 0
	for i in range(1, path.size()):
		var step := path[i] - path[i - 1]; _steep[i] = int(absf(step.y) > 0.25 * Vector2(step.x, step.z).length() and absf(step.y) > 0.12)
	for i in range(path.size() - 2, -1, -1): _rest[i] = _rest[i + 1] + path[i].distance_to(path[i + 1])
	_doors.clear(); _door_at = 0
	for i in range(1, path.size()):
		var r := path[i - 1].distance_to(path[i]) * 0.5 + 0.6; var first := _doors.size()
		for d in world.doors.size():
			if world.door_pos[d].distance_squared_to((path[i - 1] + path[i]) * 0.5) > r * r or _doors.has(d) or not _crosses(d, path[i - 1], path[i]): continue
			var k := _doors.size()                                   # one straight stretch can lead through several doors: in the order he meets them
			while k > first and world.door_pos[_doors[k - 1]].distance_squared_to(path[i - 1]) > world.door_pos[d].distance_squared_to(path[i - 1]): k -= 1
			_doors.insert(k, d)
	at = 1; mode = Mode.WALK; _mark = e.global_position; _mark_time = 0.0
	return true

## The server returns a point at every seam of the mesh, often centimetres apart. Only the ones that bend the way are kept.
func _straighten() -> void:
	var kept := PackedVector3Array([path[0]]); var last := path.size() - 1; var from := 0
	for i in range(1, last):
		var a := path[from]; var b := path[i + 1]; var ab := b - a; var l := ab.length_squared(); var bends := l < 1e-6
		for k in range(from + 1, i + 1):
			if bends: break
			var off := path[k] - a - ab * clampf((path[k] - a).dot(ab) / l, 0.0, 1.0); bends = off.length_squared() > 0.0016
		if bends: kept.append(path[i]); from = i
	kept.append(path[last]); path = kept

func _crosses(d: int, a: Vector3, b: Vector3) -> bool:
	var pa := a - world.door_pos[d]; var pb := b - world.door_pos[d]; var n := world.door_normal[d]; var da := pa.dot(n); var db := pb.dot(n)
	if da * db > 0.0 or absf(da - db) < 1e-5: return false
	var q := pa.lerp(pb, da / (da - db)); return absf(q.y) < 1.6 and absf(q.dot(n.cross(Vector3.UP))) < world.door_half[d] + 0.1

# ---------------------------------------------------------------- every physics tick
## Horizontal velocity the legs should aim for.
func tick(dt: float) -> Vector3:
	if mode == Mode.IDLE: return _step_aside()
	var p := e.global_position
	if _detour > 0.0:
		_detour -= dt
		var t := _detour_to - p; t.y = 0.0
		if _detour <= 0.0 or t.length_squared() < 0.03:
			_detour = 0.0
			if not _leg(_via[_via_at] if _via_at < _via.size() else goal): failed = true; stop()
			return Vector3.ZERO
		return t.normalized() * minf(speed, 1.1)
	if _door_at < _doors.size():
		var d := _doors[_door_at]; var off := p - world.door_pos[d]; var level := absf(off.y) < 1.2; off.y = 0.0
		if door != d and level and off.length_squared() < 4.4: door = d; _side = signf(off.dot(world.door_normal[d])); door_step = 0; _timer = 0.0; _tries = 0; _was_closed = world.door_openness(d) < 0.5; mode = Mode.DOOR      # never the door of the floor below
	if mode == Mode.DOOR:
		var hold := _at_door(dt, p)
		if hold != Vector3.INF: return hold
	if _round != Vector3.INF:                                   # round the edge of an open leaf, then a fresh way from there
		var past := _flat(_round - p); _round_left -= dt
		if past.length_squared() < 0.04: _round = Vector3.INF; _round_rest = 0.4; _repath(); return e.flat_velocity()
		if _round_left <= 0.0:                                  # that place cannot be reached: he squeezes past the leaf instead of trying for ever
			_round = Vector3.INF; _round_rest = 2.5; e.ghost_until = e.now() + 1.6; e.dir.stats.stuck += 1; _repath(); return e.flat_velocity()
		return _give_way(past.normalized(), minf(speed, 1.5), p)
	while at < path.size() - 1:
		var to := path[at] - p; to.y = 0.0; var seg := path[at] - path[at - 1]; seg.y = 0.0
		if to.length_squared() < 0.06 or (to.dot(seg) < 0.0 and to.length_squared() < 0.8): at += 1
		else: break
	var w := path[at] - p; w.y = 0.0; var d2 := w.length(); var rest := d2 + _rest[at]
	if at == path.size() - 1 and d2 < ARRIVE:
		_via_at += 1
		if _via_at < _via.size():
			if not _leg(_via[_via_at]): failed = true; stop()
			return e.flat_velocity()
		stop(); return Vector3.ZERO
	_watch_progress(dt, p)
	if mode == Mode.IDLE or _detour > 0.0: return Vector3.ZERO
	var n := w / maxf(d2, 0.001); var v := minf(speed, sqrt(4.4 * maxf(rest - 0.1, 0.0)) + 0.12)
	_round_rest -= dt
	if not leaves.is_empty() and _round_rest <= 0.0 and mode != Mode.DOOR:      # at a door the steps of _at_door already keep clear of the leaf
		var beside := AIMap.round_leaf(leaves, world.nav, p, path[at])
		if beside == p:                                         # no room beside it: from outside he swings it shut, otherwise he squeezes past
			if AIMap.behind_leaf(AIMap.over, p) and not AIMap.over.door.is_moving(): AIMap.over.door.request_close(e)
			_round_rest = 0.4
		elif beside != Vector3.INF: _round = beside; _round_left = 0.8 + p.distance_to(beside) * 1.6; return _give_way(_flat(beside - p).normalized(), minf(speed, 1.5), p)
	if at < path.size() - 1 and d2 < 1.3:                       # nobody takes a corner at full speed
		var turn := n.dot((path[at + 1] - path[at]).normalized())
		if turn < 0.8: v = minf(v, lerpf(1.1 if not careful else 0.55, speed, clampf(d2 / 1.3 + turn * 0.4, 0.0, 1.0)))
	if _steep[at] or (at < path.size() - 1 and _steep[at + 1] and d2 < 0.35): v = minf(v, STAIRS_FIGHT if e.brain.fighting() else STAIRS)
	return _give_way(n, v, p)

## Doors. Returns INF when nothing has to be waited for.
func _at_door(dt: float, p: Vector3) -> Vector3:
	var d := door; var node := world.doors[d]; var n := world.door_normal[d]; var off := p - world.door_pos[d]; off.y = 0.0; var along := off.dot(n) * _side; var lateral := off.dot(n.cross(Vector3.UP))
	if along < -0.5:
		_leave_door(node); return Vector3.INF
	if not is_instance_valid(node): return Vector3.INF
	var open := world.door_openness(d)
	if not _holding:                                    # wait for the way to be free, out of the way of those coming out
		if not world.door_free(d, _side, e.now()) and _waited < 9.0:
			if _waited == 0.0: _spot = _waiting_spot(d, along, lateral)
			_waited += dt
			if absf(lateral) > 0.6 and along > 0.9: return Vector3.ZERO
			var to := _spot - p; to.y = 0.0
			return to.normalized() * minf(1.1, to.length() * 2.5)
		if off.length_squared() > 2.6 and open > 0.8: return Vector3.INF
		_holding = true; world.door_enter(d, _side, e.now())
	if door_step == 0 and open > 0.8: door_step = 3 if careful and along > 0.6 else 4; _timer = _pause(0.2, 0.7)
	match door_step:
		0:
			var stand := world.door_pos[d] + n * _side * _reach(node); var to := stand - p; to.y = 0.0
			if to.length() < 0.18 or (along < 1.45 and along > _reach(node) - 0.06 and absf(lateral) < 0.3 and to.length() < 0.35): door_step = 1; _timer = _pause(0.35, 1.1) if careful else e.rng.randf_range(0.05, 0.25)
			else:
				_watch_progress(dt, p)
				return to.normalized() * minf(speed, sqrt(4.4 * to.length()) + 0.1)
		1:
			_timer -= dt
			if _timer <= 0.0:
				door_step = 2; _timer = 0.0; _asked = false; var handle := node.handle_position()
				if absf(e.bearing(handle)) < 1.05: e.body.reach_for(handle); e.act(&"open_door")
				else: _timer = HAND                                    # it is beside or behind him: a push with the shoulder
		2:
			_timer += dt
			if not _asked and _timer >= HAND: _asked = true; node.request_open(e, careful)
			if open > 0.8: door_step = 3; _timer = _pause(0.3, 0.9) if careful else 0.0
			elif _timer > 2.4 + HAND:
				_timer = 0.0; _tries += 1
				if _tries >= 2 or node.locked: _give_up_door(d)
				else: node.request_open(e, careful)
		3:
			_timer -= dt
			if _timer <= 0.0: door_step = 4
		4:
			if open < 0.55 and along > 0.35: door_step = 0
			else: return Vector3.INF
	return Vector3.ZERO

## Beside the opening, on the side one already stands on, unless a wall or furniture is there.
func _waiting_spot(d: int, along: float, lateral: float) -> Vector3:
	var n := world.door_normal[d]; var across := n.cross(Vector3.UP); var s := signf(lateral) if absf(lateral) > 0.12 else _side
	for k: float in [s, -s]:
		var q := world.door_pos[d] + n * _side * maxf(along, 1.4) + across * k * 0.95
		if world.walkable(q, 0.2): return q
	return world.door_pos[d] + n * _side * 2.2

## Distance from the opening at which the leaf cannot hit the person who opens it.
func _reach(node: Door) -> float:
	var towards := (node.swing == "front" and _side < 0.0) or (node.swing == "back" and _side > 0.0)
	return node.leaf_width + 0.34 if towards else 0.70

func _pause(lo: float, hi: float) -> float: return e.rng.randf_range(lo, hi) * (0.5 + e.who.caution)

func _give_up_door(d: int) -> void:
	world.door_blocked_until[d] = e.now() + 45.0; _release_door()
	if world.doors[d].locked: e.dir.squad.say(e, &"locked")
	var target := goal; var care := careful; goal = Vector3.INF; mode = Mode.IDLE
	if not go(target, speed, care): failed = true

func _leave_door(node: Door) -> void:
	# at peace people close doors behind them, mostly; in a hurry they do not
	if _was_closed and not careful and e.brain.calm() and e.rng.randf() < 0.75 and is_instance_valid(node): node.request_close(e)
	_release_door(); _door_at += 1; mode = Mode.WALK

func _release_door() -> void:
	if door >= 0 and _holding: world.door_leave(door)
	door = -1; door_step = 0; _holding = false; _waited = 0.0
	if mode == Mode.DOOR: mode = Mode.WALK

# ---------------------------------------------------------------- other people
func _give_way(n: Vector3, v: float, p: Vector3) -> Vector3:
	var push := Vector3.ZERO; var right := Vector3(-n.z, 0, n.x); _behind = false
	for o in near:
		if not is_instance_valid(o) or not o.alive: continue
		var off := p - o.global_position; off.y = 0.0; var d := off.length()
		if d > 1.7 or d < 0.001: continue
		var u := off / d
		if d < BODY: push += u * (BODY - d) * 4.0
		var ahead := -u.dot(n)
		if ahead < 0.3: continue
		var his := Vector3(o.velocity.x, 0, o.velocity.z); var along := his.dot(n)
		if along < -0.15: push += right * 0.75 * (1.7 - d); v *= 0.55 if e.order > o.order else 0.9       # oncoming: both keep right
		elif along > 0.15 or (not _holding and o.nav.queueing() and _doors.size() > _door_at and o.nav.door == _doors[_door_at]): _behind = true; v = minf(v, along + maxf(d - 0.95, 0.0) * 1.5)                                   # queue behind
		else: push -= right * signf(-off.dot(right) + 0.001) * 0.8 * (1.7 - d)                              # stands there: walk around
	return n * v + push.limit_length(1.0)

## Standing people make room when somebody squeezes past.
func _step_aside() -> Vector3:
	if near.is_empty() or e.stance == &"sit": return Vector3.ZERO
	var p := e.global_position; var push := Vector3.ZERO
	for o in near:
		if not is_instance_valid(o) or not o.alive: continue
		var off := p - o.global_position; off.y = 0.0; var d := off.length()
		if d < 0.62 and d > 0.001: push += off / d * (0.62 - d) * 5.0
	return push.limit_length(0.7) if push.length_squared() > 0.01 else Vector3.ZERO

# ---------------------------------------------------------------- recovery
func _watch_progress(dt: float, p: Vector3) -> void:
	_mark_time += dt * (0.25 if absf(e.turn_rate()) > 0.7 else 1.0)          # turning on the spot first is not being stuck
	if _mark_time < 0.5: return
	var moved := p.distance_to(_mark); _mark = p; _mark_time = 0.0
	if moved > 0.12: strikes = maxi(0, strikes - 1); return
	if _behind and _waited < 12.0: _waited += 0.5; return            # a queue is not an obstacle
	strikes += 1
	if strikes < 2: return
	e.dir.stats.stuck += 1
	match strikes:
		2:
			if e.touches_door(): e.ghost_until = e.now() + 1.4           # an open leaf stands in the way: squeeze past it
			_repath()
		3: _sidestep(1.0)
		4: _repath()
		5: _back_off()
		6, 7: e.ghost_until = e.now() + 2.5; _repath()          # push through chairs and door leaves
		8: _sidestep(2.0)
		9, 10, 11:
			if _relocate(p): strikes = 0
		_: failed = true; stop()

func _repath() -> void:
	if not _leg(_via[_via_at] if _via_at < _via.size() else goal): failed = true; stop()

func _sidestep(r: float) -> void:
	_detour_to = world.random_point_near(e.global_position, r, e.rng); _detour = 1.0

func _back_off() -> void:
	_detour_to = world.snap(e.global_position + (e.global_position - path[at]).normalized() * 1.6); _detour = 1.4

## Last resort, and only when neither place can be seen by the player.
func _relocate(p: Vector3) -> bool:
	if at >= path.size() or e.senses.player_could_see(p): return false
	var to := path[at] - p; var q := world.snap(p + to.limit_length(1.4))
	if e.senses.player_could_see(q) or q.distance_squared_to(p) < 0.05: return false
	e.global_position = q; e.reset_physics_interpolation(); relocations += 1; e.dir.stats.relocations += 1; return true

# ---------------------------------------------------------------- looking
## Where the eyes go while walking: past the next corner rather than at the feet.
func look_ahead(reach := 3.2) -> Vector3:
	if not moving() or at >= path.size(): return e.global_position - e.global_basis.z * 4.0 + Vector3.UP * 1.5
	if mode == Mode.DOOR and door_step in [1, 2, 3]:
		var n := world.door_normal[door]; return world.door_pos[door] - n * _side * 3.0 + Vector3.UP * 1.45
	var p := e.global_position; var left := reach; var i := at
	while i < path.size():
		var d := p.distance_to(path[i])
		if d >= left: return p.lerp(path[i], left / d) + Vector3.UP * 1.5
		left -= d; p = path[i]; i += 1
	return p + (path[-1] - path[-2]).normalized() * (left + 1.0) + Vector3.UP * 1.45
