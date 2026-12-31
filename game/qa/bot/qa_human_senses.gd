extends RefCounted
## Eyes and ears of the human profile, and what he remembers. An opponent exists for him only after he was seen inside the
## picture for long enough, or heard; a heard position is wrong by a metre or more. Rooms are looked over corner by corner.
const Contact := preload("res://qa/bot/qa_contact.gd")
const EYES := 0.05
const HALF_VIEW := 44.0                ## degrees to each side; the picture shows about 45
const FORGET := 40.0
var bot: QABot
var skill: Dictionary
var world: AIMap
var rng := RandomNumberGenerator.new()
var contacts := {}                     ## Enemy -> Contact
var looked := {}                       ## Vector2i(zone, sample) -> true
var cleared := PackedByteArray()
var fresh_corners := 0                 ## seen since the hands last asked
var stress := 0.0
var danger := Vector3.INF              ## where the last bullet came from, as felt
var danger_time := -99.0
var hurt := 0.0                        ## health lost lately
var _eyes := 0.0
var _ears := 0.0
var _at := 0
var _by_ear := {}

func _init(b: QABot, s: Dictionary, seed_: int) -> void:
	bot = b; skill = s; rng.seed = seed_; world = AIDirector.current.world; cleared.resize(world.zone_pos.size())
	Events.noise.connect(_on_noise); Events.player_damaged.connect(_on_hurt); Events.enemy_said.connect(_on_said); Events.weapon_fired.connect(_on_shot)

func release() -> void:
	for s: Array in [[Events.noise, _on_noise], [Events.player_damaged, _on_hurt], [Events.enemy_said, _on_said], [Events.weapon_fired, _on_shot]]:
		if (s[0] as Signal).is_connected(s[1]): (s[0] as Signal).disconnect(s[1])
	contacts.clear(); bot = null

func now() -> float: return bot._time

func tick(delta: float) -> void:
	stress = maxf(0.0, stress - delta * 0.28); hurt = maxf(0.0, hurt - delta * 9.0); _eyes -= delta; _ears -= delta
	if _eyes <= 0.0: _eyes = EYES; _see(EYES); _look_over()
	if _ears <= 0.0: _ears = 0.6; _hear_steps()

func angle_to(p: Vector3) -> float: return rad_to_deg(bot.player.aim_direction().angle_to(p - bot.eye()))

# ---------------------------------------------------------------- eyes
func _see(dt: float) -> void:
	var from := bot.eye(); var t := now()
	for f: Enemy in bot.foes():
		var c: Contact = contacts.get(f); var gap := from.distance_to(f.global_position); var part := {}
		if gap < 45.0 and angle_to(f.global_position + Vector3.UP * 1.2) < HALF_VIEW: part = _part(from, f, gap)
		if part.is_empty():
			if c:
				if c.visible and f.alive: _doubt(c.pos)
				c.visible = false; c.notice = maxf(0.0, c.notice - dt * 0.5)
				if t - c.time > FORGET: contacts.erase(f)
			continue
		if c == null: c = Contact.new(); contacts[f] = c
		if c.visible or t - c.seen < 0.4: c.notice = 1.0
		else:                                   # how long the figure needs to stand out from the room
			var light := clampf(bot.map.light_level(f.global_position + Vector3.UP) * 1.4, 0.05, 1.0); var side := angle_to(part.point) / HALF_VIEW
			var need: float = (0.10 + gap * 0.012 + side * side * 0.55 + (1.0 - light) * (0.15 + gap * 0.035) + (0.2 if f.flat_speed() < 0.4 else 0.0)) * float(skill.notice)
			if c.seen > 0.0 or c.time > 0.0: need *= 0.55          # he expects somebody
			c.notice += dt / maxf(need, 0.02)
		if c.notice < 1.0: continue
		if not c.visible:
			c.visible = true; c.since = t; var r: Array = skill.react; c.ready = t + rng.randf_range(r[0], r[1]) * (0.55 if t - c.seen < 2.0 else 1.0) + stress * 0.06
			if c.seen < 0.0 and rng.randf() < float(skill.freeze): c.ready += rng.randf_range(0.2, 0.7)      # hesitates at the first sight of somebody
		c.seen = t; c.time = t; c.pos = f.global_position; c.error = 0.0; c.part = part; c.alive = f.alive
	for f: Variant in contacts.keys():
		if not is_instance_valid(f): contacts.erase(f); continue
		if (f as Enemy).alive: continue
		var c: Contact = contacts[f]; c.visible = false          # a body on the floor, or a memory of somebody who fell out of sight
		if from.distance_to(c.pos) < 1.5 or (angle_to(c.pos + Vector3.UP * 0.4) < 40.0 and world.clear(from, c.pos + Vector3.UP * 0.5)) or t - c.time > 14.0: contacts.erase(f)

## The middle of what shows of him; experts go for the head at room distance.
func _part(from: Vector3, f: Enemy, gap: float) -> Dictionary:
	var points := bot._body_points(f)
	for i: int in ([1, 0, 2] if float(skill.sloppy) < 1.2 and gap < 9.0 and gap > 2.5 else [0, 1, 2]):
		if world.clear(from, points[i]): return {point = points[i], radius = QABot.RADII[i], part = i}
	return {}

