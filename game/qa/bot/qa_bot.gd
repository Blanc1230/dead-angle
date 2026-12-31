class_name QABot
extends RefCounted
## Plays the game as a player's controller: everything it does goes through PlayerCommand.
## It may know where opponents and goals are (it is a test tool), but it needs a line of sight to
## shoot, a reaction time, and a hand that moves like a hand. With --skill=novice|human|expert a person with limited senses and
## imperfect hands (qa_human.gd) decides instead; the default stays the plain bot of the pass or fail matrix.
const Human := preload("res://qa/bot/qa_human.gd")
const SCAN := 0.05
const THINK := 0.25
const HEAD_RANGE := 13.0
const RADII: Array[float] = [0.17, 0.10, 0.12]          ## chest, head, legs
const HOLD_ON := 0.7                  ## seconds of staying on a foe who stepped behind something
const SIDE := 0.38                    ## how far a lean moves the eye, for planning only
var style: StringName
var player: Player
var rig: WeaponRig
var map: MapRoot
var mission: MissionDirector
var nav: RID
var cmd := PlayerCommand.new()
var hands: QAHands
var legs: QALegs
var human: Human = null
var reaction := 0.2
var rounds := {}                      ## slot -> rounds left, learned from the weapon in hand
var focus: Interactable = null
var doing := "start"
var used := {}                        ## which abilities were exercised
var _space: PhysicsDirectSpaceState3D
var _seen := {}                       ## foe -> {since, point, radius}
var _time := 0.0
var _scan := 0.0
var _think := 0.0
var _lean := 0.0
var _lean_keep := 0.0
var _heal := 0.0
var _health_top := 0.0
var _threat: Node3D = null            ## nearest foe by foot, possibly hidden
var _threat_walk := INF
var _post := Vector3.INF
var _still := 0.0
var _press := 0.0
var _flash_wait := 8.0
var _duck := 0.0
var _duck_from := Vector3.ZERO
var _last_foe: Node3D = null
var _last_seen := -9.0
var _patience := 7.0                  ## seconds left to wait for a hunter
var _jam := 0.0                       ## how long a wall has been in the way of the barrel

func _init(s: StringName) -> void:
	style = s; player = Game.player; rig = player.weapons; map = Game.map; mission = Game.mission
	nav = map.get_world_3d().navigation_map; _space = map.get_world_3d().direct_space_state
	hands = QAHands.new(self); legs = QALegs.new(self)
	if style == &"win" and QA.args.has("skill") and AIDirector.current and AIDirector.current.world: human = Human.new(self, StringName(QA.arg("skill", "human")), mission.config.rng_seed); hands = human.hands
	if style == &"film": hands.gain = 5.0; hands.max_speed = 3.2; reaction = 0.35     # watchable, never frantic
	Events.focus_changed.connect(_on_focus)

## Hands and legs point back at the bot; without this the three would keep each other alive for ever.
func release() -> void:
	if Events.focus_changed.is_connected(_on_focus): Events.focus_changed.disconnect(_on_focus)
	if is_instance_valid(player) and player.controller == self: player.controller = player.get_node(^"Input")
	if human: human.release(); human = null
	hands.bot = null; legs.bot = null; _seen.clear()

func _on_focus(i: Interactable, _prompt: StringName) -> void: focus = i
func eye() -> Vector3: return player.eye_position()
func feet() -> Vector3: return player.global_position
func focus_name() -> String: return str(focus.get_path()) if is_instance_valid(focus) else "nothing"

func poll(delta: float) -> PlayerCommand:
	cmd = PlayerCommand.new()
	if not player.alive or Game.state != Game.State.PLAYING or style == &"idle": return cmd
	_time += delta; _scan -= delta; _think -= delta; _lean_keep -= delta; _press -= delta; _flash_wait -= delta
	if rig.current: rounds[rig.current.slot] = rig.ammo_in_magazine + rig.ammo_spare
	if human: human.poll(delta); _record(); return cmd
	if _scan <= 0.0: _scan = SCAN; _look_around()
	if _think <= 0.0: _think = THINK; _decide()
	if style == &"abort" and _time > 5.0: mission.abort(); return cmd
	if style != &"die" and _fight(delta): _record(); return cmd
	if style != &"die" and _time - _last_seen < HOLD_ON and is_instance_valid(_last_foe) and _last_foe.alive:      # just out of view: stay on it
		hands.look_at(_body_points(_last_foe)[0], delta); cmd.aim = true; cmd.lean = _lean; _record(); return cmd
	if _shield_eyes(delta): _record(); return cmd
	hands.maintain(delta)
	var eyes_taken := legs.walk(0 if _ambush(delta) else _pace(), delta)
	if not eyes_taken: _use_or_look(delta)
	_record()
	return cmd

