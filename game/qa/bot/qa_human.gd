extends RefCounted
## --skill=novice|human|expert: plays like a careful person instead of a test tool. He knows only what his senses report, looks a room over
## corner by corner, listens at doors, hesitates, misses, takes cover when it hurts and waits there. Used to judge how dangerous the
## game is; the pass or fail matrix keeps the plain bot. Everything he does goes through the same PlayerCommand.
const Hands := preload("res://qa/bot/qa_human_hands.gd")
const Senses := preload("res://qa/bot/qa_human_senses.gd")
const Contact := preload("res://qa/bot/qa_contact.gd")
enum Do { EXPLORE, WAIT, COVER, POST }
const NAMES: Array[String] = ["explore", "wait", "cover", "post"]
## react: seconds from noticing to acting; notice: factor on the time a figure needs to stand out; freeze: chance to hesitate at first sight;
## turn: rad/s; flick: share of a turn that misses; wobble: degrees; sloppy: how good "on target" must look; click: seconds between shots;
## hip: metres below which he does not aim; pace: share of walking speed; nerve: health he is ready to lose before he hides
const SKILL := {
	&"novice": {react = [0.34, 0.55], notice = 1.5, freeze = 0.35, turn = 3.2, gain = 6.0, flick = 0.22, lag = 0.16, wobble = 1.45, sloppy = 2.4, click = 0.24, hip = 2.8, ears = 0.8, fear = 1.3, pace = 0.66, care = 0.6, nerve = 45.0},
	&"human": {react = [0.25, 0.45], notice = 1.0, freeze = 0.18, turn = 4.6, gain = 8.0, flick = 0.17, lag = 0.13, wobble = 1.2, sloppy = 1.9, click = 0.19, hip = 2.2, ears = 1.0, fear = 1.0, pace = 0.42, care = 1.5, nerve = 32.0},
	&"expert": {react = [0.20, 0.30], notice = 0.75, freeze = 0.04, turn = 7.0, gain = 11.0, flick = 0.06, lag = 0.07, wobble = 0.35, sloppy = 1.15, click = 0.14, hip = 1.8, ears = 1.15, fear = 0.6, pace = 0.60, care = 1.1, nerve = 26.0},
}
var bot: QABot
var skill: Dictionary
var senses: Senses
var hands: Hands
var world: AIMap
var rng := RandomNumberGenerator.new()
var doing := Do.EXPLORE
var time_in := {}                      ## seconds per activity, for the report
var fights := 0
var _think := 0.0
var _until := 0.0
var _pause := 0.0
var _threat := Vector3.INF
var _place := Vector3.INF              ## cover or post
var _zone := -1
var _target := -1                      ## zone he wants to see next
var _door: Door
var _door_was_open := false
var _strafe := 0.0
var _strafe_until := 0.0
var _fighting := false
var _last_fight := -99.0
var _crouch := false
var _lean := 0.0
var _lean_until := 0.0
var _gaze := Vector3.INF
var _gaze_until := 0.0
var _listen := 0.0
var _thrown := {}                      ## contacts for which a device was considered
var _item_known := false
var _ways := PackedVector3Array()
var _searched := {}                    ## furniture already looked at
var _furniture := Vector3.INF
var _desk: Marker3D                    ## the piece he is on his way to, and when he gives it up
var _desk_until := 0.0
var _sweeps := 0
var _pressed_utility := 0.0

func _init(b: QABot, level: StringName, seed_: int) -> void:
	bot = b; skill = SKILL.get(level, SKILL[&"human"]); rng.seed = seed_; senses = Senses.new(b, skill, seed_ + 1); hands = Hands.new(b, skill, seed_ + 2); world = senses.world; _listen = rng.randf_range(10.0, 25.0)

