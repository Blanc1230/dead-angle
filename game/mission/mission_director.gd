class_name MissionDirector
extends Node
## Runs one mission: places the player and the opponents, tracks objectives and statistics and
## decides the ending. The rules of each mode live in modes/. OWNER: mission.
const ENEMY_SCENE := "res://ai/enemy.tscn"
const RECOUNT := 0.5                ## seconds between checks that nobody was lost
const FALL_LIMIT := 12.0            ## metres below the lowest marker that count as out of the world
const EXIT_RADIUS := 1.7
const EXIT_TIME := 1.2              ## seconds inside the exit
const Briefing := preload("res://mission/mission_briefing.gd")
const DELAY := {&"complete": 1.4, &"died": 2.6, &"aborted": 0.0}
const TELLTALE := 7.0                  ## metres a noise must carry to be talked about in the whole building
var _trace := Vector3.INF              ## the last place where the player was heard or seen
var _trace_at := 0.0
var stats := {shots = 0, hits = 0, headshots = 0, kills = 0, damage_taken = 0.0, waves = 0, noise = 0}
var elapsed := 0.0
var config: MissionConfig
var map: MapRoot
var info: MapInfo
var difficulty: DifficultyData
var player: Player
var mode: MissionMode
var population: MissionPopulation
var briefing: Briefing
var start: Marker3D
var enemies_total := 0
var _alive: Array[Enemy] = []
var _bodies: Array[Enemy] = []
var _squad: Node3D                  ## parent of all opponents
var _running := false
var _ending: StringName = &""       ## complete, died or aborted once the outcome is known
var _countdown := 0.0
var _in_exit := 0.0
var _finished := false
var _recount := 0.0
var _health_seen := 100.0
var _hit_frame := -1
var _head_frame := -1
var _loud_at := -99.0
var _floor_y := 0.0
var _safe_place := Transform3D.IDENTITY
var _characters: Array = []         ## personalities still to hand out before any repeats

func setup(cfg: MissionConfig, map_root: MapRoot, player_node: Node) -> void:
	config = cfg; map = map_root; player = player_node; info = Game.maps[cfg.map_id]
	difficulty = cfg.difficulty if cfg.difficulty else Game.difficulty(&"regular")
	if not navigation_ready(map): push_error("Navigation of %s is not ready" % info.id)
	population = MissionPopulation.new(map)
	var ai := AIDirector.new(); ai.name = "AIDirector"; add_child(ai); ai.setup(map)
	_squad = Node3D.new(); _squad.name = "Opponents"; add_child(_squad)
	_floor_y = INF
	for m: Node3D in map.player_starts + map.enemy_spawns: _floor_y = minf(_floor_y, m.global_position.y)
	mode = _make_mode(); mode.name = "Mode"; mode.director = self; add_child(mode)
	start = population.choose_start(info.enemies_max, stream("start"))
	assert(start != null, "Map %s has no player start" % info.id)
	_safe_place = _free_place(start.global_transform); player.teleport(_safe_place)
	player.weapons.equip(Game.weapons[cfg.primary], Game.weapons[cfg.secondary], cfg.utility, difficulty)
	player.weapons.seed_with(stream("weapon").randi())
	briefing = Briefing.new(self); mode.prepare(); player.freeze(true)
	Events.weapon_fired.connect(_on_weapon_fired); Events.hit_registered.connect(_on_hit)
	Events.enemy_died.connect(_on_enemy_died); Events.noise.connect(_on_noise)
	Events.player_damaged.connect(_on_player_damaged); Events.player_died.connect(_on_player_died)
	Events.mission_started.connect(func(_c: MissionConfig) -> void: refresh_objective())

## The navigation server builds a new map on worker threads. Until that is done it answers with empty paths, or with
## the building that was just removed. Game waits for this before setup(); on a first start the threads are busy
## with shaders and it can take a while.
static func navigation_ready(m: MapRoot) -> bool:
	var nav := m.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(nav) == 0: return false
	var region := m.nav_region.get_rid(); var at := m.player_starts[0].global_position
	return NavigationServer3D.map_get_closest_point_owner(nav, at) == region and NavigationServer3D.map_get_path(nav, at, m.extraction_points[-1].global_position, true).size() > 1

