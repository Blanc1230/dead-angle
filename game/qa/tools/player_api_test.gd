extends "res://qa/tools/player_common.gd"
## Input reading, published API, health, interaction and the promise that a setting at 0 really is off.
## tools/gd tool res://qa/tools/player_api_test.gd [--part=keys,health,view,interact,settings]
var map: MapRoot
var seen := {}
func run() -> void:
	map = await load_map(); Game.player = await spawn(Vector3(-11.5, 0, -5), 0.0); p.weapons.equip(Game.weapons[&"halden6"], Game.weapons[&"lode9"], &"flash", Game.difficulty(&"regular"))
	for part: String in String(QA.args.get("part", "keys,zones,health,view,interact,settings")).split(","): await call("_" + part)
	print("RESULT failures=", bad)
func frames(n: int) -> void:
	for i in n: await get_tree().process_frame
func key(action: StringName, down: bool) -> void:
	var e := (InputMap.action_get_events(action)[0] as InputEvent).duplicate() as InputEvent; e.set("pressed", down)
	if e is InputEventKey: (e as InputEventKey).keycode = (e as InputEventKey).physical_keycode
	Input.parse_input_event(e)
func mouse(v: Vector2) -> void: var e := InputEventMouseMotion.new(); e.screen_relative = v * DisplayServer.screen_get_max_scale(); e.relative = v; Input.parse_input_event(e)
func hurt(a: float, src: Node = null) -> void: var i := DamageInfo.new(); i.amount = a; i.source = src; i.direction = Vector3(0, 0, 1); p.take_damage(i)
func _keys() -> void:
	p.controller = p.get_node("Input"); Game.state = Game.State.PLAYING; p.set_look(0, 0); await frames(3)
	mouse(Vector2(100, 50)); Input.flush_buffered_events(); await frames(1); await frames(1)
	ok("mouse", absf(p.yaw + 0.12) < 1e-4 and absf(p.pitch + 0.06) < 1e-4, "100x50 counts: yaw %.4f pitch %.4f, camera yaw %.4f" % [p.yaw, p.pitch, p.camera.global_rotation.y])
	Settings.set_value(&"controls/invert_y", true); Settings.set_value(&"controls/sensitivity", 2.0); p.set_look(0, 0); mouse(Vector2(100, 50)); Input.flush_buffered_events(); await frames(2)
	ok("inverted, doubled", absf(p.yaw + 0.24) < 1e-4 and absf(p.pitch - 0.12) < 1e-4, "yaw %.4f pitch %.4f" % [p.yaw, p.pitch]); Settings.set_value(&"controls/invert_y", false); Settings.set_value(&"controls/sensitivity", 1.0)
	Settings.set_value(&"controls/smoothing", 1.0); p.set_look(0, 0); mouse(Vector2(100, 0)); Input.flush_buffered_events(); await frames(2); var early := p.yaw; await seconds(0.5); ok("smoothing", absf(early) < 0.11 and absf(p.yaw + 0.12) < 2e-3, "after two frames %.4f, final %.4f" % [early, p.yaw]); Settings.set_value(&"controls/smoothing", 0.0)
	key(&"move_forward", true); key(&"move_right", true); await frames(3); var c := p.command; ok("diagonal", c.move.is_equal_approx(Vector2(1, 1).normalized()), str(c.move)); key(&"move_forward", false); key(&"move_right", false)
	key(&"crouch", true); await frames(2); key(&"crouch", false); await seconds(0.5); var low := p.stance; key(&"crouch", true); await frames(2); key(&"crouch", false); await seconds(0.5); ok("crouch toggle", low == &"crouch" and p.stance == &"stand")
	Settings.set_value(&"controls/crouch_toggle", false); key(&"crouch", true); await seconds(0.5); low = p.stance; key(&"crouch", false); await seconds(0.5); ok("crouch hold", low == &"crouch" and p.stance == &"stand"); Settings.set_value(&"controls/crouch_toggle", true)
	Settings.set_value(&"controls/lean_toggle", true); key(&"lean_left", true); await frames(2); key(&"lean_left", false); await seconds(0.4); var l := p.lean; key(&"lean_left", true); await frames(2); key(&"lean_left", false); await seconds(0.4); ok("lean toggle", l < -0.9 and absf(p.lean) < 0.01, "%.2f" % l); Settings.set_value(&"controls/lean_toggle", false)
	Settings.set_value(&"controls/aim_toggle", true); key(&"aim", true); await frames(2); key(&"aim", false); await seconds(1.5); var a := p.weapons.aim_fraction; p.set_look(0, 0); mouse(Vector2(100, 0)); Input.flush_buffered_events(); await frames(2)
	ok("aim toggle and zoomed look", a > 0.98 and absf(p.yaw) > 0.05 and absf(p.yaw) < 0.12 * 0.8, "aim %.2f, 100 counts give %.4f rad, zoom %.2f, fov %.1f" % [a, p.yaw, p.rig.zoom, p.camera.fov]); key(&"aim", true); await frames(2); key(&"aim", false); Settings.set_value(&"controls/aim_toggle", false); await seconds(0.8)
	key(&"weapon_secondary", true); await frames(2); key(&"weapon_secondary", false); await seconds(1.6); ok("slot 2", p.weapons.current.slot == 2)
	Game.state = Game.State.BRIEFING; key(&"move_forward", true); mouse(Vector2(50, 0)); await frames(3); ok("nothing moves outside play", p.command.move == Vector2.ZERO and p.speed() < 0.01); key(&"move_forward", false); Game.state = Game.State.BOOT; p.controller = d; await frames(2)
