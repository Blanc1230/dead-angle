extends Node
## Follows the sun backwards from given points and lists what stands in its way, for colliders and for the merged shadow casters.
## tools/gd tool res://qa/tools/level38_sunray.gd --points=x,y,z;x,y,z
func run() -> void:
	var m := (load("res://maps/level38/level38.scn") as PackedScene).instantiate() as MapRoot; add_child(m); for i in 6: await get_tree().physics_frame
	var sun := m.get_node("Sun") as DirectionalLight3D; var to := sun.global_basis.z; print("TO SUN ", to); var space := m.get_world_3d().direct_space_state; var tm := []
	for mi: MeshInstance3D in m.get_node("Geometry/Level38").get_children().filter(func(n: Node) -> bool: return String(n.name).begins_with("Shade")): tm.append([mi.name, mi.mesh.generate_triangle_mesh()])
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--points="): continue
		for s in a.get_slice("=", 1).split(";"):
			var n := s.split_floats(","); var p := Vector3(n[0], n[1], n[2]); print("POINT ", p); var from := p + to * 0.02; var skip: Array[RID] = []
			for i in 4:
				var q := PhysicsRayQueryParameters3D.create(from, p + to * 80.0, Layers.WORLD | Layers.DOOR | Layers.PROP); q.exclude = skip; var h := space.intersect_ray(q)
				if h.is_empty(): break
				print("  collider ", (h.collider as Node).get_path().get_concatenated_names().right(60), " at ", h.position); from = h.position + to * 0.03
			for t: Array in tm: var r: Dictionary = (t[1] as TriangleMesh).intersect_ray(p + to * 0.05, to); if not r.is_empty(): print("  caster ", t[0], " at ", r.position)
