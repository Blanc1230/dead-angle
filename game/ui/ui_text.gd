class_name UiText
extends RefCounted
## Formatting shared by screens and HUD.
static func clock(seconds: float) -> String:
	var s := maxi(int(seconds), 0); return "%02d:%02d" % [s / 60, s % 60] if s < 3600 else "%d:%02d:%02d" % [s / 3600, s / 60 % 60, s % 60]
## Number of opponents a mission can have; the same limits as MissionPopulation.head_count().
static func opposition(m: MapInfo, d: DifficultyData) -> Dictionary:
	var low := maxi(m.enemies_min, roundi(m.enemies_min * d.population)); return {a = low, b = clampi(roundi(m.enemies_max * d.population), low, m.enemies_max)}
static func percent(v: float) -> String: return "%d %%" % roundi(v * 100.0)
