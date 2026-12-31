extends Node
## Which part of a map or a mission leaves objects behind? Repeats one thing several times and counts objects
## after everything was freed. The first repetitions fill caches; the last number is the leak per repetition.
## --map=residence [--only=map,ai,...] [--without=Interactive,Props]
const TIMES := 6
func run() -> void:
	var id := QA.arg("map", "residence"); var packed: PackedScene = load("res://maps/%s/%s.scn" % [id, id])
	if QA.args.has("parts"):
		var m := packed.instantiate(); print("REFLEAK parts: ", m.get_children().map(func(c: Node) -> String: return c.name)); m.free()
	for what: String in QA.arg("only", "map,ai,audio,player,population,enemies").split(","):
		var counts := PackedInt32Array()
		for k in TIMES:
			var a := int(Performance.get_monitor(Performance.OBJECT_COUNT)); await _once(packed, what); counts.append(int(Performance.get_monitor(Performance.OBJECT_COUNT)) - a)
		print("REFLEAK %-12s %s" % [what, counts])

func _once(packed: PackedScene, what: String) -> void:
	var box := Node3D.new(); add_child(box); var x: MapRoot = packed.instantiate()
	for part: String in QA.arg("without", "").split(",", false): var n := x.get_node_or_null(part); if n: x.remove_child(n); n.free()
	if what == "bare": x.free(); box.free(); return
	box.add_child(x); Game.map = x
	for i in 8: await get_tree().physics_frame
	match what:
		"ai", "enemies":
			var ai := AIDirector.new(); box.add_child(ai); ai.setup(x)
			if what == "enemies":
				var rng := RandomNumberGenerator.new(); rng.seed = 4
				for s in x.enemy_spawns.slice(0, 8): var e: Enemy = (load("res://ai/enemy.tscn") as PackedScene).instantiate(); box.add_child(e); e.setup(s, Game.difficulty(&"regular"), rng)
				for i in 10: await get_tree().process_frame
				for e in box.get_children(): if e is Enemy: e.body.recycle()
		"audio": AudioDirector.enter_map(x)
		"player": box.add_child((load("res://player/player.tscn") as PackedScene).instantiate())
		"population": var p := MissionPopulation.new(x); p.usable(x.enemy_spawns, x.player_starts[0].global_position)
	for i in 30: await get_tree().process_frame
	AudioDirector.stop_world(); Game.map = null; box.free()
	for i in 20: await get_tree().process_frame