func _health() -> void:
	seen = {}; Events.player_damaged.connect(func(_i: DamageInfo, h: float) -> void: seen.damaged = h); Events.player_died.connect(func(_i: DamageInfo) -> void: seen.died = int(seen.get("died", 0)) + 1)
	p.health = 100.0; p._ceiling = 100.0; hurt(50.0, self); ok("damage", p.health == 50.0 and seen.damaged == 50.0); p._since_hit = 5.9; await seconds(9.0); ok("partial recovery", absf(p.health - 70.0) < 0.1, "50 -> %.1f with share 0.4" % p.health)
	hurt(200.0, self); ok("death", not p.alive and p.health == 0.0 and seen.died == 1); hurt(10.0, self); ok("dies once", seen.died == 1); d.cmd.move = Vector2(0, 1); d.cmd.look = Vector2(0.01, 0); var y := p.yaw; await seconds(3.0); ok("body settles", p.speed() < 0.01 and p.yaw == y and absf(p.camera.global_position.y - 0.17) < 0.02, "eye %.2f" % p.camera.global_position.y); d.still()
	p.queue_free(); await frames(2); Game.player = await spawn(Vector3(-11.5, 0, -5), 0.0); p.weapons.equip(Game.weapons[&"halden6"], Game.weapons[&"lode9"], &"flash", Game.difficulty(&"regular"))
func _view() -> void:
	p.set_look(0.5, 0.2); await frames(3); var f := p.aim_direction(); var want := Basis.from_euler(Vector3(0.2, 0.5, 0)) * Vector3.FORWARD; ok("set_look", f.angle_to(want) < 0.004, "error %.5f" % f.angle_to(want))
	p.add_view_kick(0.05, 0.01); await seconds(1.0); ok("kick stays", absf(p.pitch - 0.25) < 1e-4 and absf(p.yaw - 0.51) < 1e-4, "pitch %.4f yaw %.4f" % [p.pitch, p.yaw]); p.set_look(0, 0); p.add_view_kick(0.05, 0.0, 0.6); await seconds(1.5); ok("kick with share 0.6 settles back", absf(p.pitch - 0.02) < 5e-4, "%.4f" % p.pitch)
	for h: Array in [[60.0, 60.0], [88.0, 88.0], [115.0, 115.0]]: Settings.set_value(&"camera/fov", h[0]); await frames(2); var hor := rad_to_deg(2.0 * atan(tan(deg_to_rad(p.camera.fov) * 0.5) * 16.0 / 9.0)); ok("fov %d" % h[0], absf(hor - h[1]) < 0.05, "vertical %.2f" % p.camera.fov)
	Settings.set_value(&"camera/fov", 88.0); Settings.set_value(&"camera/profile", "bodycam"); d.cmd.look = Vector2(0.01, 0); await seconds(0.5); var lag := p.aim_direction().angle_to(-p.camera.global_basis.z); var eye := p.camera.global_position.y; ok("body camera trails", lag > 0.01 and lag < 0.08 and eye < 1.45, "%.1f degrees behind, eye at %.2f" % [rad_to_deg(lag), eye]); d.still(); await seconds(1.0)
	ok("body camera catches up", p.aim_direction().angle_to(-p.camera.global_basis.z) < 0.001); Settings.set_value(&"camera/profile", "tactical"); place(Vector3(0, 0, 0), 1.0); await frames(1); ok("teleport", p.camera.global_position.distance_to(Vector3(0, 1.66, 0)) < 0.01 and absf(p.yaw - 1.0) < 1e-5); place(Vector3(-11.5, 0, -5))
	var e := p.exposure(); d.press("flashlight"); await frames(6); ok("exposure", p.is_light_on() and p.exposure() > e + 0.2, "%.2f, with torch %.2f" % [e, p.exposure()]); d.press("flashlight"); await frames(8)
