class_name AIDirector
extends Node
## Runs every opponent from one place: bodies every physics tick, senses and thoughts in small slices ordered
## by urgency and distance. Also owns what the opponents share: map knowledge, voices, evidence and sounds.
## The mission adds one node of this class; Enemy creates it when the mission did not.
const SOUNDS_PER_TICK := 3
const WAITING: Array[int] = [Game.State.LOADING, Game.State.BRIEFING, Game.State.RESULTS, Game.State.MENU]

class Evidence:
	var id := 0
	var kind: StringName
	var position := Vector3.ZERO
	var height := 1.0
	var reach := 14.0
	var time := 0.0
	var door: Node
	var room: StringName

class Sound:
	var to: Enemy
	var at := 0.0
	var position := Vector3.ZERO
	var loudness := 0.0
	var kind: StringName
	var source: Node
	var active := false

static var current: AIDirector
var world: AIMap
var squad: Squad
var enemies: Array[Enemy] = []
var evidence: Array[Evidence] = []
var now := 0.0                               ## seconds of simulated time, unaffected by pausing
var enabled := true
var budget_us := 700                         ## for senses and thoughts, per physics tick
var lod := true                              ## update rates follow the distance to the camera; the omniscience test turns it off
var stats := {ticks = 0, total_us = 0, move_us = 0, think_us = 0, worst_us = 0, body_us = 0, late = 0, relocations = 0, stuck = 0}
var _sounds: Array[Sound] = []
var _next_id := 1
var _door_usual := {}                        ## door -> how everybody remembers it
var _turn := 0
var _tick := 0
var _looks: Array[int] = []                  ## appearances still to hand out before one repeats
var _last_shot := {}                         ## source instance id -> time, so automatic fire counts as one event

static func ensure(near: Node) -> AIDirector:
	if current and is_instance_valid(current) and current.is_inside_tree(): return current
	var d := AIDirector.new(); d.name = "AIDirector"; near.add_child(d); return d

func _enter_tree() -> void:
	current = self
	for i in 96: _sounds.append(Sound.new())

func _exit_tree() -> void:
	if current == self: current = null

func _ready() -> void:
	Events.noise.connect(_on_noise); Events.door_changed.connect(_on_door); Events.glass_broken.connect(_on_glass)
	Events.light_switched.connect(_on_light); Events.flash_detonated.connect(_on_flash)
	if world == null and Game.map: setup(Game.map)
	if QA.args.has("ai-debug"): add_child(AIDebug.new())

## Prepares the map knowledge (about 15 ms for 400 square metres). Call while loading.
func setup(map: MapRoot) -> void:
	if world and world.map == map: return
	world = AIMap.new(); world.build(map); squad = Squad.new(self)
	if world.cells.is_empty(): push_error("AIDirector: no walkable cells on %s. The navigation map must be synchronised before setup()." % map.map_id)

## The same difficulty has to feel the same on every map. In a villa seven people wait, in the tower sixteen, and during a long assault
## forty come one after the other: with so many the single one is less of a marksman and reacts a little later. Damage, health and the
## rules of sight and hearing never change. Without a mission (test maps) everything stays as it is written in the data.
const SMALL_GROUP := 9.0
var _level: DifficultyData
var _level_of: DifficultyData
func level_for(d: DifficultyData) -> DifficultyData:
	var m := get_parent() as MissionDirector
	if d == null or m == null or m.config == null or m.config.training or d.id == &"custom": return d      # whoever sets a number himself gets that number
	if _level_of == d: return _level
	var f := crowd_factor(maxi(m.head_count(), maxi(m.enemies_total, m.mode.planned_enemies() if m.mode else 0)))
	_level_of = d; _level = d.duplicate(); _level.aim_error_deg *= f; _level.aim_settle_time *= sqrt(f); _level.reaction_mean *= sqrt(f); return _level
static func crowd_factor(people: int) -> float: return clampf(pow(people / SMALL_GROUP, 0.55), 1.0, 2.2)

func register(e: Enemy) -> void:
	enemies.append(e); Events.enemy_spawned.emit(e)

func unregister(e: Enemy) -> void:
	enemies.erase(e)
	if squad: squad.forget(e)
	if e.nav: e.nav.stop()
	for i in world.cover_user.size():
		if world.cover_user[i] == e: world.cover_user[i] = null

## Nobody meets his double: every appearance is dealt once before any comes back.
func deal_look(rng: RandomNumberGenerator) -> int:
	if _looks.is_empty():
		for i in BodyLook.LOOKS.size(): _looks.insert(rng.randi_range(0, i), i)
	return _looks.pop_back()

func alive_count() -> int:
	var n := 0
	for e in enemies: n += int(e.alive)
	return n

