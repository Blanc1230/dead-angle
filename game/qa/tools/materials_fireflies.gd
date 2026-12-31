extends Node
## Looks for isolated bright pixels (inf or NaN in a shader): counts pixels far brighter than their neighbours, several frames per case.
const B = preload("res://qa/tools/materials_booth.gd")
func run() -> void:
	var vp := get_viewport(); B.clean_view(vp); var root := Node3D.new(); add_child(root); var we := WorldEnvironment.new(); we.environment = B.environment(); root.add_child(we); var cam := Camera3D.new(); root.add_child(cam); cam.fov = 75; cam.current = true; cam.look_at_from_position(Vector3(0, 1.6, 1.2), Vector3(0, 1.1, -2), Vector3.UP)
	var w := B.put(root, B.grid_mesh(Vector2(16, 9)), null, Vector3(0, 4.0, -2)); var f := B.put(root, B.grid_mesh(Vector2(16, 16), Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)), null); B.spot(root, Vector3(2, 3, 1), Vector3(0, 1, -2), 4, 60); var a := B.area(root, Vector3(-3, 2, 0), Vector3(0, 0.5, -1), Vector2(1, 2), 2.0); var plain := StandardMaterial3D.new()
	for c: Array in [["empty", "", true, true, 2], ["plain", "", true, true, 2], ["plain no msaa", "", true, true, 0], ["plain no ssao", "", false, true, 2], ["plain no area", "", true, false, 2], ["carpet_office", "carpet_office", true, true, 2], ["carpet no msaa", "carpet_office", true, true, 0], ["concrete_board no msaa", "concrete_board", true, true, 0], ["ceiling_tile no msaa no ssao", "ceiling_tile", false, true, 0]]:
		w.visible = c[0] != "empty"; f.visible = w.visible; var m: Material = plain if c[1] == "" else load("res://materials/%s.tres" % c[1]); w.material_override = m; f.material_override = m; we.environment.ssao_enabled = c[2]; a.visible = c[3]; vp.msaa_3d = c[4]; var n: Array = []; var spots := []
		for i in 20: await get_tree().process_frame
		for k in 4:
			for i in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw; var img := vp.get_texture().get_image(); img.convert(Image.FORMAT_L8); var d := img.get_data(); var W := img.get_width(); var hits := 0
			for y in range(1, img.get_height() - 1):
				for x in range(1, W - 1):
					var i := y * W + x
					if d[i] > 90 and d[i] > d[i - 1] + 70 and d[i] > d[i + 1] + 70 and d[i] > d[i - W] + 70 and d[i] > d[i + W] + 70: hits += 1; if spots.size() < 6: spots.append(Vector2i(x, y))
			n.append(hits)
		print("SPARK %-30s %s %s" % [c[0], n, spots])
