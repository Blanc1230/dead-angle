extends Node
## What the lightmap baker sees: renders every material through the same UV2 pass and reports mean linear albedo, roughness and emission.
## Writes source/textures/materials_measured.json, used by the catalogue. Needs a window (-w).
const B = preload("res://qa/tools/materials_booth.gd")
func run() -> void:
	var out := {}; var wall := B.grid_mesh(Vector2(2, 2), Transform3D(Basis.IDENTITY, Vector3(0, 1, 0))); var flat := B.grid_mesh(Vector2(2, 2), Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO))
	var hold := B.put(self, wall, null); var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 1, 3); cam.current = true
	for f in DirAccess.get_files_at("res://materials"):
		if not f.ends_with(".tres") or f.begins_with("arch_") or f.begins_with("facade"): continue
		var m := load("res://materials/" + f) as Material; var low := f.contains("floor") or f.contains("carpet") or f.contains("wet") or f.contains("vinyl") or f.contains("ceiling"); hold.material_override = m; hold.mesh = flat if low else wall
		for k in 3: await get_tree().process_frame
		var r := RenderingServer.bake_render_uv2((flat if low else wall).get_rid(), [m.get_rid()], Vector2i(256, 256)); var a: Array = r.map(_mean); out[f.get_basename()] = {"albedo": a[0], "orm": a[2], "emission": a[3]}
		print("ALBEDO %-22s %.3f %.3f %.3f  rough %.2f  emission %.2f" % [f.get_basename(), a[0][0], a[0][1], a[0][2], a[2][1], a[3][0]])
	FileAccess.open(ProjectSettings.globalize_path("res://../source/textures/materials_measured.json"), FileAccess.WRITE).store_string(JSON.stringify(out, "\t"))
func _mean(i: Image) -> Array:
	i.convert(Image.FORMAT_RGBAF); var d := i.get_data().to_float32_array(); var s := [0.0, 0.0, 0.0]; var n := d.size() / 4
	for k in n: for c in 3: s[c] += d[k * 4 + c]
	return s.map(func(x: float) -> float: return snappedf(x / n, 0.001))
