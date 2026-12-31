extends "res://qa/suites/mission_suite.gd"
## One combination, optionally over several seeds.
## --map= --mode= --difficulty= --seed= | --seeds=1,2,3  --bot=win|die|abort|idle  --timeout=<game seconds>
func run() -> void:
	var seeds := Array(QA.arg("seeds", QA.arg("seed", "1")).split(",", false))
	for s: String in seeds:
		var r := await play(make_config(QA.arg("map", "training"), QA.arg("mode", "clearance"), QA.arg("difficulty", "regular"), s.to_int()), StringName(QA.arg("bot", "win")), QA.number("timeout", 900.0))
		report(r)