func release() -> void: senses.release(); hands.bot = null; bot = null
func now() -> float: return bot._time
## --human-log: twice a second what he does, knows and sees.
func _tell() -> void:
	var l := bot.legs; var p := bot.player; var foes := senses.visible_foes()
	print("STORY  HUMAN %.1f %s/%s hp %d at %s to %s %s left %.1f%s mag %d%s | sees %s | knows %s" % [now(), NAMES[doing], bot.doing, p.health, bot.feet().snappedf(0.1), l.goal.snappedf(0.1), "there" if l.arrived else "walks", l.remaining,
		" DOOR %s %.2f" % [l.door.name, l.door.openness] if l.door else "", bot.rig.ammo_in_magazine, " reloads" if bot.rig.is_reloading() else "", foes.map(func(f: Enemy) -> String: return "%s %.0fm %s%s" % [f.name, f.global_position.distance_to(bot.feet()), f.state, " AIMS" if f.gun.at_player and f.senses.visible else ""]),
		senses.contacts.keys().filter(func(f: Variant) -> bool: return is_instance_valid(f) and not foes.has(f)).map(func(f: Enemy) -> String: return "%s age %.1f" % [f.name, now() - senses.contacts[f].time])])
func pause(lo: float, hi: float) -> float: return rng.randf_range(lo, hi) * float(skill.care)

func poll(delta: float) -> void:
	senses.tick(delta); hands.stress = senses.stress; _think -= delta; _pause -= delta; _listen -= delta; _pressed_utility -= delta; time_in[NAMES[doing]] = float(time_in.get(NAMES[doing], 0.0)) + delta
	if _think <= 0.0: _think = 0.2; _decide()
	if QA.args.has("human-log") and fmod(now(), 0.5) < delta: _tell()
	if _fight(delta): return
	var close := senses.nearest_worry(5.0)
	if close and now() - close.time < 1.2 and now() - close.seen > 0.8 and (bot.legs.door == null or doing != Do.EXPLORE): hands.look_at(_corner_towards(close.pos), delta, 1.15); bot.cmd.aim = true; return
	if bot._shield_eyes(delta): return
	hands.maintain(delta)
	match doing:
		Do.COVER: _in_cover(delta)
		Do.WAIT: _wait(delta)
		Do.POST: _at_post(delta)
		_: _advance(delta)
	if now() < _lean_until: bot.cmd.lean = _lean

# ---------------------------------------------------------------- deciding, five times a second
func _decide() -> void:
	var t := now(); var seen := senses.visible_foes(); var p := bot.player
	if not seen.is_empty():
		if not _fighting: _fighting = true; fights += 1; bot.doing = "fight"
		_last_fight = t; _threat = (senses.contacts[seen[0]] as Contact).pos
		var trouble: bool = senses.hurt > float(skill.nerve) or (p.health < 40.0 and senses.stress > 0.2) or bot.rig.is_reloading() or bot.rig.ammo_in_magazine == 0 or (seen.size() > 1 and rng.randf() < 0.12 * float(skill.care))
		if trouble and doing != Do.COVER: _hide(seen.map(func(f: Enemy) -> Vector3: return f.global_position))
		return
	_fighting = false
	if t - senses.danger_time < 0.7 and (doing != Do.COVER or bot.legs.arrived and senses.hurt > _pain + 4.0): _hide([senses.danger]); return      # also when it comes through the wall he hides behind
	match doing:
		Do.COVER, Do.WAIT:
			if t > _until: _resume()
			return
		Do.EXPLORE:
			if t - _last_fight < 1.0 and _threat != Vector3.INF: _stop_and_hold(3.0, 11.0); return      # he just vanished or fell: stay on the corner and listen
			var c := senses.nearest_worry(11.0)
			if c and t - c.time < 1.0 and c.seen < t - 3.0 and rng.randf() < 0.20: _threat = c.pos; _stop_and_hold(1.5, 5.5); return
	_plan()

func _resume() -> void:
	var p := bot.player; var heals: bool = bot.mission.difficulty.recovery > 0.0 and p.health < 70.0 and p._since_hit < 16.0 and p.health < p._ceiling - 1.0
	if doing == Do.COVER and (heals or bot.rig.is_reloading() or senses.stress > 0.35): _until = now() + 0.8; return
	doing = Do.EXPLORE; _place = Vector3.INF; _target = -1; _plan()

func _stop_and_hold(lo: float, hi: float) -> void: doing = Do.WAIT; _until = now() + pause(lo, hi); _crouch = rng.randf() < 0.35; bot.legs.stop()

