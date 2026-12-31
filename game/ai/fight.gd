class_name FightBehaviour
extends RefCounted
## Contact. Every couple of seconds the options are scored for this person and this situation and one is carried out
## until it is finished or something changes: stay, cover, push, flank, hold, suppress, retreat, search.
enum Do { STAY, COVER, PUSH, FLANK, HOLD, SUPPRESS, RETREAT, SEARCH }
const NAMES: Array[String] = ["stay", "cover", "push", "flank", "hold", "suppress", "retreat", "search"]
var e: Enemy
var b: EnemyBrain
var doing := Do.STAY
var ready_at := 0.0                        ## reaction time ends here; no shot before
var lost_at := -1.0                        ## when sight was lost, -1 while in view
var scores := PackedFloat32Array()
var in_cover := false
var _until := 0.0                          ## commitment to the current option
var _phase := 0
var _phase_until := 0.0
var _exposed := false                      ## out of cover and shooting
var _inform_at := -1.0
var _step_at := 0.0
var _retreats := 0                         ## running away a second time is less tempting

func _init(owner: Enemy, brain: EnemyBrain) -> void:
	e = owner; b = brain; scores.resize(NAMES.size())

# ---------------------------------------------------------------- entries
func contact() -> void:
	var t := e.now(); ready_at = t; lost_at = -1.0; _enter(&"engaging"); e.dir.squad.say(e, &"contact", true); _inform_at = t + e.rng.randf_range(0.5, 1.3)
	if e.rng.randf() < (1.0 - e.who.nerve) * 0.3: ready_at = t + e.rng.randf_range(0.25, 0.9)      # freezes for a moment
	doing = Do.STAY; _until = t + e.rng.randf_range(0.5, 1.6); in_cover = false

func under_fire() -> void:
	var t := e.now(); ready_at = t + e.reaction(0.5); lost_at = t if not e.senses.visible else -1.0; e.mind.known = true; _enter(&"engaging")
	e.gun.hold(e.mind.pos + Vector3.UP * 1.3); in_cover = false; _until = t; _inform_at = t + e.rng.randf_range(0.6, 1.5)

## Somebody beside him was shot: down and away first, thinking later.
func scatter() -> void:
	var t := e.now(); e.mind.known = true; ready_at = t + e.reaction(0.5); lost_at = t; in_cover = false; _enter(&"taking_cover"); e.set_stance(&"crouch"); _inform_at = t + e.rng.randf_range(0.8, 2.0)
	e.gun.hold(e.mind.pos + Vector3.UP * 1.3); _start(Do.COVER if e.rng.randf() < 0.55 + e.who.cover_need * 0.4 else Do.RETREAT, t)

## A companion called. Comes to help, each in his own way.
func support(where: Vector3) -> void:
	var t := e.now(); e.mind.known = true; ready_at = t; lost_at = t; in_cover = false; focus_on(where)
	var help := e.who.aggression * 0.45 + e.who.curiosity * 0.25 + e.difficulty.communication * 0.3 + e.rng.randf() * 0.3
	if help < 0.42 + e.who.cover_need * 0.1 or not (b.hunt.ordered or e.dir.squad.may_hunt(e, 1)): b.hunt.alarm(where, 0.8); return
	_enter(&"repositioning"); _until = t; if not b.hunt.ordered: e.dir.squad.sent(e)
	if e.dir.squad.take_flank(e): _start(Do.FLANK, t)
	else: _start(Do.PUSH if e.dir.squad.take_push(e) else Do.HOLD, t)

## Points the weapon at a believed position, or at the opening he would come through when a wall is in between.
func focus_on(where: Vector3) -> void:
	var p := where + Vector3.UP * 1.3
	e.gun.hold(p if e.world.clear(e.global_position + Vector3.UP * 1.5, p) else e.tac.likely_entry(where))

func _enter(s: StringName) -> void:
	b.set_state(s); e.set_stance(&"stand"); e.look_to = Vector3.INF; e.dir.squad.drop_claims(e); b.hunt.strength = 1.0

