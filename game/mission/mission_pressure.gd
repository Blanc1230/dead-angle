class_name MissionPressure
extends RefCounted
## Ends hide-and-seek. When very few opponents remain and nothing happens, they grow restless:
## first they can be heard, then they move, and each time they search closer to the player.
const FEW := 2
var level := 0
var quiet := 0.0
var _limit: float
var _next := 0.0
var _director: MissionDirector
var _rng: RandomNumberGenerator

func _init(director: MissionDirector, limit: float) -> void:
	_director = director; _limit = limit; _rng = director.stream("pressure")
	Events.weapon_fired.connect(_on_fired)

func _on_fired(_data: WeaponData, _by: Node) -> void: quiet = 0.0
func calm() -> void: quiet = 0.0; _next = 0.0; _set_level(0)

func tick(delta: float) -> void:
	var left := _director.enemies_left()
	if left == 0 or left > FEW: return
	quiet += delta
	if quiet < _limit: return
	_next -= delta
	if _next > 0.0: return
	_set_level(level + 1)
	_next = _rng.randf_range(14.0, 24.0)
	stir(_director.living()[_rng.randi() % left])

## One nudge. The search area shrinks from "somewhere near" to a room or two, never to the place itself.
func stir(enemy: Enemy) -> void:
	var radius := maxf(12.0 - level * 2.5, 4.0)
	_director.make_audible(enemy)
	var goal := _director.point_near(_director.player.global_position, radius, _rng)
	enemy.receive_report(goal, clampf(0.3 + level * 0.12, 0.0, 0.8), null)

func _set_level(v: int) -> void:
	if v == level: return
	var before := level; level = v
	if (before == 0) != (v == 0): _director.refresh_objective()
