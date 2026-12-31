extends "res://qa/tools/ai_lab.gd"
## Real opponents driven by the real AI on the training map, seen from eye height. Measures sliding of the drawn feet and the cost of the bodies.
var last: Dictionary = {}; var slides: Array[float] = []; var cost := 0; var frames := 0; var peak := 0
func _process(_dt: float) -> void:
	if dir == null: return
	var c := 0
	for e: Enemy in dir.enemies:
		if e.body == null or not e.alive or not (e.body is EnemyBody) or e.body.pose == null: continue
		c += e.body.cost_usec; e.body.cost_usec = 0
	cost += c; frames += 1; peak = maxi(peak, c)
func _measure() -> void:
	while is_inside_tree():
		await RenderingServer.frame_post_draw
		for e: Enemy in dir.enemies:
			if not e.alive or e.body == null or e.body.interval > 0.0: continue
			var b: EnemyBody = e.body; var X := b.get_global_transform_interpolated() * b.skeleton.transform
			for f in 2:
				var k := "%d_%d" % [e.get_instance_id(), f]; var i: int = BodyRig.SIDE[f] + BodyRig.FOOT; var a := X * b.pose.P[i]; var B := X.basis * Basis(b.pose.G[i]); var ball := a + B * Vector3(0, -0.1, -0.134); var heel := a + B * Vector3(0, -0.1, 0.055); var hl := heel.y < ball.y; var p := heel if hl else ball
				if b.feet.planted[f]:
					var o: Array = last.get(k, [p, 0.0, hl])
					if o[2] == hl: o[1] = float(o[1]) + Vector2(p.x - o[0].x, p.z - o[0].z).length()
					last[k] = [p, o[1], hl]
				elif last.has(k): slides.append(float(last[k][1]) * 100.0); last.erase(k)
func run() -> void:
	await open("training", 1.0); Enemy.body_script = null; get_window().size = Vector2i(1600, 900); var cam := Camera3D.new(); add_child(cam); cam.fov = 60.0; cam.current = true; var ims: Array[Image] = []
	add_player(Vector3(3, 0, -7)); player.light_level = 0.35; player.immortal = true; var at := [Vector3(-10.5, 0, 0), Vector3(-9.0, 0, 1.2), Vector3(-6, 0, 4), Vector3(-9, 0, -6), Vector3(9, 0, -6.5), Vector3(8.5, 0, 6), Vector3(4, 0, 4)]
	for i in at.size(): add_enemy(at[i], i * 1.1, &"professional", Personality.IDS[i % 6], [&"stand", &"guard", &"stand", &"lean", &"sit", &"stand", &"stand"][i])
	_measure.call_deferred(); var n := 0
	for step in 16:
		if step == 2: Events.noise.emit(player.global_position, 26.0, &"object", player)
		if step == 6: Events.noise.emit(player.global_position, 60.0, &"shot", player)
		if step == 11: for e: Enemy in dir.enemies.duplicate(): if e.alive and n < 3: n += 1; var d := DamageInfo.new(); d.amount = 300.0; d.direction = (e.global_position - player.global_position).normalized(); d.position = e.global_position + Vector3.UP * 1.2; d.impulse = 2.5; d.source = player; e.take_damage(d)
		await sim(1.1); var best: Enemy = null
		for e: Enemy in dir.enemies:
			if e.body and (best == null or (e.flat_speed() * 3.0 + e.gun.raise * 2.0 + (4.0 if not e.alive and step in [11, 12] else 0.0)) > (best.flat_speed() * 3.0 + best.gun.raise * 2.0 + (4.0 if not best.alive and step in [11, 12] else 0.0))): best = e
		var c := best.global_position + Vector3.UP * 1.0; var from := c + Vector3(2.2, 0.7, 1.9)
		for a in 12: var t := c + Vector3(cos(a * 0.52) * 3.0, 0.65, sin(a * 0.52) * 3.0); if dir.world.clear(c, t, Layers.WORLD | Layers.PROP): from = t; if a > step % 5: break
		cam.look_at_from_position(from, c - Vector3.UP * 0.05); await get_tree().process_frame; await RenderingServer.frame_post_draw; ims.append(get_viewport().get_texture().get_image()); note(step, " ", best.state, " v ", snappedf(best.flat_speed(), 0.01), " raise ", snappedf(best.gun.raise, 0.01))
	slides.sort(); var m := 0.0; for x in slides: m += x
	print("SCENE steps %d  slide cm mean %.2f  median %.2f  p95 %.2f  max %.2f   body cost ms/frame mean %.2f peak %.2f" % [slides.size(), m / maxi(slides.size(), 1), slides[slides.size() / 2] if slides.size() else 0.0, slides[int(slides.size() * 0.95)] if slides.size() else 0.0, slides[-1] if slides.size() else 0.0, cost / 1000.0 / maxi(frames, 1), peak / 1000.0])
	CharactersStage.sheet(ims, 4, "scene.png", Rect2i(), 520); Game.player = null; Game.map = null
