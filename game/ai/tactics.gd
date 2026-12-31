class_name Tactics
extends RefCounted
## Finds places to be: cover with a way to shoot from it, a safe spot to recover, an angle to hold, a corner to wait in, a flank,
## the next zone to search. Work is spread over several thinking slices; a few candidates are judged per slice.
## Every judgement uses the believed position of the intruder, never the real one.
enum Peek { NONE, OVER, SIDE, KNEEL }      ## stand up to shoot, step out to shoot, kneel behind something low
const PER_SLICE := 5
const STAIRS_COST := 5.0               ## metres of way per metre of height
var e: Enemy
var world: AIMap
var kind: StringName = &""                 ## search in progress: cover, refuge, hold, ambush, flank
var entry := Vector3.ZERO                  ## ambush: the opening he would come through, at chest height
var done := true
var found := false
var place := Vector3.ZERO
var peek := Peek.NONE
var peek_offset := Vector3.ZERO            ## sideways step that opens the line for Peek.SIDE
var cover_index := -1
var _score := -1e6
var _threat := Vector3.ZERO
var _beyond := Vector3.ZERO                ## where he stands before he steps through `entry`
var _index := 0
var _cells := PackedInt32Array()           ## places already judged
var _centre := Vector3.ZERO
var _radius := 0.0
var _draws := 0
var _tried := 0
var _limit := 0

func _init(owner: Enemy, w: AIMap) -> void:
	e = owner; world = w

func begin(what: StringName, threat: Vector3, radius := 11.0) -> void:
	release_cover(); kind = what; done = false; found = false; _score = -1e6; _threat = threat; _index = 0; _tried = 0; peek = Peek.NONE; place = e.global_position
	_limit = world.cover_pos.size() if what != &"hold" else 0; _cells.clear()
	if what == &"ambush":
		entry = likely_entry(threat); _beyond = world.trace_before + Vector3.UP * 1.5 if world.trace_turns > 0 else entry
		# one opening further out, when it can be watched from here: across a hall, or down from a gallery
		if world.trace_turns > 1 and world.trace_first != Vector3.INF and world.trace_first.distance_to(e.global_position) < 13.0 and e.rng.randf() < 0.25 + e.difficulty.decision_quality * 0.35: entry = world.trace_first + Vector3.UP * 1.4; _beyond = world.trace_first_before + Vector3.UP * 1.5
	_centre = e.global_position if what != &"flank" else threat; _radius = radius; _draws = 26

## Judges a few candidates. Returns true when the search is over; `found` tells the result.
func step() -> bool:
	if done: return true
	var n := PER_SLICE
	while n > 0:
		if _index < _limit:
			var i := _index; _index += 1
			if world.cover_pos[i].distance_squared_to(e.global_position) > 150.0 or (world.cover_user[i] != null and world.cover_user[i] != e): continue
			var to := (_threat if kind != &"ambush" else entry) - world.cover_pos[i]; to.y = 0.0
			if world.cover_dir[i].dot(to.normalized()) < 0.45: continue
			_judge(world.cover_pos[i], i); n -= 1
		elif _draws > 0:
			_draws -= 1; n -= 1; var c := world.cell_at(world.snap(_centre + Vector3(e.rng.randf_range(-1, 1), 0, e.rng.randf_range(-1, 1)) * _radius))
			if c >= 0 and not _cells.has(c): _cells.append(c); _judge(world.cells[c], -1)
		else:
			done = true
			if cover_index >= 0: world.cover_user[cover_index] = e
			break
	return done

