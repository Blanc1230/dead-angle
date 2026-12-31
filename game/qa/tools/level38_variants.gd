extends Node
## One view, several settings of the sun, side by side. --view=x,y,z,tx,ty,tz
func run() -> void:
	var m := (load("res://maps/level38/level38.scn") as PackedScene).instantiate() as MapRoot; add_child(m); var out := ProjectSettings.globalize_path("res://").path_join("../docs/qa/tmp/level38/var"); DirAccess.make_dir_recursive_absolute(out)
	var vp: SubViewport = preload("res://qa/tools/world_stage.gd").open(self); var c := Camera3D.new(); vp.add_child(c); c.current = true; c.near = 0.05; c.far = 5000.0; c.fov = 60
	var n := PackedFloat64Array([24, 1.6, 12.6, 25.6, 1.4, 10.4]); for a in OS.get_cmdline_user_args(): if a.begins_with("--view="): n = a.get_slice("=", 1).split_floats(",")
	c.look_at_from_position(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5])); var sun := m.get_node("Sun") as DirectionalLight3D
	var tests := {}                      # name: [normal bias, bias, blur, angular distance]
	for a in ["base 1.2 0.04 1.5 0.6", "bias 3.0 0.1 1.5 0.6", "bias5 5.0 0.15 1.5 0.6", "sharp 1.2 0.04 0.8 0.6", "small 1.2 0.04 1.5 0.25", "pcf 1.2 0.04 2.0 0.0", "pcfb 2.5 0.08 3.0 0.0", "wide 3.0 0.1 1.0 1.2"]: var q: PackedStringArray = a.split(" "); tests[q[0]] = q
	await WorldStage.frames(get_tree(), 40)
	for k: String in tests:
		var q: PackedStringArray = tests[k]; sun.shadow_normal_bias = float(q[1]); sun.shadow_bias = float(q[2]); sun.shadow_blur = float(q[3]); sun.light_angular_distance = float(q[4])
		await WorldStage.frames(get_tree(), 25); vp.get_texture().get_image().save_jpg(out.path_join(k + ".jpg"), 0.95)
	print("DONE")
