class_name MissionPopulation
extends RefCounted
## Decides where the player starts and where opponents stand. A pure function of map, seed and
## difficulty: the same numbers always give the same mission.
const MIN_WALK := 9.0              ## metres on foot between the player's start and any opponent, in the villa
var clear_walk := MIN_WALK         ## the same for this building: where twice as many people live, the first ones are further away
const MIN_WAVE_WALK := 8.0
const EYE := 1.66
const SPACING := 1.1
const SMALL_GROUP := 6
const PARTY := Vector2i(2, 4)      ## people who start together
const SIDE_AT := 5.0               ## the side of an attack is read this far from the player
var map: MapRoot
var _nav: RID
var _space: PhysicsDirectSpaceState3D

func _init(m: MapRoot) -> void:
	map = m; _nav = m.get_world_3d().navigation_map; _space = m.get_world_3d().direct_space_state
	var info: MapInfo = Game.maps.get(m.map_id); if info: clear_walk = MIN_WALK * clampf(info.enemies_max / 12.0, 1.0, 1.8)

## Opponents for one mission. The map's published range always holds; difficulty moves both ends and the odds.
static func head_count(info: MapInfo, difficulty: DifficultyData, rng: RandomNumberGenerator) -> int:
	var low := maxi(info.enemies_min, roundi(info.enemies_min * difficulty.population))
	var high := clampi(roundi(info.enemies_max * difficulty.population), low, info.enemies_max)
	return low + roundi((high - low) * pow(rng.randf(), 1.0 / pow(difficulty.population, 2.0)))

# ---------------------------------------------------------------- measuring
func on_mesh(p: Vector3) -> Vector3: return NavigationServer3D.map_get_closest_point(_nav, p)

## Length of the shortest walk; INF when there is none.
func walk(a: Vector3, b: Vector3) -> float:
	var path := NavigationServer3D.map_get_path(_nav, a, b, true)
	if path.is_empty() or path[-1].distance_to(on_mesh(b)) > 0.6: return INF
	var d := 0.0
	for i in range(1, path.size()): d += path[i - 1].distance_to(path[i])
	return d

## True when any part of a standing person at `feet` can be seen from `eye`. Glass does not hide.
func visible_from(eye: Vector3, feet: Vector3) -> bool:
	for h: float in [1.62, 1.1, 0.45]:
		var q := PhysicsRayQueryParameters3D.create(eye, feet + Vector3.UP * h, Layers.SIGHT)
		if _space.intersect_ray(q).is_empty(): return true
	return false

## Places from which a standing or crouching player can lay hands on something at `at`: a free line within arm's reach.
## Empty for a spot inside a shelf or behind a pane, so nothing important is ever put there.
func reach_from(at: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array(); var top := at + Vector3.UP * 0.09
	for r: float in [0.7, 1.05, 1.4]:
		for i in 12:
			var a := TAU * i / 12.0; var p := on_mesh(at + Vector3(cos(a), 0, sin(a)) * r - Vector3.UP * minf(at.y - on_mesh(at).y, 1.4))
			if Vector2(p.x - at.x, p.z - at.z).length() > r + 0.25 or absf(p.y - at.y) > 1.7: continue
			for h: float in [EYE, 1.1]:
				var eye := p + Vector3.UP * h
				if eye.distance_to(top) > 1.9: continue
				var hit := _space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, top, Layers.SOLID))
				if hit.is_empty() or hit.position.distance_to(top) < 0.10: out.append(p); break
	return out

func usable(spawns: Array[EnemySpawn], start: Vector3, min_walk := clear_walk) -> Array[EnemySpawn]:
	var out: Array[EnemySpawn] = []; var eye := start + Vector3.UP * EYE
	for s in spawns:
		var p := s.global_position
		if p.distance_to(on_mesh(p)) > 0.7 or visible_from(eye, p): continue
		var w := walk(start, p)
		if w >= min_walk and w < INF: out.append(s)
	return out

# ---------------------------------------------------------------- choices
## A start with enough hidden, distant opponent positions. Order is random, so sessions differ.
func choose_start(need: int, rng: RandomNumberGenerator) -> Marker3D:
	var best: Marker3D = null; var most := -1
	for s: Marker3D in shuffled(map.player_starts, rng):
		var n := usable(map.enemy_spawns, s.global_position).size()
		if n >= need: return s
		if n > most: most = n; best = s
	return best

## Small parties of neighbours from many groups, so that the whole building has to be searched and no fight begins against six. (Whole
## groups of six stood in two or three rooms: the villa was empty after one exchange of fire, and on Level 38 one hall held them all.)
## `focus` attracts one party to a place.
func choose_spawns(count: int, start: Vector3, rng: RandomNumberGenerator, focus: Variant = null) -> Array[EnemySpawn]:
	var groups := {}; var chosen: Array[EnemySpawn] = []; var hidden := usable(map.enemy_spawns, start); _open = _in_sight_around(start, hidden); _open_left = maxi(1, roundi(count * 0.2))
	for s in hidden: groups.get_or_add(s.group, []).append(s)
	var loose: Array = groups.get(&"any", []); groups.erase(&"any")
	var names := groups.keys(); names.sort()
	var pull := {}
	for g: StringName in names:
		var weight := 0.0; var near := INF
		for s: EnemySpawn in groups[g]:
			weight += maxf(s.weight, 0.01)
			if focus is Vector3: near = minf(near, s.global_position.distance_to(focus))
		weight /= groups[g].size()
		pull[g] = pow(rng.randf(), 1.0 / weight) + (1.0 if near < 7.0 and rng.randf() < 0.75 else 0.0)
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return pull[a] > pull[b])
	var loners := mini(loose.size(), roundi(count * 0.2)) if not names.is_empty() else count
	for g: StringName in names: _take(chosen, groups[g], mini(chosen.size() + rng.randi_range(PARTY.x, PARTY.y), count - loners), rng)
	for left: int in [_open_left, 99]:                       # only when the building offers nothing else more of them stand in the open
		_open_left = mini(_open_left, left) if left < 99 else left; _take(chosen, loose, count, rng)
		for g: StringName in names: _take(chosen, groups[g], count, rng)
		if chosen.size() >= count: break
	return chosen

