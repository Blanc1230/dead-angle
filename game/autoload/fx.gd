extends Node
## Pooled visual effects. OWNER: fx. Every call is safe before the pools exist.
## Nothing is created during play: particles go into persistent emitters, decals, cases and lights are recycled.
const NEAR_VIEW := 38.0
const DENSITY := [0.35, 0.65, 1.0, 1.4]
const DECALS := [28, 48, 72, 96]
const CASINGS := [12, 24, 36, 48]
var particles: FxParticles
var decals: FxDecals
var casings: FxCasings
var flash: FxFlash
var motes: FxMotes
var _root: Node3D
var _off := true                       ## no pictures: before the pools exist and without a window
var _calm := false                     ## access/reduced_flash
var _floor_frame := -1
var _floor_at := Vector3.INF
var _floor_y := 0.0
var _blood_ms := 0
var _sound_ms := {}
var _ray := PhysicsRayQueryParameters3D.new()

func _ready() -> void:
	_off = DisplayServer.get_name() == "headless"; _ray.collision_mask = Layers.WORLD | Layers.PROP
	_root = Node3D.new(); _root.name = "Pools"; add_child(_root); casings = FxCasings.new(); _root.add_child(casings)
	if not _off:
		particles = FxParticles.new(); decals = FxDecals.new(); flash = FxFlash.new(); motes = FxMotes.new(); flash.particles = particles
		for n: Node3D in [particles, decals, flash, motes]: _root.add_child(n)
	Settings.changed.connect(_on_setting); _quality(); _calm = Settings.get_value(&"access/reduced_flash")

func _on_setting(key: StringName, value: Variant) -> void:
	if key == &"graphics/effects": _quality()
	elif key == &"access/reduced_flash": _calm = value
func _quality() -> void:
	var q := clampi(Settings.level(&"graphics/effects"), 0, 3); casings.set_limit(CASINGS[q])
	if _off: return
	particles.density = DENSITY[q]; decals.set_limit(DECALS[q]); motes.set_quality(q)

func _process(_d: float) -> void:
	if _off: return
	var c := get_viewport().get_camera_3d()
	if c: particles.follow(c.global_position); motes.follow(c)

# ---------------------------------------------------------------- helpers
func _camera_distance(p: Vector3) -> float:
	var c := get_viewport().get_camera_3d(); return c.global_position.distance_to(p) if c else 0.0
## Skips particles nobody can see: far away, or behind the viewer and not close.
func _seen(p: Vector3) -> bool:
	var c := get_viewport().get_camera_3d()
	if c == null: return false
	var d := p - c.global_position; var l := d.length(); return l < 5.0 or (l < NEAR_VIEW and d.dot(-c.global_basis.z) > -0.1 * l)
func _space() -> PhysicsDirectSpaceState3D: return _root.get_world_3d().direct_space_state
func _floor_below(p: Vector3) -> float:
	var f := Engine.get_process_frames()
	if f == _floor_frame and _floor_at.distance_squared_to(p) < 0.5: return _floor_y      # pellets of one shot share it
	_ray.from = p; _ray.to = p + Vector3.DOWN * 6.0; var h := _space().intersect_ray(_ray); _floor_frame = f; _floor_at = p; _floor_y = h.position.y + 0.004 if not h.is_empty() else FxParticles.NO_FLOOR
	return _floor_y
static func _around(n: Vector3, spread: float) -> Vector3:
	return (n + Vector3(randfn(0, spread), randfn(0, spread), randfn(0, spread))).normalized()
func _say(id: StringName, at: Vector3, db: float, gap_ms := 28) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_sound_ms.get(id, -1000)) < gap_ms: return
	_sound_ms[id] = now; AudioDirector.play(id, at, db, 0.08)