func _physics_process(dt: float) -> void:
	if not enabled or world == null or Game.state in WAITING: return
	var t0 := Time.get_ticks_usec(); now += dt
	_tick += 1; _probed = t0
	for e in enemies:
		if (_tick + e.order) % e.pace == 0:
			e.move_tick(dt * e.pace)
			if spikes: _probe(e, "move")
	var t1 := Time.get_ticks_usec(); _serve_sounds(); squad.tick(now); _probed = Time.get_ticks_usec()
	var n := enemies.size(); var start := _turn; var deadline := t1 + budget_us
	for i in n:                              # round robin from where the last tick stopped, so nobody starves
		var e := enemies[(start + i) % n]
		if not e.alive or e.next_slice > now: continue
		e.slice(now)
		if spikes: _probe(e, "think")
		if Time.get_ticks_usec() > deadline: _turn = (start + i + 1) % n; stats.late += 1; break
	var t2 := Time.get_ticks_usec()
	stats.ticks += 1; stats.move_us += t1 - t0; stats.think_us += t2 - t1; stats.total_us += t2 - t0; stats.worst_us = maxi(stats.worst_us, t2 - t0)

## --ai-spikes prints every single step that took longer than 2 ms.
var spikes := QA.args.has("ai-spikes")
var _probed := 0
func _probe(e: Enemy, what: String) -> void:
	var t := Time.get_ticks_usec(); var spent := t - _probed
	if spent > 2000 and _probed > 0: print("AI_SPIKE %.1f ms %s %s %s at %s door %d/%d %s" % [spent / 1000.0, what, e.name, e.state, e.global_position.snappedf(0.1), e.nav.door, e.nav.door_step, e.brain.log_line])
	_probed = t

func _process(dt: float) -> void:
	if not enabled or world == null: return
	var t := Time.get_ticks_usec()
	for e in enemies: e.drive_body(dt)
	stats.body_us += Time.get_ticks_usec() - t

# ---------------------------------------------------------------- sounds
func _on_noise(position: Vector3, loudness: float, kind: StringName, source: Node) -> void:
	if world == null: return
	var sid := source.get_instance_id() if source else 0
	if kind == &"shot":
		var last: float = _last_shot.get(sid, -1.0); _last_shot[sid] = now
		if last >= 0.0 and now - last < 0.4: return
	for e in enemies:
		if not e.alive or e == source: continue
		var d := e.global_position.distance_to(position)
		if d > loudness * e.difficulty.hearing * e.who.ears(): continue
		for s in _sounds:
			if s.active: continue
			s.active = true; s.to = e; s.at = now + d / 340.0 + e.rng.randf_range(0.03, 0.14); s.position = position; s.loudness = loudness; s.kind = kind; s.source = source
			break

func _serve_sounds() -> void:
	var left := SOUNDS_PER_TICK
	for s in _sounds:
		if not s.active or s.at > now: continue
		s.active = false
		if is_instance_valid(s.to) and s.to.alive: s.to.hear(s.position, s.loudness, s.kind, s.source if is_instance_valid(s.source) else null)
		s.to = null; s.source = null; left -= 1
		if left == 0: return

# ---------------------------------------------------------------- evidence
func add_evidence(kind: StringName, position: Vector3, height: float, reach: float, door: Node = null) -> Evidence:
	var v := Evidence.new(); v.id = _next_id; _next_id += 1; v.kind = kind; v.position = position; v.height = height; v.reach = reach; v.time = now; v.door = door
	if evidence.size() > 40: evidence.pop_front()
	evidence.append(v); return v

func _on_door(door: Node, opened: bool, by: Node) -> void:
	for i in range(evidence.size() - 1, -1, -1):
		if evidence[i].door == door: evidence.remove_at(i)
	if by is Enemy or not (door is Node3D): _door_usual[door] = opened; return      # companions open doors all day long
	if not _door_usual.has(door): _door_usual[door] = not opened
	if _door_usual[door] == opened: return                                        # back the way it was: nothing to notice
	add_evidence(&"door", (door as Node3D).global_position, 1.2, 13.0, door)

func _on_glass(position: Vector3, by: Node) -> void:
	if not by is Enemy: add_evidence(&"glass", Vector3(position.x, position.y - 1.0, position.z), 0.8, 11.0)

var _light_usual := {}                  ## room -> how its light was before the player touched the switch
func _on_light(room_id: StringName, on: bool, by: Node) -> void:
	if by == null or by is Enemy or world == null: return                         # nobody suspects the house or a companion
	for i in range(evidence.size() - 1, -1, -1):
		if evidence[i].room == room_id: evidence.remove_at(i)
	if not _light_usual.has(room_id): _light_usual[room_id] = not on
	if _light_usual[room_id] == on: return
	for r in world.map.rooms:
		if r.room_id != room_id: continue
		var v := add_evidence(&"lit" if on else &"light", r.global_position - Vector3.UP * minf(r.size.y * 0.5, 1.5), 1.2, 16.0); v.room = room_id
		for e in enemies:
			if e.alive and r.contains(e.global_position + Vector3.UP): e.senses.know(v.id); e.brain.on_room_light(on)

func _on_flash(position: Vector3, radius: float, _by: Node) -> void:
	for e in enemies:
		if e.alive:
			var s := e.senses.on_flash(position, radius)
			if s > 0.0: e.stun(s)

func on_enemy_died(e: Enemy) -> void:
	squad.forget(e)
	var v := add_evidence(&"body", e.global_position, 0.25, 15.0)
	for o in enemies:
		if o.alive and o != e and o.senses.can_see(e.global_position + Vector3.UP * 1.2, 80.0, 25.0): o.senses.know(v.id); o.brain.on_companion_down(e.global_position, true)
