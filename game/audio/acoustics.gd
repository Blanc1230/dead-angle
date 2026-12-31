class_name Acoustics
extends RefCounted
## How a sound reaches the listener: straight, around an edge, through an opening further along the walkable way,
## or through the wall itself. Whichever is loudest wins; the others are at least 6 dB quieter in practice.
class Solution:
	var pos := Vector3.ZERO        ## where the sound seems to come from; its distance is the travelled distance
	var gain := 0.0                ## dB on top of the distance law
	var hf := 0.0                  ## dB lost far above `cutoff`
	var cutoff := 5000.0
	var clear := true              ## direct line of hearing
	var room: RoomVolume
	var way := 0.0                 ## metres travelled
	func copy(o: Solution) -> void: pos = o.pos; gain = o.gain; hf = o.hf; cutoff = o.cutoff; clear = o.clear; room = o.room; way = o.way
class Memo:
	var at := Vector3.INF; var ear := Vector3.INF; var time := -1.0; var sol := Solution.new()

const EARSHOT := 60.0
const MASK := Layers.WORLD | Layers.DOOR | Layers.GLASS | Layers.SOFT
## loss dB, loss of highs dB, corner Hz
const WALL := [-27.0, -40.0, 420.0]; const NEXT_WALL := [-13.0, -10.0, 300.0]
const DOOR_WOOD := [-14.0, -17.0, 900.0]; const DOOR_METAL := [-19.0, -22.0, 650.0]; const PANE := [-9.0, -11.0, 1600.0]; const CLOTH := [-1.5, -4.0, 3000.0]
const BEND := [-3.0, -4.5, 2400.0]     ## for each corner on the way
var map: MapRoot
var ear := Vector3.ZERO
var right := Vector3.RIGHT
var forward := Vector3.FORWARD
var room: RoomVolume
var rays := 0                          ## statistics, reset by the reader
var paths := 0
var _space: PhysicsDirectSpaceState3D
var _nav := RID()
var _doors: Array[Node3D] = []
var _ray := PhysicsRayQueryParameters3D.new()
var _memos: Array[Memo] = []
var _next := 0
var _loss := Vector3.ZERO              ## gain, hf, cutoff of the last trace
var _hard := false

func _init() -> void:
	_ray.collision_mask = MASK; _ray.hit_back_faces = false
	for i in 32: _memos.append(Memo.new())

func enter(m: MapRoot) -> void:
	map = m; _doors.clear(); room = null
	for i in _memos.size(): _memos[i].time = -1.0
	if m == null: _space = null; return
	for d in m.doors: if d is Door: _doors.append(d)
	_nav = m.nav_region.get_navigation_map() if m.nav_region else m.get_world_3d().navigation_map

func listen(cam: Camera3D) -> void:
	if map != null and not is_instance_valid(map): enter(null)
	var t := cam.global_transform; ear = t.origin; right = t.basis.x; forward = -t.basis.z; _space = cam.get_world_3d().direct_space_state

func forget() -> void: for m in _memos: m.time = -1.0

## Fills `out`. `now` is the audio clock; results are shared for a short time between sounds from the same spot.
func solve(src: Vector3, now: float, out: Solution) -> void:
	for m in _memos:
		if m.time >= 0.0 and now - m.time < 0.22 and m.at.distance_squared_to(src) < 0.12 and m.ear.distance_squared_to(ear) < 0.06: out.copy(m.sol); return
	var s := _memos[_next]; _next = (_next + 1) % _memos.size(); s.at = src; s.ear = ear; s.time = now; _solve(src, s.sol); out.copy(s.sol)

func _solve(src: Vector3, o: Solution) -> void:
	var d := ear.distance_to(src); o.pos = src; o.gain = 0.0; o.hf = -0.16 * d; o.cutoff = 5000.0; o.clear = true; o.way = d
	o.room = map.room_at(src) if map else null
	if _space == null or map == null or d < 0.7 or d > EARSHOT * 1.6: return
	if not _trace(ear, src): return
	o.clear = false; var best := _loss.x; o.gain = _loss.x; o.hf += _loss.y; o.cutoff = _loss.z
	if _hard:                              # an opaque hit: look past the edge of furniture and corners
		var side := (src - ear).normalized().cross(Vector3.UP).normalized() * 0.75; var free := 0
		for off: Vector3 in [Vector3.UP * 0.8, side, -side]: free += int(not _trace(ear + off * 0.4, src + off, true))
		if free > 0:
			var f := free / 3.0; var g := lerpf(-8.0, -1.5, f)
			if g > best: best = g; o.gain = g; o.hf = -0.16 * d + lerpf(-13.0, -3.5, f); o.cutoff = 2200.0; o.clear = free >= 2
			if free >= 2: return
	if d < EARSHOT: _around(src, d, best, o)