## Dust of a burst into the same spot hangs in one cloud: later rounds add less to it. 1 for a first round.
var _cloud := Vector3.INF
var _cloud_load := 0.0
var _cloud_time := 0.0
func _thin(at: Vector3) -> float:
	var now := Time.get_ticks_msec() / 1000.0
	_cloud_load = maxf(0.0, _cloud_load - (now - _cloud_time) * 4.0) if at.distance_squared_to(_cloud) < 1.0 else 0.0
	_cloud = at; _cloud_time = now; _cloud_load += 1.0
	return 1.0 / (1.0 + 0.22 * (_cloud_load - 1.0))

# ---------------------------------------------------------------- published
## `flight` is the direction of the round. One that meets something hard at a flat angle whines on from there.
func impact(position: Vector3, normal: Vector3, surface: StringName, collider: Node3D = null, strength := 1.0, flight := Vector3.ZERO) -> void:
	if collider and collider.get_parent() is Curtain: (collider.get_parent() as Curtain).hit_by_bullet(position, -normal, strength); return
	var s: Dictionary = FxSurfaces.of(surface)
	if s.has("sound"): _say(s.sound, position, linear_to_db(clampf(0.35 + 0.65 * strength, 0.2, 1.0)))
	if flight != Vector3.ZERO and absf(flight.dot(normal)) < float(s.get("glance", 0.0)) and randf() < 0.7: _say(&"ricochet", position, linear_to_db(clampf(strength, 0.3, 1.0)), 160)
	if _off or s.is_empty(): return
	var bare := collider is Hitbox or collider != null and collider.get_parent() is BreakableGlass      # a mark would stay in the air when a body moves or steel falls over
	if s.has("decal") and not bare: decals.place(s.decal, position, normal, s.size * randf_range(0.85, 1.15) * lerpf(0.75, 1.0, clampf(strength, 0.0, 1.0)), collider, randfn(0.0, 0.10) if s.get("grain", false) else INF, s.get("tint", Color.WHITE))
	if not _seen(position): return
	var out := position + normal * 0.012; var ground := _floor_below(position + normal * 0.06); var power := clampf(strength, 0.25, 1.4)
	if s.has("puff"):
		var a: Array = s.puff; var tint: Color = a[1]
		for i in particles.count(a[0] * power * _thin(position)): particles.smoke(out + _around(normal, 0.5) * 0.015, _around(normal, 0.40) * randf_range(0.5, 1.0) * a[5] * power, Color(tint * randf_range(0.88, 1.08), a[4] * randf_range(0.7, 1.0)), a[2], a[3] * randf_range(0.8, 1.25), randf_range(0.75, 1.3) * a[6], 5.5, 0.012)
		if a[0] > 0.0: particles.smoke(out, normal * 2.6 * a[5] * power, Color(tint, a[4] * 0.9), a[2] * 0.6, a[3] * 0.55, 0.32 * a[6], 9.0, 0.0)      # the fast central jet
	if s.has("chips"):
		var a: Array = s.chips
		for i in particles.count(a[0] * power): var big := pow(randf(), 2.4); var z: Vector3 = a[3] * lerpf(0.35, 1.5, big); particles.chip(out, _around(normal, 0.55) * randf_range(0.8, 4.6) * power * lerpf(1.2, 0.6, big) + Vector3.UP * randf() * 0.7, (a[1] as Color).lerp(a[2], randf()), z, randf_range(3.0, 9.0), ground)
	if s.has("sparks"):
		for i in particles.count(s.sparks * power * randf_range(0.6, 1.3)): particles.spark(out, _around(normal, 0.62) * randf_range(2.0, 10.0), randf_range(0.5, 1.0), 0.0011, randf_range(0.10, 0.42), ground)
	if s.has("bits"):
		for i in particles.count(s.bits * power): particles.bit(out, _around(normal, 0.6) * randf_range(0.6, 4.2) + Vector3.UP * 0.4, randf_range(0.003, 0.011), randf_range(3.0, 7.0), ground)
	if s.has("drops"):
		for i in particles.count(s.drops * power): particles.drop(out, _around(normal, 0.42) * randf_range(0.8, 3.4), Color(0.42, 0.46, 0.48, 0.45), randf_range(0.0012, 0.0042), randf_range(0.3, 0.8), ground)