func _interact() -> void:
	var log_ := []; Events.focus_changed.connect(func(it: Interactable, k: StringName) -> void: log_.append(k if it else &"-")); Events.interact_progress.connect(func(x: float) -> void: seen.progress = x)
	var door := map.doors[0] as Door; var c := door.passage_centre(); place(c + Vector3(0, -c.y, 0.9) if absf(door.global_basis.z.z) > 0.5 else c + Vector3(0.9, -c.y, 0)); var to := door.handle_position() - p.camera.global_position; p.set_look(atan2(-to.x, -to.z), asin(to.normalized().y)); await frames(6)
	ok("door focus", p.interaction.door() == door, "focus log %s" % [log_]); d.press("interact_pressed"); await seconds(2.0); ok("tap opens", door.openness > 0.9, "%.2f" % door.openness)
	door.request_close(p); await seconds(2.5); p.set_look(atan2(-to.x, -to.z), asin(to.normalized().y)); await frames(4); d.press("interact_pressed"); d.cmd.interact_held = true; await seconds(1.0); var part := door.openness; d.still(); await seconds(0.6); ok("hold peeks", part > 0.03 and part < 0.6 and absf(door.openness - part) < 0.08, "%.2f, after release %.2f" % [part, door.openness])
	door.request_close(p); await seconds(2.5); await frames(4); d.notches = 1.0; await seconds(1.2); var one := door.openness; d.notches = 2.0; await seconds(1.2); ok("wheel peeks", one > 0.03 and one < 0.12 and door.openness > one + 0.08, "1 notch %.2f, 3 notches %.2f" % [one, door.openness]); door.request_close(p); await seconds(1.5)
	var it := Interactable.new(); it.hold_seconds = 0.5; var s := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3.ONE * 0.12; s.shape = b; it.add_child(s); var folder := Node3D.new(); add_child(folder); folder.add_child(it); place(Vector3(-10.5, 0, -5)); p.set_look(0, 0); it.global_position = p.camera.global_position + Vector3(0.1, 0.05, -1.4); await frames(5); var used := [0]; it.used.connect(func(_w: Node) -> void: used[0] += 1)
	ok("near miss still focuses", p.interaction.focus == it); d.press("interact_pressed"); d.cmd.interact_held = true; await seconds(0.25); var half: float = seen.get("progress", 0.0); d.still(); await frames(3); ok("hold can be cancelled", half > 0.3 and half < 0.8 and used[0] == 0 and seen.progress == 0.0, "%.2f" % half); d.press("interact_pressed"); d.cmd.interact_held = true; await seconds(0.8); ok("hold completes once", used[0] == 1); d.still()
	var w := box(p.camera.global_position + Vector3(0, 0, -0.8), Vector3(1, 1, 0.05)); await seconds(0.1); ok("not through a wall", p.interaction.focus == null); w.queue_free(); folder.queue_free(); await frames(3)
