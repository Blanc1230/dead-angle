extends Node
## Map picture for the menus: 2560x1440, native resolution, no interface.
## tools/gd tool -w res://qa/tools/world_preview.gd --map=residence --view=x,y,z,tx,ty,tz --fov=50 [--out=path.png]   or --mark=name
func run() -> void:
	var a := {}; for q in OS.get_cmdline_user_args(): if "=" in q: a[q.get_slice("=", 0).trim_prefix("--")] = q.get_slice("=", 1)
	var id: String = a.get("map", "residence"); var m := (load(a.get("scene", "res://maps/%s/%s.scn" % [id, id])) as PackedScene).instantiate() as MapRoot
	var vp := WorldStage.open(self, Vector2i(2592, 1458)); vp.add_child(m); vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = 1.0; vp.use_taa = true; vp.positional_shadow_atlas_size = 8192; vp.mesh_lod_threshold = 0.5
	var c := Camera3D.new(); vp.add_child(c); c.current = true; c.near = 0.05; c.far = 300.0; c.fov = float(a.get("fov", "50"))
	if a.has("view"): var v: PackedFloat64Array = (a.view as String).split_floats(","); c.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
	else: var k := m.camera_mark(a.get("mark", "")); c.global_transform = k.global_transform; c.fov = float(a.get("fov", str(k.get_meta(&"fov", 60.0))))
	await WorldStage.frames(get_tree(), 90); var img := vp.get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img = img.get_region(Rect2i(16, 9, 2560, 1440))        # the outermost lines have no history to resolve from
	var out: String = a.get("out", ProjectSettings.globalize_path("res://assets/ui/previews/%s.png" % id)); if not out.is_absolute_path(): out = ProjectSettings.globalize_path("res://").path_join("../" + out)
	print("PREVIEW %s %s %s" % [out, img.get_size(), error_string(img.save_png(out))])
