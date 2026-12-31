class_name AmbiencePlayer
extends Node
## Beds, openings to the outside, building noises and emitters. Beds cross-fade with the room the listener is in, with
## the glazing around that room and with every door or broken pane that lets the outside in.
const BEDS := 6
class Bed:
	var node: AudioStreamPlayer; var id: StringName; var e: SoundBank.Entry; var db := -80.0; var want := -80.0
class Opening:
	var at := Vector3.ZERO; var door: Door; var inner: RoomVolume; var handle := 0; var width := 1.0
var voices: VoicePool
var acoustics: Acoustics
var map: MapRoot
var room: RoomVolume
var data: Dictionary = {}
var exposure := {}                     ## RoomVolume -> 0..1 share of the surroundings that is outside glazing
var openness := 0.0                    ## 0 sealed .. 1 standing in an open window
var level := 0.0                       ## extra dB, used by the pause and results screens
var last_thunder := -1e6
var _beds: Array[Bed] = []
var _openings: Array[Opening] = []
var _emitters: Array[SoundEmitter] = []
var _playing := {}                     ## SoundEmitter -> voice handle
var _due := {}                         ## SoundEmitter or spot index -> time
var _tick := 0.0
var _rng := RandomNumberGenerator.new()

func _init(v: VoicePool, a: Acoustics) -> void:
	name = "Ambience"; voices = v; acoustics = a; process_mode = Node.PROCESS_MODE_ALWAYS
	for i in BEDS: var b := Bed.new(); b.node = AudioStreamPlayer.new(); b.node.bus = &"Ambience"; b.node.volume_db = -80.0; add_child(b.node); _beds.append(b)

# ---------------------------------------------------------------- map
func enter(m: MapRoot, id: StringName) -> void:
	leave(); map = m; data = AmbienceData.MAPS.get(id, AmbienceData.MAPS[&"training"]); room = null; _due.clear(); last_thunder = -1e6
	_rng.randomize(); var spots: Array = data.spots
	for i in spots.size(): _due[i] = voices.clock + _rng.randf_range(0.35, 1.0) * float(spots[i][2])
	if m == null: _want(&"deep", 0.0); _want(&"closed", 0.0); return
	for d in m.doors:
		if not d is Door: continue
		var n := d.global_basis.z.normalized(); var c := d.global_position + Vector3.UP; var a := _open_air(c + n * 0.8, n); var b := _open_air(c - n * 0.8, -n)
		if a != b: var o := Opening.new(); o.at = c; o.door = d; o.inner = m.room_at(c - n * 0.8 if a else c + n * 0.8); o.width = (d as Door).leaf_width; _openings.append(o)
	_measure_exposure()

func leave() -> void:
	for h: int in _playing.values(): voices.stop(h, 0.3)
	for o in _openings: voices.stop(o.handle, 0.3)
	_playing.clear(); _openings.clear(); exposure.clear(); map = null; room = null; data = {}; openness = 0.0
	for b in _beds: b.want = -80.0
	_emitters = _emitters.filter(func(e: SoundEmitter) -> bool: return is_instance_valid(e) and e.is_inside_tree())

static func _outside(r: RoomVolume) -> bool: return r == null or r.exterior
## True when the point just beyond a pane or door is open air. Places without a room volume count only if nothing stands
## in the way for 25 m, so a gap between two inner rooms never lets the weather in.
func _open_air(p: Vector3, dir: Vector3) -> bool:
	var r := map.room_at(p)
	if r != null: return r.exterior
	var ray := PhysicsRayQueryParameters3D.create(p, p + dir * 25.0, Layers.WORLD | Layers.GLASS | Layers.DOOR); return map.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

## A pane with open air behind it. A mirror is glass as well, but it hangs on a wall.
func _is_window(hit: Dictionary, dir: Vector3) -> bool:
	if not (hit.collider as CollisionObject3D).collision_layer & Layers.GLASS: return false
	var at: Vector3 = hit.position; return map.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at - dir * 0.02, at + dir * 0.25, Layers.WORLD)).is_empty() and _open_air(at + dir * 0.6, dir)