var _pain := 0.0                      ## what hurt already when he chose his cover
func _hide(from: Array) -> void:
	_threat = from[0]; _pain = senses.hurt; var c := _cover_from(from)
	if c == Vector3.INF:
		if not _fighting: _stop_and_hold(1.0, 2.5)
		return
	doing = Do.COVER; _place = c; bot.legs.go(c); _until = now() + pause(3.0, 9.0); _crouch = rng.randf() < 0.4

## The nearest place that none of the threats can see.
func _cover_from(threats: Array) -> Vector3:
	var me := bot.feet(); var list: Array = []
	for i in world.cells.size():
		var p := world.cells[i]; var d := p.distance_to(me)
		if d > 7.5 or absf(p.y - me.y) > 1.4: continue
		if threats.any(func(t: Vector3) -> bool: return world.clear(p + Vector3.UP * 1.5, t + Vector3.UP * 1.5)): continue
		if doing == Do.COVER and bot.legs.arrived and d < 1.5: continue      # here he is being hit
		list.append([d + maxf(0.0, 5.0 - p.distance_to(threats[0])) * 0.5 + (2.0 if world.cell_door[i] >= 0 else 0.0), p])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var best := Vector3.INF; var least := 11.0
	for l: Array in list.slice(0, 8):
		var w := _run_length(l[1])
		if w < least: least = w; best = l[1]
	return best

## Length of the way for somebody in a hurry: opening a door means turning the back on them for a second or two.
func _run_length(to: Vector3) -> float:
	var path := NavigationServer3D.map_get_path(bot.nav, bot.feet(), to, true); var d := 0.0
	if path.size() < 2: return INF
	for i in range(1, path.size()):
		d += path[i - 1].distance_to(path[i])
		for n in bot.map.doors:
			var o := n as Door
			if o == null or o.openness > QALegs.PASSABLE: continue
			var c := o.passage_centre()
			if absf(c.y - path[i].y) < 1.2: c.y = path[i].y; d += 6.0 if c.distance_to(Geometry3D.get_closest_point_to_segment(c, path[i - 1], path[i])) < 0.55 else 0.0
	return d

func _plan() -> void:
	var m := bot.mission; var worry := senses.nearest_worry(16.0)
	if worry and _nobody_there(worry): _forget(worry); worry = null
	if _collect(): return
	match m.config.mode if not m.config.training else &"training":
		&"recovery":
			var r := m.mode as ModeRecovery
			if r.taken: doing = Do.EXPLORE; bot.doing = "exit"; bot.legs.go(r.nearest_exit().global_position); return
			_item_known = _item_known or _notices(r.item.global_position, 7.0)
			if _item_known: doing = Do.EXPLORE; bot.doing = "item"; bot.legs.go(r.item.global_position); return
			if (worry == null or worry.pos.distance_to(bot.feet()) > 7.0) and _search_furniture(r.objective().position): return
		&"survival":
			if _survive(m.mode as ModeSurvival, worry): return
	doing = Do.EXPLORE; bot.doing = "hunt"
	if worry and (m.config.mode != &"recovery" or worry.pos.distance_to(bot.feet()) < 7.0): bot.legs.go(worry.pos); _target = -1; return
	if _target < 0 or senses.cleared[_target] or bot.legs.arrived: _target = _next_zone()
	if _target >= 0: bot.legs.go(_corner_of(_target))

## Desks, shelves and beds where something could lie: those of a room that has been looked over, and those of the room the radio named.
func _search_furniture(hint: Variant) -> bool:
	var here := bot.map.room_at(bot.feet() + Vector3.UP); var named: RoomVolume = bot.map.room_at((hint as Vector3) + Vector3.UP) if hint is Vector3 else null; var z := world.zone_at(bot.feet()); var best: Marker3D = null; var least := INF
	for m: Marker3D in bot.map.objective_points:
		if _searched.has(m): continue
		if bot.eye().distance_to(m.global_position) < 3.2 and senses.angle_to(m.global_position) < 24.0 and world.clear(bot.eye(), m.global_position + Vector3.UP * 0.2): _searched[m] = true; continue
		var r := bot.map.room_at(m.global_position + Vector3.UP * 0.5)
		if r == null or r != named and (r != here or z < 0 or not senses.cleared[z]): continue
		var d := bot._walk_length(m.global_position)
		if d < least: least = d; best = m
	if _desk and _searched.has(_desk): _desk = null
	if _desk and now() > _desk_until:
		_searched[_desk] = true; best = null if best == _desk else best
	elif _desk: best = _desk                                        # one after the other, or he would turn back at every door
	if best == null: _furniture = Vector3.INF; _desk = null; return false
	if best != _desk: _desk = best; _desk_until = now() + 40.0 + least * 5.0
	if bot.legs.arrived and bot.doing == "look" and bot.legs.goal.distance_to(best.global_position) < 0.7: _searched[best] = true; return false      # cannot be seen from the floor in front of it
	_furniture = best.global_position; doing = Do.EXPLORE; bot.doing = "look"; bot.legs.go(best.global_position); return true

