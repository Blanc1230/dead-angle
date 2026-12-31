extends Node
## Looks for reference-counted parts of a mission that survive leaving it.
func run() -> void:
	Game.world = Node3D.new(); get_tree().root.add_child(Game.world); var watched := {}
	Game.start_mission(_config())
	while Game.state != Game.State.PLAYING: await get_tree().process_frame
	for i in 60: await get_tree().process_frame
	_gather(Game.mission, watched, 0); _gather(Game.player, watched, 0); print("LEAKS watching ", watched.size(), " objects")
	await Game.to_menu()
	for i in 20: await get_tree().process_frame
	var left := {}
	for r: WeakRef in watched:
		if r.get_ref(): left[watched[r]] = left.get(watched[r], 0) + 1
	print("LEAKS alive after leaving: ", left)
func _config() -> MissionConfig:
	var c := MissionConfig.new(); c.map_id = StringName(QA.arg("map", "training")); c.mode = StringName(QA.arg("mode", "clearance")); c.difficulty = Game.difficulty(&"regular"); c.rng_seed = 5; return c
## Follows script variables of scripted objects; resources from files may stay cached and are skipped.
func _gather(o: Object, out: Dictionary, depth: int) -> void:
	if o == null or depth > 7: return
	for w: WeakRef in out:
		if w.get_ref() == o: return
	if o is Resource: return
	out[weakref(o)] = (o.get_script() as Script).get_global_name() if o.get_script() else StringName(o.get_class())
	if o.get_script() == null and not o is Node: return
	for p in o.get_property_list():
		if not p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE: continue
		var v: Variant = o.get(p.name)
		if v is Array:
			for x: Variant in v.slice(0, 40):
				if x is Object and is_instance_valid(x) and not x in [Game, Events, Settings, QA, Fx, AudioDirector]: _gather(x, out, depth + 1)
		elif v is Object and is_instance_valid(v) and not v in [Game, Events, Settings, QA, Fx, AudioDirector, self]: _gather(v, out, depth + 1)
	if o is Node:
		for c in (o as Node).get_children(): _gather(c, out, depth + 1)
