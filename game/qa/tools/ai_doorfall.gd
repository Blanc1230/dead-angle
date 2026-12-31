extends Node
## People who die while arms and weapon reach through a door leaf: nobody may stay hanging on it.
## tools/gd tool [-w] res://qa/tools/ai_doorfall.gd [--n=48]      with -w also a picture: docs/qa/tmp/characters/doorfall.png
func run() -> void:
	var st := CharactersStage.new(false); add_child(st); var n := int(str(QA.args.get("n", "48"))); var r := RandomNumberGenerator.new(); r.seed = 5; var list: Array[EnemyBody] = []; var hanging := 0; var guns := 0
	for i in n:
		var x := (i % 12 - 5.5) * 1.6; var leaf := StaticBody3D.new(); leaf.collision_layer = Layers.DOOR; var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(1.0, 2.1, 0.045); c.shape = b; leaf.add_child(c); var m := MeshInstance3D.new(); var k := BoxMesh.new(); k.size = b.size; m.mesh = k; leaf.add_child(m)
		leaf.collision_mask = 0; st.add_child(leaf); leaf.position = Vector3(x, 1.05, 0) + Vector3(0, 0, -0.24 - 0.05 * (i % 5)).rotated(Vector3.UP, (i % 7 - 3) * 0.35); leaf.rotation.y = (i % 7 - 3) * 0.35; var h := Node3D.new(); st.add_child(h); h.position = Vector3(x, 0, 0); var row := Vector3(0, 0, (i / 12) * 4.0); h.position += row; leaf.position += row; var e := EnemyBody.new(); h.add_child(e); e.build(i, &"cautious", [&"orsk12", &"halden6", &"kitec", &"tern9"][i % 4], r); e.set_quality(2.0); list.append(e)
	for f in 80:
		for e in list: e.locomotion(Vector3.ZERO, &"stand", 0.0); e.aim_at(e.global_position + Vector3(0, 1.4, -8), 1.0); e.look_at_point(e.global_position + Vector3(0, 1.4, -8), 1.0)
		await get_tree().physics_frame
	for i in n:
		var d := DamageInfo.new(); d.amount = 40.0; d.zone = [&"torso", &"head", &"torso"][i % 3]; d.direction = [Vector3.BACK, Vector3.FORWARD, Vector3(0.7, 0, 0.7), Vector3(-1, 0, 0.1)][(i / 3) % 4]; d.impulse = 2.0; d.position = list[i].chest_position(); list[i].die(d)
	for f in 600: await get_tree().physics_frame
	for i in n:
		var head := list[i].head_position().y; var gun := (list[i].weapon.global_transform.origin).y; hanging += int(head > 0.75); guns += int(gun > 0.5); print("  %2d head %.2f m, weapon %.2f m%s" % [i, head, gun, "  HANGS" if head > 0.75 or gun > 0.5 else ""])
	print("DOORFALL %d of %d bodies and %d weapons hang on the leaf" % [hanging, n, guns])
	if DisplayServer.get_name() != "headless":
		st.view(Vector3(3.0, 3.4, 9.5), Vector3(0, 0.6, -0.2), 60.0); var im: Array[Image] = [await st.shot(6)]; st.view(Vector3(-3.0, 3.4, -9.5), Vector3(0, 0.6, -0.2), 60.0); im.append(await st.shot(6)); CharactersStage.sheet(im, 1, "doorfall.png")
