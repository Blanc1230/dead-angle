extends QASuite
## Navigation and placement audit of one map: --qa=nav --map=<id> [--step=0.35]
## Every room and marker reachable, every door passable, a standing person fits wherever the mesh says so.
const RADIUS := 0.29                  ## a finger narrower than the player, who slides along walls
const HEIGHT := 1.8
const CROUCH := 1.25
const LIFT := 0.06
const SOLID := Layers.WORLD | Layers.GLASS | Layers.PROP
var map: MapRoot
var nav: RID
var space: PhysicsDirectSpaceState3D
var origin := Vector3.ZERO
var issues: Array[Dictionary] = []

func run() -> void:
	var id := QA.arg("map", "training"); var info: MapInfo = Game.maps.get(StringName(id))
	if info == null or not ResourceLoader.exists(info.scene_path): report({map = id, status = "fail", reason = "the map does not exist"}); return
	QA.watch.take_errors()
	map = (load(info.scene_path) as PackedScene).instantiate(); Game.world.add_child(map); Game.map = map
	for i in 20: await get_tree().physics_frame
	nav = map.get_world_3d().navigation_map; space = map.get_world_3d().direct_space_state
	var stats := {}; _contract(info)
	if map.player_starts.is_empty() or map.nav_region == null or map.nav_region.navigation_mesh.get_polygon_count() == 0: _issue("contract", "no player start or no navigation mesh")
	else:
		origin = map.player_starts[0].global_position
		_markers(); _rooms(); stats.doors = await _doors(); stats.merge(_capsules()); stats.merge(_population(info))
	var blocking := issues.filter(func(i: Dictionary) -> bool: return i.level == "error")
	var errors := QA.watch.take_errors()
	report({map = id, status = "pass" if blocking.is_empty() and errors.is_empty() else "fail", reason = "" if blocking.is_empty() and errors.is_empty() else "%d faults, %d errors in the log" % [blocking.size(), errors.size()], issues = issues, stats = stats, errors = errors})

func _issue(kind: String, text: String, where: Variant = null, level := "error") -> void:
	var i := {kind = kind, text = text, level = level}
	if where is Vector3: i.at = [snappedf(where.x, 0.01), snappedf(where.y, 0.01), snappedf(where.z, 0.01)]
	issues.append(i); print("NAV %s %s: %s %s" % [level, kind, text, i.get("at", "")])

func _contract(info: MapInfo) -> void:
	for c: Array in [["player starts", map.player_starts.size(), 4], ["enemy spawns", map.enemy_spawns.size(), info.enemies_max * 3], ["objective points", map.objective_points.size(), 6], ["extraction points", map.extraction_points.size(), 2], ["wave spawns", map.wave_spawns.size(), 8], ["rooms", map.rooms.size(), 1], ["camera marks", map.camera_marks.size(), 3]]:
		if c[1] < c[2]: _issue("contract", "%d %s, at least %d are needed" % [c[1], c[0], c[2]], null, "error" if info.id != &"training" else "warning")

func _length(a: Vector3, b: Vector3) -> float:
	var p := NavigationServer3D.map_get_path(nav, a, b, true)
	if p.is_empty() or p[-1].distance_to(NavigationServer3D.map_get_closest_point(nav, b)) > 0.5: return INF
	var d := 0.0
	for i in range(1, p.size()): d += p[i - 1].distance_to(p[i])
	return d