# ---------------------------------------------------------------- events
func on_lost() -> void: lost_at = e.now(); _until = minf(_until, lost_at + e.rng.randf_range(0.35, 1.1)) if doing == Do.STAY else _until
func on_regained() -> void:
	var t := e.now(); ready_at = t + e.reaction(0.35 if lost_at >= 0.0 and t - lost_at < 1.5 else 0.7); lost_at = -1.0; _inform_at = minf(_inform_at, t + 1.0) if _inform_at > 0.0 else t + e.rng.randf_range(0.8, 2.0)
	if doing in [Do.PUSH, Do.FLANK, Do.HOLD, Do.SUPPRESS]: e.nav.stop(); _until = minf(_until, t + e.rng.randf_range(0.6, 1.6)); doing = Do.STAY
func reconsider() -> void: _until = minf(_until, e.now() + e.rng.randf_range(0.2, 0.8))
func on_heard(_where: Vector3, how: float) -> void:
	if e.senses.visible: return
	if doing == Do.HOLD: focus_on(e.mind.pos)
	if e.rng.randf() < e.who.trigger * 0.4 * how and e.gun.suppress_left <= 0 and _worth_firing(e.global_position.distance_to(e.mind.pos)): _start(Do.SUPPRESS, e.now())
	else: reconsider()
func on_companion_down() -> void:
	if e.rng.randf() > e.who.nerve + 0.25: _start(Do.RETREAT, e.now())
	else: reconsider()
func on_hurt(_amount: float) -> void:
	if e.health < 45.0 and e.rng.randf() > e.who.nerve and not doing == Do.RETREAT: _start(Do.RETREAT, e.now()); return
	if in_cover: _hide(e.now(), 1.4)
	else: reconsider()

func after_stun() -> void:
	_enter(&"engaging"); lost_at = e.now(); ready_at = e.now() + e.reaction(1.2); in_cover = false; _until = e.now() + e.rng.randf_range(0.2, 0.9); doing = Do.HOLD
	focus_on(e.mind.pos if e.mind.confidence > 0.05 else e.tac.interesting_point(e.rng) - Vector3.UP * 1.3)
	if e.mind.confidence <= 0.05:                               # somebody threw that, from somewhere close
		e.mind.known = true; e.mind.note(e.tac.interesting_point(e.rng), 7.0, 0.55, &"evidence", e.now()); b.hunt.search()

# ---------------------------------------------------------------- thinking
func think(t: float, _dt: float) -> void:
	var seen := e.senses.visible
	if seen and (doing != Do.RETREAT or in_cover or _phase == 0 or e.who.nerve >= 0.6) and (not in_cover or _exposed): e.gun.target_player(t >= ready_at)
	elif not seen and e.gun.at_player: focus_on(e.mind.pos)
	if _inform_at > 0.0 and t >= _inform_at:
		_inform_at = t + e.rng.randf_range(5.0, 10.0) if seen else -1.0
		e.dir.squad.inform(e, e.mind.pos, 1.0 + (0.0 if seen else 1.5), 0.8, true)
	if not seen and lost_at < 0.0: lost_at = t
	_reload_when_wise(t, seen)
	if t >= _until and not (doing == Do.RETREAT and e.nav.moving()): _decide(t, seen)
	match doing:
		Do.STAY: _stay(t, seen)
		Do.COVER: _cover(t)
		Do.PUSH: _push(t, seen)
		Do.FLANK: _flank(t, seen)
		Do.HOLD: _hold(t)
		Do.SUPPRESS:
			if e.gun.suppress_left <= 0 or e.gun.reloading(): e.gun.hold(e.mind.pos + Vector3.UP * 1.3); _until = minf(_until, t + 0.4)
		Do.RETREAT: _retreat(t)
		Do.SEARCH: b.hunt.search()          # goes himself, or waits when enough others are already on the way

func _reload_when_wise(t: float, seen: bool) -> void:
	if e.gun.reloading(): return
	var hidden := in_cover and not _exposed
	if e.gun.empty():
		e.gun.start_reload()
		if not in_cover: _until = minf(_until, t)
	elif e.gun.low() and not seen and (hidden or t - lost_at > 1.4): e.gun.start_reload()

