class_name ViewShading
## Shading helpers for first-person models: depth safety net, reflex optics, and world-space copies.
const Z_SCALE := 0.35
const LAYER := 1 << 1                     ## render layer "viewmodel", in addition to the world layer
const RETICLES := {
	&"tern9": {dot = 0.0012, ring = 0.0, color = Color(1.0, 0.16, 0.08)},
	&"halden6": {dot = 0.0010, ring = 0.0092, color = Color(1.0, 0.16, 0.08)},
	&"kitec": {dot = 0.0012, ring = 0.0, color = Color(0.35, 1.0, 0.42)},
	&"orsk12": {dot = 0.0013, ring = 0.0185, color = Color(1.0, 0.16, 0.08)},
	&"lode9": {dot = 0.0013, ring = 0.0, color = Color(1.0, 0.16, 0.08)},
}
static var _reflex: Shader
static var _body: Shader
static var _view: Dictionary = {}
static var _world: Dictionary = {}
static func prepare(v: WeaponView) -> void:
	for m: MeshInstance3D in v.root.find_children("*", "MeshInstance3D", true, false):
		var lens := is_lens(m)
		if lens: m.material_override = reflex_material(v, m); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; continue
		clip_safe(m)
	if v.root is MeshInstance3D: clip_safe(v.root)
static func is_lens(m: MeshInstance3D) -> bool:
	var n := String(m.name).to_lower()
	return "glass" in n or "lens" in n or "reticle" in n
## Turns a mesh into a view model: depth compressed, so that it never sinks into a wall in front of the eye, and lamps
## that hang close above the hands tamed (view_model.gdshader). Unusual materials only get the depth.
static func clip_safe(m: MeshInstance3D) -> void:
	if m.mesh == null: return
	m.layers |= LAYER; m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC      # things in the hands move, so they take the baked light probes
	for i in m.mesh.get_surface_count():
		var mat := m.get_active_material(i) as BaseMaterial3D
		if mat: m.set_surface_override_material(i, _in_hand(mat))
static func _in_hand(mat: BaseMaterial3D) -> Material:
	if _view.has(mat): return _view[mat]
	var out: Material
	if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mat.emission_enabled or mat.cull_mode != BaseMaterial3D.CULL_BACK:
		var c: BaseMaterial3D = mat.duplicate(); c.use_z_clip_scale = true; c.z_clip_scale = Z_SCALE; out = c
	else:
		if _body == null: _body = load("res://weapons/shaders/view_model.gdshader")
		var s := ShaderMaterial.new(); s.shader = _body; s.set_shader_parameter(&"tint", mat.albedo_color); s.set_shader_parameter(&"roughness", mat.roughness); s.set_shader_parameter(&"metallic", mat.metallic); s.set_shader_parameter(&"uv_scale", mat.uv1_scale); s.set_shader_parameter(&"ao_affect", mat.ao_light_affect); s.set_shader_parameter(&"z_scale", Z_SCALE)
		if mat.albedo_texture: s.set_shader_parameter(&"albedo_tex", mat.albedo_texture)
		if mat.roughness_texture: s.set_shader_parameter(&"orm_tex", mat.roughness_texture)
		if mat.normal_enabled and mat.normal_texture: s.set_shader_parameter(&"normal_tex", mat.normal_texture); s.set_shader_parameter(&"normal_depth", mat.normal_scale)
		out = s
	out.set_meta(&"plain", mat); _view[mat] = out; return out
## The same surface without the tricks, for parts that leave the hands (dropped magazines, thrown devices).
static func world_material(mat: Material) -> Material:
	var b := (mat.get_meta(&"plain") if mat and mat.has_meta(&"plain") else mat) as BaseMaterial3D
	if b == null or not b.use_z_clip_scale: return b if b else mat
	if not _world.has(b): var c: BaseMaterial3D = b.duplicate(); c.use_z_clip_scale = false; _world[b] = c
	return _world[b]
static func world_copy(source: Node3D) -> Node3D:
	var out := Node3D.new()
	var list: Array[Node] = source.find_children("*", "MeshInstance3D", true, false)
	if source is MeshInstance3D: list.append(source)
	for m: MeshInstance3D in list:
		if m.mesh == null: continue
		var c := MeshInstance3D.new(); c.name = m.name; c.mesh = m.mesh; out.add_child(c)
		var t := Transform3D(); var n: Node3D = m
		while n and n != source: t = n.transform * t; n = n.get_parent() as Node3D
		c.transform = t
		for i in m.mesh.get_surface_count(): c.set_surface_override_material(i, world_material(m.get_active_material(i)))
	return out
static func bounds(source: Node3D) -> AABB:
	var box := AABB(); var first := true
	if source is MeshInstance3D: box = (source as MeshInstance3D).get_aabb(); first = false
	for m: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
		var b := m.transform * m.get_aabb(); box = b if first else box.merge(b); first = false
	return box
## The light a face and shirt would throw back onto things held in front of them. Reaches only the view model,
## follows the brightness of the room and keeps black metal readable where no lamp faces it.
static func fill_light() -> OmniLight3D:
	var l := OmniLight3D.new(); l.name = "Fill"; l.position = Vector3(-0.32, 0.22, 0.22); l.omni_range = 1.5; l.omni_attenuation = 0.8; l.light_cull_mask = LAYER; l.light_color = Color(1.0, 0.94, 0.86)
	l.light_specular = 0.35; l.light_size = 0.25; l.light_bake_mode = Light3D.BAKE_DISABLED; l.shadow_enabled = false; l.light_volumetric_fog_energy = 0.0; l.light_energy = 0.0; return l
## Full-screen quad that puts hands and housing out of focus while aiming; see near_focus.gdshader.
static func near_focus() -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.name = "NearFocus"; var q := QuadMesh.new(); q.size = Vector2.ONE; m.mesh = q; m.extra_cull_margin = 16384.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var s := ShaderMaterial.new(); s.shader = load("res://weapons/shaders/near_focus.gdshader"); s.render_priority = -100; m.material_override = s; m.visible = false; return m
static func reflex_material(v: WeaponView, lens: MeshInstance3D) -> ShaderMaterial:
	if _reflex == null: _reflex = load("res://weapons/shaders/reflex_sight.gdshader")
	var m := ShaderMaterial.new(); m.shader = _reflex; m.render_priority = 20
	var b := (v._rel(lens).basis.orthonormalized().inverse() * v.sight.basis).orthonormalized()
	m.set_shader_parameter(&"axis_x", b.x); m.set_shader_parameter(&"axis_y", b.y); m.set_shader_parameter(&"axis_z", b.z)
	var r: Dictionary = RETICLES.get(v.data.id, RETICLES[&"tern9"])
	m.set_shader_parameter(&"reticle_color", r.color); m.set_shader_parameter(&"dot_radius", r.dot); m.set_shader_parameter(&"ring_radius", r.ring)
	if "rear" in String(lens.name).to_lower(): m.set_shader_parameter(&"brightness", 0.0); m.set_shader_parameter(&"has_reticle", 0.0)   # only the front lens collimates
	return m
