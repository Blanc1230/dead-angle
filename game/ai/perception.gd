class_name Perception
extends RefCounted
## Eyes and ears of one opponent. THIS IS THE ONLY FILE IN ai/ THAT MAY READ THE PLAYER'S TRANSFORM.
## Everything it tells the rest of the mind passed through a sight ray or came from a sound that was really made.
const FOV := 100.0                     ## degrees to each side, periphery included
const FOV_UP := 55.0
const GLIMPSE := 0.34                  ## awareness at which something was noticed
const LOSE_AFTER := 0.3                ## seconds without any visible body part
const WEIGHTS: Array[float] = [0.26, 0.26, 0.2, 0.08, 0.08, 0.12]   ## head, chest, hips, elbows, knee

static var _beam_time := -1.0
static var _beam_on := false
static var _beam_spot := Vector3.ZERO

var e: Enemy
var world: AIMap
var awareness := 0.0                   ## 0 nothing .. 1 recognised as an intruder
var fraction := 0.0                    ## visible share of the body at the last look
var visible := false                   ## recognised and in view at the last look
var aim_spot := Vector3.ZERO           ## visible body part to shoot at, from the last look
var seen_at := Vector3.ZERO            ## feet, from the last look
var seen_velocity := Vector3.ZERO
var seen_time := -1e6
var seen_since := -1e6
var lod_distance := 0.0                ## distance to the camera: update rates and animation detail only, never decisions
var blind_until := -1e6
var deaf_until := -1e6
var last_sound := {heard = false, way = 0.0, reach = 0.0, error = 0.0, estimate = Vector3.ZERO}
var beam := 0.0
var _last := -1.0
var _prev_seen := Vector3.ZERO
var _prev_time := -1e6
var _glimpsed := false
var _evidence_at := 0
var _known := {}                       ## evidence already noticed, or overlooked for good

func _init(owner: Enemy, w: AIMap) -> void:
	e = owner; world = w

# ---------------------------------------------------------------- sight
## Awareness gained per second. Pure function, so it can be tabulated and tested.
static func gain(distance: float, angle_deg: float, exposure: float, speed: float, part: float, sight_range: float, awareness_factor: float) -> float:
	if part <= 0.0 or angle_deg >= FOV or distance > sight_range * 1.15: return 0.0
	var seconds := 0.24 + 0.0045 * distance * distance
	var side := 1.0
	if angle_deg > 60.0: side = lerpf(0.3, 0.03, (angle_deg - 60.0) / (FOV - 60.0))
	elif angle_deg > 22.0: side = lerpf(1.0, 0.3, (angle_deg - 22.0) / 38.0)
	var light := smoothstep(0.03, 0.62, exposure)
	light = maxf(light, clampf(1.0 - distance / 2.4, 0.0, 1.0) * 0.6)       # a shape at arm's length is seen even in the dark
	var moving := clampf(0.5 + speed * 0.4, 0.5, 1.7)
	if angle_deg > 55.0 and speed < 0.3: moving *= 0.4                       # the edge of the eye sees movement, not shapes
	var share := pow(clampf(part * 1.2, 0.0, 1.0), 0.7)
	var edge := 1.0 - smoothstep(sight_range * 0.8, sight_range * 1.15, distance)
	return minf(awareness_factor * side * light * moving * share * edge / seconds, 6.0)