var _haze := 0.0                      ## recent rounds still hanging in the air
var _haze_time := 0.0
func muzzle(muzzle_transform: Transform3D, suppressed: bool, first_person: bool) -> void:
	if _off: return
	var p := muzzle_transform.origin; var f := -muzzle_transform.basis.z.normalized()
	if not first_person and _camera_distance(p) > 60.0: return
	flash.muzzle(muzzle_transform, suppressed, first_person, _calm)
	# In a long burst the puffs overlap anyway: later rounds add less, which halves the drawing work.
	var now := Time.get_ticks_msec() / 1000.0; _haze = maxf(0.0, _haze - (now - _haze_time) * 4.0) + 1.0; _haze_time = now
	var n := (1.0 if suppressed else 3.2) / (1.0 + 0.16 * (_haze - 1.0))
	for i in particles.count(n): particles.smoke(p + f * randf_range(0.02, 0.16), f * randf_range(0.3, 2.4) + Vector3(randfn(0, 0.16), randf_range(0.0, 0.25), randfn(0, 0.16)), Color(0.56, 0.555, 0.55, randf_range(0.05, 0.11) * (0.5 if suppressed else 1.0)), 0.06, randf_range(0.34, 0.72), randf_range(1.3, 2.9), 4.2, -0.012, 1)
	if not suppressed:
		particles.smoke(p + f * 0.05, f * 5.0, Color(0.62, 0.61, 0.60, 0.16), 0.05, 0.42, 0.42, 7.0)
		for i in particles.count(1.6): particles.spark(p + f * 0.05, _around(f, 0.16) * randf_range(8.0, 20.0), randf_range(0.3, 0.7), 0.0007, randf_range(0.03, 0.09))

func casing(transform: Transform3D, velocity: Vector3, kind: StringName) -> void:
	if casings and (_off or _camera_distance(transform.origin) < 14.0): casings.eject(transform, velocity, kind)

func blood(position: Vector3, direction: Vector3) -> void:
	if _off: return
	var dir := direction.normalized()
	if _seen(position):
		for i in particles.count(3.0): particles.smoke(position, _around(dir if i % 2 else -dir, 0.4) * randf_range(0.3, 1.1), Color(0.115, 0.010, 0.009, randf_range(0.16, 0.30)), 0.025, randf_range(0.10, 0.20), randf_range(0.22, 0.42), 6.0, 0.05)
		var ground := _floor_below(position)
		for i in particles.count(5.0): particles.drop(position, _around(dir, 0.35) * randf_range(0.6, 2.6) + Vector3.UP * randf() * 0.6, Color(0.085, 0.006, 0.005, 0.9), randf_range(0.0010, 0.0026), randf_range(0.4, 0.9), ground)
	var now := Time.get_ticks_msec()
	if now - _blood_ms < 140: return
	_blood_ms = now; _ray.from = position + dir * 0.25; _ray.to = position + (dir + Vector3.DOWN * 0.12) * 1.7; var h := _space().intersect_ray(_ray)
	if h.is_empty(): _ray.from = position + dir * 0.3; _ray.to = _ray.from + Vector3.DOWN * 2.2; h = _space().intersect_ray(_ray)
	if not h.is_empty(): decals.place(&"blood", h.position, h.normal, randf_range(0.24, 0.40), null, randfn(0.0, 0.25))

