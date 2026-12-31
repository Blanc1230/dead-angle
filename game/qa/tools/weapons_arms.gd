extends Node
## Headless numbers about the arms: wrist bend, elbow place and forearm roll for every weapon, at the hip and aimed, and through a reload.
## Human comfort: extension below about 45 degrees, sideways deviation below about 25, forearm roll below about 80.
const Host := preload("res://qa/tools/weapons_host.gd")
var host: Host
func run() -> void:
	host = Host.new(); add_child(host); await get_tree().physics_frame
	var arms := host.weapons.arms
	if QA.args.has("sr"): var q := str(QA.args.sr).split_floats(","); arms.right.shoulder = Vector3(q[0], q[1], q[2]); arms.right.ease = q[3]; arms.right.pole = Vector3(q[4], -1.0, q[5]); arms.set_meta(&"trial", true)
	if QA.args.has("sl"): var q := str(QA.args.sl).split_floats(","); arms.left.shoulder = Vector3(q[0], q[1], q[2]); arms.left.ease = q[3]; arms.left.hang = Vector3(q[4], -1.0, q[5]); arms.set_meta(&"trial", true)
	for id: StringName in [&"tern9", &"halden6", &"kitec", &"orsk12", &"lode9"]:
		host.command = PlayerCommand.new(); host.weapons.equip(Game.weapons[id], null, &"flash", Game.difficulties[&"regular"]); host.weapons.motion.frozen = true
		for i in 90: host.advance(1.0 / 60)
		_line(id, "hip "); host.command.aim = true; for i in 90: host.advance(1.0 / 60)
		_line(id, "aim "); host.command.aim = false; for i in 60: host.advance(1.0 / 60)
		if not QA.args.has("reload"): continue
		var s := host.weapons.slots[host.weapons.active]; s.magazine = 1; host.command.reload = true; host.advance(1.0 / 60); host.command.reload = false; var worst := 0.0; var at := 0.0; var t := 0.0
		while host.weapons.is_reloading() and t < 8.0:
			host.advance(1.0 / 60); t += 1.0 / 60; var b := bend(host.weapons.arms, host.weapons.arms.left); if maxf(absf(b.x) / 60.0, absf(b.y) / 35.0) > worst: worst = maxf(absf(b.x) / 60.0, absf(b.y) / 35.0); at = t
			if roundi(t * 60) % 12 == 0: _line(id, "reload %.2f" % t, false)
		print("ARMS %s reload worst strain %.2f at %.2f s" % [id, worst, at])
func _line(id: StringName, what: String, both := true) -> void:
	var a := host.weapons.arms; var s := "ARMS %-8s %s" % [id, what]
	for arm: ArmsRig.Arm in ([a.right, a.left] if both else [a.left]):
		var b := bend(a, arm); s += "  %s: extension %4.0f deviation %4.0f roll %4.0f elbow %s wrist %s" % ["R" if arm.sign > 0 else "L", b.x, b.y, b.z, arm.elbow_at.snapped(Vector3.ONE * 0.01), arm.wrist_at.snapped(Vector3.ONE * 0.01)]
	print(s)
## x extension (positive: back of the hand towards the forearm), y deviation (positive: towards the little finger), z roll of the hand against the upper arm's elbow plane
static func bend(rig: ArmsRig, arm: ArmsRig.Arm) -> Vector3:
	var sk := rig.skeleton; var hand := sk.get_bone_global_pose(arm.hand).basis.orthonormalized() * arm.palm.basis; var f := (arm.wrist_at - arm.elbow_at).normalized(); var h := hand.inverse() * f      # forearm direction in the palm frame, straight = -Z
	return Vector3(rad_to_deg(atan2(-h.y, -h.z)), rad_to_deg(atan2(h.x * arm.sign * -1.0, Vector2(h.y, h.z).length())), rad_to_deg(hand.y.signed_angle_to((hand.y - f * hand.y.dot(f)).normalized(), f)))
