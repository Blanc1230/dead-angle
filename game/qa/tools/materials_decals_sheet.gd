extends Node
## Decal catalogue: every decal projected at its real size on a plausible surface. --out= --page --pages
const B = preload("res://qa/tools/materials_booth.gd")
const ON := {"floor": "vinyl_ward", "wall": "wall_ward_white", "ceiling": "plaster_white", "drive": "concrete_floor_rough", "office": "wood_oak_desk", "concrete": "concrete_smooth"}
const PLACE := {"arrow_floor": "drive", "line_floor": "floor", "hazard_strip": "drive", "tyre_marks": "drive", "puddle": "drive", "scuff_heels": "floor", "tracks_trolley": "floor", "footprints_wet": "floor", "footprints_dusty": "drive", "footprints_mud": "floor", "papers_scattered": "floor", "dust_corner": "floor", "dust_film": "office", "coffee_ring": "office", "stain_ceiling_a": "ceiling", "stain_ceiling_b": "ceiling", "drips_wide": "concrete", "leak_b": "concrete", "crack_b": "concrete"}
func run() -> void:
	var A := B.args(); var out: String = A.get("out", "res://../docs/catalog"); var idx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/textures/decals/index.json")); var names: Array = idx.keys(); names.sort(); var vp := get_viewport(); B.clean_view(vp)
	var root := Node3D.new(); add_child(root); var we := WorldEnvironment.new(); we.environment = B.environment(0.5); root.add_child(we); var cam := Camera3D.new(); root.add_child(cam); cam.fov = 40; cam.current = true; var face := B.put(root, B.grid_mesh(Vector2(8, 8)), null, Vector3(0, 1.2, 0)); B.spot(root, Vector3(-2.6, 3.4, 1.4), Vector3(0.2, 1.1, 0), 9.0, 50, Color(1, 0.95, 0.88)); B.area(root, Vector3(2.8, 1.6, 2.2), Vector3(0, 1.2, 0), Vector2(1.2, 1.8), 1.0, Color(0.85, 0.92, 1.0))
	var ui := CanvasLayer.new(); add_child(ui); var lab := B.label(ui, "", 46); var cols := 5; var w := 1920 / cols; var h := 1080 / cols; var sheet := Image.create(1920, ceili(names.size() / float(cols)) * h, false, Image.FORMAT_RGB8)
	for i in names.size():
		var n: String = names[i]; var s: Array = idx[n].size; face.material_override = load("res://materials/%s.tres" % ON[PLACE.get(n, "wall")]); var d := Decal.new(); d.size = Vector3(s[0], 0.3, s[1]); d.texture_albedo = load("res://assets/textures/decals/%s_c.webp" % n); d.texture_orm = load("res://assets/textures/decals/%s_orm.webp" % n)
		if ResourceLoader.exists("res://assets/textures/decals/%s_n.webp" % n): d.texture_normal = load("res://assets/textures/decals/%s_n.webp" % n)
		d.rotation.x = PI / 2; d.position = Vector3(0, 1.2, 0); root.add_child(d); var big := maxf(float(s[0]) / 1.78, float(s[1])); cam.look_at_from_position(Vector3(0.12, 0.05, 1.0) * big * 1.55 + Vector3(0, 1.2, 0), Vector3(0, 1.2, 0), Vector3.UP); cam.near = 0.01; lab.text = "%s  %.2f x %.2f m" % [n, s[0], s[1]]
		for k in 5: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var img := vp.get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.resize(w, h, Image.INTERPOLATE_LANCZOS); sheet.blit_rect(img, Rect2i(0, 0, w, h), Vector2i(i % cols * w, i / cols * h)); d.free()
	sheet.save_jpg(out + "/decals.jpg", 0.9)
