extends Node
## Catalogue pictures: every material on a 6 x 6 m floor, a 2 x 2 m wall and a sphere under grazing light.
## tools/gd tool -w res://qa/tools/materials_sheet.gd [--only=a,b] [--page=0 --pages=3] [--out=dir] [--cols=2]
const B = preload("res://qa/tools/materials_booth.gd")
func run() -> void:
	var A := B.args()
	var out: String = A.get("out", "res://../docs/qa/tmp/materials"); DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out)); var names: PackedStringArray = []
	for f in DirAccess.get_files_at("res://materials"): if f.ends_with(".tres") and not f.begins_with("arch_") and not f.begins_with("facade"): names.append(f.get_basename())
	if A.has("only"): names = A["only"].split(",")
	var pages := int(A.get("pages", 1)); var page := int(A.get("page", 0)); var cols := int(A.get("cols", 2)); var per := cols * 4
	var vp := get_viewport(); B.clean_view(vp)
	var root := Node3D.new(); add_child(root); var we := WorldEnvironment.new(); we.environment = B.environment(); root.add_child(we)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 48; cam.look_at_from_position(Vector3(0.3, 1.5, 4.1), Vector3(0.05, 0.62, 0), Vector3.UP); cam.current = true
	B.area(root, Vector3(-3.4, 2.2, -2.2), Vector3(0.4, 0.4, 0.6), Vector2(1.4, 2.0), 3.2, Color(0.92, 0.96, 1.0)); B.spot(root, Vector3(1.75, 2.3, -0.62), Vector3(-0.6, 0.6, -1.0), 6.0, 50, Color(1.0, 0.93, 0.84)); B.spot(root, Vector3(3.6, 0.5, 1.2), Vector3(-1.5, 0.0, 1.0), 2.4, 30, Color(1, 0.95, 0.88))
	var floor_ := B.put(root, B.grid_mesh(Vector2(6, 6), Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)), null)
	var wall := B.put(root, B.grid_mesh(Vector2(2, 2), Transform3D(Basis.IDENTITY, Vector3(0, 1, 0))), null, Vector3(-0.35, 0, -1.0)); var ball := B.put(root, B.metre_sphere(0.36), null, Vector3(1.25, 0.36, 0.35))
	var back := B.put(root, B.grid_mesh(Vector2(12, 5), Transform3D(Basis.IDENTITY, Vector3(0, 2.5, 0))), load("res://materials/plaster_grey.tres"), Vector3(0, 0, -3.0))
	var ui := CanvasLayer.new(); add_child(ui); var lab := B.label(ui, "", 44); var chart := load("res://materials/concrete_floor.tres") as Material; var props := Node3D.new(); root.add_child(props)
	for i in 3: B.put(props, B.metre_sphere(0.22), load(["res://materials/plastic_white.tres", "res://materials/paint_door_green.tres", "res://materials/leather_cognac.tres"][i]), Vector3(-1.0 + i * 0.7, 0.4 + i * 0.35, [-1.12, -1.6, -2.4][i] - 0.2))
	var tiles: Array[Image] = []; var sheet := 0; var info: Dictionary = {}
	var close: bool = A.get("view", "") == "close"; var mine: PackedStringArray = []
	if close: # a flashlight look at the wall from 45 cm
		cam.fov = 60; cam.look_at_from_position(Vector3(0.05, 1.12, -0.58), Vector3(-0.22, 1.02, -1.0), Vector3.UP); var fl := B.spot(root, Vector3(0.22, 1.02, -0.62), Vector3(-0.3, 1.05, -1.0), 0.55, 46, Color(1, 0.97, 0.92)); fl.light_size = 0.02
	for i in names.size(): if (i / per) % pages == page: mine.append(names[i])
	for i in mine.size():
		var n := mine[i]; var m := load("res://materials/%s.tres" % n) as Material; var see := n.begins_with("glass") or n.contains("curtain") or n.contains("sheer"); props.visible = see
		floor_.material_override = chart if see else m; wall.material_override = m; ball.material_override = m; lab.text = n
		for k in 10: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.resize(1920 / cols, 1080 / cols, Image.INTERPOLATE_LANCZOS); tiles.append(img)
		if tiles.size() == per or i == mine.size() - 1:
			var rows := ceili(float(tiles.size()) / cols); var s := Image.create(1920, rows * 1080 / cols, false, Image.FORMAT_RGB8)
			for t in tiles.size(): s.blit_rect(tiles[t], Rect2i(Vector2i.ZERO, tiles[t].get_size()), Vector2i(t % cols, t / cols) * tiles[t].get_size())
			var id := page + sheet * pages; s.save_jpg("%s/%s%d.jpg" % [out, A.get("prefix", "materials_"), id + 1], 0.9); sheet += 1; tiles.clear()
