extends Node
## What stands in the way of a person at each door, on both sides and with the leaf open either way.
## tools/gd tool res://qa/tools/world_doors.gd --map=residence [--only=Door16,Door25]
func run() -> void:
	var id := "residence"; var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="): id = a.get_slice("=", 1)
		if a.begins_with("--only="): only = a.get_slice("=", 1).split(",")
	var m := (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate() as MapRoot; add_child(m); for i in 6: await get_tree().physics_frame
	var space := m.get_world_3d().direct_space_state; var bad := 0
	for n in m.doors:
		var d := n as Door
		if only and not only.has(String(d.name)): continue
		var line := PackedStringArray(); var bz := d.global_basis.z
		for s: float in [-1.0, 1.0]:
			for t: float in [0.45, 0.7, 0.95, 1.2]:
				var q := PhysicsShapeQueryParameters3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.3; cap.height = 1.75; q.shape = cap; q.collision_mask = Layers.WORLD | Layers.GLASS | Layers.PROP; q.transform = Transform3D(Basis.IDENTITY, d.global_position + bz * s * t + Vector3.UP * 0.94)
				for h in space.intersect_shape(q, 4): line.append("%+.2f %s %s" % [s * t, m.get_path_to(h.collider), h.shape])
			# the leaf in both directions: a box where it stands when open
			var hand := -1.0 if d.hinge_left else 1.0
			var b := PhysicsShapeQueryParameters3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(0.05, 1.8, d.leaf_width * 0.8); b.shape = bs; b.collision_mask = Layers.WORLD | Layers.GLASS | Layers.PROP; b.transform = Transform3D(d.global_basis, d.global_position + d.global_basis * Vector3(hand * d.leaf_width * 0.5, 1.1, s * (d.leaf_width * 0.5 + d.wall_thickness * 0.5 + 0.06)))
			for h in space.intersect_shape(b, 3): line.append("leaf%+.0f %s" % [s, m.get_path_to(h.collider)])
		# can the handle side be focused from a step away
		for s: float in [-1.0, 1.0]:
			var eye := d.global_position + bz * s * 1.2 + Vector3.UP * 1.6; var aim := d.passage_centre() + Vector3.UP * 0.95; var r := PhysicsRayQueryParameters3D.create(eye, aim + (aim - eye).normalized() * 0.4, Layers.WORLD | Layers.GLASS | Layers.PROP | Layers.DOOR | Layers.INTERACT); r.collide_with_areas = true; var h := space.intersect_ray(r); line.append("ray%+.0f %s" % [s, "nothing" if h.is_empty() else str(m.get_path_to(h.collider))])
		var ok := true
		for l in line: if not l.begins_with("ray") or not "Door" in l: ok = false
		bad += int(not ok); print("DOOR %s %s %s %s%s" % [d.name, d.global_position.snappedf(0.01), d.get_meta(&"rooms", ""), "ok " if ok else "CHECK ", "; ".join(line)])
	print("DOORS %s to look at: %d" % [id, bad])
