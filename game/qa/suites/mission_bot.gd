extends QABot
## The test player, taught the rules of the current modes: it walks out after the last assault and waits for late arrivals.
func _plan_survival() -> void:
	var m := mission.mode as ModeSurvival
	if m.leaving and _seen.is_empty(): doing = "exit"; legs.go(mission.nearest_exit().global_position); return
	super()

## A thing that cannot be focused from here: walk round to the other places from which a hand reaches it.
var _tried := 0.0
var _spot := 0
func _use_or_look(delta: float) -> void:
	super(delta)
	var thing := _reachable()
	if thing == Vector3.INF: _tried = 0.0; return
	_tried += delta
	if _tried < 3.0 or is_instance_valid(focus): return
	var places := mission.population.reach_from(thing - Vector3.UP * 0.06)
	if places.is_empty(): return
	var goal := places[_spot % places.size()]; var to := goal - feet(); to.y = 0.0
	if to.length() < 0.25 or _tried > 9.0: _spot += 3; _tried = 1.5; return
	var f := player.aim_direction() * Vector3(1, 0, 1); f = f.normalized(); cmd.move = Vector2(to.normalized().dot(f.cross(Vector3.UP)), to.normalized().dot(f)) * 0.6