## Where somebody stands who listens in a room: in its middle, or in its four quarters when another room stands there,
## such as the glass box in an open office.
func ears(r: RoomVolume) -> PackedVector3Array:
	var c := r.global_position; c.y += -r.size.y * 0.5 + 1.5; var out := PackedVector3Array([c])
	if map.room_at(c) != r: out = [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(-1, 0, -1), Vector3(1, 0, -1)].map(func(o: Vector3) -> Vector3: return c + r.global_basis * (o * r.size * 0.3))
	return out

## Looks around in every room once: how much of what a listener faces is a window to the outside. A building without any
## open ground, such as a 38th floor, is measured as well: only its panes count, not a gap between two walls.
func _measure_exposure() -> void:
	var has_outside := map.rooms.any(func(r: RoomVolume) -> bool: return r.exterior); var ray := PhysicsRayQueryParameters3D.new(); ray.collision_mask = Layers.WORLD | Layers.DOOR | Layers.GLASS; var space := map.get_world_3d().direct_space_state
	for r in map.rooms:
		if r.has_meta(&"exposure"): exposure[r] = float(r.get_meta(&"exposure")); continue
		if r.exterior: exposure[r] = 1.0; continue
		var hits := 0.0; var at := ears(r)
		for k in 24:
			var c := at[k % at.size()]; var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 24.0); ray.from = c; ray.to = c + dir * 18.0; var h := space.intersect_ray(ray)
			if (has_outside and _open_air(c + dir * 17.0, dir)) if h.is_empty() else _is_window(h, dir): hits += 1.0
		exposure[r] = clampf(hits / 24.0 * 2.2, 0.0, 1.0)

func set_room(r: RoomVolume) -> void: room = r

func glass_broken(at: Vector3) -> void:
	if map == null: return
	for k in 8:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 8.0); var a := _open_air(at + dir * 0.7, dir); var b := _open_air(at - dir * 0.7, -dir)
		if a == b: continue
		var o := Opening.new(); o.at = at; o.inner = map.room_at(at - dir * 0.7 if a else at + dir * 0.7); o.width = 1.6; _openings.append(o)
		if _openings.size() > 40: for i in _openings.size(): if _openings[i].door == null: voices.stop(_openings[i].handle, 0.5); _openings.remove_at(i); break
		return

## Thunder arrives from outside: windows dull it, rooms without windows only feel it.
func thunder(dir: Vector3, db: float) -> void:
	last_thunder = voices.clock; var e := SoundBank.find(&"thunder_near" if db > -4.0 else &"thunder_far"); var inside := room != null and not room.exterior; var x := clampf(float(exposure.get(room, 0.3)) + openness, 0.0, 1.0)
	voices.play_sky(e, dir, db + (0.0 if db <= -4.0 else -3.0), _rng.randf_range(0.93, 1.05), lerpf(-15.0, -4.0, x) if inside else 0.0, lerpf(-34.0, -14.0, x) if inside else -4.0, lerpf(300.0, 900.0, x) if inside else 4000.0)

# ---------------------------------------------------------------- beds
func _want(slot: StringName, db: float) -> void:
	var id: StringName = data.get(slot, &"") if data.has(slot) else slot
	if id == &"": return
	var free: Bed = null
	for b in _beds:
		if b.id == id: b.want = maxf(b.want, db); return
		if b.want < -70.0 and (free == null or b.db < free.db): free = b
	if free == null or db < -60.0: return
	var e := SoundBank.find(id)
	if e == null: return
	free.node.stop(); free.id = id; free.e = e; free.want = db; free.db = -60.0; free.node.stream = e.streams[0]