func look(now: float) -> void:
	var dt := clampf(now - _last, 0.0, 0.6) if _last >= 0.0 else 0.0
	_last = now
	var p: Variant = Game.player
	if p == null or not is_instance_valid(p) or not p.alive:
		visible = false; fraction = 0.0; awareness = maxf(0.0, awareness - dt * 0.2); return
	var eye := e.eye_position(); var head: Vector3 = p.eye_position(); var feet: Vector3 = p.global_position
	lod_distance = eye.distance_to(head)
	fraction = 0.0
	if now < blind_until: _unseen(dt, now); return
	var to := head - eye; var angle := _angle_to(head, eye)
	if lod_distance > e.difficulty.sight_range * 1.15 or angle >= FOV: _unseen(dt, now); return
	# rays to six parts of the body, sized by the real eye height so crouching and leaning count
	var tall := head.y - feet.y; var right := Vector3(-to.z, 0, to.x).normalized() * 0.24; var mid := Vector3(lerpf(feet.x, head.x, 0.7), 0, lerpf(feet.z, head.z, 0.7))
	var chest := Vector3(mid.x, feet.y + tall * 0.76, mid.z); var spot := Vector3.ZERO; var weight := 0.0
	for i in 6:
		var q: Vector3
		match i:
			0: q = head
			1: q = chest
			2: q = Vector3(mid.x, feet.y + tall * 0.52, mid.z)
			3: q = chest + right
			4: q = chest - right
			5: q = Vector3(feet.x, feet.y + tall * 0.26, feet.z)
		if not world.clear(eye, q): continue
		fraction += WEIGHTS[i]
		var w := WEIGHTS[i] * (0.7 if i == 0 else 1.0)       # people aim at the middle of what they see
		if w > weight: weight = w; spot = q
	if fraction <= 0.0: _unseen(dt, now); return
	var speed: float = p.speed(); var light: float = p.exposure()
	var g := gain(lod_distance, angle, light, speed, fraction, e.difficulty.sight_range, e.difficulty.awareness * e.brain.vigilance_factor() * e.who.alert)
	if visible and g > 0.02: g = maxf(g, 1.5)                # whoever is already being watched does not fade away
	if g <= 0.0: _unseen(dt, now); return
	awareness = minf(awareness + g * dt, 1.0)
	if awareness >= 1.0:
		if now - _prev_time < 0.5 and now > _prev_time: seen_velocity = seen_velocity.lerp((feet - _prev_seen) / (now - _prev_time), 0.5)
		else: seen_velocity = Vector3.ZERO
		_prev_seen = feet; _prev_time = now
		aim_spot = spot; seen_at = feet; seen_time = now
		e.mind.observe(feet, seen_velocity, now)
		if not visible: visible = true; seen_since = now; _glimpsed = true; e.brain.on_identified()
	elif awareness >= GLIMPSE and not _glimpsed:
		_glimpsed = true; var err := 0.5 + lod_distance * 0.09
		e.brain.on_glimpse(blurred(feet, err), err)

func _unseen(dt: float, now: float) -> void:
	if visible and now - seen_time > LOSE_AFTER:
		visible = false; awareness = 0.8; e.brain.on_lost()
	elif not visible:
		awareness = maxf(0.0, awareness - dt * (0.1 if awareness > GLIMPSE else 0.25))
		if awareness < GLIMPSE * 0.5: _glimpsed = false

## Degrees between the direction of the eyes and a point; vertical offsets count double beyond the comfortable range.
func _angle_to(q: Vector3, eye: Vector3) -> float:
	var to := q - eye; var flat := Vector2(to.x, to.z); var l := Vector2(e.look_dir.x, e.look_dir.z)
	if flat.length_squared() < 0.01: return 0.0
	var side := rad_to_deg(absf(l.angle_to(flat)))
	var up := rad_to_deg(absf(atan2(to.y, flat.length()) - asin(clampf(e.look_dir.y, -1.0, 1.0))))
	return FOV if up > FOV_UP else maxf(side, up * 1.4)

## True when a point is in the usable field of view with a free line.
func can_see(q: Vector3, max_angle := 62.0, reach := 0.0) -> bool:
	var eye := e.eye_position(); var r := reach if reach > 0.0 else e.difficulty.sight_range
	return e.now() >= blind_until and eye.distance_squared_to(q) < r * r and _angle_to(q, eye) < max_angle and world.clear(eye, q)

## Where to point the weapon between two looks: the last seen spot carried on by the last seen movement.
func predicted_spot(now: float) -> Vector3: return aim_spot + seen_velocity * clampf(now - seen_time, 0.0, 0.25)