const CRUMBLES: Array[StringName] = [&"concrete", &"plaster"]      ## ceilings that let go of dust when something shakes them
var _trickle_ms := -1000
## Dust shaken from a ceiling or a wall. amount 1 = a light trickle, 3 = plaster comes down. Less than 1 is for what happens many
## times a second, such as rounds into a ceiling: two trickles a second are enough of that.
func dust(position: Vector3, amount := 1.0) -> void:
	if _off or not _seen(position): return
	if amount < 1.0:
		var now := Time.get_ticks_msec()
		if now - _trickle_ms < 480: return
		_trickle_ms = now
	var ground := _floor_below(position + Vector3.DOWN * 0.05)
	for i in particles.count(7.0 * amount): particles.smoke(position + Vector3(randfn(0, 0.26), -randf() * 0.35, randfn(0, 0.26)) * sqrt(amount), Vector3(randfn(0, 0.10), -randf_range(0.2, 1.1), randfn(0, 0.10)), Color(0.60, 0.585, 0.55, randf_range(0.035, 0.085)), 0.18, randf_range(0.5, 1.1), randf_range(1.8, 4.2), 1.3, 0.04, int(i % 3 != 0), ground)
	for i in particles.count(7.0 * amount): var z := randf_range(0.0015, 0.005) * (2.2 if randf() < 0.15 * amount else 1.0); particles.chip(position + Vector3(randfn(0, 0.2), 0, randfn(0, 0.2)) * sqrt(amount), Vector3(randfn(0, 0.2), -randf() * 0.4, randfn(0, 0.2)), Color(0.66, 0.65, 0.62, 0).lerp(Color(0.48, 0.46, 0.43, 0), randf()), Vector3(z, z * 0.6, z), randf_range(5.0, 12.0), ground, 0.8)

## Where the ceiling above a place is, if it is one that crumbles and no further away than `reach`. Otherwise Vector3.INF.
func crumbling_above(p: Vector3, reach: float) -> Vector3:
	if _off: return Vector3.INF
	_ray.from = p; _ray.to = p + Vector3.UP * reach; var h := _space().intersect_ray(_ray)
	return h.position if not h.is_empty() and h.normal.y < -0.9 and Surface.of(h.collider) in CRUMBLES else Vector3.INF

func glass_burst(transform: Transform3D, size: Vector2, direction: Vector3) -> void:
	if _off or not _seen(transform.origin): return
	var dir := direction.normalized(); var x := transform.basis.x.normalized(); var y := transform.basis.y.normalized(); var ground := _floor_below(transform.origin + dir * 0.4); var area := clampf(size.x * size.y, 0.05, 3.0)
	for i in particles.count(70.0 * sqrt(area)): var r := Vector2(randfn(0, 0.22) * size.x, randfn(0, 0.22) * size.y); particles.bit(transform.origin + x * r.x + y * r.y, _around(dir if randf() < 0.8 else -dir, 0.42) * randf_range(0.6, 5.0) * exp(-r.length() * 1.1), randf_range(0.003, 0.016), randf_range(5.0, 14.0), ground)
	for i in particles.count(4.0): particles.smoke(transform.origin, _around(dir, 0.5) * randf_range(0.6, 1.8), Color(0.60, 0.64, 0.64, 0.09), 0.05, randf_range(0.3, 0.55), randf_range(0.5, 1.0), 5.0)

func flash_burst(position: Vector3) -> void:
	if _off: return
	flash.burst(position, _calm); var ground := _floor_below(position + Vector3.UP * 0.2)
	for i in particles.count(11.0): particles.smoke(position + Vector3.UP * 0.05, _around(Vector3.UP, 0.8) * randf_range(0.6, 4.2), Color(0.60, 0.60, 0.61, randf_range(0.18, 0.40)), 0.12, randf_range(0.8, 1.7), randf_range(1.8, 4.6), 4.0, -0.006, i % 2)
	if not _calm:
		for i in particles.count(34.0): particles.spark(position, _around(Vector3.UP, 0.9) * randf_range(3.0, 13.0), randf_range(0.7, 1.0), 0.0014, randf_range(0.2, 0.75), ground)
	if ground > FxParticles.NO_FLOOR: decals.place(&"scorch", Vector3(position.x, ground - 0.004, position.z), Vector3.UP, 0.75)

func tracer(from: Vector3, to: Vector3) -> void:
	if not _off: flash.tracer(from, to)

func clear() -> void:
	_sound_ms.clear()
	if casings: casings.clear()
	if _off: return
	particles.clear(); decals.clear(); flash.clear()

## Live counts for tests and the performance report.
func stats() -> Dictionary:
	return {spawned = particles.spawned if particles else 0, decals = decals.live if decals else 0, casings_flying = casings.flying() if casings else 0, nodes = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)}