func _mix_beds() -> void:
	for b in _beds: b.want = -80.0
	if data.is_empty(): return
	if map != null and _outside(room) and room != null: _want(&"open", 0.0); return
	var x := float(exposure.get(room, 0.35 if map == null else 0.0))
	_want(&"closed", lerpf(-20.0, 0.0, pow(x, 0.45)) if x > 0.01 else -80.0); _want(&"deep", 0.0)
	if openness > 0.01: _want(&"open", lerpf(-24.0, -5.0, sqrt(openness)))
	var tone: StringName = data.tone
	if room != null: tone = room.ambience if room.ambience != &"" and SoundBank.has(room.ambience) else data.tones.get(room.room_id, data.tones.get(ReverbSends.of_room(room), data.tone))
	if tone != &"" and room != null or map == null: _want(tone, 0.0)

func _blend_openings() -> void:
	openness = 0.0; var ranked: Array[Opening] = []
	for o in _openings:
		var k := 1.0
		if o.door != null:
			if not is_instance_valid(o.door): continue
			k = smoothstep(0.03, 0.7, o.door.openness)
		var d := o.at.distance_to(acoustics.ear); var near := k * clampf(o.width, 0.6, 2.0) / (1.0 + pow(d / 3.0, 2.0)) * (1.0 if o.inner == room else 0.35)
		openness = maxf(openness, clampf(near, 0.0, 1.0)); o.set_meta(&"near", near if d < 26.0 else 0.0); ranked.append(o)
	ranked.sort_custom(func(a: Opening, b: Opening) -> bool: return float(a.get_meta(&"near")) > float(b.get_meta(&"near")))
	for i in ranked.size():
		var o := ranked[i]; var near: float = o.get_meta(&"near"); var inside := not (room != null and room.exterior)
		if i < 2 and near > 0.004 and inside:
			var db := -14.0 * (1.0 - (smoothstep(0.03, 0.8, o.door.openness) if o.door else 1.0))
			if not voices.is_playing(o.handle): o.handle = voices.play(SoundBank.find(data.opening), o.at, db)
			else: voices.set_db(o.handle, db)
		elif o.handle != 0: voices.stop(o.handle, 0.6); o.handle = 0

# ---------------------------------------------------------------- building noises and emitters
func _serve_spots() -> void:
	var spots: Array = data.get("spots", [])
	for i in spots.size():
		if voices.clock < float(_due.get(i, 0.0)): continue
		var s: Array = spots[i]; _due[i] = voices.clock + _rng.randf_range(s[1], s[2])
		if s[0] == &"thunder_far":
			if voices.clock - last_thunder > 90.0: var t := last_thunder; thunder(Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU) + Vector3.UP * 0.4, _rng.randf_range(-12.0, -5.0)); last_thunder = t
			continue
		var db: float = s[4] + _rng.randf_range(-5.0, 1.0); var pitch := _rng.randf_range(0.94, 1.06)
		if s[3] == &"room" and map != null: _elsewhere(SoundBank.find(s[0]), db, pitch); continue
		var at: Variant = _place(s[3])
		if at != null: voices.play(SoundBank.find(s[0]), at, db, pitch)

## A noise from another room. These are recorded as what is left of them behind walls, so walls and distance must not take
## their share a second time: the further away, the quieter and duller, but always there, and from the right direction.
func _elsewhere(e: SoundBank.Entry, db: float, pitch: float) -> void:
	for k in 6:
		var r: RoomVolume = map.rooms[_rng.randi() % map.rooms.size()]; var way := r.global_position - acoustics.ear; var d := way.length()
		if r == room or r.exterior or d > 26.0 or d < 4.0: continue
		var far := inverse_lerp(4.0, 26.0, d); voices.play_sky(e, way, db, pitch, lerpf(0.0, -6.0, far), lerpf(-5.0, -13.0, far), lerpf(1800.0, 900.0, far), r); return