# ---------------------------------------------------------------- hearing
## `position` is where the sound was made. What is passed on is an estimate whose error grows with the way it travelled.
func hear(position: Vector3, loudness: float, kind: StringName, source: Node) -> bool:
	last_sound.heard = false
	var now := e.now()
	if now < deaf_until or source == e: return false
	var reach := loudness * e.difficulty.hearing * e.who.ears(); var ear := e.global_position + Vector3.UP * 1.5
	var straight := ear.distance_to(position)
	if straight > reach: return false
	var near_floor := position + Vector3.UP * 0.4; var open_air := world.clear(ear, near_floor, Layers.SIGHT | Layers.GLASS)
	var way := straight; var doors := 0.0; var turns := 0; var portal := position; var by_wall := false
	if not open_air:
		way = 1e6
		if world.trace(position, e.global_position):
			doors = world.trace_doors; turns = world.trace_turns; portal = world.trace_portal
			way = world.trace_length + doors * AIMap.DOOR_LOSS + turns * 0.8
		var through := 14.0 if not world.clear(ear, near_floor) else 6.0            # a wall, or only a pane of glass
		if straight + through < way: way = straight + through; by_wall = true
	last_sound.way = way; last_sound.reach = reach
	if way > reach: return false
	var level := 1.0 - way / reach
	if e.gun.fired_within(0.8) and level < 0.55 and kind != &"shot": return false      # the own weapon drowns quiet sounds
	var err := (0.35 + way * 0.07 + doors * 1.1 + turns * 0.45 + (2.4 if by_wall else 0.0)) / clampf(e.difficulty.hearing, 0.5, 1.5)
	var guess := blurred(position, err)
	if turns > 0 and not by_wall and e.rng.randf() < 0.28: guess = guess.lerp(portal, e.rng.randf_range(0.4, 0.9)); err += 1.0
	guess = world.cells[world.cell_at(world.snap(guess))]
	last_sound.heard = true; last_sound.error = err; last_sound.estimate = guess
	e.brain.on_sound(kind, guess, err, level, source is Enemy, loudness)
	return true

func blurred(p: Vector3, err: float) -> Vector3:
	var a := e.rng.randf() * TAU; var r := minf(absf(e.rng.randfn(0.0, 0.62)), 1.6) * err
	return p + Vector3(cos(a) * r, 0, sin(a) * r)

# ---------------------------------------------------------------- traces of an intruder
## One piece of evidence per call: changed doors, broken glass, dark rooms, dead companions.
func look_for_evidence() -> void:
	var list := e.dir.evidence
	if list.is_empty() or e.now() < blind_until: return
	_evidence_at = (_evidence_at + 1) % list.size()
	var v: AIDirector.Evidence = list[_evidence_at]
	if _known.has(v.id): return
	var d := e.eye_position().distance_to(v.position)
	if d > v.reach or not can_see(v.position + Vector3.UP * v.height, 50.0, v.reach): return
	_known[v.id] = true
	var chance := 1.0 if v.kind == &"body" else clampf(0.25 + e.difficulty.investigation * 0.6 + e.who.curiosity * 0.25 - d * 0.02, 0.05, 0.97)
	if e.rng.randf() < chance: e.brain.on_evidence(v.kind, v.position, e.now() - v.time)

func know(id: int) -> void: _known[id] = true

## The player's torch on a surface in view, noticed over time like everything else.
func look_for_beam(now: float, dt: float) -> void:
	var p: Variant = Game.player
	if p == null or not is_instance_valid(p) or not p.alive or now < blind_until: return
	if now - _beam_time > 0.08 or now < _beam_time:
		_beam_time = now; _beam_on = p.is_light_on()
		if _beam_on:
			var from: Vector3 = p.eye_position(); var to: Vector3 = from + p.aim_direction() * 16.0
			_beam_on = not world.clear(from, to); _beam_spot = from.lerp(to, 0.97) if not _beam_on else world._hit.position + (from - to).normalized() * 0.08
	if visible or not _beam_on: beam = maxf(0.0, beam - dt * 0.3); return
	var room := world.map.light_level(_beam_spot)
	if can_see(_beam_spot, 70.0, 16.0): beam += dt * (2.2 - room * 1.5) * e.difficulty.awareness
	else: beam = maxf(0.0, beam - dt * 0.3)
	if beam >= 1.0: beam = 0.0; e.brain.on_evidence(&"beam", _beam_spot, 0.0)

# ---------------------------------------------------------------- blinding
func on_flash(position: Vector3, radius: float) -> float:
	var eye := e.eye_position(); var d := eye.distance_to(position)
	if d > radius: return 0.0
	var seen := world.clear(eye, position + Vector3.UP * 0.15)
	var facing := 1.0 if e.look_dir.dot((position - eye).normalized()) > 0.2 else 0.45
	var s := (1.0 - d / radius * 0.6) * 4.6 * (facing if seen else 0.12)
	return s if s > 0.25 else 0.0

## Update rates and the "nobody is looking" rule of the last-resort relocation. Never used for a decision.
func player_could_see(q: Vector3) -> bool:
	var p: Variant = Game.player
	if p == null or not is_instance_valid(p): return false
	var from: Vector3 = p.eye_position()
	return from.distance_to(q) < 3.0 or world.clear(from, q + Vector3.UP * 1.5) or world.clear(from, q + Vector3.UP * 0.5)
