class_name CharactersStage
extends Node3D
## Neutral studio for pictures of the opponents: soft key, cool fill, rim, grey floor with a 0.5 m grid.
var cam := Camera3D.new()
var floor_body := StaticBody3D.new()
func _init(grid := true, dim := 1.0) -> void:
	var e := WorldEnvironment.new(); var v := Environment.new(); v.background_mode = Environment.BG_COLOR; v.background_color = Color(0.20, 0.205, 0.21); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color(0.62, 0.68, 0.78); v.ambient_light_energy = 0.42 * dim
	v.tonemap_mode = Environment.TONE_MAPPER_AGX; v.ssao_enabled = true; v.ssao_radius = 0.6; v.ssao_intensity = 1.6; v.ssil_enabled = true; e.environment = v; add_child(e)
	for q: Array in [[Vector3(-42, 38, 0), 1.55, Color(1.0, 0.93, 0.84), true], [Vector3(-20, -125, 0), 0.9, Color(0.72, 0.83, 1.0), true]]:
		var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1] * dim; l.light_color = q[2]; l.shadow_enabled = q[3]; l.light_angular_distance = 1.5; l.directional_shadow_max_distance = 25.0; add_child(l)
	var f := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(60, 60); f.mesh = p; var m := ShaderMaterial.new(); var s := Shader.new()
	s.code = "shader_type spatial; varying vec3 w; void vertex(){ w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; } void fragment(){ vec2 g = abs(fract(w.xz*2.0-0.5)-0.5)/fwidth(w.xz*2.0); vec2 h = abs(fract(w.xz-0.5)-0.5)/fwidth(w.xz); float a = 1.0-min(min(g.x,g.y),1.0); float b = 1.0-min(min(h.x,h.y)*0.5,1.0); ALBEDO = vec3(0.30) - %s * (a*0.10+b*0.12); ROUGHNESS=0.85; }" % ("1.0" if grid else "0.0")
	m.shader = s; f.material_override = m; add_child(f)
	var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(60, 1, 60); c.shape = b; c.position.y = -0.5; floor_body.add_child(c); floor_body.collision_layer = Layers.WORLD; add_child(floor_body)
	add_child(cam); cam.fov = 35.0; cam.current = true; cam.near = 0.03
func view(from: Vector3, to: Vector3, fov := 35.0) -> void: cam.fov = fov; cam.look_at_from_position(from, to, Vector3.UP)
func shot(frames := 4) -> Image:
	for i in frames: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()
static func sheet(ims: Array[Image], cols: int, path: String, crop := Rect2i(), scale_to := 0) -> void:
	if ims.is_empty(): return
	var c: Array[Image] = []
	for i in ims:
		var k := i if crop.size == Vector2i.ZERO else i.get_region(crop)
		if k.get_format() != Image.FORMAT_RGB8: k.convert(Image.FORMAT_RGB8)
		if scale_to > 0: k.resize(scale_to, k.get_height() * scale_to / k.get_width(), Image.INTERPOLATE_LANCZOS)
		c.append(k)
	var w := c[0].get_width(); var h := c[0].get_height(); var rows := ceili(float(c.size()) / cols); var o := Image.create(w * cols, h * rows, false, Image.FORMAT_RGB8)
	for i in c.size(): o.blit_rect(c[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	var full := ProjectSettings.globalize_path("res://../docs/qa/tmp/characters/"); DirAccess.make_dir_recursive_absolute(full); o.save_png(full + path)
	print("SHEET ", full + path)
