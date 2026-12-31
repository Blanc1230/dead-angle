class_name HuntBehaviour
extends RefCounted
## Something is wrong, but nobody is in view: wondering, going to look, waiting in a corner, searching the building. After a real alarm
## only a few go; the others choose a place that sees the way in and keep quiet there.
var e: Enemy
var b: EnemyBrain
var focus := Vector3.ZERO                  ## the spot everything is about right now
var strength := 0.0                        ## how sure he is that it was something
var zone := -1                             ## zone being searched
var ordered := false                       ## sent by a survival wave: hunts, never goes home
var checked := 0
var started := 0.0                         ## when the search began
var last_kind: StringName = &""           ## what kind of sound brought him here
var leader: Enemy = null                   ## he walks behind this companion and covers the other side
var _fooled_at := Vector3.INF
var _phase := 0
var _until := 0.0
var _looks := 0
var _spoke := false
var _glance := 0.0
var _extra := 0
var _scan := 0
var _side_look := Vector3.INF
var _stay_put := false                     ## the decision to wait has been made
var _moves := 0                            ## rooms he has changed since the alarm

func _init(owner: Enemy, brain: EnemyBrain) -> void: e = owner; b = brain

## Stands in front of the thing that makes the noise. It will not work twice.
func see_through(where: Vector3) -> void:
	_fooled_at = where; last_kind = &""; strength = 0.0; e.act(&"startled"); e.dir.squad.say(e, &"decoy", true); e.nav.stop(); e.look_to = where; b.log_line = "a decoy"
	if e.mind.known: search()
	else: b.set_state(&"suspicious"); _phase = 1; _spoke = true; _until = _pause(1.5, 3.5)

func fooled_by(where: Vector3) -> bool: return _fooled_at != Vector3.INF and _fooled_at.distance_to(where) < 5.0

func _pause(lo: float, hi: float) -> float: return e.now() + e.rng.randf_range(lo, hi) * (0.55 + e.who.caution * 0.9)

# ---------------------------------------------------------------- entries
## Stops, looks, thinks.
func suspect(where: Vector3, how: float) -> void:
	focus = where; strength = maxf(how, strength * 0.7 if e.state == &"suspicious" else 0.0); _spoke = false
	b.set_state(&"suspicious"); e.nav.stop(); e.look_to = where + Vector3.UP * 1.35; _phase = 0; _until = _pause(0.9, 2.3)
	if e.stance != &"sit" or how > 0.5 or absf(e.bearing(where)) > 1.0: e.set_stance(&"stand")
	if how > 0.7 or e.who.trigger > 0.5: e.gun.hold(where + Vector3.UP * 1.25)
	b.log_line = "suspicious %.2f" % strength

func investigate(where: Vector3, how: float) -> void:
	if b.alarmed > 0.0 and not ordered: e.dir.squad.sent(e)
	focus = where; strength = how; b.set_state(&"investigating"); e.set_stance(&"stand"); e.look_to = Vector3.INF; _phase = 0; _extra = 1 + int(how > 0.6) + int(e.rng.randf() < e.difficulty.investigation)
	if not e.nav.go(_beside(where), lerpf(1.35, 0.8, e.who.caution) + e.who.aggression * 0.35, true): _phase = 1; _begin_looking()
	_until = e.now() + 40.0; b.log_line = "going to look"
	if not _spoke: _spoke = true; e.dir.squad.say(e, &"investigate")

## New information while already on the way.
func refocus(where: Vector3, how: float) -> void:
	if e.state == &"alert" and not ordered:                    # he sits well: turns to the noise and lets the other come
		focus = where; strength = maxf(strength, how); _until = maxf(_until, _pause(4.0, 10.0))
		if _phase == 2: e.gun.hold(e.tac.likely_entry(where)); _glance = _pause(2.0, 4.0)
		if _phase != 2 or how < 0.55 or e.rng.randf() > e.who.aggression * 0.5 + e.who.curiosity * 0.2 or not e.dir.squad.may_hunt(e): return
	if e.state == &"searching" and how < 0.5 and e.rng.randf() < e.who.commitment: return      # clings to his own idea
	e.look_to = where + Vector3.UP * 1.3; investigate(where, maxf(how, strength))
	if e.who.trigger > 0.25 and _fire_at_noise(how): return

