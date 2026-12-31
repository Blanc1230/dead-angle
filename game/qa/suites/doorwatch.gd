extends QASuite
## Plays one mission and logs where the bot stands whenever a door does not open for it.  tools/qa doorwatch --map=residence --mode=survival --difficulty=regular --seeds=17004,5
func run() -> void:
	var cfg := make_config(QA.arg("map", "residence"), QA.arg("mode", "clearance"), QA.arg("difficulty", "regular"), int(QA.number("seed", 1))); var state := {n = 0, last = 0.0}
	var watch := func() -> void:
		var bot := Game.player.controller as QABot if is_instance_valid(Game.player) else null
		if bot == null or bot.legs == null: return
		if bot.legs._door_time > 1.8 and bot.legs.door and Game.mission.elapsed - state.last > 0.5:
			state.last = Game.mission.elapsed; var d := bot.legs.door; print("DOORWATCH %.1f %s locked %s open %.2f  t %.1f  feet %s away %.2f err %.1f focus %s" % [Game.mission.elapsed, d.name, d.locked, d.openness, bot.legs._door_time, bot.feet().snappedf(0.01), Vector2(bot.feet().x - d.passage_centre().x, bot.feet().z - d.passage_centre().z).length(), bot.hands.error_deg, bot.focus_name()])
	get_tree().physics_frame.connect(watch)
	for s in QA.arg("seeds", QA.arg("seed", "1")).split(","): cfg.rng_seed = s.to_int(); state.last = 0.0; report(await play(cfg, &"win", 900.0)); await Game.to_menu()
	get_tree().physics_frame.disconnect(watch)
