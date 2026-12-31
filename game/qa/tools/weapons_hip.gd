extends Node
## Where hip-fired rounds land against the crosshair of the interface, with the real player, for every camera profile.
## A round is "inside" when its angle from Player.aim_direction() is not larger than spread_deg() at that moment, which is the circle the crosshair draws.
class Hand extends RefCounted:
	var c := PlayerCommand.new()
	func poll(_d: float) -> PlayerCommand: var o := PlayerCommand.new(); o.move = c.move; o.fire_held = c.fire_held; o.fire_pressed = c.fire_pressed; c.fire_pressed = false; o.look = c.look; return o
var bad := 0
func run() -> void:
	var world := Node3D.new(); add_child(world); var hand := Hand.new()
	for b: Array in [[Vector3(0, -0.1, 0), Vector3(60, 0.2, 60)], [Vector3(0, 5, -6.25), Vector3(60, 20, 0.5)]]:
		var s := StaticBody3D.new(); s.collision_layer = Layers.WORLD; var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = b[1]; cs.shape = bs; s.add_child(cs); world.add_child(s); s.position = b[0]
	var p: Player = (load("res://player/player.tscn") as PackedScene).instantiate(); add_child(p); p.controller = hand; await get_tree().physics_frame
	for profile: String in ["tactical", "cinematic", "bodycam"]:
		Settings.set_value(&"camera/profile", profile)
		for id: StringName in [&"tern9", &"halden6", &"kitec", &"lode9", &"orsk12"]:
			p.teleport(Transform3D(Basis(), Vector3.ZERO)); p.set_look(0.0, 0.0); var w := p.weapons; w.equip(Game.weapons[id], null, &"", Game.difficulties[&"regular"]); await _wait(0.8); var line := ""
			for moving: bool in [false, true]:
				var got: Array[Vector2] = []; var cb := func(_d: WeaponData, _b: Node) -> void: got.append(Vector2(rad_to_deg((w.fire.last.end - p.weapons.global_position).angle_to(p.aim_direction())), _cone(w)))
				Events.weapon_fired.connect(cb); var end := Time.get_ticks_msec() + 2200; var side := 1.0; var n := 0
				while Time.get_ticks_msec() < end or got.size() < 6:
					var s := w.slots[w.active]; s.magazine = 5; hand.c.fire_pressed = true
					if moving and n % 30 == 0: side = -side
					n += 1; hand.c.move = Vector2(side, 0) if moving else Vector2.ZERO; p.set_look(0.0, 0.0); await get_tree().process_frame
				Events.weapon_fired.disconnect(cb); hand.c.move = Vector2.ZERO; var inside := 0; var angles := PackedFloat32Array(); for g in got: inside += int(g.x <= g.y); angles.append(g.x)
				angles.sort(); var share := float(inside) / got.size(); line += "  %s: %d rounds, middle one %.2f deg off, inside the crosshair %.0f %%" % ["moving" if moving else "standing", got.size(), angles[angles.size() / 2], share * 100.0]
				if share < 0.5: bad += 1; line += " FAIL"
			print("HIP ", profile, " ", id, line)
	Settings.set_value(&"camera/profile", "tactical"); print("WEAPONS_HIP failures=", bad); set_meta(&"exit_code", 1 if bad else 0)
var _last := 0.0
func _cone(w: WeaponRig) -> float: return w.spread_deg()
func _wait(s: float) -> void: await get_tree().create_timer(s).timeout
