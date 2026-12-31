class_name AIMap
extends RefCounted
## What every opponent knows about the building: walkable cells, search zones, doors and cover.
## Built once per map from the navigation mesh; afterwards only read. It never contains the player.
const STEP := 0.9                 ## spacing of the walkable cells
const ZONE := 4.6                 ## target size of one search zone
const DOOR_LOSS := 7.0            ## metres a closed door adds to a sound's way
const UP := Vector3.UP

var map: MapRoot
var nav: RID
var space: PhysicsDirectSpaceState3D
var astar := AStar3D.new()
var cells := PackedVector3Array()
var cell_zone := PackedInt32Array()
var cell_door := PackedInt32Array()            ## door index or -1
var doors: Array[Door] = []
var door_pos := PackedVector3Array()
var door_normal := PackedVector3Array()
var door_half := PackedFloat32Array()
var door_cell := PackedInt32Array()
var door_count := PackedInt32Array()           ## people walking through right now, all in one direction
var door_way := PackedFloat32Array()           ## side they came from, 1 or -1
var door_since := PackedFloat32Array()         ## when this direction got the door
var door_wanted := PackedFloat32Array()        ## last time somebody waited on the other side
var door_blocked_until := PackedFloat32Array() ## a door that did not open is avoided for a while
var zone_pos := PackedVector3Array()
var zone_room := PackedInt32Array()
var zone_area := PackedFloat32Array()
var zone_links: Array[PackedInt32Array] = []
var zone_link_door: Array[PackedInt32Array] = []
var zone_samples: Array[PackedVector3Array] = []
var cover_pos := PackedVector3Array()
var cover_dir := PackedVector3Array()
var cover_high := PackedByteArray()
var cover_user: Array[Node] = []

# results of trace(), kept in members so that listening allocates nothing but the path itself
var trace_length := 0.0
var trace_doors := 0.0
var trace_portal := Vector3.ZERO
var trace_before := Vector3.ZERO               ## a place on the way about two metres before trace_portal
var trace_turns := 0
var trace_first := Vector3.INF                 ## the opening before trace_portal, INF when there is only one
var trace_first_before := Vector3.INF

var _hash := {}
var _way := NavigationPathQueryParameters3D.new()
var _found := NavigationPathQueryResult3D.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _hit := PhysicsIntersectRayResult3D.new()

func build(m: MapRoot) -> void:
	map = m; nav = m.get_world_3d().navigation_map; space = m.get_world_3d().direct_space_state
	_ray.hit_from_inside = false
	_collect_doors(); _sample_cells(); _connect_cells(); _join_islands(); _build_zones(); _collect_cover()

# ---------------------------------------------------------------- queries
func cell_at(p: Vector3) -> int:
	var c := astar.get_closest_point(p)
	if c < 0 or cells[c].distance_squared_to(p) < 0.2 or clear(p + UP * 0.5, cells[c] + UP * 0.5, Layers.WORLD): return c
	var best := c; var bd := 1e9; var k := _key(p)      # the closest cell is behind a wall: look for one on this side
	for x in range(-2, 3):
		for z in range(-2, 3):
			for y in range(-1, 2):
				for i: int in _hash.get(k + Vector3i(x, y, z), PackedInt32Array()):
					var d := cells[i].distance_squared_to(p)
					if d < bd and clear(p + UP * 0.5, cells[i] + UP * 0.5, Layers.WORLD): bd = d; best = i
	return best

func zone_at(p: Vector3) -> int:
	var c := cell_at(p); return cell_zone[c] if c >= 0 else -1

func room_of_zone(z: int) -> int: return zone_room[z] if z >= 0 else -1

func clear(a: Vector3, b: Vector3, mask := Layers.SIGHT) -> bool:
	_ray.from = a; _ray.to = b; _ray.collision_mask = mask
	return not space.intersect_ray_into(_ray, _hit)

func snap(p: Vector3) -> Vector3: return NavigationServer3D.map_get_closest_point(nav, p)

func walkable(p: Vector3, tolerance := 0.12) -> bool:
	var q := NavigationServer3D.map_get_closest_point(nav, p)
	return absf(q.x - p.x) < tolerance and absf(q.z - p.z) < tolerance and absf(q.y - p.y) < 0.7

