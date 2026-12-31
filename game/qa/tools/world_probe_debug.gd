extends Node
## Binary search for the triangle whose shading poisons a reflection probe.
var ps: PackedScene; var vp: SubViewport; var c: Camera3D
func bright(node: String, surf: int, a: int, b: int) -> float:
	var m := ps.instantiate() as MapRoot; var mi := m.get_node("Geometry/" + node) as MeshInstance3D; var am := ArrayMesh.new()
	for i in mi.mesh.get_surface_count():
		var ar := mi.mesh.surface_get_arrays(i)
		if i == surf: ar[Mesh.ARRAY_INDEX] = (ar[Mesh.ARRAY_INDEX] as PackedInt32Array).slice(a * 3, b * 3)
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); am.surface_set_material(i, mi.mesh.surface_get_material(i))
	mi.mesh = am; add_child(m); c.global_transform = m.camera_mark("living").global_transform; c.fov = 66; c.current = true
	for i in 56: await get_tree().process_frame
	var img := vp.get_texture().get_image(); img.resize(32, 18, Image.INTERPOLATE_BILINEAR); var s := 0.0; for y in 18: for x in 32: s += img.get_pixel(x, y).get_luminance()
	m.queue_free(); await get_tree().process_frame; await get_tree().process_frame; return s / 576.0
func mat(over: Material) -> float:
	var m := ps.instantiate() as MapRoot; (m.get_node("Geometry/G_living") as MeshInstance3D).set_surface_override_material(1, over); add_child(m); c.global_transform = m.camera_mark("living").global_transform; c.fov = 66; c.current = true
	for i in 56: await get_tree().process_frame
	var img := vp.get_texture().get_image(); img.resize(32, 18, Image.INTERPOLATE_BILINEAR); var s := 0.0; for y in 18: for x in 32: s += img.get_pixel(x, y).get_luminance()
	m.queue_free(); await get_tree().process_frame; await get_tree().process_frame; return s / 576.0
func run() -> void:
	ps = load("res://maps/residence/residence.scn"); vp = preload("res://qa/tools/world_stage.gd").open(self, Vector2i(640, 360)); c = Camera3D.new(); vp.add_child(c); var base := load("res://materials/concrete_smooth.tres") as ShaderMaterial
	for t: Array in [["same", {}], ["normal0", {normal_scale = 0.0, detail_normal = 0.0}], ["streaks0", {streaks = 0.0}], ["hands0", {hands = 0.0}], ["grime0", {grime = 0.0}], ["dust0", {dust = 0.0}], ["macro0", {macro_tone = 0.0, macro_rough = 0.0}], ["noshift", {shift_tiling = false}]]:
		var d := base.duplicate() as ShaderMaterial; for k: String in t[1]: d.set_shader_parameter(k, t[1][k])
		print("INFO ", t[0], " ", await mat(d))
	var code := (base.shader as Shader).code
	for v: Array in [["noframe", "NORMAL = bend(s.n, t, b, n0);", "NORMAL = n0;"], ["rough", "ROUGHNESS = s.rough;", "ROUGHNESS = 0.6;"], ["ao", "AO = s.ao; AO_LIGHT_AFFECT = 0.35;", "AO = 1.0;"], ["albedo", "ALBEDO = s.albedo;", "ALBEDO = vec3(0.4);"], ["normalize", "vec3 n0 = normalize(NORMAL);", "vec3 n0 = normalize(NORMAL + vec3(1e-4));"], ["burley", "diffuse_burley", "diffuse_lambert"]]:
		var sh := Shader.new(); sh.code = code.replace(v[1], v[2]); var d := base.duplicate() as ShaderMaterial; d.shader = sh; for u in base.shader.get_shader_uniform_list(): var q: Variant = base.get_shader_parameter(u.name); if q != null: d.set_shader_parameter(u.name, q)
		print("INFO shader ", v[0], " changed ", sh.code != code, " ", await mat(d))