## Utility of every option, bent by personality, blurred by poor judgement.
func _decide(t: float, seen: bool) -> void:
	var w := e.who; var hurt := 1.0 - e.health / Enemy.MAX_HEALTH; var fear := e.gun.suppression; var lost := 0.0 if seen else t - lost_at; var dist := e.global_position.distance_to(e.mind.pos)
	var dry := 1.0 if e.gun.empty() or e.gun.reloading() else 0.0; var friends := e.dir.squad.in_fight() - 1
	scores[Do.STAY] = (0.55 + w.aggression * 0.25 + 0.2 * float(in_cover) - fear * 0.35 - dry * 0.4 - hurt * 0.25 - (0.0 if in_cover else w.cover_need * 0.35)) if seen else -1.0
	scores[Do.COVER] = 0.18 + w.cover_need * 0.5 + fear * 0.3 + dry * 0.35 + hurt * 0.2 - lost * 0.03 if not in_cover else (0.45 + w.cover_need * 0.3 - lost * 0.05)
	scores[Do.PUSH] = w.aggression * 0.75 - hurt * 0.45 - fear * 0.35 - dry * 0.6 + minf(friends, 3) * 0.07 + (0.12 if not seen else -0.1) - (0.2 if dist < 4.0 and seen else 0.0)
	scores[Do.FLANK] = 0.12 + e.difficulty.decision_quality * 0.3 + w.aggression * 0.22 - hurt * 0.3 - dry * 0.3 + (0.16 if lost > 1.5 else 0.0) if friends > 0 else -1.0
	scores[Do.HOLD] = 0.36 + w.caution * 0.4 - lost * 0.03 if not seen else -1.0
	scores[Do.SUPPRESS] = 0.1 + w.trigger * 0.45 + minf(friends, 2) * 0.09 - lost * 0.12 - dry if not seen and lost < 5.0 and e.gun.ammo > 8 and _worth_firing(dist) else -1.0
	scores[Do.RETREAT] = -0.35 * _retreats + (1.0 - w.nerve) * hurt * 1.35 + fear * 0.15 * (1.0 - w.nerve) + (0.12 if friends <= 0 else 0.0) * hurt - 0.05
	scores[Do.SEARCH] = -0.2 + lost * 0.05 + w.curiosity * 0.12 if not seen else -1.0
	var blur := (1.0 - e.difficulty.decision_quality) * 0.3 + w.chaos * 0.5
	for i in scores.size(): scores[i] += e.rng.randf_range(-1.0, 1.0) * blur
	scores[doing] += w.commitment * 0.12
	for n in scores.size():                                     # the best option that is actually possible
		var best := 0
		for i in scores.size():
			if scores[i] > scores[best]: best = i
		if best == Do.PUSH and not e.dir.squad.take_push(e) or best == Do.FLANK and not e.dir.squad.take_flank(e): scores[best] = -2.0; continue
		_start(best as Do, t); return

## Blind fire only makes sense towards an opening, a curtain or a door, not into a wall right in front.
func _worth_firing(dist: float) -> bool:
	var from := e.global_position + Vector3.UP * 1.45
	return dist > 3.0 and e.world.clear(from, from.lerp(e.mind.pos + Vector3.UP * 1.1, 0.75), Layers.WORLD)