## The place is in the picture, or he stands on it, and nobody is there.
func _nobody_there(c: Contact) -> bool:
	if now() - c.time < 0.9: return false
	var at := c.pos + Vector3.UP * 1.0; return bot.feet().distance_to(c.pos) < 1.2 or (bot.eye().distance_to(at) < 8.0 and c.error < 1.5 and senses.angle_to(at) < 20.0 and world.clear(bot.eye(), at))
func _forget(c: Contact) -> void:
	for f: Variant in senses.contacts.keys():
		if senses.contacts[f] == c: senses.contacts.erase(f)

func _notices(p: Vector3, reach: float) -> bool: return bot.eye().distance_to(p) < reach and senses.angle_to(p) < 36.0 and world.clear(bot.eye(), p + Vector3.UP * 0.15)

## Supplies he has seen and could use.
func _collect() -> bool:
	if senses.stress > 0.1 or bot.doing in ["item", "exit"]: return false
	for p: Node3D in bot._pickups():
		var kind: String = p.get(&"kind"); var want: bool = kind == "ammo" and bot.rounds.get(1, 99) < 70 or kind == "medical" and bot.player.health < 75.0 or kind == "utility" and bot.rig.utility_count == 0
		if want and (_notices(p.global_position, 8.0) or (bot.doing == "fetch" and bot.legs.goal.distance_to(p.global_position) < 0.7)): doing = Do.EXPLORE; bot.doing = "fetch"; bot.legs.go(p.global_position); return true
	return false

func _survive(m: ModeSurvival, worry: Contact) -> bool:
	if m.leaving: doing = Do.EXPLORE; bot.doing = "exit"; bot.legs.go(bot.mission.nearest_exit().global_position); return true
	if m.resting:
		var p: Variant = m.objective().position
		if p is Vector3 and not bot._pickups().is_empty(): doing = Do.EXPLORE; bot.doing = "supply"; bot.legs.go(p); _place = Vector3.INF; return true
	if worry and now() - _until > 30.0 and not m.resting: doing = Do.EXPLORE; bot.doing = "hunt"; bot.legs.go(worry.pos); return true      # nobody comes: go and look
	if _place == Vector3.INF or bot._walk_length(_place) > 25.0: _place = _choose_post(); _until = now()
	doing = Do.POST; bot.doing = "hold"; bot.legs.go(_place); return true

## Doors and open passages between rooms: the places through which somebody can come.
func _openings() -> PackedVector3Array:
	if not _ways.is_empty(): return _ways
	for p in world.door_pos: _ways.append(p + Vector3.UP * 1.35)
	for a in world.zone_links.size():
		for i in world.zone_links[a].size():
			var c := world.zone_links[a][i]
			if c > a and world.zone_link_door[a][i] < 0 and world.zone_room[a] != world.zone_room[c]: _ways.append((world.zone_pos[a] + world.zone_pos[c]) * 0.5 + Vector3.UP * 1.35)
	return _ways