## Shots, a dead companion: danger is certain, the place is not.
func alarm(where: Vector3, how: float) -> void:
	if b.alarmed > 0.5 and not ordered:                        # the next shot changes the direction, not the plan
		if e.state == &"alert" and _phase >= 1:
			focus = where; b.alarmed = 1.0; _until = maxf(_until, _pause(8.0, 16.0))
			if _phase == 2 and not e.nav.moving(): e.gun.hold(e.tac.likely_entry(where)); _glance = _pause(2.0, 5.0)
			return
		if e.state == &"searching" and e.rng.randf() > e.who.caution * 0.6: b.alarmed = 1.0; return
	focus = where; strength = how; e.mind.known = true; b.alarmed = 1.0; leader = null; _stay_put = false; _moves = 0; b.set_state(&"alert"); e.nav.stop(); e.set_stance(&"stand"); e.look_to = Vector3.INF
	e.gun.hold(where + Vector3.UP * 1.3); _phase = 0; _until = _pause(0.5, 1.6); started = e.now()
	e.dir.squad.inform(e, where, 5.0, 0.35, true)

## Chooses a corner from which the way in can be seen, and waits there.
func lie_in_wait(where: Vector3, delay := 0.0) -> void:
	if e.state != &"alert": started = e.now()
	focus = where; leader = null; b.set_state(&"alert"); e.look_to = Vector3.INF; e.dir.squad.release(e); e.dir.squad.drop_claims(e); _phase = 0 if delay > 0.0 else 1; _until = e.now() + delay; _stay_put = true
	if delay <= 0.0: _pick_corner()

func search(at_once := false, behind: Enemy = null) -> void:
	if not ordered and behind == null and not e.dir.squad.may_hunt(e): lie_in_wait(e.mind.pos if e.mind.confidence > 0.0 else e.tac.interesting_point(e.rng)); return
	if not ordered and behind == null: e.dir.squad.sent(e)
	leader = behind; b.set_state(&"searching"); e.set_stance(&"stand"); e.look_to = Vector3.INF; e.mind.normalise(); zone = -1; checked = 0; started = e.now(); _phase = 0; _until = e.now() if at_once else _pause(0.3, 1.0)
	e.dir.squad.release(e); e.tac.release_cover()
	if behind: return
	if e.rng.randf() < 0.6: e.dir.squad.say(e, &"search")
	if not ordered and e.rng.randf() < 0.25 + e.difficulty.communication * 0.6:
		var o := e.dir.squad.find_partner(e)
		if o: e.dir.squad.say(e, &"pair", true); o.mind.known = true; o.brain.hunt.search(false, e)

# ---------------------------------------------------------------- thinking
func think(t: float, _dt: float) -> void:
	match e.state:
		&"suspicious": _suspicious(t)
		&"investigating": _investigating(t)
		&"alert": _alert(t)
		&"searching": _searching(t)

func _suspicious(t: float) -> void:
	if not _spoke and t - b.since > 0.35: _spoke = true; e.dir.squad.say(e, &"warn" if e.who.trigger > 0.5 and strength > 0.55 else &"suspicious")
	if t < _until: return
	if _phase == 0:
		if _fire_at_noise(strength): return
		var go := clampf(e.difficulty.investigation * 0.5 + e.who.curiosity * 0.45 + strength * 0.5 + b.vigilance * 0.25 - 0.3, 0.05, 0.97)
		if e.rng.randf() < go and _nobody_else_goes():
			if strength > 0.45 and e.rng.randf() < 0.5: e.dir.squad.inform(e, focus, 3.0, 0.3, false)
			investigate(focus, strength)
		else: _phase = 1; _until = _pause(2.0, 4.5); b.log_line = "just listening"
	else:
		e.dir.squad.say(e, &"nothing"); _relax()

