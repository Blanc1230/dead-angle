extends Node
## Shoots at the paper of the range with the real weapon code and shows sheet and screen. tools/gd tool -w res://qa/tools/world_targets.gd [--scene=..]
func run() -> void:
	var path := "res://maps/training/training.scn"; for a in OS.get_cmdline_user_args(): if a.begins_with("--scene="): path = a.get_slice("=", 1)
	var m := (load(path) as PackedScene).instantiate() as MapRoot; var vp := WorldStage.open(self); vp.add_child(m); Game.map = m; var c := Camera3D.new(); vp.add_child(c); c.current = true; c.near = 0.05; for i in 30: await get_tree().physics_frame
	var space := m.get_world_3d().direct_space_state; var r := RandomNumberGenerator.new(); r.seed = 3; var ok := 0; var sheets := get_tree().get_nodes_in_group(&"paper_targets"); print("TARGETS sheets %d" % sheets.size())
	for t: Node3D in sheets:
		if not t.get(&"screen"): continue
		var from := Vector3(-13.2, 1.62, t.global_position.z); var got := [0]; t.connect(&"scored", func(p: int, _t: int, _h: int) -> void: got[0] += p)
		for k in 9:
			var aim := t.global_position + Vector3(0, r.randfn(-0.02, 0.07), r.randfn(0.0, 0.06)); var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + (aim - from) * 1.2, Layers.BULLET))
			if h and h.collider == t: ok += 1; var info := DamageInfo.new(); info.position = h.position; info.amount = 30.0; info.direction = (aim - from).normalized(); info.normal = h.normal; Fx.impact(h.position, h.normal, &"paper", t, 1.0); t.call(&"take_damage", info)
			elif h: print("TARGETS shot %d at %s stopped by %s" % [k, t.name, m.get_path_to(h.collider)])
		print("TARGETS %s at %.1f m: hits %d, total %d, signal sum %d" % [t.name, from.distance_to(t.global_position), t.get(&"hits"), t.get(&"total"), got[0]])
	var out := ProjectSettings.globalize_path("res://").path_join("../docs/qa/tmp/world/targets/"); DirAccess.make_dir_recursive_absolute(out)
	for v: Array in [["lane", Vector3(-13.35, 1.66, 18.55), Vector3(-11.6, 1.38, 19.1), 58.0], ["sheet", Vector3(-6.6, 1.5, 18.45), Vector3(-5.2, 1.3, 18.6), 40.0], ["screen", Vector3(-12.75, 1.5, 18.95), Vector3(-12.05, 1.34, 19.34), 40.0], ["screen4", Vector3(-12.75, 1.5, 21.95), Vector3(-12.05, 1.34, 22.38), 40.0]]:
		c.fov = v[3]; c.look_at_from_position(v[1], v[2]); await WorldStage.frames(get_tree(), 40); vp.get_texture().get_image().save_jpg(out + v[0] + ".jpg", 0.92)
	print("TARGETS %d of 27 rays met the paper first" % ok); set_meta(&"exit_code", 0 if ok > 20 else 1)