func _markers() -> void:
	for set: Array in [["player start", map.player_starts, 0.25], ["enemy spawn", map.enemy_spawns, 0.3], ["wave spawn", map.wave_spawns, 0.3], ["extraction", map.extraction_points, 0.4], ["objective", map.objective_points, 1.3], ["cover", map.cover_points, 0.35]]:
		for m: Marker3D in set[1]:
			var p := m.global_position; var q := NavigationServer3D.map_get_closest_point(nav, p); var level := "warning" if set[0] == "cover" else "error"
			var name_text := "%s %s" % [set[0], m.name]; var seated: bool = m.get(&"posture") == &"sit"      # inside a chair: must be able to get up right in front of it
			if Vector2(p.x - q.x, p.z - q.z).length() > (0.9 if set[0] == "objective" else 0.75 if seated else set[2]) or absf(p.y - q.y) > set[2]: _issue("marker", "%s is %.2f m off the mesh" % [name_text, p.distance_to(q)], p, level)
			elif _length(origin, p) == INF: _issue("marker", "%s cannot be reached" % name_text, p, level)
			elif set[0] not in ["objective", "cover"] and _blocked(q if seated else p, HEIGHT): _issue("marker", "a person does not fit at %s: %s" % [name_text, _what(q if seated else p, HEIGHT)], p)
	for m in map.objective_points:          # a hand at eye level near the point must see the item
		var p := NavigationServer3D.map_get_closest_point(nav, m.global_position); var eye := p + Vector3.UP * 1.4
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, m.global_position + Vector3.UP * 0.12, Layers.WORLD | Layers.GLASS))
		if eye.distance_to(m.global_position) > 2.2: _issue("marker", "objective %s is out of arm's reach (%.2f m)" % [m.name, eye.distance_to(m.global_position)], m.global_position)
		elif hit and hit.position.distance_to(m.global_position) > 0.3: _issue("marker", "objective %s is hidden behind %s" % [m.name, (hit.collider as Node).get_path()], m.global_position, "warning")

func _rooms() -> void:
	for r in map.rooms:
		var found := false; var near := INF
		for i in 60:
			var u := Vector3(fposmod(i * 0.618, 1.0) - 0.5, 0.0, fposmod(i * 0.382 + 0.17, 1.0) - 0.5) * 0.9
			var p := r.to_global(Vector3(u.x * r.size.x, -r.size.y * 0.5 + 0.1, u.z * r.size.z)); var q := NavigationServer3D.map_get_closest_point(nav, p)
			near = minf(near, p.distance_to(q))
			if r.contains(q + Vector3.UP * 0.3) and _length(origin, q) < INF: found = true; break
		if not found: _issue("room", "%s cannot be entered (nearest mesh %.2f m)" % [r.room_id, near], r.global_position, "warning" if r.exterior else "error")

# ---------------------------------------------------------------- doors
func _doors() -> int:
	for n in map.doors: (n as Door).request_open(null, true)
	var end := now() + 6.0
	while now() < end and map.doors.any(func(n: Node3D) -> bool: return not (n as Door).is_open()): await get_tree().physics_frame
	for i in 30: await get_tree().physics_frame
	for n in map.doors:
		var d := n as Door; var c := d.passage_centre(); c.y = d.global_position.y; var out := d.global_basis.z.normalized()
		if not d.is_open(): _issue("door", "%s did not open (openness %.2f, locked %s)" % [d.name, d.openness, d.locked], c); continue
		var a := NavigationServer3D.map_get_closest_point(nav, c + out * 0.9); var b := NavigationServer3D.map_get_closest_point(nav, c - out * 0.9)
		if _length(a, b) > 3.4: _issue("door", "the mesh does not lead through %s (%.1f m around)" % [d.name, _length(a, b)], c)
		var q := PhysicsShapeQueryParameters3D.new(); var cap := CapsuleShape3D.new(); cap.radius = RADIUS; cap.height = HEIGHT; q.shape = cap; q.collision_mask = SOLID
		q.transform = Transform3D(Basis.IDENTITY, Vector3(a.x, a.y + LIFT + HEIGHT * 0.5, a.z)); q.motion = Vector3(b.x - a.x, maxf(b.y - a.y, 0.0), b.z - a.z)
		var f := space.cast_motion(q)
		if f[0] < 0.98: _issue("door", "a person gets stuck in %s after %.0f %%" % [d.name, f[0] * 100.0], c)
	return map.doors.size()

# ---------------------------------------------------------------- standing room
## Doors stand open during the audit. Wooden leaves are not in SOLID, the panes of glass leaves are, so leave them out
## here. Frames still count, and _doors() still tests the passage against the open pane.
var _leaves: Array[RID] = []
func _open_leaves() -> Array[RID]:
	if _leaves.is_empty():
		for n in map.doors:
			for l in (n as Door).leaves:
				_leaves.append(l.get_rid())
				for b in l.find_children("*", "CollisionObject3D", true, false): _leaves.append((b as CollisionObject3D).get_rid())
	return _leaves
