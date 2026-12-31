class_name EnemyMemory
extends RefCounted
## What one opponent believes about the intruder: one best position with error and age, plus a probability
## for every zone of the building that leaks through doorways while time passes. Fed only by the senses and by reports.
const WALK := 0.30                       ## share of a zone's belief that may have walked out per second
var e: Enemy
var world: AIMap
var known := false                       ## convinced that an intruder exists
var pos := Vector3.ZERO
var vel := Vector3.ZERO
var error := 0.0                         ## metres
var time := -1e6
var confidence := 0.0                    ## 0..1, fades with DifficultyData.memory_seconds
var source: StringName = &"none"         ## sight, sound, report, evidence, pain, order
var zone_p := PackedFloat32Array()
var zone_checked := PackedFloat32Array() ## when this zone was last looked over
var _next := PackedFloat32Array()

func _init(owner: Enemy, w: AIMap) -> void:
	e = owner; world = w; var n := w.zone_pos.size()
	zone_p.resize(n); _next.resize(n); zone_checked.resize(n); zone_checked.fill(-1e6)

func age(now: float) -> float: return now - time

## Direct sight: no doubt left.
func observe(p: Vector3, v: Vector3, now: float) -> void:
	known = true; pos = p; vel = v; error = 0.25; time = now; confidence = 1.0; source = &"sight"

## Call once when sight is lost, so the map starts from the last seen place.
func anchor() -> void:
	zone_p.fill(0.0); var z := world.zone_at(pos)
	if z >= 0: zone_p[z] = 1.0

## Uncertain information. Returns true when it changed the best guess.
func note(p: Vector3, err: float, conf: float, from: StringName, now: float) -> bool:
	p = world.snap(p); var total := 0.0; var s := err * 0.75 + 2.2      # a rough position still lies somewhere inside the building
	for z in zone_p.size():
		var w := exp(-world.zone_pos[z].distance_squared_to(p) / (2.0 * s * s)); _next[z] = w; total += w
	var k := clampf(conf, 0.05, 0.95)
	for z in zone_p.size(): zone_p[z] = zone_p[z] * (1.0 - k) + _next[z] / maxf(total, 1e-6) * k
	var stale := confidence * exp(-age(now) / 6.0)
	if conf < stale * 0.8 and err >= error: return false
	pos = p; vel = Vector3.ZERO; error = err; time = now; confidence = maxf(conf, confidence * 0.6); source = from
	return true

func fade(dt: float, now: float) -> void:
	confidence *= exp(-dt / maxf(e.difficulty.memory_seconds, 1.0))
	if not e.senses.visible: error = minf(error + dt * 0.55, 25.0)
	if confidence < 0.02 and now - time > 5.0: confidence = 0.0

## The intruder may have moved on: belief leaks into neighbouring zones, slowly through closed doors.
func spread(dt: float) -> void:
	if confidence <= 0.0: return
	for z in zone_p.size(): _next[z] = zone_p[z]
	for z in zone_p.size():
		var p := zone_p[z]
		if p < 0.003: continue
		var links := world.zone_links[z]; var n := links.size()
		if n == 0: continue
		var out := p * minf(WALK * dt, 0.6) / n; var via := world.zone_link_door[z]
		for i in n:
			var f := out
			if via[i] >= 0: f *= 0.3 + 0.7 * minf(world.door_openness(via[i]) * 1.5, 1.0)
			_next[z] -= f; _next[links[i]] += f
	for z in zone_p.size(): zone_p[z] = _next[z]

## Looked at `share` of a zone and nobody was there.
func rule_out(z: int, share: float, now: float) -> void:
	zone_p[z] *= 1.0 - share; zone_checked[z] = now
	if world.zone_pos[z].distance_to(pos) < 3.0 and share > 0.5: confidence *= 0.9

func total() -> float:
	var t := 0.0
	for p in zone_p: t += p
	return t

## He is somewhere, so what remains must add up to one again.
func normalise() -> void:
	var t := total()
	if t < 1e-4:
		for z in zone_p.size(): zone_p[z] = 1.0 / zone_p.size()
	else:
		for z in zone_p.size(): zone_p[z] /= t

func likeliest() -> int:
	var b := -1; var v := 0.0
	for z in zone_p.size():
		if zone_p[z] > v: v = zone_p[z]; b = z
	return b

func forget() -> void:
	confidence = 0.0; zone_p.fill(0.0); error = 0.0; source = &"none"