# ---------------------------------------------------------------- knowing
func foes() -> Array:
	if mission.config.training: return (mission.mode as ModeTraining).targets.filter(func(t: TrainingTarget) -> bool: return t.alive)
	return mission.living()

func _clear(a: Vector3, b: Vector3) -> bool:
	return _space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, Layers.SIGHT)).is_empty()

## Best visible point of a foe: the head up close, otherwise the chest, then whatever shows. {} when hidden.
func _exposed(from: Vector3, foe: Node3D) -> Dictionary:
	var points := _body_points(foe); var d := from.distance_to(points[1])
	for i: int in ([1, 0, 2] if d < HEAD_RANGE and d > 3.0 else [0, 1, 2]):
		if _clear(from, points[i]): return {point = points[i], radius = RADII[i], part = i}
	return {}

func _body_points(foe: Node3D) -> Array[Vector3]:
	var body: Object = foe if foe.has_method(&"chest_position") else foe.get(&"body")
	if body and body.has_method(&"chest_position"): return [body.chest_position(), body.head_position(), foe.global_position + Vector3.UP * 0.45]
	return [foe.global_position + Vector3.UP * 1.25, foe.global_position + Vector3.UP * 1.62, foe.global_position + Vector3.UP * 0.45]

func _look_around() -> void:
	var from := eye(); var now_seen := {}
	for f: Node3D in foes():
		if from.distance_to(f.global_position) > 60.0: continue
		var e := _exposed(from, f)
		if e.is_empty(): continue
		e.since = _seen[f].since if _seen.has(f) else _time
		now_seen[f] = e
	_seen = now_seen
	if not _seen.is_empty(): _lean_keep = 0.5
	elif _lean_keep <= 0.0: _lean = 0.0

# ---------------------------------------------------------------- deciding
func _decide() -> void:
	_threat = null; _threat_walk = INF
	for f: Node3D in foes():
		var d := _walk_length(f.global_position)
		if d < _threat_walk: _threat_walk = d; _threat = f
	_consider_lean()
	if style == &"die": doing = "offer"; if _threat: legs.go(_threat.global_position); return
	if _recovering(): doing = "heal"; legs.stop(); return
	match mission.config.mode if not mission.config.training else &"training":
		&"recovery": _plan_recovery()
		&"survival": _plan_survival()
		_: _hunt()

func _walk_length(to: Vector3) -> float:
	var p := NavigationServer3D.map_get_path(nav, feet(), to, true); var d := 0.0
	for i in range(1, p.size()): d += p[i - 1].distance_to(p[i])
	return d if p.size() > 1 else feet().distance_to(to)

func _hunt() -> void:
	doing = "hunt"
	if _threat_walk > 6.0 and ((_low_on_ammo() and _fetch("ammo")) or (player.health < 45.0 and _fetch("medical"))): return
	if _threat: legs.go(_threat.global_position)
	else: legs.stop()

func _plan_recovery() -> void:
	var m := mission.mode as ModeRecovery
	if not m.taken: doing = "item"; legs.go(m.item.global_position)
	else: doing = "exit"; legs.go(m.nearest_exit().global_position)

func _plan_survival() -> void:
	var m := mission.mode as ModeSurvival
	if m.resting:
		_still = 0.0
		var p: Variant = m.objective().position
		if p is Vector3 and not _pickups().is_empty(): doing = "supply"; legs.go(p); _post = Vector3.INF; return
	if _post == Vector3.INF: _post = _choose_post()
	_still = 0.0 if not _seen.is_empty() else _still + THINK
	if not m.resting and _still > 12.0 and _threat: doing = "hunt"; legs.go(_threat.global_position); return
	doing = "hold"; legs.go(_post)

## A corner of a room that only few places can see: the fewest sides to watch.
func _choose_post() -> Vector3:
	var best := feet(); var least := INF
	var spots: Array[Vector3] = []
	for c in map.cover_points: spots.append(c.global_position)
	for s in map.enemy_spawns: spots.append(s.global_position)
	for p in spots:
		var d := _walk_length(p)
		if d > 22.0: continue
		var seen_by := 0
		for o in spots: seen_by += int(_clear(p + Vector3.UP * 1.5, o + Vector3.UP * 1.5))
		var cost := seen_by + d * 0.25
		if cost < least: least = cost; best = p
	return best

