extends "res://qa/suites/mission_suite.gd"
## Every map x mode x difficulty, completed by the bot. --shard=i/n takes a share; --maps= --modes=
## --difficulties= narrow the list. A lost fight is repeated with another seed (--attempts=3): the
## combination passes when it can be finished, and every attempt is reported.
const MODES := ["clearance", "recovery", "survival"]
const LEVELS := ["recruit", "regular", "professional", "veteran", "realism"]

static func combinations() -> Array:
	var maps := Array(QA.arg("maps", "residence,ward17,level38").split(",", false)); var out := []
	for mode: String in Array(QA.arg("modes", ",".join(MODES)).split(",", false)):     # neighbours differ in length, so shards balance
		for level: String in Array(QA.arg("difficulties", ",".join(LEVELS)).split(",", false)):
			for m: String in maps: out.append([m, mode, level])
	return out

func run() -> void:
	var shard := QA.arg("shard", "1/1").split("/"); var mine := shard[0].to_int() - 1; var n := maxi(shard[1].to_int(), 1)
	var all := combinations()
	for i in all.size():
		if i % n != mine: continue
		var c: Array = all[i]
		if not ResourceLoader.exists(Game.maps[StringName(c[0])].scene_path):
			report({map = c[0], mode = c[1], difficulty = c[2], status = "fail", reason = "the map does not exist"}); continue
		await _case(c, i)

## Weapons and devices rotate through the cases, so every one of them is used in every full run.
func _case(c: Array, index: int) -> void:
	var tries: Array = []; var attempts := int(QA.number("attempts", 3)); var last := {}
	for a in attempts:
		var cfg := make_config(c[0], c[1], c[2], hash("%s/%s/%s" % c) % 100000 + 1 + a * 1000)
		if not QA.args.has("primary"): cfg.primary = [&"tern9", &"halden6", &"kitec", &"orsk12"][(index + a) % 4]
		if not QA.args.has("utility"): cfg.utility = [&"flash", &"decoy"][(index / 4 + a) % 2]
		last = await play(cfg, &"win", QA.number("timeout", 1200.0))
		last.primary = cfg.primary; last.utility = cfg.utility; tries.append({seed = last.seed, primary = cfg.primary, status = last.status, reason = last.reason, game_s = last.get("game_s", 0)})
		var lost: bool = last.has("result") and last.result.reason == "died" and last.errors.is_empty()
		if not lost: break          # only a clean defeat earns another attempt; faults are final
	last.attempts = tries; report(last)
