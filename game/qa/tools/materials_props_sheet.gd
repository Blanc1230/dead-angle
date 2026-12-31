extends Node
## Contact sheets of the downloaded props: docs/catalog/props_downloaded_<n>.png, 16 per sheet. --only=ids  --page/--pages  --out=
## Floor grid 10 cm fine, 1 m strong; the grey figure is 1.80 m tall. The camera looks at the front (-Z side) from the right.
const B = preload("res://qa/tools/materials_booth.gd")
func run() -> void:
	var A := B.args(); var out: String = A.get("out", "res://../docs/catalog"); var ids: PackedStringArray = []
	for d in DirAccess.get_directories_at("res://assets/models"): if d.begins_with("ph_") and ResourceLoader.exists("res://assets/models/%s/%s.tscn" % [d, d]): ids.append(d)
	if A.has("only"): ids = String(A["only"]).split(",")
	var pages := int(A.get("pages", 1)); var page := int(A.get("page", 0)); var cols := int(A.get("cols", 4)); var per := cols * cols; var vp := get_viewport(); B.clean_view(vp)
	var root := Node3D.new(); add_child(root); var we := WorldEnvironment.new(); we.environment = B.environment(0.55); we.environment.background_color = Color(0.23, 0.23, 0.225); root.add_child(we); var cam := Camera3D.new(); root.add_child(cam); cam.fov = 30; cam.current = true
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.42, 0.42, 0.41); fm.roughness = 0.8; var ground := B.put(root, B.grid_mesh(Vector2(40, 40), Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)), _grid()); ground.name = "Floor"
	var man := _figure(root); var sun := DirectionalLight3D.new(); sun.light_energy = 1.5; sun.light_color = Color(1, 0.97, 0.92); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 30; sun.light_angular_distance = 2.0; root.add_child(sun); sun.rotation_degrees = Vector3(-48, 208, 0)
	var ui := CanvasLayer.new(); add_child(ui); var lab := B.label(ui, "", 46); var sheet := Image.create(1920, 1080, false, Image.FORMAT_RGB8); var n := 0; var no := page * int(ceil(ids.size() / float(per) / pages)); var mine := ids.slice(page * int(ceil(ids.size() / float(per) / pages)) * per, (page + 1) * int(ceil(ids.size() / float(per) / pages)) * per)
	for i in mine.size():
		var id := mine[i]; var p := (load("res://assets/models/%s/%s.tscn" % [id, id]) as PackedScene).instantiate() as Node3D; root.add_child(p); var size: Vector3 = p.get_meta(&"size"); var mount: String = p.get_meta(&"mount"); var big := maxf(size.x, maxf(size.y, size.z))
		p.position.y = {"wall": maxf(1.2, size.y), "ceiling": maxf(size.y, 0.3) + 0.6}.get(mount, 0.0) if big > 0.5 or mount == "ceiling" else {"wall": size.y * 0.5 + 0.02}.get(mount, 0.0); var mid := p.position + Vector3(0, {"wall": 0.0, "ceiling": -size.y * 0.5}.get(mount, size.y * 0.5), 0)
		man.visible = big > 0.5; man.position = Vector3(size.x * 0.5 + 0.45, 0, -size.z * 0.35); var r := size.length() * 0.5; if man.visible: r = maxf(r * 1.05, 1.0); mid = Vector3(0.36, 0.86, 0) if big < 2.1 else mid + Vector3(0.3, 0, 0)
		var dir := Vector3(-0.62, 0.42, -1.0).normalized(); cam.look_at_from_position(mid + dir * r / sin(deg_to_rad(13.5)), mid, Vector3.UP); cam.near = 0.02; lab.text = "%s\n%.2f x %.2f x %.2f m   %d tris" % [id.trim_prefix("ph_"), size.x, size.y, size.z, p.get_meta(&"tris")]
		for k in 5: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.resize(1920 / cols, 1080 / cols, Image.INTERPOLATE_LANCZOS); sheet.blit_rect(img, Rect2i(0, 0, 1920 / cols, 1080 / cols), Vector2i(n % cols * 1920 / cols, n / cols * 1080 / cols)); n += 1; p.free()
		if n == per or i == mine.size() - 1: no += 1; sheet.save_png("%s/%s%d.png" % [out, A.get("prefix", "props_downloaded_"), no]); sheet.fill(Color.BLACK); n = 0
func _grid() -> ShaderMaterial:
	var s := Shader.new(); s.code = "shader_type spatial; void fragment() { vec2 w = fwidth(UV); vec2 a = abs(fract(UV * 10.0 - 0.5) - 0.5) / (w * 10.0), b = abs(fract(UV - 0.5) - 0.5) / w; float f = (1.0 - clamp(min(a.x, a.y), 0.0, 1.0)) * 0.10 * clamp(0.05 / max(w.x, w.y), 0.0, 1.0) + (1.0 - clamp(min(b.x, b.y) * 0.6, 0.0, 1.0)) * 0.22; ALBEDO = vec3(0.20 * (1.0 - f * 2.4)); ROUGHNESS = 0.85; }"; var m := ShaderMaterial.new(); m.shader = s; return m
func _figure(root: Node3D) -> Node3D:
	var n := Node3D.new(); root.add_child(n); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.34, 0.35, 0.36); m.roughness = 0.9
	for q: Array in [[0.105, 0.25, Vector3(0, 1.675, 0)], [0.17, 0.66, Vector3(0, 1.20, 0)], [0.085, 0.92, Vector3(-0.1, 0.46, 0)], [0.085, 0.92, Vector3(0.1, 0.46, 0)], [0.05, 0.74, Vector3(-0.235, 1.10, 0)], [0.05, 0.74, Vector3(0.235, 1.10, 0)]]:
		var c := CapsuleMesh.new(); c.radius = q[0]; c.height = q[1]; B.put(n, c, m, q[2])
	return n