## The walkable way. Sound that comes through a doorway is heard from the doorway.
func _around(src: Vector3, d: float, best: float, o: Solution) -> void:
	paths += 1
	var a := NavigationServer3D.map_get_closest_point(_nav, ear - Vector3(0, 1.3, 0)); var foot := src - Vector3(0, 1.3, 0)
	if o.room: foot.y = clampf(foot.y, o.room.global_position.y - o.room.size.y * 0.5 + 0.1, src.y)      # not the top of a crate
	var b := NavigationServer3D.map_get_closest_point(_nav, foot)
	if absf(a.y - ear.y) > 2.6 or Vector2(b.x - src.x, b.z - src.z).length() > 1.6 or absf(b.y - src.y) > 2.6: return
	var p := NavigationServer3D.map_get_path(_nav, a, b, true)
	if p.size() < 2 or p[p.size() - 1].distance_to(b) > 1.0: return
	var way := 0.0; var bends := 0.0
	for i in range(1, p.size()):
		way += p[i - 1].distance_to(p[i])
		if i > 1: bends += clampf((p[i - 1] - p[i - 2]).angle_to(p[i] - p[i - 1]) / 1.2, 0.0, 1.0)
	if way > EARSHOT or way > d * 6.0 + 14.0: return
	var g := BEND[0] * minf(bends, 4.0); var hf := BEND[1] * minf(bends, 4.0) - 0.16 * way; var cut: float = lerpf(5000.0, BEND[2], minf(bends, 1.0))
	for door in _doors:
		if not is_instance_valid(door): continue
		var open: float = (door as Door).openness
		if open > 0.45: continue
		var c := (door as Door).global_position
		for i in range(1, p.size()):
			var q := Geometry3D.get_closest_point_to_segment(c, p[i - 1], p[i])
			if absf(q.y - c.y) < 1.0 and Vector2(q.x - c.x, q.z - c.z).length() < 0.55:
				var k := 1.0 - smoothstep(0.02, 0.45, open); var l := door_loss(door as Door); g += l[0] * k; hf += l[1] * k; cut = lerpf(cut, l[2], k); break
	if g - linear_to_db(maxf(way, 0.5) / maxf(d, 0.5)) <= best: return
	# The first corner that hides the rest of the way is the opening the listener hears.
	var lift := Vector3(0, 1.35, 0); var seen := p[1]
	for i in range(1, mini(p.size(), 6)):
		if _trace(ear, p[i] + lift, true): break
		seen = p[i]
		if i + 1 < p.size(): seen += (p[i + 1] - p[i]).limit_length(0.35)
	var dir := (seen + lift - ear); dir.y *= 0.5
	o.pos = ear + (dir.normalized() if dir.length() > 0.2 else (src - ear).normalized()) * maxf(way, 0.8); o.gain = g; o.hf = hf; o.cutoff = cut; o.way = way

static func door_loss(d: Door) -> Array:
	match d.style:
		"glass_office": return PANE
		"steel_fire", "garage_side": return DOOR_METAL
	return DOOR_WOOD

## True when something is in the way. Adds up what every layer takes. `opaque_only` ignores cloth and stops at the first hit.
func _trace(from: Vector3, to: Vector3, opaque_only := false) -> bool:
	_loss = Vector3(0, 0, 5000.0); _hard = false; var dir := (to - from); var left := dir.length()
	if left < 0.1: return false
	dir /= left; var at := from; var goal := to - dir * 0.12; var any := false; var walls := 0
	_ray.collision_mask = MASK if not opaque_only else Layers.WORLD | Layers.DOOR
	for n in 5:
		if at.distance_to(from) >= left - 0.13: break
		_ray.from = at; _ray.to = goal; rays += 1; var h := _space.intersect_ray(_ray)
		if h.is_empty(): break
		any = true
		if opaque_only: return true
		var l: Array; var layer: int = (h.collider as CollisionObject3D).collision_layer if h.collider is CollisionObject3D else Layers.WORLD
		if layer & Layers.DOOR: l = PANE if Surface.of(h.collider) == &"glass" else (DOOR_METAL if Surface.of(h.collider) == &"metal" else DOOR_WOOD)
		elif layer & Layers.GLASS: l = PANE
		elif layer & Layers.SOFT: l = CLOTH
		else: l = WALL if walls == 0 else NEXT_WALL; walls += 1; _hard = true
		_loss.x += l[0]; _loss.y += l[1]; _loss.z = minf(_loss.z, l[2]); at = (h.position as Vector3) + dir * (0.34 if _hard else 0.1)
	return any
