extends Node
## Every posture and action as stills. --weapon=halden6 --look=4 --set=postures|actions --out=name
const SETS := {
	"postures": [["calm", {}], ["calm walk", {speed = 1.0}], ["guard", {stance = &"guard"}], ["ready", {alert = 1.0}], ["ready walk", {alert = 1.0, speed = 1.3}], ["aim", {aim = 1.0}], ["aim walk", {aim = 1.0, speed = 0.8}], ["aim up right", {aim = 1.0, dir = Vector3(3, 3, -6)}], ["aim down left", {aim = 1.0, dir = Vector3(-4, -3, -5)}], ["run", {speed = 3.2}], ["crouch", {stance = &"crouch"}], ["crouch aim", {stance = &"crouch", aim = 1.0}], ["crouch walk", {stance = &"crouch", speed = 1.0, alert = 1.0}], ["sit", {stance = &"sit"}], ["sit aim", {stance = &"sit", aim = 1.0}], ["lean", {stance = &"lean"}]],
	"actions": [["reload .2", {act = &"reload", at = 0.2, alert = 1.0}], ["reload .45", {act = &"reload", at = 0.46, alert = 1.0}], ["reload .7", {act = &"reload", at = 0.72, alert = 1.0}], ["reload .9", {act = &"reload", at = 0.89, alert = 1.0}], ["open door", {act = &"open_door", at = 0.5}], ["signal up", {act = &"signal", at = 0.27}], ["signal point", {act = &"signal", at = 0.6}], ["stunned", {act = &"stunned", at = 0.45, alert = 1.0}], ["surrender", {act = &"surrender_idle", at = 0.4}], ["check corner", {act = &"check_corner", at = 0.5, aim = 1.0}], ["search low", {act = &"search_low", at = 0.5, alert = 1.0}], ["startled", {act = &"startled", at = 0.2}], ["flinch front", {act = &"flinch_front", at = 0.22, alert = 1.0}], ["flinch back", {act = &"flinch_back", at = 0.22, alert = 1.0}], ["flinch right", {act = &"flinch_right", at = 0.22, alert = 1.0}], ["flinch leg", {act = &"flinch_leg", at = 0.22, alert = 1.0}]]}
func run() -> void:
	var st := CharactersStage.new(); add_child(st); var ims: Array[Image] = []; var A: Dictionary = QA.args; var h := Node3D.new(); st.add_child(h); var b := EnemyBody.new(); h.add_child(b); var r := RandomNumberGenerator.new()
	for q: Array in SETS[String(A.get("set", "postures"))]:
		var c: Dictionary = q[1]; r.seed = 11; h.position = Vector3.ZERO; h.reset_physics_interpolation(); b.build(int(A.get("look", "4")), &"cautious", StringName(A.get("weapon", "halden6")), r); b.alertness = c.get("alert", -1.0); var sp: float = c.get("speed", 0.0); var t := 0.0; var len := 0.0; var started := -1.0; var dt := 1.0 / 60.0
		b.set_process(false)
		while t < 6.0:                         # simulated time, so that the pictures do not depend on the frame rate
			h.position.z -= sp * dt; b.locomotion(Vector3(0, 0, -sp), c.get("stance", &"stand"), 0.0); var o := h.global_position; b.aim_at(o + Vector3(0, 1.55, 0) + (c.get("dir", Vector3(0, 0, -8)) as Vector3), c.get("aim", 0.0)); b.look_at_point(o + Vector3(0, 1.55, 0) + (c.get("dir", Vector3(0.5, 0, -8)) as Vector3), 1.0); b._process(dt); t += dt
			if c.has("act") and started < 0.0 and t > 1.5: started = t; len = b.action(c.act)
			if started >= 0.0 and t - started >= len * float(c.at): break
			if started < 0.0 and t > 2.2: break
		h.reset_physics_interpolation(); b._update(0.0001, false); var o := h.global_position
		for v: Array in [[Vector3(-2.3, 1.35, -2.9), Vector3(0, 0.92, 0), 30.0], [Vector3(3.6, 1.2, -0.4), Vector3(0, 0.92, -0.05), 30.0]]: st.view(o + v[0], o + v[1], v[2]); ims.append(await st.shot(3))
	CharactersStage.sheet(ims, 8, String(A.get("out", "states")) + ".png", Rect2i(560, 0, 800, 1080), 250)
