class_name QALegs
extends RefCounted
## The bot's feet: follows the navigation mesh, opens doors by looking at them and pressing interact,
## and frees itself when it gets caught on something. Records every place where that was necessary.
const REPATH := 0.6
const PASSABLE := 0.35                       ## walking against a leaf that is this far open pushes it aside
const STUCK_TIME := 1.6
var bot: QABot
var path := PackedVector3Array()
var goal := Vector3.INF
var remaining := INF
var arrived := false
var door: Door = null
var stuck_at: Array[Vector3] = []
var doors_opened := 0
var doors_failed: Array[String] = []
var travelled := 0.0
var _index := 0
var _repath := 0.0
var _press := 0.0
var _door_time := 0.0
var _seen_open := 0.0
var _best := INF
var _no_gain := 0.0
var _escape := 0.0
var _escape_move := Vector2.ZERO
var _tries := 0
var _last := Vector3.INF
var _ignored := {}                    ## door -> [tries again after this moment, failures]
var _clock := 0.0
var _shut: Door = null                 ## an open leaf in the way that he swings to the other side
var _shut_time := 0.0
var _round := Vector3.INF              ## place beside the free edge of a leaf that stands in the way
var _round_left := 0.0
var _round_rest := 0.0

func _init(b: QABot) -> void: bot = b

func go(to: Vector3) -> void:
	if goal.distance_to(to) > 0.6 or goal == Vector3.INF: goal = to; _repath = 0.0; _best = INF; _no_gain = 0.0; arrived = false
func stop() -> void: goal = Vector3.INF; path.clear(); remaining = INF; door = null

func _plan() -> void:
	_repath = REPATH
	path = NavigationServer3D.map_get_path(bot.nav, bot.feet(), goal, true); _index = 1
	remaining = 0.0
	for i in range(1, path.size()): remaining += path[i - 1].distance_to(path[i])
	arrived = path.size() < 2 or remaining < 0.3

## The point ahead on the path to look at while walking.
func outlook(ahead := 3.5) -> Vector3:
	var p := bot.feet(); var left := ahead
	for i in range(_index, path.size()):
		var d := p.distance_to(path[i])
		if d >= left: return p.lerp(path[i], left / d) + Vector3.UP * 1.5
		left -= d; p = path[i]
	return p + Vector3.UP * 1.5

## pace: 0 stand, 1 walk, 2 run. Returns true while a door needs the eyes.
func walk(pace: int, delta: float) -> bool:
	var here := bot.feet(); _clock += delta
	if _last != Vector3.INF: travelled += here.distance_to(_last)
	_last = here
	if goal == Vector3.INF: return false
	_repath -= delta
	if _repath <= 0.0: _plan()
	if arrived or pace == 0: return false
	if _shut_time > 0.0: return _move_leaf(delta)
	while _index < path.size() - 1 and _flat(path[_index] - here).length() < 0.28: _index += 1
	if _index >= path.size(): return false
	if _escape > 0.0:
		_escape -= delta; bot.cmd.move = _escape_move; return false
	door = _door_ahead(here)
	if door: return _open(door, delta)
	_door_time = 0.0
	var dir := _flat(path[_index] - here).normalized()
	if _round != Vector3.INF:                                           # round the edge of an open leaf, then a fresh way from there
		_round_left -= delta; dir = _flat(_round - here).normalized()
		if _flat(_round - here).length() < 0.2 or _round_left <= 0.0: _round = Vector3.INF; _round_rest = 0.4; _repath = 0.0
	else:
		_round_rest -= delta; var beside := AIMap.round_leaf(_open_doors(here), bot.nav, here, path[_index]) if _round_rest <= 0.0 else Vector3.INF
		if beside != Vector3.INF and beside != here: _round = beside; _round_left = 3.5; dir = _flat(beside - here).normalized()
	bot.cmd.move = _local(dir); bot.cmd.sprint = pace == 2 and bot.cmd.move.y > 0.7
	_watch(delta)
	return false

func _flat(v: Vector3) -> Vector3: return Vector3(v.x, 0, v.z)
func _open_doors(here: Vector3) -> Array[Door]:
	var out: Array[Door] = []
	for n in bot.map.doors:
		var o := n as Door
		if o and o.usable and o.openness > 0.12 and o.global_position.distance_squared_to(here) < 6.5 and absf(o.global_position.y - here.y) < 1.4: out.append(o)
	return out
func _local(d: Vector3) -> Vector2:
	var f := _flat(bot.player.aim_direction()).normalized(); return Vector2(d.dot(f.cross(Vector3.UP)), d.dot(f)).limit_length(1.0)