func _judge(p: Vector3, index: int) -> void:
	_tried += 1
	if kind == &"ambush": _judge_ambush(p, index); return
	var to := _threat - p; to.y = 0.0; var dist := to.length()
	if dist < 2.2: return
	for d in world.door_pos:                                       # never take position inside a doorway
		if d.distance_squared_to(p) < 0.7: return
	var travel := p.distance_to(e.global_position); var s := -travel * 0.055
	for o in e.dir.enemies:
		if o == e or not o.alive: continue
		if o.global_position.distance_squared_to(p) < 3.2 or (o.nav.moving() and o.nav.goal.distance_squared_to(p) < 2.6): return
	var aim := _threat + Vector3.UP * 1.45; var stand := world.clear(p + Vector3.UP * 1.62, aim); var found_peek := Peek.NONE; var off := Vector3.ZERO
	match kind:
		&"cover", &"refuge":
			var low := world.clear(p + Vector3.UP * 1.02, aim) or not _solid_towards(p, to / dist, 1.02)
			var knee := low and stand and kind == &"cover" and not world.clear(p + Vector3.UP * 0.72, aim) and _solid_towards(p, to / dist, 0.72)
			if low and stand and not knee: return                      # open to the threat
			if kind == &"refuge":
				if stand: return
				s += minf(dist, 16.0) * 0.07 + (0.3 if world.zone_room[world.zone_at(p)] != world.zone_room[world.zone_at(_threat)] else 0.0) - travel * 0.02
			else:
				if knee: found_peek = Peek.KNEEL; s += 0.45
				elif stand: found_peek = Peek.OVER; s += 0.75
				else:
					var side := Vector3(-to.z, 0, to.x) / dist
					for k: float in [0.3, -0.3]:                    # nobody stops on the centimetre: the shadow of the corner must be wide enough
						if world.clear(p + side * k + Vector3.UP * 1.55, aim): s -= 0.4
					for k: float in [0.75, -0.75, 1.05, -1.05]:
						if world.walkable(p + side * k) and world.clear(p + side * k + Vector3.UP * 1.55, aim): found_peek = Peek.SIDE; off = side * k; break
					s += 0.7 if found_peek == Peek.SIDE else 0.15
				s -= absf(dist - e.gun.best_range()) * 0.035
			if index >= 0: s += 0.18
			if _threat.distance_to(e.global_position) > dist + 2.0: s -= 0.25 * (1.0 - e.who.aggression)     # not towards him, unless bold
		&"hold":
			if not stand: return
			s += 0.5 - absf(dist - clampf(e.gun.best_range(), 4.0, 11.0)) * 0.05 + (0.25 if _near_wall(p) else 0.0)
		&"flank":
			if not stand or dist > 13.0: return
			var now_dir := e.global_position - _threat; now_dir.y = 0.0
			var turn := absf(rad_to_deg(now_dir.angle_to(-to)))
			if turn < 40.0: return
			s = minf(turn, 120.0) * 0.01 - travel * 0.02 - absf(dist - 6.0) * 0.04
	s += e.rng.randf_range(-1.0, 1.0) * (1.0 - e.difficulty.decision_quality) * 0.35       # poor judges pick poor places
	if s > _score: _score = s; found = true; place = p; peek = found_peek; peek_offset = off; cover_index = index

## A place that sees the opening but cannot be seen before he stands in it: beside the axis of the door, behind something, in the dark.
func _judge_ambush(p: Vector3, index: int) -> void:
	var to := entry - p; var dist := Vector2(to.x, to.z).length()
	var above := p.y - entry.y + 1.4                              # height over the floor of the opening
	if dist < 2.4 or dist > 13.0 or above < -1.2 or above > 4.2: return
	for d in world.door_pos:
		if d.distance_squared_to(p) < 1.6: return
	for o in e.dir.enemies:
		if o != e and o.alive and (o.global_position.distance_squared_to(p) < 4.5 or (o.nav.moving() and o.nav.goal.distance_squared_to(p) < 4.5)): return
	var out := _beyond - entry; out.y = 0.0
	if out.length() > 0.5 and out.normalized().dot(-to.normalized()) > 0.35: return                      # that would be on his side
	if not world.clear(p + Vector3.UP * 1.55, entry): return
	var s := 0.6 - absf(dist - 5.0) * 0.055 - p.distance_to(e.global_position) * 0.04; var knee := not world.clear(p + Vector3.UP * 0.7, entry) and world.clear(p + Vector3.UP * 1.1, entry)
	if out.length() > 0.5: s += 0.45 if not world.clear(p + Vector3.UP * 1.4, _beyond) else -0.35
	if knee: s += 0.25
	elif _near_wall(p): s += 0.15
	if above > 1.8: s += 0.35                                       # nobody looks up first
	s += (0.5 - world.map.light_level(p + Vector3.UP)) * 0.3 + e.rng.randf_range(-1.0, 1.0) * (1.0 - e.difficulty.decision_quality) * 0.4
	if s > _score: _score = s; found = true; place = p; peek = Peek.KNEEL if knee else Peek.NONE; peek_offset = Vector3.ZERO; cover_index = index