func _low_on_ammo() -> bool: return rounds.get(1, 99) < 20
func _pickups() -> Array:
	return map.get_tree().get_nodes_in_group(&"pickup").filter(func(p: Node3D) -> bool: return not p.get(&"is_taken") and not p.is_queued_for_deletion() and (p.get(&"kind") != "medical" or player.health < player.max_health - 5.0))
func _fetch(kind: String) -> bool:
	var best: Node3D = null; var least := INF
	for p: Node3D in _pickups():
		var d := _walk_length(p.global_position)
		if p.get(&"kind") == kind and d < least: least = d; best = p
	if best == null: return false
	doing = "fetch"; legs.go(best.global_position); return true

## Waits for health to return after a fight, as long as it still rises.
func _recovering() -> bool:
	if not _seen.is_empty() or mission.difficulty.recovery <= 0.0: _heal = 0.0; _health_top = 0.0; return false
	if player.health > _health_top + 0.5: _health_top = player.health; _heal = 5.0
	_heal -= THINK
	return player.health < player.max_health * 0.55 and _heal > 0.0 and _threat_walk > 5.0

func _pace() -> int:
	var thing := _reachable()
	if thing != Vector3.INF and Vector2(thing.x - feet().x, thing.z - feet().z).length() < 0.95: return 0       # one step away is where a hand reaches best
	if _lean != 0.0 and _seen.is_empty(): return 0                    # looking around the corner
	if hands.busy() and _threat_walk < 9.0: return 0
	return 1 if _threat_walk < 12.0 or style in [&"die", &"film"] else 2

func _consider_lean() -> void:
	if _threat == null or not _seen.is_empty() or _lean_keep > 0.0 or style == &"die": return
	if feet().distance_to(_threat.global_position) > 16.0 or rig.muzzle_blocked() > 0.3 or _near_door(): return
	var side := player.aim_direction().cross(Vector3.UP).normalized() * SIDE; var from := eye()
	for s: float in [1.0, -1.0]:
		if _clear(from, from + side * s) and not _exposed(from + side * s, _threat).is_empty(): _lean = s; _lean_keep = 1.3; return

## Standing in a doorway puts the barrel against the frame and the body on display.
func _near_door() -> bool:
	for d: Door in map.doors:
		if d.passage_centre().distance_to(feet()) < 0.85: return true
	return false

## An opponent who is already looking for the player comes on his own: let him walk into the sights.
func _ambush(delta: float) -> bool:
	if _threat == null or style == &"die" or mission.config.training or doing == "exit": return false
	var hunting: bool = (_threat as Enemy).state in [&"alert", &"investigating", &"searching", &"engaging", &"repositioning", &"taking_cover"]
	_patience = minf(_patience + delta * 0.5, 7.0) if not hunting or _threat_walk > 13.0 else _patience - delta
	return hunting and _threat_walk < 13.0 and _threat_walk > 1.5 and _patience > 0.0 and not _near_door() and legs.door == null

# ---------------------------------------------------------------- acting
func _fight(delta: float) -> bool:
	var best: Node3D = null; var cost := INF
	for f: Node3D in _seen:
		if not is_instance_valid(f) or not f.alive: continue
		var to: Vector3 = _seen[f].point - eye()
		var c := to.length() * 0.35 + rad_to_deg(player.aim_direction().angle_to(to)) * 0.12
		if c < cost: cost = c; best = f
	if best == null: return false
	var s: Dictionary = _seen[best]; _last_foe = best; _last_seen = _time
	s.point = _body_points(best)[s.part]        # track between scans
	hands.engage(s.point, s.radius, _time - s.since, delta)
	if QA.args.get("story") == "2" and Engine.get_process_frames() % 12 == 0: print("AIM %6.2f %s part %d at %.1f m, off %.1f deg, bore %.1f, sights %.2f, rounds %d+%d, state %d, lean %.1f, blocked %.2f" % [mission.elapsed, best.name, s.part, eye().distance_to(s.point), hands.error_deg, hands.bore_error(s.point), rig.aim_fraction, rig.ammo_in_magazine, rig.ammo_spare, rig.state, _lean, rig.muzzle_blocked()])
	cmd.lean = _lean
	var gap := feet().distance_to(best.global_position)
	_jam = _jam + delta if rig.muzzle_blocked() > 0.4 else maxf(_jam - delta * 2.0, 0.0)
	if _jam > 0.12:                       # the barrel is against a wall or a door frame: step back, then around it
		cmd.lean = _lean if _jam < 0.7 else 0.0; cmd.move = Vector2(-_lean * 0.3, -0.9) if _jam < 0.7 else Vector2(_lean * 0.6, 0.8)
		if _jam > 1.6: _jam = 0.0
	elif gap < 1.6: cmd.move = Vector2(0, -0.7)
	elif gap > 9.0: cmd.crouch = true
	return true