func random_point_near(p: Vector3, radius: float, rng: RandomNumberGenerator) -> Vector3:
	var a := rng.randf() * TAU; var r := sqrt(rng.randf()) * radius
	return cells[cell_at(NavigationServer3D.map_get_closest_point(nav, p + Vector3(cos(a) * r, 0, sin(a) * r)))]

## Follows the walkable way from a to b. Fills trace_length, trace_doors (closed doors on the way, fractional
## while half open), trace_portal (last opening before b) and trace_turns. False when there is no way.
func trace(a: Vector3, b: Vector3) -> bool:
	trace_length = 0.0; trace_doors = 0.0; trace_portal = a; trace_before = a; trace_turns = 0; trace_first = Vector3.INF
	var ca := cell_at(a); var cb := cell_at(b)
	if ca < 0 or cb < 0: return false
	if ca == cb: trace_length = a.distance_to(b); return true
	var ids := astar.get_id_path(ca, cb)
	if ids.is_empty(): return false
	var prev := cells[ids[0]]; var z := cell_zone[ids[0]]
	for i in range(1, ids.size()):
		var id := ids[i]; var p := cells[id]; trace_length += prev.distance_to(p); prev = p
		var d := cell_door[id]
		if d >= 0: _portal(p, cells[ids[maxi(i - 3, 0)]]); trace_doors += clampf(1.0 - door_openness(d) * 1.6, 0.0, 1.0)
		elif zone_room[cell_zone[id]] != zone_room[z]: _portal(p, cells[ids[maxi(i - 3, 0)]])
		z = cell_zone[id]
	trace_length = maxf(trace_length * 0.94, a.distance_to(b))   # a grid path zigzags; correct the bias
	return true

func _portal(p: Vector3, before: Vector3) -> void:
	if trace_turns > 0 and trace_portal.distance_squared_to(p) > 4.0: trace_first = trace_portal; trace_first_before = trace_before
	trace_portal = p; trace_before = before; trace_turns += 1

## What can be seen of the way from `feet` to `to`: the point itself, or the last visible stretch before the corner that hides it.
## People aim at corners and doors, not at walls. Closed doors count as visible: somebody comes through them.
func corner_towards(feet: Vector3, eye: float, to: Vector3) -> Vector3:
	var from := feet + UP * eye
	if clear(from, to, Layers.WORLD): return to
	_way.start_position = feet; _way.target_position = to; _way.map = nav; NavigationServer3D.query_path(_way, _found); var p := _found.path; var last := Vector3.INF
	for i in range(1, p.size()):
		var a := p[i - 1]; var b := p[i]
		if clear(from, b + UP * 1.35, Layers.WORLD): last = b + UP * 1.35; continue
		for k in 4:                                             # where on this stretch does it vanish?
			var m := a.lerp(b, 0.5)
			if clear(from, m + UP * 1.35, Layers.WORLD): a = m; last = m + UP * 1.35
			else: b = m
		break
	if last == Vector3.INF: return to
	var flat := last - from; flat.y = 0.0
	return last if flat.length() > 1.4 else from + flat.normalized() * 3.0 if flat.length() > 0.15 else to

func door_openness(d: int) -> float:
	var n := doors[d]; return n.openness if is_instance_valid(n) else 1.0

func in_doorway(p: Vector3) -> bool:
	for d in door_pos.size():
		if door_pos[d].distance_squared_to(p) < 0.62 and door_openness(d) > 0.15: return true
	return false

## Doors close by whose leaves stand open, for the legs.
func open_doors_near(p: Vector3, out: Array[Door]) -> void:
	out.clear()
	for d in door_pos.size():
		if door_pos[d].distance_squared_to(p) < 6.5 and absf(door_pos[d].y - p.y) < 1.4 and door_openness(d) > 0.12 and is_instance_valid(doors[d]) and doors[d].usable: out.append(doors[d])

