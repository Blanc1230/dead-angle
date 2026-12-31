extends Node
## What does the player's body touch around a point? --map= --at=x,y,z
func run() -> void:
	var m := (load("res://maps/%s/%s.scn" % [QA.arg("map", ""), QA.arg("map", "")]) as PackedScene).instantiate() as Node3D; add_child(m); for i in 40: await get_tree().physics_frame
	var a := QA.arg("at", "0,0,0").split_floats(","); var at := Vector3(a[0], a[1], a[2]); var sp := m.get_world_3d().direct_space_state; var q := PhysicsShapeQueryParameters3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.34; c.height = 1.8; q.shape = c; q.collision_mask = Layers.SOLID; var seen := {}
	for dx: float in [-0.25, 0.0, 0.25]: for dz: float in [-0.25, 0.0, 0.25]: for dy: float in [0.95, 1.25]:
		q.transform = Transform3D(Basis.IDENTITY, at + Vector3(dx, dy, dz))
		for h in sp.intersect_shape(q, 8): seen[str((h.collider as Node).get_path()).get_slice("/", 6) + " " + str((h.collider as Node).name) + " @ " + str((h.collider as Node3D).global_position.snappedf(0.01))] = true
	for k: String in seen: print("  ", k)
	for y: float in [0.0, 0.5, 1.0, 1.5, 2.0]:
		var line := "h %.1f:" % y
		for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * (y + 0.05), at + Vector3.UP * (y + 0.05) + d * 4.0, Layers.SOLID)); line += " %s %.2f" % [d, (h.position - at).slide(Vector3.UP).length() if h else 9.0]
		print(line)
	var nm := m.get_world_3d().navigation_map; var pth := NavigationServer3D.map_get_path(nm, at, at + Vector3(0, 0, -5), true); print("path north ", pth); print("nav ", NavigationServer3D.map_get_closest_point(nm, at), " rev ", NavigationServer3D.map_get_iteration_id(nm))