## Opponents who can be seen from somewhere within a few steps of the start. A lit glass house is looked through from its dark terrace: a
## mission there was over after a minute, because five of six stood in the picture before a door had been opened.
const AROUND := 10.0
var _open := {}
var _open_left := 0
func _in_sight_around(start: Vector3, spawns: Array[EnemySpawn]) -> Dictionary:
	var eyes: Array[Vector3] = []; var out := {}
	for r: float in [3.5, 7.0, AROUND]:
		for i in 8:
			var a := TAU * (i + r * 0.1) / 8.0; var p := on_mesh(start + Vector3(cos(a), 0, sin(a)) * r)
			if absf(p.y - start.y) < 1.0 and walk(start, p) < r * 1.7: eyes.append(p + Vector3.UP * EYE)
	for s in spawns:
		for e in eyes: if e.distance_to(s.global_position) < 40.0 and visible_from(e, s.global_position): out[s] = true; break
	return out

## For a building in which nothing fits the rules: opponents in plain sight are better than an empty mission.
func furthest(count: int, start: Vector3) -> Array[EnemySpawn]:
	var out := map.enemy_spawns.duplicate(); out.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(start) > b.global_position.distance_squared_to(start))
	return out.slice(0, count)

func _take(chosen: Array[EnemySpawn], members: Array, limit: int, rng: RandomNumberGenerator) -> void:
	var room := limit - chosen.size()
	if room <= 0 or members.is_empty(): return
	var order := shuffled(members, rng)
	if order.size() > room and order.size() <= SMALL_GROUP:   # part of a small group: keep neighbours together
		var anchor: Vector3 = order[0].global_position
		order.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(anchor) < b.global_position.distance_squared_to(anchor))
	for pass_limit: int in ([2, 99] if order.size() > SMALL_GROUP else [99]):   # wide groups: spread over rooms first
		var per_room := {}
		for c in chosen: per_room[c.room_id] = per_room.get(c.room_id, 0) + 1
		for s: EnemySpawn in order:
			if chosen.size() >= limit: return
			if s in chosen or per_room.get(s.room_id, 0) >= pass_limit or _crowded(chosen, s) or _open.has(s) and _open_left <= 0: continue
			_open_left -= int(_open.has(s)); chosen.append(s); per_room[s.room_id] = per_room.get(s.room_id, 0) + 1

func _crowded(chosen: Array[EnemySpawn], s: EnemySpawn) -> bool:
	for c in chosen:
		if c.global_position.distance_to(s.global_position) < SPACING: return true
	return false

## Wave entries grouped by the side from which their way arrives at `feet`: [{side, spawns}], nearest entry first.
func routes(feet: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []; var entries := []; feet = on_mesh(feet)
	for s in map.wave_spawns:
		var w := walk(feet, s.global_position)
		if w == INF or w < MIN_WAVE_WALK: continue
		entries.append([w, s, side_to(feet, s.global_position)])
	entries.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in entries:
		var known := false
		for r in out:
			if (r.side as Vector3).dot(e[2]) > 0.6: r.spawns.append(e[1]); known = true; break
		if not known: out.append({side = e[2], spawns = [e[1]]})
	return out

## The direction in which the way from `feet` to a place begins.
func side_to(feet: Vector3, place: Vector3) -> Vector3:
	var path := NavigationServer3D.map_get_path(_nav, feet, place, true); var left := SIDE_AT; var at := feet
	for i in range(1, path.size()):
		var d := path[i - 1].distance_to(path[i])
		if d >= left: at = path[i - 1].lerp(path[i], left / d); break
		left -= d; at = path[i]
	return Vector3(at.x - feet.x, 0, at.z - feet.z).normalized()

## Entry points for a wave: never in view, never close, from different sides when the map allows it.
## `among` limits the choice to these spawns.
func choose_wave_spawns(count: int, player_eye: Vector3, rng: RandomNumberGenerator, among: Array = map.wave_spawns) -> Array[EnemySpawn]:
	var feet := on_mesh(player_eye - Vector3.UP * EYE); var options := []
	for s: EnemySpawn in among:
		var p := s.global_position
		if visible_from(player_eye, p): continue
		var w := walk(feet, p)
		if w >= MIN_WAVE_WALK and w < INF: options.append({spawn = s, side = (p - feet).normalized(), score = rng.randf() * 0.7 - absf(w - 18.0) * 0.02})
	var out: Array[EnemySpawn] = []; var sides: Array[Vector3] = []
	while out.size() < count and not options.is_empty():
		var best := 0; var top := -INF
		for i in options.size():
			var v: float = options[i].score
			for d in sides: v -= maxf(d.dot(options[i].side), 0.0) * 0.4
			if v > top: top = v; best = i
		out.append(options[best].spawn); sides.append(options[best].side); options.remove_at(best)
	return out

static func shuffled(a: Array, rng: RandomNumberGenerator) -> Array:
	var out := a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i); var t: Variant = out[i]; out[i] = out[j]; out[j] = t
	return out