## A leaf that stands open across the way from p to q is walked around like any other obstacle. INF when nothing is in the way, the
## place beside the free edge to go to first, or p itself when there is no room beside it. `over` is the leaf in question.
static var over: DoorLeaf
static func round_leaf(list: Array[Door], mesh: RID, p: Vector3, q: Vector3) -> Vector3:
	var a := Vector2(p.x, p.z); var way := (Vector2(q.x, q.z) - a).limit_length(1.5)
	if way.length_squared() < 0.01: return Vector3.INF
	for d in list:
		var o := d.global_position; var n := d.global_basis.z; var on_way := way + way.normalized() * 0.5; var far := Vector3(on_way.x, 0, on_way.y); var da := (p - o).dot(n); var db := (p + far - o).dot(n)
		if da * db < 0.0 and absf((p + far * (da / (da - db)) - o).dot(d.global_basis.x)) < d.leaf_width * 0.5: continue      # on the way through this opening: the leaf stands beside it
		for l in d.leaves:
			var t := l.tip(); var hinge := Vector2(l.global_position.x, l.global_position.z); var edge := Vector2(t.x, t.z)
			var near := Geometry2D.get_closest_points_between_segments(a, a + way, hinge, edge)
			if near[0].distance_squared_to(near[1]) > 0.112 or near[0].distance_squared_to(Vector2(q.x, q.z)) < 0.01: continue      # free, or the goal itself is close to the leaf
			if near[0].distance_squared_to(a) < 0.0004 and way.normalized().dot((near[1] - a).normalized()) < 0.12: continue       # already past it
			var free := edge + (edge - hinge).normalized() * 0.43; var spot := Vector3(free.x, p.y, free.y); var on := NavigationServer3D.map_get_closest_point(mesh, spot); over = l
			return spot if Vector2(on.x, on.z).distance_squared_to(free) < 0.05 and absf(on.y - p.y) < 0.5 else p
	return Vector3.INF
## True when closing the leaf moves it away from p.
static func behind_leaf(l: DoorLeaf, p: Vector3) -> bool:
	var h := l.global_position; var t := l.tip() - h; var shut := l.door.global_position - h; var to := p - h
	return (t.x * shut.z - t.z * shut.x) * (t.x * to.z - t.z * to.x) < 0.0

func door_usable(d: int, now: float) -> bool:
	return is_instance_valid(doors[d]) and door_blocked_until[d] <= now and (not doors[d].locked or doors[d].openness > 0.7)

## One direction at a time through a door; several people may follow each other until somebody waits opposite.
func door_free(d: int, side: float, now: float) -> bool:
	if door_count[d] <= 0: return true
	if door_way[d] != side: door_wanted[d] = now; return false
	if door_openness(d) < 0.8: return false                    # one person opens, the others wait
	return now - door_wanted[d] > 0.6 or now - door_since[d] < 2.5

func door_enter(d: int, side: float, now: float) -> void:
	if door_count[d] <= 0 or door_way[d] != side: door_way[d] = side; door_since[d] = now
	door_count[d] += 1

func door_leave(d: int) -> void: door_count[d] = maxi(0, door_count[d] - 1)

## Way between two points that avoids blocked doors and prefers cells away from `shun` (an array of zones).
## Returns points to pass through, last one is b. Empty when unreachable.
func route(a: Vector3, b: Vector3, now: float, shun := PackedInt32Array()) -> PackedVector3Array:
	var out := PackedVector3Array(); var ca := cell_at(a); var cb := cell_at(b)
	if ca < 0 or cb < 0: return out
	for d in doors.size(): astar.set_point_disabled(door_cell[d], not door_usable(d, now))
	if not shun.is_empty():
		for i in cells.size():
			if shun.has(cell_zone[i]) and i != ca and i != cb: astar.set_point_weight_scale(i, 7.0)
	var ids := astar.get_id_path(ca, cb)
	if not shun.is_empty():
		for i in cells.size(): astar.set_point_weight_scale(i, 1.0)
	for d in doors.size(): astar.set_point_disabled(door_cell[d], false)
	if ids.is_empty(): return out
	var z := cell_zone[ca]
	for i in range(1, ids.size() - 1):
		var id := ids[i]
		if cell_door[id] >= 0: out.append(cells[id]); z = -2
		elif cell_zone[id] != z:
			if z != -2: out.append(cells[id])
			z = cell_zone[id]
	out.append(b); return out

# ---------------------------------------------------------------- construction
func _key(p: Vector3) -> Vector3i: return Vector3i(roundi(p.x / STEP), roundi(p.y / 1.2), roundi(p.z / STEP))

