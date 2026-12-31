extends Node
## Builds, kills, recycles and reuses bodies many times: nothing may leak, nothing may keep an old pose. --rounds=6
func run() -> void:
	var world := Node3D.new(); add_child(world); var s := StaticBody3D.new(); s.collision_layer = Layers.WORLD; var c := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(80, 1, 80); c.shape = bx; c.position.y = -0.5; s.add_child(c); world.add_child(s); var r := RandomNumberGenerator.new(); r.seed = 2; var bad := 0
	for round_ in int(QA.args.get("rounds", "6")):
		var L: Array[EnemyBody] = []; var P: Array[Node3D] = []
		for i in 10:
			var h := Node3D.new(); h.position = Vector3(i * 2.5 - 12.0, 0, 0); world.add_child(h); var b := EnemyBody.obtain(); h.add_child(b); b.build(r.randi() & 0xffff, &"nervous", [&"halden6", &"lode9", &"orsk12"][i % 3], r); L.append(b); P.append(h)
		for i in 30: await get_tree().process_frame
		for b in L:
			if b.head_position().y < 1.4 or b.head_position().y > 1.95 or b.find_children("*", "Area3D", true, false).size() != 11 or not b.alive: bad += 1; print("BAD head ", b.head_position())
			var d := DamageInfo.new(); d.direction = Vector3(r.randf_range(-1, 1), 0, r.randf_range(-1, 1)).normalized(); d.amount = 30.0; b.die(d)
		var t := 0.0
		while t < 3.6: await get_tree().process_frame; t += get_process_delta_time()
		for b in L:
			if b.head_position().y > 0.9: print("still up ", b.head_position()); bad += 1
			if b.fall.doll != null: print("not settled"); bad += 1
			b.recycle()
		for h in P: h.queue_free()
		await get_tree().process_frame; await get_tree().process_frame
		print("POOL round %d objects %d nodes %d static MB %.1f orphans %d" % [round_, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	print("POOL bad ", bad)
