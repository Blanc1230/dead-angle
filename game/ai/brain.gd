class_name EnemyBrain
extends RefCounted
## State machine of one opponent. Senses report events here; after a human reaction time they change the state, and one
## of three behaviours does the thinking: calm (daily life), hunt (something is wrong), fight (contact).
const CALM: Array[StringName] = [&"idle", &"routine", &"returning"]
const HUNT: Array[StringName] = [&"suspicious", &"investigating", &"alert", &"searching"]
const FIGHT: Array[StringName] = [&"engaging", &"repositioning", &"taking_cover", &"retreating", &"recovering"]
var e: Enemy
var life: CalmBehaviour
var hunt: HuntBehaviour
var fight: FightBehaviour
var since := 0.0                          ## when the current state began
var vigilance := 0.0                      ## 0 relaxed .. 1 just had contact; wears off over minutes
var alarmed := 0.0                        ## 1 after shots or a dead companion, wears off over four minutes
var log_line := ""                        ## last decision, for the debug overlay
# one thing at a time reaches consciousness: the strongest event that is still being processed
var _what: StringName = &""
var _where := Vector3.ZERO
var _strength := 0.0
var _when := 0.0
var _leak := 0.0
var _duck := false                        ## a companion fell right beside him

func _init(owner: Enemy) -> void:
	e = owner; life = CalmBehaviour.new(owner, self); hunt = HuntBehaviour.new(owner, self); fight = FightBehaviour.new(owner, self)

func start() -> void: life.settle()
func dispose() -> void: life = null; hunt = null; fight = null
func calm() -> bool: return e.state in CALM
func hunting() -> bool: return e.state in HUNT
func fighting() -> bool: return e.state in FIGHT
func urgency() -> int: return 2 if fighting() or _what == &"contact" or e.state == &"stunned" else (1 if hunting() or vigilance > 0.5 else 0)
func vigilance_factor() -> float: return (0.8 + vigilance * 0.5) if calm() else (1.25 if e.state == &"suspicious" else 1.6)

func set_state(s: StringName) -> void:
	if s == e.state: return
	e.state = s; since = e.now()
	if s in HUNT: vigilance = maxf(vigilance, 0.45)
	elif s in FIGHT: vigilance = 1.0; alarmed = 1.0
	Events.enemy_state_changed.emit(e, s)

func think(t: float, dt: float) -> void:
	vigilance = maxf(0.0, vigilance - dt / 110.0 * float(calm())); alarmed = maxf(0.0, alarmed - dt / 240.0)
	if e.stunned(): return
	if e.state == &"stunned": fight.after_stun(); return
	if _what != &"" and t >= _when:
		var w := _what; _what = &""; _act_on(w)
	if not calm(): mind_upkeep(t, dt)
	if fighting(): fight.think(t, dt)
	elif hunting(): hunt.think(t, dt)
	else: life.think(t, dt)

func mind_upkeep(t: float, dt: float) -> void:
	if e.senses.visible: return
	_leak += dt
	if _leak > 0.35: e.mind.spread(_leak); _leak = 0.0
	hunt.scan(t)

# ---------------------------------------------------------------- events from the senses
const RANK := {&"": 0, &"odd": 1, &"alarm": 2, &"report": 2, &"hunch": 2, &"pain": 3, &"contact": 4}

func _notice(what: StringName, where: Vector3, strength: float, delay: float) -> void:
	if RANK[what] < RANK[_what]: return
	if RANK[what] == RANK[_what] and _what != &"": _where = where; _strength = maxf(_strength, strength); return      # updated, but not later
	_what = what; _where = where; _strength = strength; _when = e.now() + delay

func on_identified() -> void:
	if fighting(): fight.on_regained(); return
	var surprise := 1.25 if calm() else (1.0 if e.state == &"suspicious" else 0.85)
	if e.gun.raised and e.gun.raise > 0.9 and absf(e.gun.off_target(e.mind.pos + Vector3.UP * 1.2)) < 14.0: surprise *= 0.75      # he was waiting for exactly this
	if e.nav.moving() and e.flat_speed() > 1.7: surprise *= 1.35              # whoever runs has to stop and raise the weapon first
	if calm() and e.mind.pos.distance_to(e.global_position) < 7.0: e.act(&"startled")
	e.nav.stop(); e.look_to = e.mind.pos + Vector3.UP * 1.4
	_notice(&"contact", e.mind.pos, 1.0, e.reaction(surprise))

func on_glimpse(where: Vector3, error: float) -> void:
	if e.stunned(): return
	e.mind.note(where, error, 0.45, &"sight", e.now())
	if fighting(): fight.reconsider(); return
	_notice(&"odd", where, 0.6, e.reaction(0.7))

func on_lost() -> void:
	e.mind.anchor()
	if fighting(): fight.on_lost()