## Where a sensible person waits: one or two ways in, both in view, and far enough away that whoever comes has to cross open floor.
func _choose_post() -> Vector3:
	var best := bot.feet(); var least := INF; var spots: Array[Vector3] = []
	for c in bot.map.cover_points: spots.append(world.snap(c.global_position))
	for z in world.zone_pos.size():
		if world.zone_room[z] >= 0 and not bot.map.rooms[world.zone_room[z]].exterior: spots.append_array(Array(world.zone_samples[z]))
	for p in spots:
		if p.distance_to(bot.feet()) > 20.0 or p.distance_to(bot.feet()) < 0.5 and least < INF: continue
		var seen := 0; var cost := 0.0; var eye := p + Vector3.UP * 1.5
		for w in _openings():
			var d := eye.distance_to(w)
			if d > 13.0 or absf(w.y - eye.y) > 2.0 or not world.clear(eye, w, Layers.WORLD): continue
			seen += 1; cost += maxf(4.5 - d, 0.0) * 2.2 + maxf(d - 9.0, 0.0) * 0.6
		cost += 7.0 if seen == 0 else (seen - 1) * 3.0
		if cost + p.distance_to(bot.feet()) * 0.2 >= least: continue
		var walk := bot._walk_length(p)
		if walk > 24.0: continue
		cost += walk * 0.2
		if cost < least: least = cost; best = p
	return best

## The nearest part of the building not looked over yet; inside first, the rest of this room before the next one.
func _next_zone() -> int:
	var from := world.zone_at(bot.feet()); var best := -1; var least := INF
	if from < 0: return -1
	var dist := {from: 0.0}; var open := [from]; var room := world.zone_room[from]
	while not open.is_empty():
		var at := 0
		for i in open.size():
			if dist[open[i]] < dist[open[at]]: at = i
		var z: int = open.pop_at(at); var d: float = dist[z]
		if d > least: break
		if not senses.cleared[z] and z != from or not senses.cleared[from] and z == from:
			var r := world.zone_room[z]; var outside := r < 0 or bot.map.rooms[r].exterior
			var cost: float = (d if r != room else d * 0.5) + (22.0 if outside else 0.0) + rng.randf() * 1.5
			if cost < least: least = cost; best = z
		for n in world.zone_links[z]:
			var e: float = d + world.zone_pos[z].distance_to(world.zone_pos[n])
			if e < float(dist.get(n, INF)):
				if not dist.has(n): open.append(n)
				dist[n] = e
	if best < 0: senses.forget_rooms(); _sweeps += 1
	return best
func _corner_of(z: int) -> Vector3:
	for k in world.zone_samples[z].size():
		if not senses.looked.has(Vector2i(z, k)): return world.zone_samples[z][k]
	return world.zone_pos[z]

# ---------------------------------------------------------------- acting
func _fight(delta: float) -> bool:
	var best: Enemy = null; var cost := INF
	for f: Enemy in senses.visible_foes():
		var c := bot.eye().distance_to(f.global_position) + senses.angle_to(f.global_position + Vector3.UP * 1.2) * 0.15
		if c < cost: cost = c; best = f
	if best == null: return false
	var c: Contact = senses.contacts[best]; var part: int = c.part.part; var point: Vector3 = bot._body_points(best)[part]; var gap := bot.feet().distance_to(best.global_position)
	hands.engage(point, c.part.radius, now() - c.ready, delta); bot._last_foe = best; bot._last_seen = now()
	if now() < c.ready: return true                                # it has not sunk in yet: stands there
	bot._jam = bot._jam + delta if bot.rig.muzzle_blocked() > 0.4 else maxf(bot._jam - delta * 2.0, 0.0)
	if doing == Do.COVER and not bot.legs.arrived:
		bot.legs.walk(1, delta)
		return true
	if bot._jam > 0.15: bot.cmd.move = Vector2(0.4 * signf(sin(now() * 1.7)), -0.9); return true
	if gap < 1.6: bot.cmd.move = Vector2(0, -0.8); return true
	if now() > _strafe_until: _strafe_until = now() + rng.randf_range(0.5, 1.2); _strafe = [0.0, 0.0, 0.0, 1.0, -1.0][rng.randi() % 5]; _crouch = gap > 6.0 and rng.randf() < 0.3
	bot.cmd.move = Vector2(_strafe * 0.7, 0.0); bot.cmd.crouch = _crouch
	return true