func _place(where: StringName) -> Variant:
	var ear := acoustics.ear
	if map == null or room == null: return ear + Vector3(_rng.randf_range(-9, 9), 2.5, _rng.randf_range(-9, 9))
	match where:
		&"ceiling": return Vector3(ear.x + _rng.randf_range(-5, 5), room.global_position.y + room.size.y * 0.5 - 0.15, ear.z + _rng.randf_range(-5, 5))
		&"glass":
			if float(exposure.get(room, 0.0)) < 0.05: return null
			var ray := PhysicsRayQueryParameters3D.new(); ray.collision_mask = Layers.WORLD | Layers.GLASS
			for k in 6:
				var dir := Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU); ray.from = ear; ray.to = ear + dir * 16.0; var h := map.get_world_3d().direct_space_state.intersect_ray(ray)
				if not h.is_empty() and _is_window(h, dir): return (h.position as Vector3) - dir * 0.15
	return null

func register(e: SoundEmitter) -> void: if not _emitters.has(e): _emitters.append(e)
## The ballast of a lamp hums only while the lamp burns. Switch cabinets hum with the same sound, but no lamp hangs beside them.
func lamp_hum(lamp: Vector3, on: bool) -> void:
	for e in _emitters: if e.sound == &"loop_ballast" and e.global_position.distance_to(lamp) < 2.0: e.enabled = on
func unregister(e: SoundEmitter) -> void:
	_emitters.erase(e)
	if _playing.has(e): voices.stop(_playing[e], 0.15); _playing.erase(e)
	_due.erase(e)

func _serve_emitters() -> void:
	var rank: Array = []
	for e in _emitters:
		if not e.enabled: continue
		var d := e.global_position.distance_to(acoustics.ear); var s := SoundBank.find(e.sound)
		if s == null or d > (s.far if s.far > 0.0 else 22.0): continue
		if s.loop: rank.append([s.level + e.volume_db - 20.0 * log(maxf(d / s.reach, 1.0)) / 2.302585 + (4.0 if _playing.has(e) else 0.0), e, s])
		elif voices.clock > float(_due.get(e, voices.clock + 1.0 if not _due.has(e) else 0.0)): _due[e] = voices.clock + _rng.randf_range(e.pause_min, e.pause_max); voices.play(s, e.global_position, e.volume_db)
		elif not _due.has(e): _due[e] = voices.clock + _rng.randf_range(0.2, 1.0) * e.pause_max
	rank.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var keep := {}
	for i in mini(rank.size(), 6):
		if rank[i][0] > -64.0: keep[rank[i][1]] = true
	for e: Variant in _playing.keys():
		if not is_instance_valid(e) or not keep.has(e) or not voices.is_playing(_playing[e]): voices.stop(_playing[e], 0.5); _playing.erase(e)
	for i in mini(rank.size(), 6):
		if keep.has(rank[i][1]) and not _playing.has(rank[i][1]): var h := voices.play(rank[i][2], (rank[i][1] as Node3D).global_position, (rank[i][1] as SoundEmitter).volume_db, 1.0, rank[i][1]); if h: _playing[rank[i][1]] = h

func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0 and not data.is_empty():
		_tick = 0.2
		if map != null and not is_instance_valid(map): leave()
		if not get_tree().paused:
			if map != null: _blend_openings()
			_serve_spots(); _serve_emitters()
		_mix_beds()
	for b in _beds:
		if b.e == null: continue
		var rate := 1.0 - exp(-delta * (1.6 if b.want > b.db else 1.1)); b.db = lerpf(b.db, maxf(b.want, -80.0), rate)
		if b.db < -58.0 and b.want < -70.0:
			if b.node.playing: b.node.stop()
			continue
		if not b.node.playing: b.node.play(fposmod(Time.get_ticks_msec() * 0.001, maxf(b.e.duration - 1.0, 1.0)))
		b.node.volume_db = b.e.volume + b.db + level
func beds_playing() -> int:
	var n := 0
	for b in _beds: n += int(b.node.playing)
	return n