func on_sound(kind: StringName, where: Vector3, error: float, level: float, friendly: bool, loudness: float) -> void:
	if e.senses.visible: return
	if kind == &"impact" and error < 1.6:
		e.gun.near_miss(0.35)
		if not friendly and not fighting(): _notice(&"alarm", where, 0.9, e.reaction(0.8))
		return
	if friendly:
		# people know their own; only a shot, or raw nerves, makes a friend's noise interesting
		if kind == &"shot" and not fighting(): _notice(&"alarm", where, 0.85, e.reaction(1.1))
		elif calm() and level > 0.45 and e.rng.randf() < e.who.trigger * 0.12: _notice(&"odd", where, 0.35, e.reaction(1.2))
		return
	if kind == &"decoy":
		if hunt.fooled_by(where): return
		if hunting() and level > 0.75 and where.distance_to(e.global_position) < 3.2: hunt.see_through(where); return
	hunt.last_kind = kind; var weight := 0.35
	match kind:
		&"shot": weight = 1.0
		&"glass": weight = 0.85
		&"decoy", &"voice": weight = 0.6
		&"door", &"impact": weight = 0.5
		&"object": weight = 0.45
	var blast := loudness >= 40.0                              # an explosion is as alarming as a shot, whatever made it
	if blast: weight = 1.0
	var strength := weight * (0.45 + level * 0.8)
	var news := e.mind.note(where, error, clampf(strength, 0.1, 0.8), &"sound", e.now())
	if kind == &"shot" or blast: _notice(&"alarm", where, 1.0, e.reaction(1.0)) if not fighting() else fight.on_heard(where, strength)
	elif fighting(): fight.on_heard(where, strength)
	elif hunting() and news: _notice(&"odd", where, strength + 0.15, e.reaction(0.8))
	elif calm() and strength * (1.0 + vigilance * 0.6) > e.rng.randf_range(0.16, 0.34) - e.who.curiosity * 0.08: _notice(&"odd", where, strength, e.reaction(1.1))

func on_report(where: Vector3, confidence: float, from: Node) -> void:
	e.mind.note(where, 2.5 + (1.0 - confidence) * 3.0, confidence * 0.8, &"report", e.now())
	if e.senses.visible or e.stunned(): return
	if fighting(): fight.reconsider(); return
	if confidence < 0.4: _notice(&"odd", where, 0.5, e.reaction(1.0)); return
	if from == null: _notice(&"hunch", where, confidence, e.reaction(1.2)); return
	if from is Enemy and e.rng.randf() < 0.45: e.dir.squad.say(e, &"copy")
	_notice(&"report", where, confidence, e.reaction(1.2))

func on_evidence(kind: StringName, where: Vector3, _age: float) -> void:
	if fighting(): return
	match kind:
		&"body": on_companion_down(where)
		&"door", &"glass", &"light", &"lit":
			e.dir.squad.say(e, kind if kind != &"lit" else &"suspicious", true); e.mind.note(where, 5.0, 0.3, &"evidence", e.now()); _notice(&"odd", where, 0.62, e.reaction(1.0))
		&"beam":
			e.dir.squad.say(e, &"beam", true); e.mind.note(where, 4.5, 0.4, &"evidence", e.now()); _notice(&"odd", where, 0.8, e.reaction(0.9))

func on_companion_down(where: Vector3, at_once := false) -> void:
	e.mind.note(where, 6.5, 0.5, &"evidence", e.now()); e.dir.squad.say(e, &"body", true)
	if fighting(): fight.on_companion_down(); return
	if where.distance_to(e.global_position) < 9.0 and at_once: _duck = true; _notice(&"alarm", where, 1.0, e.reaction(0.75)); return      # that shot could have been for him
	_notice(&"alarm", where, 1.0, e.reaction(1.3))

func on_room_light(on: bool) -> void:
	if fighting(): return
	var entry := e.tac.interesting_point(e.rng); e.dir.squad.say(e, &"suspicious" if on else &"light", true); e.mind.note(entry, 5.0, 0.35, &"evidence", e.now())
	_notice(&"odd", entry, 0.55 if on else 0.75, e.reaction(1.1))

func on_damage(direction: Vector3, amount: float) -> void:
	e.gun.suppression = minf(1.0, e.gun.suppression + 0.3)
	if e.rng.randf() < 0.6: e.dir.squad.say(e, &"hurt", true)
	if not e.senses.visible:                                   # the wound tells roughly where it came from
		var back := (-direction * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, e.rng.randfn(0.0, 0.3)); var eye := e.global_position + Vector3.UP * 1.4; var far := 12.0
		if not e.world.clear(eye, eye + back * 12.0): far = eye.distance_to(e.world._hit.position) - 0.6
		e.mind.note(e.global_position + back * clampf(far * 0.75, 1.0, 9.0), 3.5, 0.7, &"pain", e.now())
	if fighting(): fight.on_hurt(amount)
	else: e.nav.stop(); _notice(&"pain", e.mind.pos, 1.0, e.reaction(0.75))

func on_stun(_seconds: float) -> void:
	_what = &""; e.nav.stop(); e.tac.release_cover(); e.dir.squad.release(e); e.gun.cease(); set_state(&"stunned"); e.act(&"stunned"); e.dir.squad.say(e, &"flash", true)
	if e.who.trigger > 0.25 and e.rng.randf() < e.who.trigger * 0.6:         # panic: fires blindly where he last thought somebody was
		var p := e.mind.pos if e.mind.confidence > 0.1 else e.global_position + e.look_dir * 6.0
		e.gun.suppress(p + Vector3.UP * 1.2, e.rng.randi_range(3, 8))

## Survival waves and scripted hunts.
func on_order(where: Vector3) -> void:
	hunt.ordered = true; e.mind.known = true
	if fighting(): e.mind.note(where, 6.0, 0.3, &"order", e.now()); return
	e.mind.note(where, 5.0, 0.75, &"order", e.now()); hunt.search(true)

# ---------------------------------------------------------------- conscious decisions
func _act_on(what: StringName) -> void:
	match what:
		&"contact":
			if e.senses.visible or e.now() - e.senses.seen_time < 1.0: fight.contact()
			else: hunt.investigate(e.mind.pos, 0.9)                        # gone again before it sank in
		&"pain": fight.under_fire()
		&"alarm":
			if _duck and not fighting(): _duck = false; fight.scatter()
			else: hunt.alarm(_where, _strength)
		&"report": fight.support(_where)
		&"hunch":
			if not fighting(): e.mind.known = true; hunt.search()
		&"odd":
			if fighting(): return
			if e.state in [&"searching", &"alert", &"investigating"]: hunt.refocus(_where, _strength)
			else: hunt.suspect(_where, _strength)
