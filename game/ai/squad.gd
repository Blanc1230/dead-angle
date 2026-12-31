class_name Squad
extends RefCounted
## Voices and shared discipline: who says what, who hears it and when, and who may push or flank.
## A report is a rough position that reaches a companion after a delay, and only if the speaker lives to finish it.
const TALK := 15.0                      ## metres a normal voice carries along the walkable way
const SHOUT := 28.0
const LINES := {suspicious = 4, investigate = 3, nothing = 4, contact = 4, lost = 3, search = 3, push = 3, flank = 3, reload = 2, hurt = 3, retreat = 2, body = 3, door = 2, glass = 2, light = 2, gone = 2, beam = 2, flash = 2, decoy = 2, copy = 3, warn = 2, giveup = 3, suppress = 2, locked = 1, idle = 4, pair = 3}

class Report:
	var to: Enemy
	var from: Enemy
	var at := 0.0
	var position := Vector3.ZERO
	var confidence := 0.0
	var loud := false
	var active := false

var dir: AIDirector
var pushers: Array[Enemy] = []
var flankers: Array[Enemy] = []
var zone_claim: Array[Enemy] = []
var rooms := {}                         ## room index -> who waits there
var last_start := -1e6                  ## when somebody last began to push or flank
var last_line := -1e6
var said := {}                          ## category -> last variant, so lines do not repeat back to back
var _pool: Array[Report] = []

func _init(d: AIDirector) -> void:
	dir = d; zone_claim.resize(d.world.zone_pos.size())
	for i in 48: _pool.append(Report.new())

func tick(now: float) -> void:
	for r in _pool:
		if not r.active or r.at > now: continue
		r.active = false
		if is_instance_valid(r.to) and r.to.alive and is_instance_valid(r.from) and r.from.alive and in_voice_range(r.from, r.to, r.loud): r.to.receive_report(r.position, r.confidence, r.from)
		r.to = null; r.from = null

## Says a line. `urgent` lines ignore the pause between lines. Returns true when it was spoken.
func say(e: Enemy, category: StringName, urgent := false) -> bool:
	var now := dir.now
	if not e.alive or now - e.last_spoke < (0.8 if urgent else 3.5) or (not urgent and now - last_line < 1.4): return false
	if not urgent and e.rng.randf() > 0.25 + e.who.talk * 0.75: return false
	var n: int = LINES[category]; var i := e.rng.randi() % n
	if n > 1 and int(said.get(category, -1)) == i: i = (i + 1) % n
	said[category] = i; e.last_spoke = now; last_line = now
	Events.enemy_said.emit(e, StringName("AI_%s_%d" % [String(category).to_upper(), i + 1])); return true

## Passes a belief on to everybody who can hear the speaker; whether the voice really carries that far is decided when the words arrive.
func inform(e: Enemy, position: Vector3, error: float, confidence: float, loud: bool) -> int:
	var reached := 0; var c := e.difficulty.communication
	for o in dir.enemies:
		if o == e or not o.alive or e.rng.randf() > 0.25 + c * 0.75: continue
		if e.global_position.distance_to(o.global_position) > (SHOUT if loud else TALK): continue
		var r := _free()
		if r == null: return reached
		var a := e.rng.randf() * TAU; var err := (error + 1.0) * e.rng.randf_range(0.3, 1.2)
		r.to = o; r.from = e; r.active = true; r.loud = loud; r.at = dir.now + e.rng.randf_range(0.7, 1.5) + (1.0 - c) * e.rng.randf_range(0.0, 1.4)
		r.position = position + Vector3(cos(a) * err, 0, sin(a) * err); r.confidence = confidence * (0.55 + c * 0.35); reached += 1
	return reached

func in_voice_range(a: Enemy, b: Enemy, loud: bool) -> bool:
	var reach := SHOUT if loud else TALK
	if a.global_position.distance_to(b.global_position) > reach: return false
	return dir.world.trace(a.global_position, b.global_position) and dir.world.trace_length + dir.world.trace_doors * AIMap.DOOR_LOSS < reach

func _free() -> Report:
	for r in _pool:
		if not r.active: return r
	return null

# ---------------------------------------------------------------- tokens
func in_fight() -> int:
	var n := 0
	for o in dir.enemies: n += int(o.alive and o.brain.fighting())
	return n

## Going to look is a job for a few: the others keep their corners. How many does not grow with the size of the building: in the
## tower five came at once where the villa sends two or three, and nobody was left to wait for the player further in.
## `more` lets that many others come along, for a companion who calls out of a fight.
func may_hunt(e: Enemy, more := 0) -> bool:
	var going := 0; var alive := 0
	for o in dir.enemies:
		if not o.alive: continue
		alive += 1; going += int(o != e and o.state in [&"searching", &"investigating", &"repositioning"])
	return going < _party(e, alive) + more and (alive <= MissionPressure.FEW or _on_his_way(e) or _rested(e))
func _party(e: Enemy, alive: int) -> int: return maxi(1, roundi(minf(alive, AIDirector.SMALL_GROUP) * (0.12 + e.difficulty.communication * 0.22)))

