extends StaticBody3D
## One face of the curtain wall. Laminated panes keep every bullet mark as a star of cracks but never fall.
var _hits: Array[Vector4] = []
var _mat: ShaderMaterial
func shatter(at: Vector3, _dir: Vector3, _by: Node = null, _force := 0.0) -> void:
	var mi := get_child(0) as MeshInstance3D
	if mi == null: return
	if _mat == null: _mat = (mi.material_override as ShaderMaterial).duplicate(); mi.material_override = _mat
	var p := mi.to_local(at); var h := Vector4(p.x, p.y, randf_range(0.16, 0.34), randf() * TAU)
	if _hits.size() < 6: _hits.append(h)
	else: _hits[randi() % 6] = h
	var a := _hits.duplicate(); a.resize(6); _mat.set_shader_parameter(&"hits", a); _mat.set_shader_parameter(&"hit_count", _hits.size())
	AudioDirector.play(&"glass_crack", at); Events.noise.emit(at, 14.0, &"glass", null)
