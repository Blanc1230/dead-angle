class_name MaterialsBooth
## Builds the neutral light booth used for the material catalogue and close-up checks. All UVs are in metres.
static func grid_mesh(size: Vector2, xform := Transform3D.IDENTITY, seg := 1) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	for y in seg + 1:
		for x in seg + 1:
			var u := Vector2(x, y) / seg * size; st.set_uv(u); st.set_uv2(Vector2(x, y) / seg); st.set_normal(xform.basis.z); st.add_vertex(xform * Vector3(u.x - size.x * 0.5, size.y * 0.5 - u.y, 0))
	for y in seg:
		for x in seg:
			var i := y * (seg + 1) + x
			for k: int in [0, 1, seg + 1, 1, seg + 2, seg + 1]: st.add_index(i + k)
	return st.commit()
static func metre_sphere(r: float) -> ArrayMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2; s.radial_segments = 96; s.rings = 48
	var a := s.get_mesh_arrays(); var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for i in uv.size(): uv[i] *= Vector2(TAU * r, PI * r)
	a[Mesh.ARRAY_TEX_UV] = uv; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
static func put(parent: Node, mesh: Mesh, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = mat; m.position = at; parent.add_child(m); return m
static func environment(energy := 0.35) -> Environment:
	var e := Environment.new(); var sky := Sky.new(); var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.55, 0.57, 0.6); ps.sky_horizon_color = Color(0.42, 0.42, 0.42); ps.ground_bottom_color = Color(0.1, 0.1, 0.1); ps.ground_horizon_color = Color(0.25, 0.25, 0.25); ps.sun_angle_max = 0.0; sky.sky_material = ps
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.02, 0.02, 0.02); e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_sky_contribution = 1.0; e.ambient_light_energy = energy
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true; e.ssao_radius = 0.4; e.ssao_intensity = 1.2; return e
static func area(parent: Node, at: Vector3, look: Vector3, size: Vector2, energy: float, color := Color.WHITE, reach := 14.0) -> AreaLight3D:
	var l := AreaLight3D.new(); l.area_size = size; l.area_range = reach; l.light_energy = energy; l.light_color = color; l.shadow_enabled = true; parent.add_child(l); l.look_at_from_position(at, look, Vector3.UP if absf((look - at).normalized().y) < 0.95 else Vector3.FORWARD); return l
static func spot(parent: Node, at: Vector3, look: Vector3, energy: float, angle := 40.0, color := Color.WHITE) -> SpotLight3D:
	var l := SpotLight3D.new(); l.spot_range = 16.0; l.spot_angle = angle; l.light_energy = energy; l.light_color = color; l.shadow_enabled = true; l.light_size = 0.05; parent.add_child(l); l.look_at_from_position(at, look, Vector3.UP); return l
static func label(parent: Node, text: String, size := 34) -> Label:
	var l := Label.new(); l.text = text; l.position = Vector2(24, 16); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 8); parent.add_child(l); return l
static func args() -> Dictionary: # own parser: the QA autoload may not compile while others work on it
	var d := {}
	for a in OS.get_cmdline_user_args(): if a.begins_with("--"): d[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1) if a.contains("=") else "1"
	return d
static func clean_view(vp: Viewport) -> void:
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = 1.0; vp.use_taa = false; vp.msaa_3d = Viewport.MSAA_4X