func _add_cell(p: Vector3, door := -1) -> int:
	var i := cells.size(); cells.append(p); cell_zone.append(-1); cell_door.append(door); astar.add_point(i, p)
	var k := _key(p); var a: PackedInt32Array = _hash.get(k, PackedInt32Array()); a.append(i); _hash[k] = a
	return i

func _collect_doors() -> void:
	for n in map.doors:
		var d := n as Door
		if d == null: continue
		doors.append(d); door_pos.append(d.global_position); door_normal.append(d.global_basis.z.normalized()); door_half.append(d.leaf_width * 0.5)
		door_count.append(0); door_way.append(1.0); door_since.append(-1e6); door_wanted.append(-1e6); door_blocked_until.append(-1.0)

func _sample_cells() -> void:
	var nm := map.nav_region.navigation_mesh; var t := map.nav_region.global_transform; var v := nm.get_vertices()
	for i in v.size(): v[i] = t * v[i]
	var centres := PackedVector3Array(); var taken := {}
	var used := _reachable_polygons(nm, v)
	for d in doors.size(): door_cell.append(_add_cell(snap(doors[d].passage_centre()), d))
	for pi in nm.get_polygon_count():
		if not used[pi]: continue
		var poly := nm.get_polygon(pi); var lo := Vector3.INF; var hi := -Vector3.INF; var c := Vector3.ZERO
		for i in poly: lo = lo.min(v[i]); hi = hi.max(v[i]); c += v[i]
		centres.append(c / poly.size())
		for gx in range(ceili(lo.x / STEP), floori(hi.x / STEP) + 1):
			for gz in range(ceili(lo.z / STEP), floori(hi.z / STEP) + 1):
				var y := _height_in(poly, v, gx * STEP, gz * STEP)
				var k := Vector3i(gx, roundi(y * 2.0), gz)
				if y == INF or taken.has(k) or _near_door(Vector3(gx * STEP, y, gz * STEP), 0.5): continue
				taken[k] = true; _add_cell(Vector3(gx * STEP, y, gz * STEP))
	for c in centres:       # small polygons (gaps, landings) that the grid missed
		if not _any_within(c, 0.62): _add_cell(c)

## Roofs and table tops are part of a baked mesh too. Only what can be walked to from a spawn point counts.
func _reachable_polygons(nm: NavigationMesh, v: PackedVector3Array) -> PackedByteArray:
	var n := nm.get_polygon_count(); var comp := PackedInt32Array(); comp.resize(n); comp.fill(-1); var edge := {}; var next: Array[PackedInt32Array] = []; next.resize(n)
	for i in n:
		var poly := nm.get_polygon(i)
		for k in poly.size():
			var a := poly[k]; var b := poly[(k + 1) % poly.size()]; var e := Vector2i(mini(a, b), maxi(a, b))
			if edge.has(e): next[i].append(edge[e]); next[edge[e]].append(i)
			else: edge[e] = i
	var out := PackedByteArray(); out.resize(n); var starts := PackedVector3Array(); var c := 0
	for m: Marker3D in map.player_starts + (map.enemy_spawns as Array) + (map.wave_spawns as Array): starts.append(snap(m.global_position))
	for i in n:
		if comp[i] >= 0: continue
		var stack := PackedInt32Array([i]); comp[i] = c; var members := PackedInt32Array()
		while not stack.is_empty():
			var q := stack[-1]; stack.resize(stack.size() - 1); members.append(q)
			for j in next[q]:
				if comp[j] < 0: comp[j] = c; stack.append(j)
		c += 1
		var poly := nm.get_polygon(i); var centre := Vector3.ZERO
		for k in poly: centre += v[k] / poly.size()
		for s in starts:
			var path := NavigationServer3D.map_get_path(nav, s, centre, true)
			if not path.is_empty() and path[-1].distance_to(centre) < 0.4:
				for q in members: out[q] = 1
				break
	return out

func _near_door(p: Vector3, r: float) -> bool:
	for d in doors.size():
		if door_pos[d].distance_squared_to(p) < r * r: return true
	return false

func _any_within(p: Vector3, r: float) -> bool:
	var k := _key(p)
	for x in range(-1, 2):
		for z in range(-1, 2):
			for i: int in _hash.get(k + Vector3i(x, 0, z), PackedInt32Array()):
				if cells[i].distance_squared_to(p) < r * r: return true
	return false

