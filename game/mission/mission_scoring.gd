class_name MissionScoring
## Transparent scoring. The parts of a mission add up to 1000 points, difficulty multiplies the sum.
## The grade uses the sum before the multiplier, so an S means the same skill on every difficulty.
const PARTS := {                     ## points at stake; what a mode does not judge is missing
	&"clearance": {objectives = 300, time = 150, accuracy = 200, damage = 200, noise = 150},
	&"recovery": {objectives = 350, time = 150, accuracy = 100, damage = 200, noise = 200},
	&"survival": {objectives = 400, accuracy = 250, damage = 350},
	&"training": {objectives = 400, time = 300, accuracy = 300},
}
## Seconds a careful player needs with the smallest garrison. Slow play up to par costs nothing, a hurry earns nothing.
const PAR := {
	&"training": {&"clearance": 150.0, &"recovery": 120.0, &"training": 50.0},
	&"residence": {&"clearance": 420.0, &"recovery": 360.0},
	&"ward17": {&"clearance": 660.0, &"recovery": 540.0},
	&"level38": {&"clearance": 600.0, &"recovery": 480.0},
}
const PAR_PER_OPPONENT := 15.0       ## for every one above the smallest garrison
const PAR_ZERO := 2.5                ## this many times par earns nothing
const AIM_FULL := 0.90               ## share of shots that hit; only aimed single shots get there
const AIM_ZERO := 0.15
const DAMAGE_ZERO := 100.0           ## lost health that costs all points; health that grows back counts again
const LOUD := 30.0                   ## metres a sound must carry to give a position away; suppressed shots carry 24
const LOUD_GAP := 1.5                ## seconds; a burst or a fight without pause is one moment
const GRADES := [[920, "S"], [780, "A"], [640, "B"], [480, "C"]]

static func difficulty_factor(id: StringName) -> float:
	var d := Game.difficulty(id)
	return d.score_factor if d else 1.0

## 0 where time is not judged.
static func par_time(r: Dictionary) -> float:
	var of_map: Dictionary = PAR.get(StringName(r.map), PAR[&"residence"]); var info: MapInfo = Game.maps.get(StringName(r.map))
	if not of_map.has(StringName(r.mode)): return 0.0
	if StringName(r.mode) == &"training": return of_map[&"training"]
	return of_map[StringName(r.mode)] + PAR_PER_OPPONENT * maxi(int(r.enemies_total) - (info.enemies_min if info else 0), 0)

## Loud moments a tidy operation may have before every point is gone.
static func noise_limit(r: Dictionary) -> float: return 3.0 + 0.8 * r.enemies_total

## One row per part: {key, value, unit, points, max}. `value` is a finished text without words, except for the
## units percent and health, which the results screen formats. The rows are the whole truth: their points
## add up to the sum that decides the grade.
static func breakdown(r: Dictionary) -> Array[Dictionary]:
	var stake: Dictionary = PARTS.get(StringName(r.mode), PARTS[&"clearance"]); var won: bool = r.success; var out: Array[Dictionary] = []
	var share := float(r.objectives_done) / maxf(r.objectives_total, 1.0); var kept := 1.0 if won else share * 0.5      # an unfinished mission earns little for style
	var add := func(part: String, key: StringName, value: Variant, unit: StringName, f: float) -> void:
		if stake.has(part): out.append({key = key, value = value, unit = unit, points = roundi(stake[part] * clampf(f, 0.0, 1.0)), max = stake[part]})
	add.call("objectives", &"SCORE_OBJECTIVES", "%d / %d" % [r.objectives_done, r.objectives_total], &"", share)
	var par := par_time(r)
	if par > 0.0: add.call("time", &"SCORE_TIME", "%s / %s" % [_clock(r.time), _clock(par)], &"", (1.0 - (r.time - par) / (par * (PAR_ZERO - 1.0))) if won else 0.0)
	# finishing without a shot is discipline, not a missing statistic
	var aim := 1.0 if r.shots == 0 else inverse_lerp(AIM_ZERO, AIM_FULL, float(r.hits) / r.shots)
	add.call("accuracy", &"SCORE_ACCURACY", float(r.hits) / r.shots if r.shots > 0 else "—", &"percent" if r.shots > 0 else &"", clampf(aim, 0.0, 1.0) * kept)
	add.call("damage", &"SCORE_DAMAGE", r.damage_taken, &"health", (1.0 - r.damage_taken / DAMAGE_ZERO) if won else 0.0)
	add.call("noise", &"SCORE_NOISE", str(r.get("noise", 0)), &"", (1.0 - r.get("noise", 0) / noise_limit(r)) if won else 0.0)
	return out

static func _clock(s: float) -> String: return "%d:%02d" % [int(s) / 60, int(s) % 60]

## Fills score, grade and breakdown.
static func evaluate(r: Dictionary) -> void:
	var total := 0; r.breakdown = breakdown(r)
	for p: Dictionary in r.breakdown: total += p.points
	r.score = roundi(total * difficulty_factor(StringName(r.difficulty))); r.grade = "D"
	if not r.success: return
	for g: Array in GRADES:
		if total >= g[0]: r.grade = g[1]; return