func _start(what: Do, t: float) -> void:
	var again := what == doing and t < _until + 0.01
	if what != Do.PUSH and what != Do.FLANK: e.dir.squad.release(e)
	if what != Do.COVER and what != Do.STAY and what != Do.HOLD and what != Do.SUPPRESS or (what in [Do.HOLD, Do.STAY] and not in_cover): in_cover = false; e.tac.release_cover()
	var fresh := what != doing; doing = what; _phase = 0; b.log_line = NAMES[what]
	match what:
		Do.STAY: _mark(&"engaging"); _until = t + e.rng.randf_range(1.2, 2.8); _step_at = t + e.rng.randf_range(0.4, 1.6)
		Do.COVER:
			_mark(&"taking_cover"); _until = t + e.rng.randf_range(6.0, 11.0)
			if in_cover and not again: _phase = 2; _hide(t, 0.8)
			else: in_cover = false; e.tac.begin(&"cover", e.mind.pos, 9.0)
		Do.PUSH:
			_mark(&"repositioning"); _until = t + 5.0 + e.who.commitment * 5.0
			if fresh: e.dir.squad.say(e, &"push")
			if not e.nav.go(e.mind.pos, lerpf(1.5, 2.7, e.who.aggression), e.who.caution > 0.5): _until = t + 0.3; doing = Do.HOLD
		Do.FLANK: _mark(&"repositioning"); _until = t + 14.0; e.tac.begin(&"flank", e.mind.pos, 8.0); e.dir.squad.say(e, &"flank")
		Do.HOLD:
			_mark(&"engaging"); _show(); _until = t + e.rng.randf_range(1.8, 4.5) * (0.6 + e.who.caution * 0.8); focus_on(e.mind.pos); _phase_until = t + 1.5
			if not in_cover and not e.senses.visible and e.rng.randf() < 0.25 + e.difficulty.decision_quality * 0.55 - e.who.chaos * 0.2: _phase = 1; e.tac.begin(&"ambush", e.mind.pos, 6.5)      # not where he was seen last
		Do.SUPPRESS:
			_mark(&"engaging"); _show(); _until = t + 3.0; e.gun.suppress(e.mind.pos + Vector3(e.rng.randf_range(-0.5, 0.5), 1.15, e.rng.randf_range(-0.5, 0.5)), e.rng.randi_range(e.who.burst.x + 1, e.who.burst.y * 2)); e.dir.squad.say(e, &"suppress")
		Do.RETREAT:
			_mark(&"retreating"); in_cover = false; _until = t + 9.0; e.tac.begin(&"refuge", e.mind.pos, 13.0)
			if not e.senses.visible: focus_on(e.mind.pos)            # the weapon stays up until he knows where to run to
			e.dir.squad.say(e, &"retreat", true)
		Do.SEARCH:
			if lost_at >= 0.0 and t - lost_at > 3.0: e.dir.squad.say(e, &"lost")

func _mark(s: StringName) -> void:
	if e.stance == &"crouch" and not in_cover: e.set_stance(&"stand")
	b.set_state(s)

## In the open and shooting: small side steps, sometimes a knee.
func _stay(t: float, seen: bool) -> void:
	if in_cover: _peeking(t); return
	if not seen or t < _step_at or e.nav.moving(): return
	_step_at = t + e.rng.randf_range(1.0, 2.6)
	if e.who.nerve > 0.6 and e.rng.randf() < 0.3: e.set_stance(&"crouch" if e.stance == &"stand" else &"stand"); return
	if e.rng.randf() < 0.35 + e.who.cover_need * 0.3:
		var to := (e.mind.pos - e.global_position).normalized(); var side := Vector3(-to.z, 0, to.x) * (e.rng.randf_range(0.7, 1.5) * (1.0 if e.rng.randf() < 0.5 else -1.0)); var p := e.world.snap(e.global_position + side)
		if e.world.clear(p + Vector3.UP * 1.5, e.mind.pos + Vector3.UP * 1.3) and p.distance_to(e.global_position) > 0.5: e.nav.go(p, 1.6)

func _cover(t: float) -> void:
	match _phase:
		0:
			if not e.tac.step(): return
			if not e.tac.found or not e.nav.go(e.tac.place, 3.0): _until = t + 0.1; scores[Do.COVER] = -1.0; doing = Do.STAY; return
			_phase = 1
		1:
			if e.nav.moving(): return
			if e.nav.failed: _until = t; doing = Do.STAY; return
			in_cover = true; _phase = 2; _hide(t, 0.6)
		2: _peeking(t)

## Alternates between hiding and showing up to shoot.
func _peeking(t: float) -> void:
	if not _exposed and e.senses.visible:
		if e.tac.peek != Tactics.Peek.KNEEL: _uncovered(t); return
		if t < _phase_until: _phase_until = minf(_phase_until, t + 0.5)
	if _exposed and e.tac.peek == Tactics.Peek.KNEEL and e.gun.blocked > 4: e.set_stance(&"stand")       # the barrel does not clear the edge
	if t < _phase_until:
		if _exposed and e.gun.suppression > 0.75 and e.rng.randf() < 0.1: _hide(t, 1.0)
		return
	if _exposed: _hide(t, 1.0); return
	if e.gun.reloading(): return
	_exposed = true; _phase_until = t + e.rng.randf_range(1.2, 3.2) * (0.6 + e.who.nerve * 0.7)
	_show(); focus_on(e.mind.pos)