func _solid_towards(p: Vector3, n: Vector3, height: float) -> bool:
	return not world.clear(p + Vector3.UP * height, p + Vector3.UP * height + n * 2.0, Layers.WORLD | Layers.PROP | Layers.DOOR)

func _near_wall(p: Vector3) -> bool:
	for k in 4:
		var a := k * PI * 0.5
		if not world.clear(p + Vector3.UP * 1.2, p + Vector3(cos(a), 0, sin(a)) * 0.9 + Vector3.UP * 1.2, Layers.WORLD): return true
	return false

func release_cover() -> void:
	if cover_index >= 0 and world.cover_user[cover_index] == e: world.cover_user[cover_index] = null
	cover_index = -1

## Zones on the straight way to the threat: a flanking route shuns them.
func direct_zones(threat: Vector3) -> PackedInt32Array:
	var out := PackedInt32Array(); var a := world.cell_at(e.global_position); var b := world.cell_at(threat)
	if a < 0 or b < 0: return out
	var mine := world.cell_zone[a]; var his := world.cell_zone[b]
	for id in world.astar.get_id_path(a, b):
		var z := world.cell_zone[id]
		if z != mine and z != his and not out.has(z): out.append(z)
	return out

## The next zone to look into: likely, near, not checked a moment ago, not somebody else's job.
func next_search_zone(now: float) -> int:
	var best := -1; var second := -1; var bs := 0.0; var ss := 0.0; var m := e.mind
	for z in world.zone_pos.size():
		var p := m.zone_p[z]
		if p < 0.002: continue
		# a room upstairs is close as the crow flies and far on foot: without this they ran up and down the stairs instead of searching a floor
		var far := world.zone_pos[z].distance_to(e.global_position) + absf(world.zone_pos[z].y - e.global_position.y) * STAIRS_COST
		var s := p / (1.0 + far * (0.10 - e.who.commitment * 0.05))
		if e.dir.squad.claimed_by_other(e, z): s *= 0.15
		if now - m.zone_checked[z] < 14.0: s *= 0.25
		if s > bs: second = best; ss = bs; best = z; bs = s
		elif s > ss: second = z; ss = s
	# a wrong guess is human: poor judgement sometimes prefers the second-best idea
	if second >= 0 and e.rng.randf() < (1.0 - e.difficulty.decision_quality) * 0.35 + e.who.chaos * 0.2: return second
	return best

## A point worth looking at from here: an unchecked corner of this zone, or an opening somebody could come through.
func interesting_point(rng: RandomNumberGenerator) -> Vector3:
	var z := world.zone_at(e.global_position)
	if z < 0: return e.global_position - e.global_basis.z * 3.0
	var samples := world.zone_samples[z]; var links := world.zone_links[z]
	if links.size() > 0 and rng.randf() < 0.55:
		var i := rng.randi() % links.size(); var d := world.zone_link_door[z][i]
		return (world.door_pos[d] if d >= 0 else world.zone_pos[links[i]]) + Vector3.UP * 1.45
	return samples[rng.randi() % samples.size()] + Vector3.UP * rng.randf_range(0.6, 1.5)

## The opening through which somebody at `threat` would probably come.
func likely_entry(threat: Vector3) -> Vector3:
	if world.trace(threat, e.global_position) and world.trace_turns > 0: return world.trace_portal + Vector3.UP * 1.4
	return threat + Vector3.UP * 1.4
