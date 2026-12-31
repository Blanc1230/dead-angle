class_name ModeClearance
extends MissionMode
## Neutralise everyone. The last opponents never leave the player searching an empty building.
const LATE := 2                     ## opponents who arrive after half of the others are down, when the story says so
var total := 0
var _late := 0                      ## still outside
var _wait := 0.0                    ## seconds until they are in
var _arrived := false
var _pressure: MissionPressure
var _supplies: MissionSupplies
var _rng: RandomNumberGenerator

func prepare() -> void:
	_rng = director.stream("late"); var count := director.head_count()
	if director.briefing.has_late_arrivals() and count >= director.info.enemies_min + LATE and not director.map.wave_spawns.is_empty(): _late = LATE
	total = director.populate(count - _late) + _late; director.briefing.estimate_around(total, director.stream("estimate"))
	_supplies = MissionSupplies.new(director); _supplies.scatter(); _supplies.carried(total, AIDirector.SMALL_GROUP)
	_pressure = MissionPressure.new(director, 80.0 if director.difficulty.recovery >= 0.4 else 110.0)

func begin() -> void:
	if total == 0: push_error("Nobody could be placed; the mission is called off"); director.end(&"aborted")

func tick(delta: float) -> void:
	if _late > 0 and _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0: _enter()
	else: _pressure.tick(delta)

## They come in out of sight and go to where the last noise was. A blocked view only delays them.
func _enter() -> void:
	var spots := director.population.choose_wave_spawns(_late, director.player.eye_position(), _rng)
	if spots.is_empty(): _wait = 2.0; return
	for s in spots.slice(0, _late): director.send_in(s, _rng); _late -= 1
	_arrived = true; _wait = 1.5 if _late > 0 else 0.0
	if _late == 0: director.radio("INFO_LATE"); director.refresh_objective()

func on_enemy_down(_enemy: Node, left: int) -> void:
	_pressure.calm()
	if _late > 0 and _wait <= 0.0 and total - _late - left >= (total - _late) / 2: _wait = _rng.randf_range(4.0, 14.0)
	director.refresh_objective()
	if left == 0 and _late == 0: director.end(&"complete")
	elif left == 0: _wait = minf(maxf(_wait, 0.1), 3.0)

func progress() -> Vector2i: return Vector2i(total - director.enemies_left() - _late, total)
func planned_enemies() -> int: return total
func objective() -> Dictionary:
	var p := progress(); var key := &"OBJ_CLEAR" if _pressure.level == 0 else &"OBJ_CLEAR_LISTEN"
	return {key = &"OBJ_CLEAR_LATE" if _arrived and _pressure.level == 0 else key, done = p.x, total = p.y, position = null}
func details() -> Dictionary: return {late = _late}