## He came round the side: this place protects no longer.
func _uncovered(t: float) -> void:
	in_cover = false; e.tac.release_cover(); e.set_stance(&"stand"); doing = Do.STAY; _until = t + e.rng.randf_range(0.6, 1.4); _step_at = t + 0.3; _mark(&"engaging"); e.gun.target_player(t >= ready_at)

## Leaves the hiding posture, so that eyes and weapon clear the cover.
func _show() -> void:
	e.nav.stop()
	if not in_cover: return
	_exposed = true; e.gun.blocked = 0; e.set_stance(&"crouch" if e.tac.peek == Tactics.Peek.KNEEL else &"stand")
	if e.tac.peek == Tactics.Peek.SIDE: e.nav.go(e.tac.place + e.tac.peek_offset, 1.5)

func _hide(t: float, factor: float) -> void:
	_exposed = false; _phase_until = t + e.rng.randf_range(0.7, 2.2) * factor * (0.6 + e.who.caution * 0.8); e.gun.cease()
	if e.tac.peek == Tactics.Peek.OVER or e.tac.peek == Tactics.Peek.KNEEL: e.set_stance(&"crouch")
	elif e.tac.peek == Tactics.Peek.SIDE and e.global_position.distance_to(e.tac.place) > 0.35: e.nav.go(e.tac.place, 1.8)
	if e.gun.low(): e.gun.start_reload()

func _push(t: float, seen: bool) -> void:
	if seen: return
	e.gun.hold(e.nav.look_ahead() if e.nav.moving() and e.nav.remaining() > 3.0 else e.mind.pos + Vector3.UP * 1.3)
	if not e.nav.moving(): e.dir.squad.release(e); e.mind.rule_out(maxi(e.world.zone_at(e.global_position), 0), 0.9, t); _until = t; doing = Do.HOLD

func _flank(t: float, seen: bool) -> void:
	match _phase:
		0:
			if not e.tac.step(): return
			if not e.tac.found or not e.nav.go(e.tac.place, 2.6, false, e.tac.direct_zones(e.mind.pos)): e.dir.squad.release(e); _until = t; doing = Do.HOLD; return
			_phase = 1
		1:
			if not seen: e.gun.hold(e.nav.look_ahead() if e.nav.moving() and e.nav.remaining() > 3.5 else e.mind.pos + Vector3.UP * 1.3)
			if not e.nav.moving(): e.dir.squad.release(e); _until = t; doing = Do.HOLD

func _hold(t: float) -> void:
	match _phase:
		1:
			if not e.tac.step(): return
			_phase = 2 if e.tac.found and e.tac.place.distance_to(e.global_position) > 0.7 and e.nav.go(e.tac.place, 1.9) else 0
			if _phase == 2: b.set_state(&"repositioning"); _until = t + e.rng.randf_range(7.0, 18.0) * (0.5 + e.who.caution * 0.9)
			return
		2:
			if e.nav.moving(): return
			_phase = 3; b.set_state(&"engaging")
			if e.tac.peek == Tactics.Peek.KNEEL: e.set_stance(&"crouch")
	if t < _phase_until: return
	_phase_until = t + e.rng.randf_range(1.2, 2.8); focus_on(e.mind.pos)

func _retreat(t: float) -> void:
	match _phase:
		0:
			if not e.tac.step(): return
			if not e.tac.found or not e.nav.go(e.tac.place, 3.4): doing = Do.STAY; _until = t + 1.0; _mark(&"engaging"); return
			_phase = 1
			if e.who.nerve < 0.5: e.gun.lower()                      # turns his back and runs; steadier people back off with the weapon up
			else: focus_on(e.mind.pos)
		1:
			if e.nav.moving(): return
			in_cover = true; _exposed = false; _retreats += 1; _phase_until = t; b.set_state(&"recovering"); _phase = 2; _until = t + e.rng.randf_range(5.0, 10.0) * (1.3 - e.who.nerve * 0.6)
			if e.tac.peek != Tactics.Peek.NONE or e.rng.randf() < 0.6: e.set_stance(&"crouch")
			e.gun.start_reload(); e.dir.squad.inform(e, e.mind.pos, 3.0, 0.55, true)
		2:
			if e.senses.visible: _uncovered(t)
			elif t > _phase_until: _phase_until = t + e.rng.randf_range(0.9, 2.2); e.gun.hold(e.tac.likely_entry(e.mind.pos))