## Slow, with eyes on every corner that has not been looked at.
func _advance(delta: float) -> void:
	if _take(delta): return
	var worry := senses.nearest_worry(12.0); var z := world.zone_at(bot.feet())
	if senses.fresh_corners > 0:                                    # takes in what he sees before the next step
		if bot.doing != "exit": _pause = maxf(_pause, pause(0.3, 1.1))
		senses.fresh_corners = 0
	if z != _zone:                                                  # a new part of the building opens up
		if z >= 0 and _zone >= 0 and not senses.cleared[z] and world.zone_room[z] != world.zone_room[_zone]: _pause = pause(0.8, 2.4)
		_zone = z
	if _door:
		if not _door_was_open and _door.openness > 0.6: _door_was_open = true; _pause = pause(0.9, 2.5)
		if bot.feet().distance_to(_door.global_position) > 2.8: _door = null
	if bot.legs.door and bot.legs.door != _door: _door = bot.legs.door; _door_was_open = false; _pause = pause(1.2, 3.6)      # listens first
	if _listen <= 0.0 and bot.doing != "exit": _listen = rng.randf_range(12.0, 30.0); _pause = pause(1.2, 4.0)
	var hold := _pause > 0.0 and (_door == null or _door_was_open or bot.feet().distance_to(_door.global_position) < 1.8)
	var eyes := false; bot.cmd.crouch = worry != null and _crouch
	if not hold:
		eyes = bot.legs.walk(1, delta); var known := z >= 0 and senses.cleared[z] == 1; var hurry := bot.doing == "exit" or bot.doing == "supply" or (known and worry == null and bot.legs.remaining > 5.0)
		if bot.legs._escape <= 0.0: bot.cmd.move *= 0.95 if hurry else (float(skill.pace) if worry == null else float(skill.pace) * 0.72)
		bot.cmd.sprint = bot.doing == "supply" and bot.legs.remaining > 8.0 and bot.cmd.move.y > 0.7
		if known and worry == null and bot.doing in ["hunt", "look"] and bot.legs.remaining > 14.0: bot.cmd.sprint = bot.cmd.move.y > 0.7
	if eyes: return
	if worry and _device(worry, delta): return
	_look(worry, delta)

func _look(worry: Contact, delta: float) -> void:
	if now() > _gaze_until:
		_gaze_until = now() + rng.randf_range(0.35, 0.8); _gaze = senses.open_corner()
		if worry and rng.randf() < 0.7: _gaze = _corner_towards(worry.pos)
		_consider_lean(worry)
	if bot.doing == "look" and worry == null and _furniture != Vector3.INF and bot.eye().distance_to(_furniture) < 3.6: _gaze = _furniture; _gaze_until = now() + 0.3
	var ahead: Vector3 = _door.passage_centre() + Vector3.UP * 1.35 if _door and not _door_was_open else bot.legs.outlook(3.5)
	if _gaze != Vector3.INF and _pause <= 0.0 and senses.angle_to(_gaze) > 75.0 and worry == null: _gaze = Vector3.INF       # nobody walks looking backwards for long
	hands.look_at(_gaze if _gaze != Vector3.INF else ahead, delta, 0.6 if worry == null else 0.8); bot.cmd.aim = worry != null and worry.pos.distance_to(bot.feet()) < 9.0
	if bot.cmd.move.length() > 0.1 and bot.cmd.move.y < 0.2: bot.cmd.move *= 0.75

func _wait(delta: float) -> void: _watch(delta); bot.cmd.crouch = _crouch
func _in_cover(delta: float) -> void:
	if not bot.legs.arrived and bot.legs.goal != Vector3.INF:
		var eyes := bot.legs.walk(1, delta)
		if bot.legs.remaining > 3.0 and not eyes: hands.look_at(bot.legs.outlook(2.5), delta, 1.1); bot.cmd.sprint = bot.cmd.move.y > 0.7; return
		if eyes: return
	else: bot.cmd.crouch = _crouch
	_watch(delta)
