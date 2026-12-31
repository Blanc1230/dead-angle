extends "res://qa/tools/player_common.gd"
## Nobody may get stuck on, beside or inside low obstacles. Boxes of 0.10 to 1.00 m: step off in eight directions,
## stop with the body half over the edge, turn back, and walk away. Also vaults from every side.
func inside(at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var c := CylinderShape3D.new(); c.radius = 0.28; c.height = 1.2; q.shape = c; q.exclude = [p.get_rid()]; q.collision_mask = Layers.SOLID
	q.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * (0.34 + 0.02 + 0.6)); return not p.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func run() -> void:
	box(Vector3(0, -0.5, 0), Vector3(60, 1, 60)); var worst := {}; var n := 0
	await spawn(Vector3(0, 0.02, 25)); Game.state = Game.State.PLAYING
	var heights: Array[float] = [0.10, 0.20, 0.30, 0.34, 0.36, 0.40, 0.46, 0.50, 0.60, 0.80, 1.00]
	for h in heights:
		var b := box(Vector3(0, h * 0.5, 0), Vector3(0.8, h, 0.9)); await ticks(2); var stuck := 0; var embedded := 0
		for k in 8:
			var yaw := TAU * k / 8.0; var dir := Basis(Vector3.UP, yaw) * Vector3.FORWARD; place(Vector3(0, h + 0.01, 0), yaw); d.still(); await ticks(4); n += 1
			d.cmd.move = Vector2(0, 1); var hold := 0
			for t in 90:                                   # stop as soon as the feet have left the top
				await ticks(1)
				if p.global_position.y < h - 0.02: hold = t; break
			d.still(); await ticks(40); if inside(p.global_position): embedded += 1
			var at := p.global_position; d.cmd.move = Vector2(1, 0); await ticks(40); d.cmd.move = Vector2(0, 1); await ticks(80); d.still(); await ticks(20)
			if (p.global_position - at).slide(Vector3.UP).length() < 0.8 or p.global_position.y > 0.05: stuck += 1
			place(Vector3(0, 0, 0) - dir * 1.0 + Vector3.UP * 0.01, yaw); await ticks(3); d.press("vault"); await ticks(130)      # vault from outside
			if inside(p.global_position): embedded += 1
		worst[h] = [stuck, embedded]; ok("height %.2f" % h, stuck == 0 and embedded == 0, "stuck %d/8, inside the box %d/16" % [stuck, embedded]); b.queue_free(); await ticks(2)
	print("RESULT failures=%d of %d heights" % [bad, heights.size()])
