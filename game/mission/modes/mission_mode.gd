@abstract
class_name MissionMode
extends Node
## Rules of one game mode. The director owns the lifecycle, a mode only decides objectives and pressure.
var director: MissionDirector
## Called once while loading, before anything is visible.
@abstract func prepare() -> void
func begin() -> void: pass
func tick(_delta: float) -> void: pass
func on_enemy_down(_enemy: Node, _left: int) -> void: pass
## x = done, y = total. Feeds the result and the score.
@abstract func progress() -> Vector2i
## {key, done, total, position}: exactly what Events.objective_updated carries.
@abstract func objective() -> Dictionary
## Extra facts for the mission panel, the results screen and automated tests.
func details() -> Dictionary: return {}
func planned_enemies() -> int: return 0
func waves_done() -> int: return 0
## Last word on the result before it is judged.
func adjust(_result: Dictionary) -> void: pass