## Nobody hurries to take the place of somebody who did not come back. A first party may leave at once; after that one more every
## minute or so. Without this they came one after the other to the place of the first shot until nobody was left to be found.
const PAUSE_LOW := 110.0                ## seconds until the next one dares, for people who hardly talk to each other
const PAUSE_HIGH := 50.0                ## and for a well led team
const ONE_TRIP := 60.0                  ## whatever somebody does within this time belongs to the same search and counts once
var _spent := 0.0                       ## people who have set out and whose place has not been filled since
var _spent_at := -1e6
var _sent := {}                         ## who -> when he was last on his way
func _open(e: Enemy) -> float: return maxf(_spent - (dir.now - _spent_at) / lerpf(PAUSE_LOW, PAUSE_HIGH, e.difficulty.communication), 0.0)
func _on_his_way(e: Enemy) -> bool: return dir.now - float(_sent.get(e, -1e6)) < ONE_TRIP
func _rested(e: Enemy) -> bool: return _party(e, int(AIDirector.SMALL_GROUP)) - _open(e) >= 1.0
func sent(e: Enemy) -> void:
	if not _on_his_way(e): _spent = minf(_open(e), _party(e, int(AIDirector.SMALL_GROUP))) + 1.0; _spent_at = dir.now
	_sent[e] = dir.now

## Somebody close by who has nothing better to do comes along, a few steps behind.
func find_partner(e: Enemy) -> Enemy:
	var best: Enemy = null; var least := 11.0
	for o in dir.enemies:
		if o == e or not o.alive or not (o.brain.calm() and o.brain.vigilance > 0.3 or o.state == &"alert") or o.brain.hunt.leader != null or o.home_stance == &"sit": continue
		var d := o.global_position.distance_to(e.global_position)
		if d < least and in_voice_range(e, o, false): least = d; best = o
	return best

## Who has the player in the sights, in the order in which they got there. The first ones shoot as well as they can; a well led team has
## more of them. For everybody further back companions stand in the way, noise and smoke hide the target, and nobody wants to hit a friend:
## they fire less often and less exactly. Without it five people in one hall were not danger but execution, while the rooms of the villa
## never let more than one or two see the player at once.
var _sights: Array[Enemy] = []
var _sights_at := {}                    ## enemy -> when he last had him in view
func crowding(e: Enemy) -> int:
	_sights_at[e] = dir.now
	for i in range(_sights.size() - 1, -1, -1):
		var o := _sights[i]
		if not is_instance_valid(o) or not o.alive or dir.now - float(_sights_at.get(o, -9.0)) > 1.2: _sights.remove_at(i); _sights_at.erase(o)
	if not _sights.has(e): _sights.append(e); _sights_at[e] = dir.now
	var q := e.difficulty.decision_quality; return maxi(_sights.find(e) - int(q > 0.5) - int(q > 0.85), 0)

func may_start() -> bool: return dir.now - last_start > 2.6

func take_push(e: Enemy) -> bool:
	if pushers.has(e): return true
	if not may_start() or pushers.size() + flankers.size() >= (1 if in_fight() < 4 else 2): return false
	flankers.erase(e); pushers.append(e); last_start = dir.now; return true

func take_flank(e: Enemy) -> bool:
	if flankers.has(e): return true
	if not may_start() or flankers.size() >= 1 or pushers.size() >= 2 or in_fight() < 2: return false
	pushers.erase(e); flankers.append(e); last_start = dir.now; return true

func release(e: Enemy) -> void: pushers.erase(e); flankers.erase(e)

func claim_zone(e: Enemy, z: int) -> void:
	drop_claims(e)
	if z >= 0: zone_claim[z] = e

func claimed_by_other(e: Enemy, z: int) -> bool:
	var o := zone_claim[z]; return o != null and is_instance_valid(o) and o != e and o.alive

func drop_claims(e: Enemy) -> void:
	for z in zone_claim.size():
		if zone_claim[z] == e: zone_claim[z] = null

func room_taken(e: Enemy, room: int) -> bool:
	var o: Variant = rooms.get(room); return is_instance_valid(o) and o != e and (o as Enemy).alive
func take_room(e: Enemy, room: int) -> void: leave_room(e); rooms[room] = e
func leave_room(e: Enemy) -> void:
	for r: int in rooms.keys(): if not is_instance_valid(rooms[r]) or rooms[r] == e: rooms.erase(r)

func forget(e: Enemy) -> void: release(e); drop_claims(e); leave_room(e); _sights.erase(e); _sights_at.erase(e); _sent.erase(e)

## Companions in the way of a shot: nobody fires through a friend.
func line_is_free(e: Enemy, from: Vector3, dir_n: Vector3, length: float) -> bool:
	for o in dir.enemies:
		if o == e or not o.alive: continue
		var to := o.global_position + Vector3.UP * 1.2 - from; var along := to.dot(dir_n)
		if along < 0.3 or along > length + 15.0: continue
		var off := to - dir_n * along
		if Vector2(off.x, off.z).length_squared() > pow(0.45 + along * 0.045, 2.0) or absf(off.y) > 1.2: continue
		if along < length + 0.5 or dir.world.clear(from, from + to, Layers.WORLD): return false      # also the friend behind the target
	return true
