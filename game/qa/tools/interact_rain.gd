extends Node3D
## Rain over a small house with a window and a porch.  tools/gd tool -w res://qa/tools/interact_rain.gd
const OUT := "res://../docs/qa/tmp/interact/"
const D := preload("res://qa/tools/interact_doors.gd")
func run() -> void:
	var wall := StandardMaterial3D.new(); wall.albedo_color = Color(0.42, 0.41, 0.39); wall.roughness = 0.88; var inner := StandardMaterial3D.new(); inner.albedo_color = Color(0.30, 0.24, 0.18); inner.roughness = 0.5
	var ground := RainSystem.ground_material(null, null, null, Color(0.30, 0.295, 0.285)); var g := D._slab(self, Vector3(0, -0.1, 8), Vector3(30, 0.2, 20), ground, &"wet"); g.name = "Ground"
	D._slab(self, Vector3(0, -0.05, -4), Vector3(8, 0.2, 7.9), inner, &"wood"); D._slab(self, Vector3(0, 3.1, -3.2), Vector3(8.6, 0.25, 9.4), wall, &"concrete")          # roof reaches 1.5 m out
	for x: float in [-4.1, 4.1]: D._slab(self, Vector3(x, 1.5, -4), Vector3(0.2, 3.2, 8), wall, &"concrete")
	D._slab(self, Vector3(0, 1.5, -8), Vector3(8, 3.2, 0.2), wall, &"concrete"); D._slab(self, Vector3(-2.9, 1.5, 0), Vector3(2.2, 3.0, 0.2), wall, &"concrete"); D._slab(self, Vector3(2.9, 1.5, 0), Vector3(2.2, 3.0, 0.2), wall, &"concrete"); D._slab(self, Vector3(0, 0.25, 0), Vector3(3.6, 0.5, 0.2), wall, &"concrete"); D._slab(self, Vector3(0, 2.8, 0), Vector3(3.6, 0.4, 0.2), wall, &"concrete"); D._slab(self, Vector3(0, 2.0, 15), Vector3(30, 4, 0.3), wall, &"concrete")
	var w: BreakableGlass = (load("res://interact/breakable_glass.tscn") as PackedScene).instantiate(); w.size = Vector2(3.6, 2.1); w.position = Vector3(0, 1.55, 0); w.pane_material = RainSystem.window_material(0.85); add_child(w)
	for l: Array in [[Vector3(-1.5, 2.7, -4), Color(1, 0.78, 0.52), 2.6, 8.0], [Vector3(5.5, 3.4, 7), Color(1, 0.72, 0.42), 5.0, 11.0], [Vector3(-7, 3.6, 11), Color(0.62, 0.74, 1.0), 4.0, 12.0]]:
		var o := OmniLight3D.new(); o.position = l[0]; o.light_color = l[1]; o.light_energy = l[2]; o.omni_range = l[3]; o.shadow_enabled = true; o.light_size = 0.08; add_child(o); var b := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.09; sm.height = 0.18; var em := StandardMaterial3D.new(); em.emission_enabled = true; em.emission = l[1]; em.emission_energy_multiplier = 9.0; b.mesh = sm; b.material_override = em; b.position = l[0]; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(b)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.012, 0.018, 0.032); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.35, 0.48, 0.75); env.ambient_light_energy = 0.10; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.35; env.ssr_enabled = true; env.ssao_enabled = true; env.glow_enabled = true; env.glow_intensity = 0.2; var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var r: RainSystem = (load("res://fx/rain.tscn") as PackedScene).instantiate(); r.bounds = AABB(Vector3(-16, -1, -9), Vector3(32, 9, 27)); r.wet_materials = [ground]; add_child(r)
	var cam := Camera3D.new(); add_child(cam); cam.fov = 70; cam.current = true; cam.global_position = Vector3(-1.2, 1.6, -5); cam.look_at(Vector3(0.8, 1.5, 4)); await r.ready_to_fall; print("OCCLUSION %d x %d in %.0f ms" % [r.occlusion.get_width(), r.occlusion.get_height(), r.bake_ms])
	print("EXPOSED yard ", r.is_exposed(Vector3(0, 0.0, 6)), " porch ", r.is_exposed(Vector3(0, 0.0, 0.8)), " room ", r.is_exposed(Vector3(0, 0.0, -4)), " roof ", r.is_exposed(Vector3(0, 3.3, -4)))
	for i in 60: await get_tree().process_frame
	for v: Array in [["window_far", Vector3(-1.2, 1.6, -4.2), Vector3(0.8, 1.5, 4), 70.0], ["window_near", Vector3(-0.4, 1.6, -0.75), Vector3(0.6, 1.5, 3), 60.0], ["yard", Vector3(-5, 1.65, 3.5), Vector3(4, 1.0, 9), 75.0], ["lamp", Vector3(2.5, 1.65, 9), Vector3(5.5, 2.6, 7), 60.0], ["ground", Vector3(0.5, 1.65, 7.0), Vector3(2.2, 0.0, 9.0), 55.0], ["porch", Vector3(-2, 1.65, 0.6), Vector3(3, 1.2, 3.5), 75.0], ["house", Vector3(3.5, 1.7, 9.5), Vector3(-0.5, 1.5, 0), 65.0]]:
		cam.global_position = v[1]; cam.look_at(v[2]); cam.fov = v[3]; for i in 30: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(OUT + "rain_%s.png" % v[0])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; cam.global_position = Vector3(-5, 1.65, 3.5); cam.look_at(Vector3(4, 1.0, 9))
	for on: bool in [true, false, true, false]:
		r.set_process(on); r.visible = on; for i in 40: await get_tree().process_frame
		Perf.begin(); for i in 200: await get_tree().process_frame
		var p := Perf.finish(); print("RAIN %s gpu %.2f ms median %.2f ms" % [on, p.gpu_ms, p.median_ms])
	w.shatter(Vector3(0.3, 1.6, 0), Vector3(0, 0, 1), null, 1.0); r.set_process(true); r.visible = true; cam.global_position = Vector3(-0.4, 1.6, -1.6); cam.look_at(Vector3(0.6, 1.5, 3)); for i in 20: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OUT + "rain_window_cracked.png")