## Height of the convex polygon at (x, z), INF outside.
func _height_in(poly: PackedInt32Array, v: PackedVector3Array, x: float, z: float) -> float:
	var side := 0; var n := poly.size()
	for i in n:
		var a := v[poly[i]]; var b := v[poly[(i + 1) % n]]; var s := (b.x - a.x) * (z - a.z) - (b.z - a.z) * (x - a.x)
		if absf(s) < 1e-5: continue
		if side == 0: side = signi(int(signf(s)))
		elif signf(s) != float(side): return INF
	var p := Plane(v[poly[0]], v[poly[1]], v[poly[2]]); var hit: Variant = p.intersects_ray(Vector3(x, v[poly[0]].y + 50.0, z), Vector3.DOWN)
	if hit == null: hit = p.intersects_ray(Vector3(x, v[poly[0]].y - 50.0, z), Vector3.UP)
	return (hit as Vector3).y if hit != null else v[poly[0]].y

func crosses_door(a: Vector3, b: Vector3) -> int:
	for d in doors.size():
		var pa := a - door_pos[d]; var pb := b - door_pos[d]
		if minf(pa.length_squared(), pb.length_squared()) > 36.0 and a.distance_squared_to(b) < 4.0: continue
		var da := pa.dot(door_normal[d]); var db := pb.dot(door_normal[d])
		if da * db > 0.0 or absf(da - db) < 1e-5: continue
		var q := pa.lerp(pb, da / (da - db))
		if absf(q.y) < 1.6 and absf(q.dot(door_normal[d].cross(UP))) < door_half[d] + 0.1: return d
	return -1

func _connect_cells() -> void:
	for i in cells.size():
		var k := _key(cells[i])
		for x in range(-2, 3):
			for z in range(-2, 3):
				for y in range(-1, 2):
					for j: int in _hash.get(k + Vector3i(x, y, z), PackedInt32Array()):
						if j <= i: continue
						var a := cells[i]; var b := cells[j]; var is_door := cell_door[i] >= 0 or cell_door[j] >= 0
						if a.distance_squared_to(b) > (2.4 if is_door else 1.75) or absf(a.y - b.y) > 1.0: continue
						if not is_door and crosses_door(a, b) >= 0: continue
						if not walkable((a + b) * 0.5, 0.25) or not clear(a + UP * 0.45, b + UP * 0.45, Layers.WORLD | Layers.GLASS): continue
						astar.connect_points(i, j)

func _components() -> PackedInt32Array:
	var comp := PackedInt32Array(); comp.resize(cells.size()); comp.fill(-1); var n := 0
	for i in cells.size():
		if comp[i] >= 0: continue
		var stack := PackedInt32Array([i]); comp[i] = n
		while not stack.is_empty():
			var c := stack[-1]; stack.resize(stack.size() - 1)
			for j in astar.get_point_connections(c):
				if comp[j] < 0: comp[j] = n; stack.append(j)
		n += 1
	return comp

## Narrow gaps can escape the grid. Any island the navigation mesh can reach is joined by a real path.
func _join_islands() -> void:
	for pass_i in 60:
		var comp := _components(); var count := {}
		for c in comp: count[c] = int(count.get(c, 0)) + 1
		if count.size() <= 1: return
		var main := 0
		for c: int in count:
			if count[c] > count[main]: main = c
		var joined := false; var tried := {}
		for i in cells.size():
			if comp[i] == main or int(tried.get(comp[i], 0)) > 12: continue
			tried[comp[i]] = int(tried.get(comp[i], 0)) + 1
			var best := -1; var least := 7.0                     # the closest cell may be behind a wall: compare real ways
			for j in cells.size():
				if comp[j] != main or cells[i].distance_squared_to(cells[j]) > 12.0: continue
				var path := NavigationServer3D.map_get_path(nav, cells[i], cells[j], true)
				if path.size() < 2 or path[-1].distance_to(cells[j]) > 0.3: continue
				var l := 0.0
				for k in range(1, path.size()): l += path[k - 1].distance_to(path[k])
				if l < least: least = l; best = j
			if best >= 0: astar.connect_points(i, best); joined = true; break
		if not joined: return

