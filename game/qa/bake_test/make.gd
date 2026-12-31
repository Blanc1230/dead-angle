extends SceneTree
## Two rooms joined by a doorway: proves lightmaps, area lights, emissives and probes on this machine.
func _initialize() -> void:
	var root := Node3D.new(); root.name = "BakeTest"
	var lm := LightmapGI.new(); lm.name = "Lightmap"; lm.quality = LightmapGI.BAKE_QUALITY_MEDIUM; lm.bounces = 4; lm.interior = true; lm.directional = true
	lm.generate_probes_subdiv = LightmapGI.GENERATE_PROBES_SUBDIV_8; _own(root, root, lm)
	var grey := StandardMaterial3D.new(); grey.albedo_color = Color(0.6, 0.58, 0.55); grey.roughness = 0.8
	var red := StandardMaterial3D.new(); red.albedo_color = Color(0.5, 0.08, 0.05)
	for b: Array in [[Vector3(0, -0.1, 0), Vector3(12, 0.2, 6), grey], [Vector3(0, 3.1, 0), Vector3(12, 0.2, 6), grey], [Vector3(0, 1.5, -3), Vector3(12, 3, 0.2), grey], [Vector3(0, 1.5, 3), Vector3(12, 3, 0.2), grey], [Vector3(-6, 1.5, 0), Vector3(0.2, 3, 6), red], [Vector3(6, 1.5, 0), Vector3(0.2, 3, 6), grey], [Vector3(0, 1.5, -1.9), Vector3(0.2, 3, 2.2), grey], [Vector3(0, 1.5, 1.9), Vector3(0.2, 3, 2.2), grey], [Vector3(-3, 0.4, 0), Vector3(1.6, 0.8, 0.8), grey]]:
		var st := SurfaceTool.new(); var bm := BoxMesh.new(); bm.size = b[1]; st.create_from(bm, 0)
		var am := st.commit(); am.lightmap_unwrap(Transform3D.IDENTITY, 0.05)
		var m := MeshInstance3D.new(); m.mesh = am; m.position = b[0]; m.material_override = b[2]; m.gi_mode = GeometryInstance3D.GI_MODE_STATIC; _own(root, root, m)
	var a := AreaLight3D.new(); a.area_size = Vector2(1.2, 0.3); a.area_range = 8; a.light_energy = 6; a.light_color = Color(1, 0.82, 0.62); a.position = Vector3(-3, 2.95, 0); a.rotation_degrees.x = -90; a.light_bake_mode = Light3D.BAKE_STATIC; _own(root, root, a)
	var ball := MeshInstance3D.new(); ball.mesh = SphereMesh.new(); ball.position = Vector3(3, 0.6, 0.5); ball.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; _own(root, root, ball)
	var c := Camera3D.new(); c.position = Vector3(5.2, 1.7, 2.2); c.fov = 75; c.current = true; _own(root, root, c); c.look_at_from_position(c.position, Vector3(-2, 1.1, -0.4))
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.tonemap_mode = Environment.TONE_MAPPER_AGX; var w := WorldEnvironment.new(); w.environment = e; _own(root, root, w)
	var p := PackedScene.new(); p.pack(root); print("SAVE ", error_string(ResourceSaver.save(p, "res://qa/bake_test/room.tscn"))); quit()
func _own(root: Node, parent: Node, n: Node) -> void: parent.add_child(n); n.owner = root
