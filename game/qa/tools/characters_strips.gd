extends Node
## Eight frames of every action, and of changes of posture. --look=9 --weapon=kitec --part=1|2 --out=strips
const ACTS: Array[StringName] = [&"reload", &"open_door", &"signal", &"stunned", &"check_corner", &"search_low", &"startled", &"surrender_idle", &"flinch_front", &"flinch_back", &"flinch_left", &"flinch_right", &"flinch_leg", &"fire", &"sit up", &"crouch down"]
func run() -> void:
	var A: Dictionary = QA.args; var st := CharactersStage.new(); add_child(st); var h := Node3D.new(); h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; st.add_child(h); var b := EnemyBody.new(); h.add_child(b); var r := RandomNumberGenerator.new(); var ims: Array[Image] = []; var dt := 1.0 / 120.0; var half := int(A.get("part", "1")) - 1
	for i in range(half * 8, half * 8 + 8):
		if A.has("only") and not String(ACTS[i]).contains(String(A.only)): continue
		var what := ACTS[i]; r.seed = 9; b.build(int(A.get("look", "9")), &"cautious", StringName(A.get("weapon", "kitec")), r); b.set_process(false); var S := {stance = &"sit" if what == &"sit up" else &"stand"}; b.alertness = 1.0 if what not in [&"sit up", &"open_door", &"signal", &"surrender_idle"] else 0.0; var aim := 1.0 if what in [&"fire", &"check_corner"] else 0.0
		var tick := func() -> void: b.locomotion(Vector3.ZERO, S.stance, 0.0); b.look_at_point(Vector3(0, 1.6, -8), 1.0); b.aim_at(Vector3(0, 1.55, -8), aim); b._process(dt)
		for k in 200: tick.call()
		var len := 1.2
		if what == &"fire": len = 0.24; b.fire()
		elif what == &"sit up": S.stance = &"stand"
		elif what == &"crouch down": S.stance = &"crouch"
		else: len = b.action(what) if what != &"surrender_idle" else minf(b.action(what), 1.6)
		for f in 8:
			st.view(Vector3(-2.9, 1.35, -2.5), Vector3(0, 0.92, 0), 30.0); ims.append(await st.shot(2)); var t := 0.0
			while t < len / 8.0: t += dt; tick.call()
	CharactersStage.sheet(ims, 8, String(A.get("out", "strips")) + "_%d.png" % (half + 1), Rect2i(560, 0, 800, 1080), 250)