func _build_zones() -> void:
	var bucket := {}; var room_index := PackedInt32Array()
	for i in cells.size():
		var r := map.room_at(cells[i] + UP * 0.6); var ri := map.rooms.find(r) if r else -1; room_index.append(ri)
		var o := r.global_position - Vector3(r.size.x, 0, r.size.z) * 0.5 if r else Vector3.ZERO
		var nx := maxi(1, roundi((r.size.x if r else 1000.0) / ZONE)); var nz := maxi(1, roundi((r.size.z if r else 1000.0) / ZONE))
		var sx := (r.size.x if r else 1000.0) / nx; var sz := (r.size.z if r else 1000.0) / nz; var l := cells[i] - o
		var k := Vector4i(ri, floori(l.x / sx), floori(l.z / sz), roundi(cells[i].y / 2.5)); var a: PackedInt32Array = bucket.get(k, PackedInt32Array()); a.append(i); bucket[k] = a
	for k: Vector4i in bucket:     # a bucket can be cut by a partition: split it into connected parts
		var left := {}
		for i: int in bucket[k]:
			if cell_door[i] < 0: left[i] = true
		while not left.is_empty():
			var stack: Array = [left.keys()[0]]; left.erase(stack[0]); var part := PackedInt32Array()
			while not stack.is_empty():
				var c: int = stack.pop_back(); part.append(c)
				for j in astar.get_point_connections(c):
					if left.has(j): left.erase(j); stack.append(j)
			_add_zone(part, k.x)
	for d in doors.size():         # a door belongs to one of its sides
		for j in astar.get_point_connections(door_cell[d]):
			if cell_zone[j] >= 0: cell_zone[door_cell[d]] = cell_zone[j]; break
	for i in cells.size():
		if cell_zone[i] < 0: _add_zone(PackedInt32Array([i]), room_index[i])
	for z in zone_pos.size(): zone_links.append(PackedInt32Array()); zone_link_door.append(PackedInt32Array())
	for i in cells.size():
		var con := astar.get_point_connections(i)
		if cell_door[i] >= 0:
			for a in con:
				for b in con:
					if cell_zone[a] < cell_zone[b]: _link(cell_zone[a], cell_zone[b], cell_door[i])
		else:
			for j in con:
				if j > i and cell_door[j] < 0 and cell_zone[i] != cell_zone[j]: _link(cell_zone[i], cell_zone[j], -1)

func _link(a: int, b: int, door: int) -> void:
	var at := zone_links[a].find(b)
	if at >= 0:
		if door < 0: zone_link_door[a][at] = -1; zone_link_door[b][zone_links[b].find(a)] = -1
		return
	zone_links[a].append(b); zone_link_door[a].append(door); zone_links[b].append(a); zone_link_door[b].append(door)

func _add_zone(part: PackedInt32Array, room: int) -> void:
	var mean := Vector3.ZERO; var z := zone_pos.size()
	for i in part: mean += cells[i]; cell_zone[i] = z
	mean /= part.size(); var rep := part[0]
	for i in part:
		if cells[i].distance_squared_to(mean) < cells[rep].distance_squared_to(mean): rep = i
	var s := PackedVector3Array([cells[rep]])      # centre plus the most remote spots: what must be seen to call it clear
	for n in 3:
		var far := -1; var fd := 1.7
		for i in part:
			var d := 1e9
			for q in s: d = minf(d, cells[i].distance_to(q))
			if d > fd: fd = d; far = i
		if far >= 0: s.append(cells[far])
	zone_pos.append(cells[rep]); zone_room.append(room); zone_area.append(part.size() * STEP * STEP); zone_samples.append(s)

func _collect_cover() -> void:
	for m in map.cover_points:
		var p := snap(m.global_position); var f := -m.global_basis.z; f.y = 0.0; f = f.normalized()
		if p.distance_to(m.global_position) > 0.6 or f == Vector3.ZERO or clear(p + UP * 0.6, p + UP * 0.6 + f * 1.2, Layers.WORLD | Layers.PROP | Layers.DOOR): continue
		cover_pos.append(p); cover_dir.append(f); cover_user.append(null)
		cover_high.append(0 if clear(p + UP * 1.55, p + UP * 1.55 + f * 1.2, Layers.WORLD | Layers.PROP | Layers.DOOR) else 1)