## A strange noise is a job for one or two; the others lift their heads and listen.
func _nobody_else_goes() -> bool:
	var going := 0
	for o in e.dir.enemies: going += int(o != e and o.alive and o.state == &"investigating" and o.brain.hunt.focus.distance_squared_to(focus) < 64.0)
	return going < 2

func _investigating(t: float) -> void:
	if _phase == 0:
		_look_while_walking(t, strength > 0.55)
		if e.nav.moving() and t < _until: return
		_phase = 1; _begin_looking(); return
	if t < _until: return
	if _looks > 0: _look_somewhere(); return
	var near := e.tac.next_search_zone(t) if _extra > 0 and strength > 0.4 else -1
	if near >= 0 and e.world.zone_pos[near].distance_to(e.global_position) < 13.0:
		_extra -= 1; focus = e.world.zone_pos[near]; _phase = 0; _until = t + 30.0
		if e.nav.go(focus, lerpf(1.3, 0.85, e.who.caution), true): b.log_line = "one more room"; return
	if e.mind.known and e.mind.confidence > 0.15: search(); return
	e.dir.squad.say(e, &"nothing")
	_relax()

func _alert(t: float) -> void:
	match _phase:
		0:
			if t < _until: return
			if not _stay_put and (strength < 0.5 or ordered or e.who.aggression > 0.75 and e.rng.randf() < 0.4 and _wants_to_go()): search(); return
			_pick_corner()                                      # everybody else listens first; who goes at all goes later
		1:
			if not e.tac.step(): return
			if e.tac.found and e.tac.place.distance_to(e.global_position) > 0.4: e.nav.go(e.tac.place, 1.5 + e.who.aggression * 0.5, false)
			_phase = 2; _glance = t + 1.0; _until = t + e.rng.randf_range(16.0, 44.0) * _patience()
		2:
			if e.nav.moving(): e.gun.hold(e.nav.look_ahead()); return
			if e.tac.found and (e.tac.peek == Tactics.Peek.KNEEL or e.tac.peek == Tactics.Peek.OVER) and e.stance != &"crouch": e.set_stance(&"crouch")
			if t > _glance:
				_glance = _pause(2.0, 6.0); var r := e.rng.randf()
				e.gun.hold(e.tac.entry if e.tac.found and r < 0.6 else (e.tac.likely_entry(focus) if r < 0.85 else e.tac.interesting_point(e.rng)))
			if t < _until: return
			_stay_put = false
			if t - started > 45.0 + e.difficulty.memory_seconds * 2.0 and e.mind.confidence < 0.1 or t - started > 260.0: _give_up()
			elif _wants_to_go(): search()
			elif e.rng.randf() < 0.3 + e.difficulty.decision_quality * 0.3: focus = e.mind.pos if e.mind.confidence > 0.05 else e.tac.interesting_point(e.rng); _pick_corner()      # the same corner twice is a bad idea
			else: _until = t + e.rng.randf_range(12.0, 34.0) * _patience()
		3:
			if e.nav.moving(): e.gun.hold(e.nav.look_ahead()); return
			_phase = 1; e.tac.begin(&"ambush", focus, 6.5); b.log_line = "waiting in a corner"

## Boldness against care, and never everybody at once.
func _wants_to_go() -> bool:
	if ordered: return true
	var go := e.who.aggression * 0.55 + e.who.curiosity * 0.3 + e.rng.randf() * (0.3 + e.who.chaos); var stay := 0.3 + e.who.caution * 0.35 + e.who.cover_need * 0.25
	return go > stay and e.dir.squad.may_hunt(e)
func _patience() -> float: return clampf(0.35 + e.who.caution * 0.8 + e.who.cover_need * 0.35 - e.who.aggression * 0.4, 0.3, 1.5) * (0.7 + e.difficulty.decision_quality * 0.6)
func _pick_corner() -> void:
	_stay_put = true; var z := _other_room()
	if z >= 0 and e.nav.go(e.world.zone_pos[z], 1.7 + e.who.aggression * 0.6, false): _phase = 3; _moves += 1; b.log_line = "falls back to another room"; return
	_phase = 1; e.tac.begin(&"ambush", focus, 8.0); b.log_line = "waiting in a corner"

