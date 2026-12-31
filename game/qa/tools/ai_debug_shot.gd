extends "res://qa/tools/ai_lab.gd"
## Pictures of the --ai-debug overlay from above (ceiling hidden) during one encounter, then one from eye height.
func run() -> void:
	await open(QA.args.get("map", "training"), 1.0); dir.add_child(AIDebug.new()); var out := "res://../docs/qa/tmp/ai/"
	for n in map.get_node("Geometry").get_children():
		if (n.name as String).begins_with("Ceiling") or (n.name as String).begins_with("Lamp"): (n as Node3D).visible = false
	var cam := Camera3D.new(); add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 19.0; cam.position = Vector3(0, 20, 0); cam.rotation = Vector3(-PI * 0.5, 0, 0); cam.current = true
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-1.2, 0.5, 0); sun.light_energy = 0.7; add_child(sun)
	add_player(Vector3(3, 0, -7)); player.light_level = 0.6; player.immortal = true; var m := MeshInstance3D.new(); var c := CapsuleMesh.new(); c.radius = 0.25; c.height = 1.8; m.mesh = c; m.position.y = 0.9; var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.2, 0.5, 1.0); mat.emission_enabled = true; mat.emission = Color(0.1, 0.4, 1); m.material_override = mat; player.add_child(m)
	var at := [Vector3(-11, 0, 0), Vector3(-6, 0, 4), Vector3(-9, 0, -6), Vector3(9, 0, -6.5), Vector3(8.5, 0, 6), Vector3(4, 0, 4)]
	for i in at.size(): add_enemy(at[i], i * 1.1, &"veteran", Personality.IDS[i])
	await sim(2.0); await _shot(out + "overlay_1_calm.png")
	Events.noise.emit(player.global_position, 26.0, &"object", player); await sim(2.2); await _shot(out + "overlay_2_noise.png")
	await sim(5.0); await _shot(out + "overlay_3_looking.png"); Events.noise.emit(player.global_position, 60.0, &"shot", player); await sim(6.0); await _shot(out + "overlay_4_alarm.png")
	await sim(5.0); await _shot(out + "overlay_5_contact.png"); player.global_position = Vector3(11, 0, 7.6); player.light_level = 0.0; await sim(4.0); await _shot(out + "overlay_6_lost.png"); await sim(9.0); await _shot(out + "overlay_7_search.png")
	finish("overlay")
func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path); note("saved ", path.get_file(), " ", ", ".join(dir.enemies.map(func(e: Enemy) -> String: return "%s:%s" % [e.who.id, e.state])))
