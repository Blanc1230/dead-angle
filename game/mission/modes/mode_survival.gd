class_name ModeSurvival
extends MissionMode
## Five assaults, each with its own way of coming, pauses that are short enough to be tense and long enough to
## resupply, then a way out that does not stay quiet for ever.
const PLAN: Array[Dictionary] = [     ## share: size between the smallest and the largest group, ways: sides used at once, back: part that waits
	{share = 0.0, ways = 1, back = 0.0}, {share = 0.25, ways = 1, back = 0.0}, {share = 0.5, ways = 2, back = 0.4},
	{share = 0.72, ways = 2, back = 0.4, dark = true}, {share = 1.0, ways = 9, back = 0.35},
]
const MAX_ALIVE := 10               ## the rest of a large wave enters as the first ones fall
const MAX_BODIES := 12
const USUAL := 27.0                 ## opponents of all five waves in the villa
const FIRST_REST := 16.0
const WARNING := 6.0                ## seconds before a wave: somebody speaks where they gather
const CALL_GAP := 0.9               ## seconds between the calls from two sides
const CALL_LEVEL := -8.0            ## dB: about as loud as somebody who walks in the next room
const BACK_AFTER := 26.0            ## the second group comes at the latest now
const QUIET := 28.0                 ## seconds to leave before the last ones follow
const DARK_ROOMS := 8
const ENDLESS_GROWTH := 1.12
@export var endless := false        ## no menu entry offers it; every rule below already supports it
var wave := 0
var resting := true
var leaving := false
var _rest := 0.0
var _age := 0.0                     ## seconds since this assault began
var _sent := {}                     ## who -> when he was last pointed somewhere
var _queue := 0                     ## opponents of the first group still to enter
var _back := 0                      ## opponents of the second group, on another side
var _back_time := 0.0
var _entry := 0.0
var _refresh := 0.0
var _told := -1
var _warned := false
var _planned := 0
var _ways: Array[Dictionary] = []   ## {side, spawns}: where this wave comes from
var _last_sides: Array[Vector3] = []
var _pressure: MissionPressure
var _rng: RandomNumberGenerator
var _supplies: MissionSupplies

func prepare() -> void:
	_rng = director.stream("waves"); _pressure = MissionPressure.new(director, 40.0); _supplies = MissionSupplies.new(director)
	_planned = all_waves(director.info, director.difficulty)
	_supplies.carried(_planned, USUAL)
	_choose_ways(1)

func begin() -> void: _start_rest(FIRST_REST)

## From a scouting pair to well past the usual garrison, then compound growth when endless.
func wave_size(n: int) -> int: return size_of(director.info, director.difficulty, n)
static func size_of(info: MapInfo, d: DifficultyData, n: int) -> int:
	var share: float = PLAN[mini(n, PLAN.size()) - 1].share
	return maxi(roundi(lerpf(info.enemies_min * 0.45, info.enemies_max * 0.52, share) * d.population * pow(ENDLESS_GROWTH, maxi(n - PLAN.size(), 0))), 2)
## Everybody who comes in the planned waves of this building.
static func all_waves(info: MapInfo, d: DifficultyData) -> int:
	var sum := 0
	for i in PLAN.size(): sum += size_of(info, d, i + 1)
	return sum
func total_waves() -> int: return 0 if endless else PLAN.size()

## The sides for wave n: those that the last wave did not use come first, so nobody can watch one door all evening.
func _choose_ways(n: int) -> void:
	var all := director.population.routes(director.player.global_position); var want: int = PLAN[(n - 1) % PLAN.size()].ways
	for r in all:
		r.cost = _rng.randf() * 0.5 - minf(r.spawns.size(), 3) * 0.1
		for s in _last_sides: r.cost += maxf(s.dot(r.side), 0.0) * 2.0
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.cost < b.cost)
	_ways = all.slice(0, want); _last_sides.assign(_ways.map(func(r: Dictionary) -> Vector3: return r.side))

## Where the first group gathers, for the briefing.
func first_entry() -> Vector3: return (_ways[0].spawns[0] as Node3D).global_position if not _ways.is_empty() else director.player.global_position

func tick(delta: float) -> void:
	if leaving: _leave(delta); return
	if resting:
		_rest -= delta
		if ceili(_rest) != _told: _told = ceili(_rest); Events.wave_changed.emit(wave + 1, total_waves(), true, maxf(_rest, 0.0))
		if _rest <= WARNING and not _warned: _warn()
		if _rest <= 0.0: _start_wave()
		return
	_entry -= delta; _back_time -= delta; _age += delta
	if _queue > 0 and _entry <= 0.0 and director.enemies_left() < MAX_ALIVE: _queue -= _enter(mini(_queue, 2), 0)
	elif _back > 0 and _entry <= 0.0 and director.enemies_left() < MAX_ALIVE and (_back_time <= 0.0 or director.enemies_left() <= _back): _back -= _enter(mini(_back, 2), 1)
	_refresh -= delta
	if _refresh <= 0.0: _refresh = _rng.randf_range(9.0, 14.0); _press()
	if _queue + _back == 0: _pressure.tick(delta)

func _start_rest(seconds: float) -> void:
	resting = true; _rest = seconds; _told = -1; _warned = false
	if wave > 0: _supplies.deliver(wave)
	director.refresh_objective()