## Several people in one room are one target. Careful ones leave for a room further from the noise, one per room, and wait there.
func _other_room() -> int:
	if ordered or _moves >= 2 or e.home_stance == &"sit" and b.alarmed <= 0.0: return -1
	var crowd := 0; var me := e.global_position
	for o in e.dir.enemies: crowd += int(o != e and o.alive and o.global_position.distance_squared_to(me) < 42.0)
	if e.rng.randf() > 0.12 + e.who.caution * 0.25 + minf(crowd, 3) * 0.2: return -1
	var w := e.world; var from := w.zone_at(me)
	if from < 0: return -1
	var way := {from: 0.0}; var open := PackedInt32Array([from]); var at := 0; var best := -1; var top := 0.0; var now_far := me.distance_to(focus)
	while at < open.size():                                    # rooms on foot, never past the danger
		var z := open[at]; at += 1; var d: float = way[z]
		if d > 5.0 and w.zone_room[z] != w.zone_room[from] and w.zone_room[z] >= 0 and not w.map.rooms[w.zone_room[z]].exterior and not e.dir.squad.room_taken(e, w.zone_room[z]):
			var s := e.rng.randf() + minf(w.zone_pos[z].distance_to(focus) - now_far, 8.0) * 0.06 - d * 0.02
			if s > top: top = s; best = z
		for n in w.zone_links[z]:
			var l: float = d + w.zone_pos[z].distance_to(w.zone_pos[n])
			if way.has(n) or l > 24.0 or w.zone_pos[n].distance_to(focus) < minf(6.0, now_far): continue
			way[n] = l; open.append(n)
	if best >= 0: e.dir.squad.take_room(e, w.zone_room[best])
	return best

func _searching(t: float) -> void:
	var hurry := ordered and checked == 0
	if leader and _behind_leader(t): return
	if hurry and e.nav.moving() and not e.nav.careful and e.nav.remaining() < 11.0: e.nav.careful = true; e.nav.speed = 1.15 + e.who.aggression * 0.5      # near the place he stops running
	match _phase:
		0:
			if t < _until: return
			if _finished(t): return
			zone = e.tac.next_search_zone(t)
			if zone < 0: e.mind.normalise(); _until = _pause(0.5, 1.5); return
			e.dir.squad.claim_zone(e, zone); focus = e.world.zone_pos[zone] if not hurry else e.mind.pos
			var pace := (1.05 + e.who.aggression * 0.7 - e.who.caution * 0.2) if not hurry else e.rng.randf_range(2.0, 2.6)
			if not e.nav.go(_beside(focus), pace, not hurry): e.mind.rule_out(zone, 0.95, t); e.mind.normalise(); _until = t + 0.3; return
			_phase = 1; _until = t + 45.0; b.log_line = "searching zone %d (%.0f%%)" % [zone, e.mind.zone_p[zone] * 100.0]
		1:
			_look_while_walking(t, true)
			var emptied := e.mind.zone_p[zone] < 0.02 and e.nav.remaining() > 2.5 and not hurry
			if e.nav.moving() and t < _until and not emptied: return
			if emptied: _next(t); return
			_phase = 2; _begin_looking()
		2:
			if t < _until: return
			if _looks > 0: _look_somewhere(); return
			_next(t)

## Second man: two or three steps behind, eyes on the side the first one does not watch. False when he is on his own again.
func _behind_leader(t: float) -> bool:
	if not is_instance_valid(leader) or not leader.alive or leader.state != &"searching": leader = null; _phase = 0; _until = t; return false
	var gap := leader.global_position.distance_to(e.global_position)
	if gap > 3.4 or (e.nav.moving() and gap > 2.2):
		if t > _glance or not e.nav.moving(): _glance = t + 0.7; e.nav.go(e.world.snap(leader.global_position + leader.global_basis.z * 1.8), leader.nav.speed * 1.15 + 0.1, false)
	elif e.nav.moving(): e.nav.stop()
	if t > _until: _until = _pause(0.7, 1.8); _side_look = e.tac.interesting_point(e.rng)
	e.gun.hold(_side_look if _side_look != Vector3.INF else e.nav.look_ahead()); b.log_line = "second man"
	return true

