extends QASuite
## Replays one mission of the matrix and prints what the bot does whenever it stops getting anywhere.
## --map= --mode= --difficulty= --seed= --limit=<game seconds> --primary= --utility=
func run() -> void:
	var c := make_config(QA.arg("map", "level38"), QA.arg("mode", "clearance"), QA.arg("difficulty", "realism"), int(QA.number("seed", 1))); var why := await load_mission(c)
	if why != "": report({status = "fail", reason = why}); return
	var bot := QABot.new(&"play"); Game.player.set(&"controller", bot); var last := Vector3.INF; var still := 0; var t := 0; var stops := 0
	while Game.state == Game.State.PLAYING and t < int(QA.number("limit", 300)):
		await seconds(1.0); t += 1
		if Game.player == null: break
		var at: Vector3 = Game.player.global_position; still = still + 1 if at.distance_to(last) < 0.5 else 0; last = at
		if still < 5: continue
		still = -5; stops += 1; var legs: QALegs = bot.legs
		print("STOP t %d feet %s move %s goal %s arrived %s index %d door %s tries %d ground %s" % [t, at.snappedf(0.001), bot.cmd.move.snappedf(0.01), legs.goal.snappedf(0.01), legs.arrived, legs._index, legs.door, legs._tries, Game.player.motor.ground if Game.player.get(&"motor") else null])
		print("     path ", str(legs.path.slice(0, 7)).left(330)); print("     walls ", Game.player.motor._walls if Game.player.get(&"motor") else "")
		if stops > 6: break
	report({status = "pass", stops = stops, state = int(Game.state), t = t})