## An attentive player hears from which side they will come: the call comes out of the direction in which their way begins where
## he stands now, and no wall swallows it. Two sides call one after the other, or nobody could tell them apart.
func _warn() -> void:
	_warned = true
	if wave > 0: _choose_ways(wave + 1)
	for i in _ways.size():
		if i == 0: _call(_ways[0].spawns[0])
		else: get_tree().create_timer(i * CALL_GAP, false).timeout.connect(_call.bind(_ways[i].spawns[0]))
func _call(where: Node3D) -> void:
	var side := director.population.side_to(director.player.global_position, where.global_position); var ear := director.player.eye_position(); var room := director.map.room_at(ear)
	AudioDirector.play_from(&"voice_radio", side, CALL_LEVEL if room and not room.exterior else 0.0); Events.overheard.emit(ear + side * 8.0, INF, &"voice", null)      # in the open it has to come through the rain

func _start_wave() -> void:
	wave += 1; resting = false; _age = 0.0; _sent.clear(); var size := wave_size(wave); var plan := PLAN[mini(wave, PLAN.size()) - 1]
	_back = floori(size * plan.back); _queue = size - _back; _back_time = BACK_AFTER; _entry = 0.0; _refresh = 12.0
	if plan.get("dark", false): _darken()
	_pressure.calm(); Events.wave_changed.emit(wave, total_waves(), false, 0.0); director.refresh_objective()
	director.clear_bodies(MAX_BODIES)

## Somebody reaches the switches first. They still work: light is a decision, for both sides.
func _darken() -> void:
	var rooms: Array = director.map.rooms.filter(func(r: RoomVolume) -> bool: return r.lights_on and not r.exterior); var from := director.player.global_position; var done := 0
	rooms.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
	var switches := director.map.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is LightSwitch and (n as LightSwitch).is_on())
	for r: RoomVolume in rooms:
		for s: LightSwitch in switches:
			if s.room == r and done < DARK_ROOMS: s.set_on(false); done += 1; break

## A pair at most enters at one moment. With every door of a side watched the group takes another one, and with all of
## them watched it waits until the player turns away. Returns how many came in.
func _enter(count: int, group: int) -> int:
	var eye := director.player.eye_position(); var way: Array = _ways[(group + _rng.randi() % maxi(_ways.size() - 1, 1)) % _ways.size()].spawns if _ways.size() > 1 else (_ways[0].spawns if _ways.size() == 1 else [])
	var spots := director.population.choose_wave_spawns(count, eye, _rng, way)
	if spots.is_empty(): spots = director.population.choose_wave_spawns(count, eye, _rng)
	_entry = _rng.randf_range(1.2, 3.2) if not spots.is_empty() else 0.7
	for s in spots: _sent[director.send_in(s, _rng, _searched())] = _age
	return spots.size()

## Attackers that lost the trail talk to each other and try the last place where he was noticed, so a wave keeps its momentum.
## Who has just been sent somewhere is left to look round there first.
func _press() -> void:
	for e in director.living():
		if _age - float(_sent.get(e, -99.0)) > 24.0 and _rng.randf() < 0.35 + 0.1 * mini(wave, 5): _sent[e] = _age; e.assault(director.rumour(_rng, _searched()))
func _searched() -> float: return clampf(0.3 + _age / 70.0, 0.0, 1.0)

## After the last wave: walk out. Whoever stays too long is followed by a last small group.
func _leave(delta: float) -> void:
	if director.has_left(delta): director.end(&"complete"); return
	_rest -= delta; _entry -= delta
	if _rest <= 0.0 and _queue > 0 and _entry <= 0.0: _queue -= _enter(mini(_queue, 2), 0)
	if _rest <= 0.0 and not _warned: _warned = true; director.radio("INFO_PURSUIT", false)

func on_enemy_down(_enemy: Node, left: int) -> void:
	_pressure.calm(); director.refresh_objective()
	if left > 0 or _queue + _back > 0 or resting or leaving: return
	director.stats.waves = wave
	if not endless and wave >= PLAN.size():
		leaving = true; _rest = QUIET; _warned = false; _entry = 0.0; _queue = 2 + int(director.difficulty.decision_quality > 0.6); _choose_ways(1); director.refresh_objective()
	else: _start_rest(lerpf(20.0, 28.0, clampf(wave / 4.0, 0.0, 1.0)))

func waves_done() -> int: return director.stats.waves
func planned_enemies() -> int: return _planned if not endless else 0
func progress() -> Vector2i:
	if endless: return Vector2i(waves_done(), maxi(waves_done(), 1))
	return Vector2i(waves_done() + int(director.outcome() == &"complete"), PLAN.size() + 1)
func objective() -> Dictionary:
	if leaving: return {key = &"OBJ_SURVIVE_EXTRACT", done = waves_done(), total = PLAN.size() + 1, position = director.nearest_exit().global_position}
	var key := StringName("OBJ_SURVIVE_%d" % wave) if wave <= PLAN.size() else &"OBJ_SURVIVE_MORE"
	if resting: key = &"OBJ_SURVIVE_REST" if wave > 0 else &"OBJ_SURVIVE_PREPARE"
	return {key = key, done = waves_done(), total = 0 if endless else PLAN.size() + 1, position = _supplies.position() if resting else null}
func details() -> Dictionary: return {wave = wave, waves_total = total_waves(), resting = resting, seconds = maxf(_rest, 0.0), incoming = _queue + _back, leaving = leaving}
