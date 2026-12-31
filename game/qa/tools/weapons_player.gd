extends Node
## The rig inside the real player scene at real frame timing: a scripted hand aims, fires, reloads, sprints and throws.
const OUT := "res://../docs/qa/tmp/weapon_rig/"
class Hand extends RefCounted:
	var c := PlayerCommand.new()
	func poll(_d: float) -> PlayerCommand:
		var o := PlayerCommand.new()
		for k: String in ["move", "look", "sprint", "crouch", "lean", "aim", "fire_held", "fire_pressed", "reload", "utility", "fire_mode", "flashlight", "slot"]: o.set(k, c.get(k))
		c.fire_pressed = false; c.reload = false; c.utility = false; c.fire_mode = false; c.flashlight = false; c.slot = 0; c.look = Vector2.ZERO; return o
var hand := Hand.new()
var p: Player
var bad := 0
func check(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("FAIL ", what)
func run() -> void:
	(load("res://qa/tools/weapons_lib.gd") as GDScript).call(&"in_front", get_window())
	var map: MapRoot = (load("res://maps/training/training.scn") as PackedScene).instantiate(); add_child(map); Game.map = map
	p = (load("res://player/player.tscn") as PackedScene).instantiate(); add_child(p); p.controller = hand
	p.teleport(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-11.5, 0.02, 0.0))); var w := p.weapons      # the long corridor: 20 m of free run
	w.equip(Game.weapons[StringName(QA.args.get("weapon", "halden6"))], Game.weapons[&"lode9"], StringName(QA.args.get("util", "flash")), Game.difficulties[&"regular"]); await _wait(1.0); await _shot("hip")
	hand.c.aim = true; await _wait(0.6); check(w.is_aiming(), "aiming"); await _shot("aim")
	var err := _sight_error(); print("PLAYER sight on axis: %.3f mm, %.4f deg" % [err.x, err.y]); var pitch := p.pitch; var n: int = w.slots[0].fired
	hand.c.fire_held = true; hand.c.fire_pressed = true; await _wait(0.5); var peak := p.pitch; await _shot("burst"); hand.c.fire_held = false; await _wait(1.0)
	print("PLAYER fired %d in 0.5 s, climb %.2f deg, after recovery %.2f deg" % [w.slots[0].fired - n, rad_to_deg(peak - pitch), rad_to_deg(p.pitch - pitch)]); check(w.slots[0].fired > n, "fires")
	hand.c.aim = false; hand.c.reload = true; await _wait(0.9); check(w.is_reloading(), "reloading"); await _shot("reload"); await _wait(3.5); check(not w.is_reloading() and w.ammo_in_magazine == w.current.magazine, "reloaded")
	hand.c.move = Vector2(0, 1); hand.c.sprint = true; await _wait(1.3); await _shot("sprint"); print("PLAYER sprint speed %.2f weight %.2f" % [p.speed(), w.motion.sprint_weight()]); check(p.speed() > 4.0, "runs")
	var t0 := Time.get_ticks_msec(); n = w.slots[0].fired; hand.c.fire_held = true; hand.c.fire_pressed = true
	while w.slots[0].fired == n and Time.get_ticks_msec() - t0 < 2000: await get_tree().process_frame
	print("PLAYER first round out of a sprint after %d ms" % (Time.get_ticks_msec() - t0)); check(Time.get_ticks_msec() - t0 < 450, "fires out of a sprint"); await _wait(0.45); print("PLAYER speed while firing %.2f" % p.speed()); check(p.speed() < 3.4, "firing ends the sprint"); hand.c.fire_held = false
	hand.c.sprint = false; hand.c.move = Vector2.ZERO; hand.c.flashlight = true; await _wait(0.8); await _shot("torch"); hand.c.aim = true; await _wait(0.6); await _shot("torch_aim"); hand.c.aim = false; hand.c.flashlight = true; await _wait(0.4)
	hand.c.slot = 2; await _wait(1.2); check(w.current.id == &"lode9", "sidearm in hand"); await _shot("sidearm")
	hand.c.crouch = true; hand.c.lean = 1.0; hand.c.aim = true; await _wait(0.9); await _shot("lean"); hand.c.lean = 0.0; hand.c.crouch = false; hand.c.aim = false; hand.c.slot = 1; await _wait(1.3)
	hand.c.utility = true; await _wait(0.75); await _shot("throw"); await _wait(1.0); check(w.utility_count == 2, "device used")
	var dip := 0.0; p.teleport(p.global_transform.translated(Vector3.UP * 1.1)); var t := 0.0
	while t < 1.2: await get_tree().process_frame; t += get_process_delta_time(); dip = minf(dip, w.motion._drag.value.y)
	print("PLAYER weapon dips %.1f mm on landing from 1.1 m" % (dip * 1000.0)); check(dip < -0.008, "landing reaction")
	print("WEAPONS_PLAYER failures=", bad); set_meta(&"exit_code", 1 if bad else 0)
func _sight_error() -> Vector2:
	var x := p.camera.global_transform.affine_inverse() * p.weapons.slots[p.weapons.active].view.root.global_transform * p.weapons.slots[p.weapons.active].view.sight
	return Vector2(Vector2(x.origin.x, x.origin.y).length() * 1000.0, rad_to_deg((-x.basis.z).angle_to(Vector3.FORWARD)))
func _wait(s: float) -> void:
	var t := 0.0
	while t < s: await get_tree().process_frame; t += get_process_delta_time()
func _shot(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(OUT + "player_%s.png" % n)