func _use_or_look(delta: float) -> void:
	cmd.lean = _lean
	var thing := _reachable()
	if thing != Vector3.INF:
		hands.look_at(thing, delta)
		if hands.error_deg < 5.0 and is_instance_valid(focus):
			cmd.interact_held = true
			if _press <= 0.0: _press = 1.0 + focus.hold_seconds; cmd.interact_pressed = true
		return
	if _threat and _threat_walk < 14.0: hands.look_at(_corner_or(_threat), delta); cmd.aim = _threat_walk < 9.0 or doing == "hold"; _maybe_flash()
	elif legs.goal != Vector3.INF and not legs.arrived: hands.look_at(legs.outlook(), delta, 0.7)
	elif _threat: hands.look_at(_threat.global_position + Vector3.UP * 1.3, delta, 0.7)
	cmd.crouch = doing == "hold" and legs.arrived and _threat_walk < 20.0

## Hidden foe: aim at the place where the way to it leaves the view, at chest height.
func _corner_or(foe: Node3D) -> Vector3:
	var p := NavigationServer3D.map_get_path(nav, feet(), foe.global_position, true); var from := eye(); var last := foe.global_position
	for i in range(1, p.size()):
		if not _clear(from, p[i] + Vector3.UP * 1.3): break
		last = p[i]
	return (last if last.distance_to(feet()) > 1.2 else foe.global_position) + Vector3.UP * 1.35

func _maybe_flash() -> void:
	if _flash_wait > 0.0 or _threat_walk > 9.0 or _threat_walk < 4.5 or hands.error_deg > 12.0: return
	_flash_wait = 25.0; cmd.utility = true
	if rig.utility_id == &"flash": _duck = 2.7; _duck_from = _threat.global_position

## Nobody watches his own flash go off: turn away and step back until it has.
func _shield_eyes(delta: float) -> bool:
	_duck -= delta
	if _duck <= 0.0 or _duck > 1.9 or not _seen.is_empty(): return false
	hands.look_at(eye() + (eye() - _duck_from) * Vector3(1, 0, 1), delta, 1.2); cmd.move = Vector2(0, 0.6) if _duck > 1.2 else Vector2.ZERO
	return true

## Something to use within arm's reach: the item or a supply.
func _reachable() -> Vector3:
	var goal: Node3D = null
	if doing == "item": goal = (mission.mode as ModeRecovery).item
	elif doing in ["supply", "fetch"]:
		for p: Node3D in _pickups():
			if goal == null or p.global_position.distance_to(eye()) < goal.global_position.distance_to(eye()): goal = p
	if goal == null or not is_instance_valid(goal): return Vector3.INF
	return goal.global_position + Vector3.UP * 0.06 if eye().distance_to(goal.global_position) < 2.1 else Vector3.INF

# ---------------------------------------------------------------- reporting
func _record() -> void:
	for k: String in ["sprint", "crouch", "aim", "fire_pressed", "reload", "utility", "vault", "interact_pressed"]:
		if cmd.get(k): used[k] = used.get(k, 0) + 1
	if cmd.lean != 0.0: used.lean = used.get("lean", 0) + 1

func statistics() -> Dictionary:
	var person := human.statistics() if human else {}
	return {person = person, used = used.keys(), walked_m = snappedf(legs.travelled, 0.1), doors = legs.doors_opened, door_failures = legs.doors_failed, stuck = legs.stuck_at.size(), stuck_at = legs.stuck_at.slice(0, 8).map(func(v: Vector3) -> Array: return [v.x, v.y, v.z])}

func explain() -> Dictionary:
	var out := {doing = doing, at = str(feet().snappedf(0.01)), goal = str(legs.goal.snappedf(0.01)), path_left = legs.remaining, visible = _seen.size(), health = player.health, focus = focus_name(), rounds = rounds, objective = str(mission.objective_state())}
	out.foes = foes().map(func(f: Node3D) -> String: return "%s %s %s" % [f.name, f.global_position.snappedf(0.1), f.get(&"state")])
	return out