func _at_post(delta: float) -> void:
	if _take(delta): return
	if not bot.legs.arrived and bot.legs.walk(1, delta): return
	var worry := senses.nearest_worry(18.0); bot.cmd.crouch = bot.legs.arrived and _crouch
	if worry: _threat = worry.pos; _watch(delta); return
	if now() > _gaze_until:                                         # one entrance after the other
		_gaze_until = now() + rng.randf_range(1.2, 3.2); _crouch = rng.randf() < 0.5; var from := bot.eye()
		var ways := Array(_openings()).filter(func(w: Vector3) -> bool: return from.distance_to(w) < 14.0 and absf(w.y - from.y) < 2.0 and world.clear(from, w, Layers.WORLD))
		if not ways.is_empty(): _gaze = ways[rng.randi() % ways.size()]
		elif bot.legs.arrived: _gaze = _corner_towards(world.zone_pos[world.zone_links[world.zone_at(bot.feet())][0]]) if world.zone_at(bot.feet()) >= 0 and not world.zone_links[world.zone_at(bot.feet())].is_empty() else Vector3.INF
	hands.look_at(_gaze if _gaze != Vector3.INF and bot.legs.arrived else bot.legs.outlook(3.5), delta, 0.6)

## Weapon on the corner where the other must appear.
func _watch(delta: float) -> void:
	var worry := senses.nearest_worry(18.0)
	if worry: _threat = worry.pos
	if _threat == Vector3.INF: return
	if now() > _gaze_until or _gaze == Vector3.INF: _gaze_until = now() + rng.randf_range(0.5, 1.3); _gaze = _corner_towards(_threat) + Vector3(rng.randfn(), rng.randfn() * 0.3, rng.randfn()) * 0.25; _consider_lean(worry)
	hands.look_at(_gaze, delta, 0.8); bot.cmd.aim = _threat.distance_to(bot.feet()) < 14.0
	if worry: _device(worry, delta)

func _corner_towards(to: Vector3) -> Vector3:
	var from := bot.eye(); var last := to
	if world.clear(from, to + Vector3.UP * 1.3): return to + Vector3.UP * 1.3
	var p := NavigationServer3D.map_get_path(bot.nav, bot.feet(), to, true)
	for i in range(1, p.size()):
		if not world.clear(from, p[i] + Vector3.UP * 1.3): break
		last = p[i]
	return (last if last.distance_to(bot.feet()) > 1.2 else to) + Vector3.UP * 1.3

func _consider_lean(worry: Contact) -> void:
	if worry == null or now() < _lean_until + 1.5 or rng.randf() < 0.4: return
	var side := bot.player.aim_direction().cross(Vector3.UP).normalized() * 0.38; var from := bot.eye(); var at := worry.pos + Vector3.UP * 1.3
	if world.clear(from, at): return
	for s: float in [1.0, -1.0]:
		if world.clear(from, from + side * s) and world.clear(from + side * s, at): _lean = s; _lean_until = now() + rng.randf_range(0.8, 1.8); return

## A flash or a decoy round the corner, sometimes, when somebody is surely there.
func _device(c: Contact, delta: float) -> bool:
	if _pressed_utility > 0.0: return true
	if _thrown.has(c) or bot.rig.utility_count <= 0 or now() - c.time > 6.0 or c.visible: return false
	var way := bot._walk_length(c.pos)
	if way < 4.5 or way > 11.0: return false
	if rng.randf() < 0.55: _thrown[c] = true; return false
	var at := _corner_towards(c.pos); hands.look_at(at, delta, 0.9)
	if hands.error_deg > 9.0: return true
	_thrown[c] = true; bot.cmd.utility = true; _pressed_utility = 0.9
	if bot.rig.utility_id == &"flash": bot._duck = 2.7; bot._duck_from = c.pos
	return true

## Hands on something within reach.
func _take(delta: float) -> bool:
	var thing := bot._reachable()
	if thing == Vector3.INF: return false
	if Vector2(thing.x - bot.feet().x, thing.z - bot.feet().z).length() > 0.95: bot.legs.walk(1, delta); bot.cmd.move *= 0.7
	hands.look_at(thing, delta)
	if hands.error_deg < 5.0 and is_instance_valid(bot.focus):
		bot.cmd.interact_held = true
		if bot._press <= 0.0: bot._press = 1.0 + bot.focus.hold_seconds; bot.cmd.interact_pressed = true
	return true

func statistics() -> Dictionary:
	var t := {}
	for k: String in time_in: t[k] = roundi(time_in[k])
	return {seconds = t, fights = fights, rooms_seen = senses.cleared.count(1), sweeps = _sweeps}
