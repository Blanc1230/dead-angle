extends "res://qa/tools/ai_lab.gd"
## Two people search a room after a report: where does everybody stand still, and why?
func run() -> void:
	await open("training", 6.0); add_player(Vector3(12, 0, 8)); player.light_level = 0.0
	var a := add_enemy(Vector3(-10.5, 0, 0), -PI * 0.5, &"veteran", &"experienced"); var b := add_enemy(Vector3(-12, 0, 0.5), -PI * 0.5, &"veteran", &"nervous")
	for e: Enemy in [a, b]: e.mind.note(Vector3(-6, 0, 5), 3.0, 0.8, &"report", dir.now); e.brain.hunt.search(true)
	for i in 50:
		await sim(0.5)
		for e: Enemy in [a, b]: note("%5.1f %-12s %-13s %-22s ph %d looks %d pos %s v %.2f nav mode %d door %d step %d hold %s waited %.1f behind %s goal %s rest %.1f" % [dir.now, e.who.id, e.state, e.brain.log_line, e.brain.hunt._phase, e.brain.hunt._looks, e.global_position.snapped(Vector3.ONE * 0.1), e.flat_speed(), e.nav.mode, e.nav.door, e.nav.door_step, e.nav._holding, e.nav._waited, e.nav._behind, e.nav.goal.snapped(Vector3.ONE * 0.1), e.nav.remaining()])
	finish("trace2")