## A start marker beside furniture must never trap the player, so the mesh, which keeps a body's width clear, decides.
func _free_place(at: Transform3D) -> Transform3D:
	var q := NavigationServer3D.map_get_closest_point(map.get_world_3d().navigation_map, at.origin); var off := Vector2(q.x - at.origin.x, q.z - at.origin.z).length()
	if off > 0.03 and off < 1.5 and absf(q.y - at.origin.y) < 0.6: at.origin.x = q.x; at.origin.z = q.z
	return at

func _make_mode() -> MissionMode:
	if config.training: return ModeTraining.new()
	match config.mode:
		&"recovery": return ModeRecovery.new()
		&"survival": return ModeSurvival.new()
	return ModeClearance.new()

func begin() -> void:
	player.freeze(false); _health_seen = player.health; _running = true
	mode.begin(); refresh_objective()

func _physics_process(delta: float) -> void:
	if not _running: return
	if _ending != &"":
		_countdown -= delta
		if _countdown <= 0.0: _finish()
		return
	elapsed += delta; _health_seen = player.health
	mode.tick(delta)
	_recount -= delta
	if _recount <= 0.0: _recount = RECOUNT; _audit()

## Every random choice has its own stream, so adding one never changes the others.
func stream(tag: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new(); r.seed = hash("%d/%s" % [config.rng_seed, tag]); return r

# ---------------------------------------------------------------- opponents
func living() -> Array[Enemy]: return _alive
func outcome() -> StringName: return _ending
func enemies_left() -> int: return _alive.size()

func head_count() -> int: return MissionPopulation.head_count(info, difficulty, stream("count"))

## Fills the map for clearance and recovery. Returns the number of opponents.
func populate(count: int, focus: Variant = null) -> int:
	var rng := stream("population")
	var spots := population.choose_spawns(count, start.global_position, rng, focus)
	if spots.size() < count: push_warning("%s: %d opponents wanted, only %d hidden places from start %s" % [info.id, count, spots.size(), start.name])
	if spots.is_empty(): push_error("%s: no hidden place at all from start %s, the furthest ones are used" % [info.id, start.name]); spots = population.furthest(count, start.global_position)
	for s in spots: spawn_enemy(s, rng)
	return spots.size()

func spawn_enemy(spot: EnemySpawn, rng: RandomNumberGenerator) -> Enemy:
	var own := RandomNumberGenerator.new(); own.seed = rng.randi()
	var e: Enemy = (load(ENEMY_SCENE) as PackedScene).instantiate(); e.name = "Enemy%02d" % enemies_total
	_squad.add_child(e); e.global_transform = spot.global_transform; e.reset_physics_interpolation()
	e.setup(spot, difficulty, own, _personality(rng))
	enemies_total += 1; _alive.append(e); _bodies.append(e)
	return e

## Removes the oldest bodies out of the player's sight, so long survival games stay within budget.
func clear_bodies(keep: int) -> void:
	var fallen: Array[Enemy] = []
	for b in _bodies:
		if is_instance_valid(b) and not b in _alive: fallen.append(b)
	var eye := player.eye_position()
	for b in fallen.slice(0, maxi(fallen.size() - keep, 0)):
		if not population.visible_from(eye, b.global_position): _bodies.erase(b); _dismiss_body(b); b.queue_free()

## Hands the visible figure back to its pool; a ragdoll that is still falling would otherwise be lost.
func _dismiss_body(e: Enemy) -> void:
	if e.body and is_instance_valid(e.body) and e.body.has_method(&"recycle"): e.body.call(&"recycle")

## Called once by Game before the world is freed. Nothing of this mission may run or be borrowed afterwards.
func dismiss() -> void:
	_running = false; set_physics_process(false); process_mode = Node.PROCESS_MODE_DISABLED
	for b in _bodies:
		if is_instance_valid(b): _dismiss_body(b)
	_bodies.clear(); _alive.clear()

## Every temperament appears before one repeats; nervous people are common on easy levels, veterans on hard ones.
func _personality(rng: RandomNumberGenerator) -> StringName:
	if _characters.is_empty():
		_characters = MissionPopulation.shuffled(Personality.IDS, rng)
		var q := difficulty.decision_quality
		if rng.randf() < absf(q - 0.6) * 2.0: _characters.append(&"experienced" if q > 0.6 else &"nervous")
	return _characters.pop_back()

func _on_enemy_died(enemy: Node, hit: DamageInfo) -> void:
	var i := _alive.find(enemy)
	if i < 0: return
	_alive.remove_at(i)
	if hit == null or hit.source == null or hit.source.get_parent() != _squad: stats.kills += 1
	if _ending == &"": mode.on_enemy_down(enemy, _alive.size())

## Nobody may be lost: a freed or fallen opponent would leave a mission that cannot end.
func _audit() -> void:
	for i in range(_alive.size() - 1, -1, -1):
		if not is_instance_valid(_alive[i]) or not _alive[i].alive:
			push_error("An opponent disappeared without Events.enemy_died"); _alive.remove_at(i); mode.on_enemy_down(null, _alive.size())
		elif _alive[i].global_position.y < _floor_y - FALL_LIMIT:
			push_error("%s fell out of the world" % _alive[i].name)
			_alive[i].global_position = population.on_mesh(_alive[i].global_position); _alive[i].reset_physics_interpolation()
	var p := player.global_position
	if p.y < _floor_y - FALL_LIMIT: push_error("The player fell out of the world"); player.teleport(_safe_place)
	elif p.distance_to(population.on_mesh(p)) < 0.35: _safe_place = Transform3D(Basis.IDENTITY, p)

# ---------------------------------------------------------------- help for the modes
## A walkable point within `radius` of `centre`; the centre itself for radius 0.
func point_near(centre: Vector3, radius: float, rng: RandomNumberGenerator) -> Vector3:
	for i in 8:
		var p := population.on_mesh(centre + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * radius)
		if absf(p.y - centre.y) < 1.5 and population.walk(p, centre) < maxf(radius * 2.5, 3.0): return p
	return population.on_mesh(centre)

## Where somebody would go who was told about the intruder: to the last place where he was heard or seen, the vaguer the longer ago. When
## that is too long ago, to some room in this part of the building. `searched` 0..1 is how much of it the others have been through already:
## what is left gets smaller, but nobody is ever told the place itself.
func rumour(rng: RandomNumberGenerator, searched := 0.0) -> Vector3:
	for e in _alive:
		var ago := e.now() - e.senses.seen_time
		if ago < elapsed - _trace_at or _trace == Vector3.INF and ago < elapsed: _trace = e.senses.seen_at; _trace_at = elapsed - ago
	if _trace != Vector3.INF and elapsed - _trace_at < 40.0: return point_near(_trace, 3.0 + (elapsed - _trace_at) * 0.15, rng)
	var rooms := map.rooms.filter(func(r: RoomVolume) -> bool: return not r.exterior and r.global_position.distance_to(player.global_position) < lerpf(24.0, 8.0, searched))
	for r: RoomVolume in MissionPopulation.shuffled(rooms, rng):
		var p := population.on_mesh(r.global_position - Vector3.UP * r.size.y * 0.45)
		if r.contains(p + Vector3.UP) and population.walk(p, player.global_position) < INF: return p
	return point_near(player.global_position, 10.0, rng)

## Somebody who comes in later: he takes the building as he finds it and goes where the trouble is said to be.
func send_in(spot: EnemySpawn, rng: RandomNumberGenerator, searched := 0.0) -> Enemy:
	var e := spawn_enemy(spot, rng); e.take_as_it_is(); e.assault(rumour(rng, searched)); return e

func nearest_exit() -> Marker3D: return nearest_exit_to(player.global_position)
func nearest_exit_to(p: Vector3) -> Marker3D:
	var best: Marker3D = null; var least := INF
	for m in map.extraction_points:
		var d := population.walk(p, m.global_position)
		if best == null or d < least: least = d; best = m
	return best

## Call every tick once leaving is allowed: true when the player has stood in an exit for a moment.
func has_left(delta: float) -> bool:
	var p := player.global_position; var inside := false
	for m in map.extraction_points:
		var o := m.global_position - p
		if absf(o.y) < 1.6 and Vector2(o.x, o.z).length() <= EXIT_RADIUS: inside = true
	_in_exit = _in_exit + delta if inside else 0.0
	return _in_exit >= EXIT_TIME

## A voice in the ear, shown as a subtitle. `local` prefers a line about this building.
func radio(key: String, local := true) -> void:
	var own := StringName("%s_%s" % [key, String(info.id).to_upper()]); AudioDirector.play_flat(&"voice_radio", 3.0)
	Events.subtitle.emit((own if tr(own) != String(own) else StringName(key + "_ANY")) if local else StringName(key), 5.0)

## Lets the player hear where a restless opponent is.
func make_audible(enemy: Enemy) -> void:
	if AIDirector.current and AIDirector.current.squad: AIDirector.current.squad.say(enemy, &"idle", true)

func refresh_objective() -> void:
	if not _running: return
	var o := mode.objective(); Events.objective_updated.emit(o.key, o.done, o.total, o.position)

## Everything the briefing screen shows, translated: {place, time, conditions, story, task, opposition, observation, unknown, item}.
func briefing_text() -> Dictionary: return briefing.text()

func objective_state() -> Dictionary:
	if mode == null: return {}
	var out := mode.objective()
	out.merge({mode = &"training" if config.training else config.mode, enemies_left = _alive.size(), enemies_total = enemies_total, elapsed = elapsed, ending = _ending}, true)
	out.merge(mode.details(), true)
	return out

# ---------------------------------------------------------------- statistics
func _on_weapon_fired(_data: WeaponData, by: Node) -> void:
	if by == player: stats.shots += 1

## Several pellets of one shell count as one hit, so accuracy never exceeds 100 %.
func _on_hit(zone: StringName, _killed: bool) -> void:
	var f := Engine.get_physics_frames()
	if f != _hit_frame: _hit_frame = f; stats.hits += 1
	if zone == &"head" and f != _head_frame: _head_frame = f; stats.headshots += 1

## Counts the moments that told the whole building where the player is.
func _on_noise(at: Vector3, loudness: float, kind: StringName, by: Node) -> void:
	if by == player and _running and loudness >= TELLTALE and kind != &"impact": _trace = at; _trace_at = elapsed
	if by != player or loudness < MissionScoring.LOUD or not _running: return
	if elapsed - _loud_at > MissionScoring.LOUD_GAP: stats.noise += 1
	_loud_at = elapsed

func _on_player_damaged(_info: DamageInfo, health: float) -> void:
	stats.damage_taken += maxf(_health_seen - maxf(health, 0.0), 0.0); _health_seen = health; _trace = player.global_position; _trace_at = elapsed

# ---------------------------------------------------------------- ending
func _on_player_died(_info: DamageInfo) -> void: end(&"died")

func abort() -> void: end(&"aborted")

## The only way out. The first reason wins, except that dying before the result is shown always counts:
## the player must never read "complete" over their own body.
func end(reason: StringName) -> void:
	if _finished or not _running: return
	if _ending != &"" and not (reason == &"died" and _ending == &"complete"):
		if reason == &"aborted": _finish()          # leaving during the last moments keeps the outcome
		return
	_ending = reason; _countdown = DELAY[reason]
	if reason == &"aborted": _finish()

## The result of a mission that is abandoned without a result sheet; empty when it already has one. Whoever has died stays dead.
func given_up() -> Dictionary:
	if _finished or not _running: return {}
	if _ending == &"": _ending = &"aborted"
	_finished = true; _running = false; return result()

func _finish() -> void:
	if _finished: return
	_finished = true; _running = false
	player.freeze(true)
	Game.finish_mission(result())

func result() -> Dictionary:
	var p := mode.progress(); var rounds := 0
	for w in player.weapons.slots:
		if w: rounds += w.magazine + w.spare + int(w.chambered)
	var r := {
		success = _ending == &"complete", reason = String(_ending), map = info.id, mode = &"training" if config.training else config.mode, difficulty = difficulty.id,
		time = elapsed, shots = stats.shots, hits = stats.hits, headshots = stats.headshots, kills = stats.kills,
		enemies_total = maxi(enemies_total, mode.planned_enemies()), damage_taken = stats.damage_taken,
		health_left = maxf(player.health, 0.0), ammo_left = rounds,
		objectives_done = p.x, objectives_total = p.y, waves = mode.waves_done(), noise = stats.noise, score = 0, grade = "D", new_best = false, breakdown = [],
	}
	mode.adjust(r); MissionScoring.evaluate(r)
	return r