func _settings() -> void:
	# With everything at 0 walking may only move the eye along the ground: no height, side or roll motion at all.
	for calm: bool in [false, true]:
		for k: String in ["head_bob", "shake", "motion_blur", "grain", "chromatic", "distortion", "vignette", "dof", "exposure_adapt"]: Settings.set_value(StringName("camera/" + k), 1.0 if calm else 0.0)
		Settings.set_value(&"access/reduced_motion", calm); place(Vector3(-12, 0, 0), -PI * 0.5); await frames(3); d.cmd.move = Vector2(0, 1); d.cmd.sprint = true; var worst := 0.0; var roll := 0.0
		for i in 60: await ticks(2); await frames(1); worst = maxf(worst, maxf(absf(p.camera.global_position.y - 1.66), absf(p.camera.global_position.z))); roll = maxf(roll, absf(p.camera.global_rotation.z) + absf(p.camera.global_rotation.x))
		p.rig.landed(5.0); hurt(5.0, self); await ticks(6); await frames(1); worst = maxf(worst, absf(p.camera.global_position.y - 1.66)); roll = maxf(roll, absf(p.camera.global_rotation.z) + absf(p.camera.global_rotation.x)); d.still(); await seconds(0.4)
		ok("reduced motion is still" if calm else "all camera settings at 0", worst < 1e-3 and roll < 1e-4, "largest offset %.5f m, turn %.6f rad" % [worst, roll])
		if not calm: await seconds(1.2); ok("image pass costs nothing", not p.fx._rect.visible and not p.fx.attributes.auto_exposure_enabled and not p.fx.attributes.dof_blur_far_enabled)
	Settings.set_value(&"access/reduced_motion", false); place(Vector3(-12, 0, 0), -PI * 0.5); d.cmd.move = Vector2(0, 1); var hi := 0.0; var lo := 9.0
	for i in 120: await ticks(1); await frames(1); if i > 50: hi = maxf(hi, p.camera.global_position.y); lo = minf(lo, p.camera.global_position.y)
	ok("head bob at 1", hi - lo > 0.035 and hi - lo < 0.09, "height range %.3f m" % (hi - lo)); d.still()
func _zones() -> void:
	await seconds(0.3); var space := p.get_world_3d().direct_space_state; var out := {}
	var shoot := func(x: float, y: float) -> StringName:
		var a := p.global_position + Vector3(x, y, -3.0); var r := space.intersect_ray(_bullet(a, a + Vector3(0, 0, 6))); return (r.collider as Hitbox).zone if not r.is_empty() and r.collider is Hitbox else &"none"
	ok("zones standing", shoot.call(0.0, 1.66) == &"head" and shoot.call(0.0, 1.2) == &"torso" and shoot.call(0.0, 0.4) == &"leg" and shoot.call(0.5, 1.2) == &"none", "%s %s %s" % [shoot.call(0.0, 1.66), shoot.call(0.0, 1.2), shoot.call(0.0, 0.4)])
	d.cmd.crouch = true; await seconds(0.5); ok("zones crouched", shoot.call(0.0, 1.5) == &"none" and shoot.call(0.0, 1.1) == &"head", "%s at 1.5 m, %s at 1.1 m" % [shoot.call(0.0, 1.5), shoot.call(0.0, 1.1)]); d.still(); await seconds(0.5)
	p.set_look(0, 0); d.cmd.lean = 1.0; await seconds(0.6); ok("zones leaning", shoot.call(0.42, 1.66) == &"head" and shoot.call(0.0, 1.66) != &"head", "head follows by %.2f m" % p.motor.lean_offset()); d.still(); await seconds(0.4)
	p.health = 100.0; p._ceiling = 100.0; var h: Hitbox = p.get_node("Hitboxes/Head"); var i := DamageInfo.new(); i.amount = 20.0; i.source = self; Game.config = MissionConfig.new(); Game.config.difficulty = Game.difficulty(&"recruit"); h.hit(i)
	ok("head hit on recruit", absf(p.health - (100.0 - 20.0 * h.multiplier * Game.config.difficulty.damage_to_player)) < 0.01 and i.zone == &"head", "%.1f left, difficulty factor %.2f" % [p.health, Game.config.difficulty.damage_to_player]); Game.config = null; p.health = 100.0; p._ceiling = 100.0
	# the player's own rays never end on the player
	var worst := 0
	for k in 40: p.set_look(randf_range(-3, 3), randf_range(-1.45, 1.45)); d.cmd.lean = [-1.0, 0.0, 1.0][k % 3]; await seconds(0.05); var q := _bullet(p.eye_position(), p.eye_position() + p.aim_direction() * 30.0); q.exclude = p.ray_exclusions(); var r := space.intersect_ray(q); worst += int(not r.is_empty() and r.collider is Hitbox)
	ok("own zones excluded", worst == 0); d.still(); p.set_look(0, 0); await seconds(0.5)
func _bullet(a: Vector3, b: Vector3) -> PhysicsRayQueryParameters3D: var q := PhysicsRayQueryParameters3D.create(a, b, Layers.BULLET); q.collide_with_areas = true; return q