func _next(t: float) -> void:
	checked += 1; e.mind.rule_out(zone, 0.9, t); e.mind.normalise(); e.dir.squad.drop_claims(e); _phase = 0; _until = _pause(0.1, 0.9)

func _finished(t: float) -> bool:
	if ordered: return false
	if t - started < e.difficulty.memory_seconds * 1.5 + 6.0 and e.mind.confidence > 0.06: return false
	_give_up(); return true

func _give_up() -> void: e.dir.squad.say(e, &"giveup"); _relax()

## Back at his post after an alarm: keeps the weapon up and the door in sight for a few minutes.
func guard() -> void:
	started = e.now(); focus = e.tac.interesting_point(e.rng) - Vector3.UP * 1.4; b.set_state(&"alert"); _pick_corner()

func _relax() -> void:
	if ordered: search(); return
	strength = 0.0; e.mind.forget(); e.mind.known = false; b.life.go_home()

func _hunters() -> int:
	var n := 0
	for o in e.dir.enemies: n += int(o.alive and o.brain.hunting())
	return n

## Stops a step short of the exact spot, like a person who expects somebody there.
func _beside(p: Vector3) -> Vector3:
	var back := e.global_position - p; back.y = 0.0
	return e.world.snap(p + back.limit_length(0.9)) if back.length_squared() > 4.0 else p

func _begin_looking() -> void:
	_looks = e.rng.randi_range(2, 3) + int(e.who.caution > 0.6); _until = e.now() + e.rng.randf_range(0.2, 0.6)

func _look_somewhere() -> void:
	_looks -= 1; var p := e.tac.interesting_point(e.rng); e.look_to = p; _until = _pause(0.8, 1.9)
	if e.gun.raised: e.gun.hold(p)
	elif e.rng.randf() < 0.3: e.act(&"search_low" if e.rng.randf() < 0.5 else &"check_corner")

## Eyes and weapon lead round the corner; now and then a quick check to the side.
func _look_while_walking(t: float, armed: bool) -> void:
	if t > _glance:
		if _side_look == Vector3.INF and e.rng.randf() < 0.7: _side_look = e.tac.interesting_point(e.rng); _glance = t + e.rng.randf_range(0.5, 1.1)
		else: _side_look = Vector3.INF; _glance = t + e.rng.randf_range(1.3, 3.2)
	var p := _side_look
	if e.nav.remaining() < 2.4: p = focus + Vector3.UP * 1.1
	elif e.nav.waiting_at_door() or p == Vector3.INF: p = e.nav.look_ahead()
	if armed: e.gun.hold(p)
	else: e.look_to = p

## Frightened people shoot at noises.
func _fire_at_noise(how: float) -> bool:
	if e.rng.randf() > e.who.trigger * 0.45 * how * (0.6 + b.vigilance): return false
	var from := e.global_position + Vector3.UP * 1.4; var to := focus + Vector3.UP * 1.1; var d := from.distance_to(to)
	if d < 2.5 or d > 18.0 or not e.world.clear(from, from.lerp(to, 0.6), Layers.WORLD): return false
	e.gun.suppress(to, e.rng.randi_range(2, 6)); e.nav.stop(); _phase = 0; _until = _pause(1.2, 2.2); b.log_line = "fires at a noise"
	if e.state != &"suspicious": b.set_state(&"suspicious")
	return true

## Rules out what can be seen: two spots of this or a neighbouring zone per slice.
func scan(t: float) -> void:
	var z := e.world.zone_at(e.global_position)
	if z < 0: return
	var links := e.world.zone_links[z]
	for i in 2:
		_scan += 1; var pick := _scan % (links.size() + 1); var q := z if pick == links.size() else links[pick]; var s := e.world.zone_samples[q]
		if e.mind.zone_p[q] < 0.01: continue
		if e.senses.can_see(s[(_scan / (links.size() + 1)) % s.size()] + Vector3.UP * 0.9, 45.0, 13.0): e.mind.rule_out(q, 0.75 / s.size(), t)