# ---------------------------------------------------------------- doors
func _door_ahead(here: Vector3) -> Door:
	var p := here; var left := 2.0
	for i in range(_index, path.size()):
		var q := path[i]; var d := p.distance_to(q)
		if d > left: q = p.lerp(q, left / d)
		for n in bot.map.doors:
			var o := n as Door
			if o == null or o.openness > PASSABLE or (_ignored.has(o) and _ignored[o][0] > _clock): continue
			var c := o.passage_centre()
			if absf(c.y - p.y) > 1.2: continue                              # a door on another floor
			c.y = p.y
			if c.distance_to(here) < 2.6 and c.distance_to(Geometry3D.get_closest_point_to_segment(c, p, q)) < 0.55: return o
		left -= d; p = q
		if left <= 0.0: break
	return null

func _open(o: Door, delta: float) -> bool:
	var here := bot.feet(); var c := o.passage_centre(); var away := _flat(here - c); var n := _flat(o.global_basis.z).normalized(); var side := signf(away.dot(n)) if absf(away.dot(n)) > 0.05 else 1.0; var aim := Vector3(c.x, here.y + 1.05, c.z)
	var towards := (o.swing == "front" and side < 0.0) or (o.swing == "back" and side > 0.0); var stand := o.leaf_width + 0.4 if towards else 1.0      # a leaf that comes towards him needs room
	_door_time += delta; _press -= delta
	bot.hands.look_at(aim, delta)
	var beside := absf(away.dot(n.cross(Vector3.UP))); var to := _flat(c + n * side * stand - here)
	if away.length() > 1.9:                      # along the path: straight at the doorway he would lean on the corner before it
		var ahead := _flat(path[_index] - here) if _index < path.size() else Vector3.ZERO
		bot.cmd.move = _local((ahead if ahead.length() > 0.2 else -away).normalized()) * 0.7
	elif (away.length() > stand + 0.3 or beside > 0.45 or away.length() < stand - 0.2) and to.length() > 0.12: bot.cmd.move = _local(to.normalized()) * clampf(to.length() * 2.5, 0.3, 0.7)      # squarely in front of the leaf
	if absf(o.openness - _seen_open) > 0.02: _seen_open = o.openness; _press = maxf(_press, 0.35)      # it moves, wait
	elif bot.hands.error_deg < 7.0 and _press <= 0.0 and away.length() < stand + 0.55 and beside < 0.7:
		_press = 0.7; bot.cmd.interact_pressed = true; doors_opened += int(o.openness < 0.05)
	bot.cmd.interact_held = _press > 0.6          # a tap, a longer press takes hold of the leaf
	if _door_time > 6.0:
		doors_failed.append("%s at %s openness %.2f focus %s" % [o.name, c.snappedf(0.1), o.openness, bot.focus_name()]); _door_time = 0.0
		var times: int = _ignored[o][1] + 1 if _ignored.has(o) else 1      # try again soon, less often after every failure
		_ignored[o] = [_clock + 2.0 * times * times, times]; _tries += 1; _escape = 0.5; _escape_move = Vector2(1.0 if _tries % 2 else -1.0, -0.6)
	return true

# ---------------------------------------------------------------- being caught
func _watch(delta: float) -> void:
	var left := bot.feet().distance_to(path[_index])
	for i in range(_index + 1, path.size()): left += path[i - 1].distance_to(path[i])
	if left < _best - 0.12: _best = left; _no_gain = 0.0; return
	_no_gain += delta
	if _no_gain < STUCK_TIME: return
	_no_gain = 0.0; _best = INF; _tries += 1; stuck_at.append(bot.feet().snappedf(0.01)); _repath = 0.0
	var side := 1.0 if _tries % 2 else -1.0
	_escape = 0.45; _escape_move = [Vector2(side, 0.25), Vector2(side, -0.7), Vector2(0, -1)][_tries % 3]
	if _tries % 4 == 3: bot.cmd.vault = true
	if _tries % 3 == 2:                               # like anybody whose way is blocked by a door that stands open
		for n in bot.map.doors:
			var o := n as Door
			if o and o.openness > 0.25 and o.usable and o.global_position.distance_to(bot.feet()) < 1.9: _shut = o; _shut_time = 1.6; _press = 0.0

func _move_leaf(delta: float) -> bool:
	_shut_time -= delta; _press -= delta; bot.hands.look_at(_shut.handle_position(), delta, 1.1)
	if bot.focus and _shut.is_ancestor_of(bot.focus) and _press <= 0.0: _press = 3.0; _shut_time = 0.9; bot.cmd.interact_pressed = true
	return true
