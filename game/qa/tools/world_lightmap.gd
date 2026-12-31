extends Node
## Statistics of a baked lightmap per mesh: finds infinities, NaN and black islands. --map=<id>
func run() -> void:
	var id := "residence"; for a in OS.get_cmdline_user_args(): if a.begins_with("--map="): id = a.get_slice("=", 1)
	var d := load("res://maps/%s/%s.lmbake" % [id, id]) as LightmapGIData; var img := Image.load_from_file(ProjectSettings.globalize_path("res://maps/%s/%s.exr" % [id, id])); print("EXR ", img.get_size(), " fmt ", img.get_format(), " users ", d.get_user_count(), " sh ", d.is_using_spherical_harmonics())
	var h := img.get_width(); var u: Array = d.get("user_data"); print("user_data ", u.size(), " ", u.slice(0, 8))
	for i in range(0, u.size(), 4):
		var r: Rect2 = u[i + 1]; var s: int = u[i + 2]; var slices := img.get_height() / h; var mx := 0.0; var bad := 0; var sum := 0.0; var n := 0; var where := Vector2.ZERO
		for y in range(0, int(r.size.y * h), 3):
			for x in range(0, int(r.size.x * h), 3):
				var c := img.get_pixel(int(r.position.x * h) + x, int(r.position.y * h) + y + s * h * (4 if d.is_using_spherical_harmonics() else 1))
				if not is_finite(c.r + c.g + c.b): bad += 1; continue
				if c.r > mx: mx = c.r; where = Vector2(x, y) / (r.size * h)
				sum += c.r; n += 1
		print("%-34s slice %d %4dx%-4d mean %.4f max %.3f at %s nonfinite %d" % [u[i], s, r.size.x * h, r.size.y * h, sum / maxi(n, 1), mx, where, bad])