func _blocked(p: Vector3, height: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var cap := CapsuleShape3D.new(); cap.radius = RADIUS; cap.height = height; q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * (LIFT + height * 0.5)); q.collision_mask = SOLID; q.exclude = _open_leaves()
	return not space.intersect_shape(q, 1).is_empty()

func _what(p: Vector3, height: float) -> String:
	var q := PhysicsShapeQueryParameters3D.new(); var cap := CapsuleShape3D.new(); cap.radius = RADIUS; cap.height = height; q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * (LIFT + height * 0.5)); q.collision_mask = SOLID; q.exclude = _open_leaves()
	return ", ".join(space.intersect_shape(q, 3).map(func(h: Dictionary) -> String: return str(map.get_path_to(h.collider))))

## Samples the whole mesh on a grid. Neighbouring faults are merged so the list stays readable.
func _capsules() -> Dictionary:
	var step := QA.number("step", 0.35); var nm := map.nav_region.navigation_mesh; var v := nm.get_vertices(); var xf := map.nav_region.global_transform
	var tested := 0; var low := 0; var bad: Array[Dictionary] = []; var area := 0.0; var island := 0.0
	for i in nm.get_polygon_count():
		var poly := nm.get_polygon(i)
		for k in range(1, poly.size() - 1):
			var a := xf * v[poly[0]]; var b := xf * v[poly[k]]; var c := xf * v[poly[k + 1]]; var size := (b - a).cross(c - a).length() * 0.5
			area += size
			if _length(origin, (a + b + c) / 3.0) == INF: island += size; continue
			var n := maxi(1, ceili(size / (step * step)))
			for s in n:                       # low-discrepancy points inside the triangle
				var u := fposmod(0.5 + s * 0.7548776662, 1.0); var w := fposmod(0.5 + s * 0.5698402910, 1.0)
				if u + w > 1.0: u = 1.0 - u; w = 1.0 - w
				var p := a + (b - a) * u + (c - a) * w; tested += 1
				if not _blocked(p, HEIGHT): continue
				if not _blocked(p, CROUCH): low += 1; continue
				var known := false
				for g in bad:
					if (g.at as Vector3).distance_to(p) < 0.8: g.n += 1; known = true; break
				if not known: bad.append({at = p, n = 1})
	bad.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.n > y.n)
	var faults := 0
	for g in bad: faults += g.n
	for g in bad.slice(0, 25): _issue("standing room", "a person does not fit at %d of the points here: %s" % [g.n, _what(g.at, CROUCH)], g.at, "error" if g.n >= 3 else "warning")
	if island > 1.0: _issue("mesh", "%.1f m2 of the mesh cannot be reached" % island, null, "warning")
	return {samples = tested, no_room = faults, crouch_only = low, area_m2 = snappedf(area, 0.1), unreachable_m2 = snappedf(island, 0.1)}

# ---------------------------------------------------------------- can missions be built here
func _population(info: MapInfo) -> Dictionary:
	var pop := MissionPopulation.new(map); var starts := {}; var best := 0
	for s in map.player_starts:
		var n := pop.usable(map.enemy_spawns, s.global_position).size(); starts[s.name] = n; best = maxi(best, n)
		if n < info.enemies_max: _issue("population", "only %d hidden, distant spawns for start %s, %d are wanted" % [n, s.name, info.enemies_max], s.global_position, "warning")
	if best < info.enemies_max: _issue("population", "no start has room for %d opponents" % info.enemies_max)
	var rng := RandomNumberGenerator.new(); rng.seed = 5; var closed := 0; var places := 0
	for s in map.enemy_spawns + map.cover_points:
		places += 1
		if pop.choose_wave_spawns(2, pop.on_mesh(s.global_position) + Vector3.UP * 1.66, rng).is_empty(): closed += 1
	if places > 0 and closed > places * 0.1: _issue("population", "no hidden wave entry from %d of %d places" % [closed, places], null, "warning")
	var groups := {}
	for s in map.enemy_spawns: groups[s.group] = groups.get(s.group, 0) + 1
	return {usable_spawns = starts, groups = groups, wave_blind_spots = "%d/%d" % [closed, places]}