func visible_foes() -> Array:
	return contacts.keys().filter(func(f: Enemy) -> bool: return contacts[f].visible and f.alive)
## The most worrying believed position within `reach` metres on foot, null when there is none.
func nearest_worry(reach: float) -> Contact:
	var best: Contact = null; var least := reach
	for f: Enemy in contacts:
		var c: Contact = contacts[f]; var d := c.pos.distance_to(bot.feet()) + absf(c.pos.y - bot.feet().y) * 2.0 + (now() - c.time) * 0.35
		if d < least: least = d; best = c
	return best

# ---------------------------------------------------------------- rooms
## One corner per look: is it in the picture and is nothing in the way?
func _look_over() -> void:
	var from := bot.eye(); var z := world.zone_at(bot.feet())
	if z < 0: return
	var near := world.zone_links[z]
	for i in 3:
		_at += 1; var q := z if _at % 3 == 0 or near.is_empty() else near[_at % near.size()]
		if cleared[q]: continue
		var s := world.zone_samples[q]; var done := true
		for k in s.size():
			var key := Vector2i(q, k)
			if looked.has(key): continue
			var p := s[k] + Vector3.UP * 1.0; var d := from.distance_to(p)
			if d < 1.3 or (d < 13.0 and angle_to(p) < 34.0 and world.clear(from, p)): looked[key] = true; fresh_corners += 1
			else: done = false
		if done: cleared[q] = 1
## Corners of the nearest zones still to be looked at from here.
func open_corner() -> Vector3:
	var from := bot.eye(); var z := world.zone_at(bot.feet())
	if z < 0: return Vector3.INF
	var best := Vector3.INF; var least := 80.0
	for q: int in [z] + Array(world.zone_links[z]):
		if cleared[q]: continue
		for k in world.zone_samples[q].size():
			if looked.has(Vector2i(q, k)): continue
			var p := world.zone_samples[q][k] + Vector3.UP * 1.0; var a := angle_to(p) * 0.4 + from.distance_to(p) * 2.0
			if a < least and world.clear(from, p): least = a; best = p
	return best
## Somebody is or was there: this part of the building has to be looked over again.
func _doubt(p: Vector3) -> void:
	var z := world.zone_at(p)
	if z < 0 or cleared[z] == 0: return
	cleared[z] = 0
	for k in world.zone_samples[z].size(): looked.erase(Vector2i(z, k))
func forget_rooms() -> void: looked.clear(); cleared.fill(0)

# ---------------------------------------------------------------- ears
func _heard(f: Node, at: Vector3, error: float) -> void:
	if not f is Enemy: return
	var c: Contact = contacts.get(f)
	if c and (c.visible or now() - c.seen < 1.5): return
	if c == null: c = Contact.new(); contacts[f] = c
	var a := rng.randf() * TAU; var e := absf(rng.randfn()) * error
	c.pos = world.snap(at + Vector3(cos(a), 0, sin(a)) * e); c.error = error; c.time = now(); _doubt(c.pos)
func _way(at: Vector3) -> float: return world.trace_length + world.trace_doors * 5.0 if world.trace(at, bot.feet()) else INF
func _on_noise(at: Vector3, loudness: float, kind: StringName, source: Node) -> void:
	if bot == null or not source is Enemy or kind == &"impact" or bot.feet().distance_to(at) > loudness: return
	var way := _way(at)
	if way < loudness * float(skill.ears): _heard(source, at, 0.3 + way * (0.08 if kind == &"shot" else 0.16))
func _on_said(e: Node, _key: StringName) -> void:
	if bot and e is Enemy:
		var at: Vector3 = (e as Enemy).global_position; var way := _way(at)
		if way < 15.0 * float(skill.ears): _heard(e, at, 0.3 + way * 0.16)
func _hear_steps() -> void:
	if bot.player.speed() > 3.0: return                          # the own running drowns them
	for f: Enemy in bot.foes():
		var v := f.flat_speed(); var reach := (3.0 + v * 3.6) * float(skill.ears) * (0.7 if bot.player.speed() > 1.0 else 1.0)
		if v < 0.5 or f.global_position.distance_to(bot.feet()) > reach: continue
		var way := _way(f.global_position)
		if way < reach: _heard(f, f.global_position, 0.25 + way * 0.17)
func _on_shot(_w: WeaponData, by: Node) -> void:
	if bot == null or not by is Enemy or not bot.player.alive: return
	var e := by as Enemy; var to := bot.eye() - e.muzzle()        # a bullet that passes close is felt by everybody
	if to.length() < 40.0 and rad_to_deg(e.gun.aim_dir.angle_to(to)) < 7.0 and world.clear(e.muzzle(), bot.eye()): stress = minf(1.0, stress + 0.16 * float(skill.fear)); danger = e.global_position; danger_time = now()
func _on_hurt(info: DamageInfo, _health: float) -> void:
	if bot == null: return
	stress = minf(1.0, stress + 0.35 * float(skill.fear)); hurt += info.amount
	danger = bot.feet() - (info.direction * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, rng.randfn() * 0.2) * 7.0; danger_time = now()
