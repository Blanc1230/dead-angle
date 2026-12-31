extends Node
## Checks that static ward props take a lightmap: --make writes res://qa/bake_ward/bake_ward.scn, then
## tools/gd editor -- -- --bake=res://qa/bake_ward/bake_ward.scn, then run again with --shot for a picture.
const DIR := "res://qa/bake_ward/"
func run() -> void:
	if "--shot" in OS.get_cmdline_user_args():
		get_tree().root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var s := (load(DIR + "bake_ward.scn") as PackedScene).instantiate(); add_child(s); var c := Camera3D.new(); add_child(c); c.current = true; c.fov = 60
		var lm := s.get_node("LightmapGI") as LightmapGI; print("lightmap users ", lm.light_data.get_user_count() if lm.light_data else -1)
		for i in (4 if "--all" in OS.get_cmdline_user_args() else 2):
			c.position = [Vector3(1.9, 1.6, -2.0), Vector3(-1.8, 1.5, -1.9)][i % 2]; c.look_at([Vector3(-0.8, 0.7, 1.6), Vector3(1.2, 0.6, 1.4)][i % 2])
			if "--all" in OS.get_cmdline_user_args(): c.position = Vector3([-7.0, 7.0][i % 2], 5.0, [-10.0, -2.0][i / 2]); c.look_at(Vector3([-6.0, 6.0][i % 2], 0.0, [-2.5, 5.5][i / 2])); c.fov = 66
			for k in 40: await get_tree().process_frame
			for k in 12: RenderingServer.force_draw(false)
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../docs/qa/tmp/props_hospital/bake_%d.png" % i))
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR)); var r := Node3D.new(); r.name = "BakeWard"; add_child(r)
	if "--all" in OS.get_cmdline_user_args(): _all(r); return
	var walls := [[Vector3(5, 0.1, 5), Vector3(0, -0.05, 0)], [Vector3(5, 0.1, 5), Vector3(0, 2.75, 0)], [Vector3(0.1, 2.7, 5), Vector3(-2.55, 1.35, 0)], [Vector3(0.1, 2.7, 5), Vector3(2.55, 1.35, 0)], [Vector3(5, 2.7, 0.1), Vector3(0, 1.35, 2.55)], [Vector3(5, 2.7, 0.1), Vector3(0, 1.35, -2.55)]]
	for w: Array in walls:
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = w[0]; b.add_uv2 = true; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.55, 0.58, 0.54); mt.roughness = 0.8; b.material = mt; m.mesh = b; m.position = w[1]; m.gi_mode = GeometryInstance3D.GI_MODE_STATIC; r.add_child(m); m.owner = r
	for q: Array in [["filing_cabinet_4", Vector3(-1.9, 0, 2.15), 0.0], ["lockers_4", Vector3(-0.8, 0, 2.2), 0.0], ["hospital_bed_b", Vector3(1.3, 0, 1.3), 0.0], ["bedside_locker", Vector3(0.45, 0, 2.2), 0.0], ["pharmacy_shelf_full", Vector3(-2.25, 0, 0.6), -90.0], ["ward_desk", Vector3(-0.7, 0, 0.3), 20.0], ["iv_stand", Vector3(0.55, 0, 1.2), 0.0], ["waiting_chairs_3", Vector3(2.1, 0, -0.9), 90.0]]:
		var n := (load("res://assets/models/%s/%s.tscn" % [q[0], q[0]]) as PackedScene).instantiate() as Node3D; n.position = q[1]; n.rotation_degrees.y = q[2]; r.add_child(n); n.owner = r; r.set_editable_instance(n, true)
	for x: float in [-1.0, 1.0]: var a := AreaLight3D.new(); a.area_size = Vector2(1.14, 0.56); a.area_range = 7.0; a.light_energy = 3.0; a.position = Vector3(x, 2.65, 0.4); a.rotation_degrees.x = -90; a.light_bake_mode = Light3D.BAKE_STATIC; a.shadow_enabled = true; r.add_child(a); a.owner = r
	var g := LightmapGI.new(); g.name = "LightmapGI"; g.quality = LightmapGI.BAKE_QUALITY_MEDIUM; g.bounces = 3; g.interior = true; g.directional = true; g.generate_probes_subdiv = LightmapGI.GENERATE_PROBES_SUBDIV_8; g.max_texture_size = 4096; r.add_child(g); g.owner = r
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true; var we := WorldEnvironment.new(); we.environment = e; r.add_child(we); we.owner = r
	var ps := PackedScene.new(); ps.pack(r); print("save ", ResourceSaver.save(ps, DIR + "bake_ward.scn"))
## every static prop on one floor under an even sky: a black or blotchy piece has lightmap islands that are too small
func _all(r: Node3D) -> void:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(30, 0.1, 40); b.add_uv2 = true; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.5, 0.5, 0.5); b.material = mt; m.mesh = b; m.position.y = -0.05; m.gi_mode = GeometryInstance3D.GI_MODE_STATIC; r.add_child(m); m.owner = r
	var x := -12.0; var z := -6.0; var deep := 0.0; var src := ProjectSettings.globalize_path("res://").path_join("../build/props_ward/")
	for f in DirAccess.get_files_at(src):
		if not f.ends_with(".json"): continue
		var id := f.get_basename(); var n := (load("res://assets/models/%s/%s.tscn" % [id, id]) as PackedScene).instantiate() as Node3D
		if n.get_meta(&"gi") != "static" or n.get_meta(&"mount") == "ceiling" or id.begins_with("sign"): n.free(); continue
		var s: Vector3 = n.get_meta(&"size")
		if x + s.x > 12.0: x = -12.0; z += deep + 0.5; deep = 0.0
		n.position = Vector3(x + s.x * 0.5, 0.0, z + s.z * 0.5); x += s.x + 0.35; deep = maxf(deep, s.z); r.add_child(n); n.owner = r; r.set_editable_instance(n, true)
	print("rows end at z ", z)
	var g := LightmapGI.new(); g.name = "LightmapGI"; g.quality = LightmapGI.BAKE_QUALITY_MEDIUM; g.bounces = 2; g.directional = true; g.environment_mode = LightmapGI.ENVIRONMENT_MODE_CUSTOM_COLOR; g.environment_custom_color = Color(0.9, 0.95, 1.0); g.environment_custom_energy = 1.0; g.max_texture_size = 8192; r.add_child(g); g.owner = r
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.7, 0.72, 0.74); e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; var we := WorldEnvironment.new(); we.environment = e; r.add_child(we); we.owner = r
	var ps := PackedScene.new(); ps.pack(r); print("save ", ResourceSaver.save(ps, DIR + "bake_ward.scn"))
