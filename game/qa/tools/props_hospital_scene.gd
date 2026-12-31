extends Node
## Set-dressed test rooms that show the ward props under game-like lighting:
##   tools/gd tool -w res://qa/tools/props_hospital_scene.gd [--set=ward|theatre|station|pharmacy|hall] [--out=dir]
var root: Node3D
var cam: Camera3D
func run() -> void:
	var out := "res://../docs/qa/tmp/props_hospital"; var want := "all"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--set="): want = a.get_slice("=", 1)
		if a.begins_with("--out="): out = a.get_slice("=", 1)
	get_viewport().scaling_3d_scale = 1.0; get_viewport().msaa_3d = Viewport.MSAA_4X; get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA; get_tree().root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for s: String in ["ward", "theatre", "station", "pharmacy", "hall"]:
		if want != "all" and want != s: continue
		root = Node3D.new(); add_child(root); cam = Camera3D.new(); cam.fov = 62; root.add_child(cam); cam.current = true; var shots: Array = call("_" + s)
		for i in shots.size():
			cam.position = shots[i][0]; cam.look_at(shots[i][1]); cam.fov = shots[i][2] if shots[i].size() > 2 else 62.0
			for k in 40: await get_tree().process_frame
			var vr := get_viewport().get_viewport_rid(); var gpu := 0.0; RenderingServer.viewport_set_measure_render_time(vr, true)
			for k in 30:
				await get_tree().process_frame; gpu += RenderingServer.viewport_get_measured_render_time_gpu(vr) / 30.0
			print("%s_%d  gpu %.2f ms  draw calls %d  primitives %d" % [s, i, gpu, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
			for k in 12: RenderingServer.force_draw(false)
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/scene_%s_%d.png" % [out, s, i]))
		root.queue_free(); await get_tree().process_frame
	print("scenes done")
func _env(ambient: float, col := Color(0.55, 0.63, 0.62)) -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.01, 0.012, 0.014); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = col; e.ambient_light_energy = ambient; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25; e.ssao_enabled = true; e.ssao_radius = 0.6; e.ssao_intensity = 2.2; e.ssil_enabled = true; e.ssil_intensity = 1.2; e.ssr_enabled = true; e.glow_enabled = true; e.glow_intensity = 0.25; e.volumetric_fog_enabled = true; e.volumetric_fog_density = 0.006; e.volumetric_fog_ambient_inject = 0.2
	var w := WorldEnvironment.new(); w.environment = e; root.add_child(w)
func _slab(size: Vector3, at: Vector3, mat: String) -> void:
	var m := MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var h := size * 0.5
	for f: Array in [[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD], [Vector3.RIGHT, Vector3.FORWARD, Vector3.DOWN], [Vector3.LEFT, Vector3.BACK, Vector3.DOWN], [Vector3.BACK, Vector3.RIGHT, Vector3.DOWN], [Vector3.FORWARD, Vector3.LEFT, Vector3.DOWN]]:
		var n: Vector3 = f[0]; var u: Vector3 = f[1]; var v: Vector3 = f[2]; var hu := absf(u.dot(h)); var hv := absf(v.dot(h)); var c := n * absf(n.dot(h)); st.set_normal(n)
		var q := [c - u * hu - v * hv, c + u * hu - v * hv, c + u * hu + v * hv, c - u * hu + v * hv]; var t := [Vector2(-hu, -hv), Vector2(hu, -hv), Vector2(hu, hv), Vector2(-hu, hv)]
		for i: int in [0, 1, 2, 0, 2, 3]: st.set_uv(t[i]); st.set_color(Color.WHITE); st.add_vertex(q[i])
	st.generate_tangents(); m.mesh = st.commit(); m.material_override = load("res://materials/%s.tres" % mat); m.position = at; root.add_child(m)
func _room(w: float, d: float, h: float, wall: String, floor_m: String, ceil_m: String) -> void:
	_slab(Vector3(w, 0.1, d), Vector3(0, -0.05, 0), floor_m); _slab(Vector3(w, 0.1, d), Vector3(0, h + 0.05, 0), ceil_m)
	for s: float in [-1.0, 1.0]: _slab(Vector3(0.1, h, d), Vector3(s * (w * 0.5 + 0.05), h * 0.5, 0), wall); _slab(Vector3(w, h, 0.1), Vector3(0, h * 0.5, s * (d * 0.5 + 0.05)), wall)
	var p := ReflectionProbe.new(); p.size = Vector3(w, h, d) * 1.02; p.position = Vector3(0, h * 0.5, 0); p.box_projection = true; p.interior = true; p.enable_shadows = true; p.ambient_mode = ReflectionProbe.AMBIENT_COLOR; p.ambient_color = Color(0.3, 0.34, 0.33); p.ambient_color_energy = 0.25; root.add_child(p)
func _p(id: String, at: Vector3, yaw := 0.0, light := 1.0) -> Node3D:
	var ps := load("res://assets/models/%s/%s.tscn" % [id, id]) as PackedScene
	if ps == null: print("missing ", id); return null
	var n := ps.instantiate() as Node3D; n.position = at; n.rotation_degrees.y = yaw; root.add_child(n)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): m.set_instance_shader_parameter(&"wear_seed", fmod(absf(at.x * 3.1 + at.z * 1.7), 10.0))
	for k in n.find_children("*", "Marker3D", true, false):
		if not k.has_meta(&"light") or light <= 0.0: continue
		var d: Dictionary = k.get_meta(&"light"); var col: Color = Color(d.color) if d.has("color") else _kelvin(float(d.get("kelvin", 4500))); var lm := float(d.get("lumens", 100)); var l: Light3D
		if d.kind == "omni": var o := OmniLight3D.new(); o.omni_range = d.range; l = o; l.light_energy = lm / 60.0
		else: var s := SpotLight3D.new(); s.spot_range = float(d.range); s.spot_angle = float(d.get("angle", 72)); s.spot_angle_attenuation = 0.6; l = s; l.light_energy = lm / 420.0; s.light_size = 0.25
		if lm <= 0: continue
		l.light_color = col; l.light_energy *= light; l.shadow_enabled = lm > 200; k.add_child(l)
		if d.kind == "area" and n.get_meta(&"mount") == "ceiling": l.rotation_degrees.x = -90
		if d.kind == "area" and n.get_meta(&"mount") == "wall": l.rotation_degrees.x = 0
	return n
func _kelvin(k: float) -> Color: return Color(1.0, 0.80, 0.60).lerp(Color(0.88, 0.97, 1.0), clampf((k - 2700.0) / 3800.0, 0, 1))
func _ward() -> Array:
	_env(0.10); _room(8.4, 6.0, 2.9, "wall_ward_green", "vinyl_ward", "ceiling_ward")
	for i in 3:
		var x := -2.8 + i * 2.8; _p(["hospital_bed_a", "hospital_bed_c", "hospital_bed_b"][i], Vector3(x, 0, 1.72), 0); _p("bedhead_panel", Vector3(x, 1.45, 3.0)); _p("bedside_locker" if i != 1 else "bedside_locker_open", Vector3(x + 0.95, 0, 2.68)); _p("ward_curtain_half_200" if i % 2 == 0 else "ward_curtain_closed_200", Vector3(x - 1.38, 0.06, 1.9), 90); _p("iv_stand" if i != 2 else "iv_stand_two_bags", Vector3(x + 0.72, 0, 2.0), 40)
	_p("patient_monitor_flatline", Vector3(-1.62, 0, 2.05), 20); _p("overbed_table", Vector3(3.3, 0, 0.9), 70); _p("troffer_120_lit", Vector3(-2.2, 2.88, 0.2)); _p("troffer_120_dead", Vector3(0.6, 2.88, 0.2)); _p("troffer_120_flicker", Vector3(3.0, 2.88, 0.2)); _p("blanket_heap", Vector3(0.9, 0, -0.4)); _p("papers_scattered_b", Vector3(-0.6, 0, -0.7), 30); _p("radiator_140", Vector3(0, 0, -3.0), 180); _p("ph_wheelchair", Vector3(-3.3, 0, -1.6), 200); _p("wall_clock_0417", Vector3(-1.9, 2.2, -3.0), 180); _p("handrail_200", Vector3(-2.6, 0.9, -3.0), 180); _p("sign_exit_lit", Vector3(4.2, 2.35, -1.8), 90); _p("waste_bin_yellow", Vector3(3.8, 0, -2.6), 160); _p("oxygen_cylinder_trolley", Vector3(1.55, 0, 2.6), 10); _p("wash_basin", Vector3(1.6, 0, -3.0), 180); _p("walking_frame", Vector3(2.2, 0, -0.9), 40); _p("sheet_heap", Vector3(-3.6, 0, 0.0), 20)
	return [[Vector3(3.6, 1.62, -2.3), Vector3(-1.6, 0.85, 2.0)], [Vector3(-3.7, 1.5, -1.2), Vector3(-1.3, 0.8, 2.6)], [Vector3(0.1, 1.15, 0.0), Vector3(-0.6, 0.8, 2.4), 48.0], [Vector3(-1.4, 1.35, 0.35), Vector3(-2.9, 0.7, 2.1), 46.0]]
func _theatre() -> Array:
	_env(0.07); _room(6.4, 6.0, 3.0, "tile_ward", "vinyl_ward", "ceiling_ward"); _p("operating_table", Vector3(0, 0, 0), 20); _p("surgical_lamp", Vector3(0.1, 3.0, 0.3), 30); _p("anaesthesia_machine", Vector3(-1.5, 0, 1.3), 25); _p("instrument_trolley", Vector3(1.3, 0, -0.5), -60); _p("xray_lightbox_on", Vector3(0.9, 1.5, 3.0)); _p("worktop_stainless_sink", Vector3(-2.88, 0, -0.9), -90); _p("iv_stand_two_bags", Vector3(-0.8, 0, 1.0)); _p("crash_cart", Vector3(2.4, 0, 2.2), -20); _p("gas_outlets_wall", Vector3(-1.5, 1.4, 3.0)); _p("waste_bin_pedal", Vector3(2.7, 0, -1.8), -90); _p("medicine_cabinet", Vector3(2.7, 0, 0.7), 90); _p("emergency_light", Vector3(-3.2, 2.5, 1.0), -90); _p("batten_125_flicker", Vector3(0, 3.0, -1.9))
	return [[Vector3(1.6, 1.6, -2.7), Vector3(-0.5, 1.15, 1.2)], [Vector3(-1.9, 1.55, -1.8), Vector3(1.3, 1.1, 1.6)], [Vector3(0.6, 1.3, -1.2), Vector3(0.4, 2.2, 0.8), 55.0]]
func _station() -> Array:
	_env(0.09); _room(9.0, 6.4, 2.8, "wall_ward_green", "vinyl_ward", "ceiling_ward"); _p("nursing_station", Vector3(-1.5, 0, 0.9)); _p("ward_office_chair", Vector3(-1.3, 0, 1.9), 160); _p("ward_office_chair_fallen", Vector3(0.7, 0, 1.6), 40); _p("filing_cabinet_4", Vector3(-3.9, 0, 2.85)); _p("filing_cabinet_4_open", Vector3(-3.3, 0, 2.85)); _p("notice_board", Vector3(-1.4, 1.6, 3.2)); _p("waiting_chairs_4", Vector3(3.0, 0, 2.7)); _p("waiting_chairs_broken", Vector3(3.9, 0, -0.6), 90); _p("ward_vending_machine", Vector3(1.35, 0, 2.8)); _p("troffer_120_lit", Vector3(-1.5, 2.78, 1.0)); _p("troffer_120_flicker", Vector3(3.0, 2.78, 0.6)); _p("sign_w17_overhead_a", Vector3(0.6, 2.8, -0.6)); _p("papers_scattered_a", Vector3(0.9, 0, -0.4)); _p("stretcher_sheet", Vector3(-3.5, 0, -1.9), 70); _p("fire_extinguisher_wall", Vector3(2.2, 0.75, 3.2)); _p("sign_extinguisher", Vector3(2.2, 1.7, 3.2)); _p("poster_hand_washing", Vector3(3.4, 1.7, 3.2)); _p("rubbish_bag_yellow", Vector3(4.1, 0, 1.4)); _p("ward_water_dispenser", Vector3(0.55, 0, 2.95)); _p("ceiling_open_60", Vector3(0.9, 2.79, 1.4))
	return [[Vector3(2.7, 1.62, -2.4), Vector3(-1.4, 0.95, 1.6)], [Vector3(-3.7, 1.6, 0.2), Vector3(-0.6, 0.8, 1.6)], [Vector3(0.2, 1.5, -1.8), Vector3(3.4, 0.8, 1.8)], [Vector3(-1.3, 1.62, 2.7), Vector3(-1.5, 0.7, 0.8), 70.0]]
func _pharmacy() -> Array:
	_env(0.08); _room(5.0, 5.0, 2.7, "wall_ward_white", "vinyl_ward", "ceiling_ward")
	for i in 4: _p(["pharmacy_shelf_full", "pharmacy_shelf_half", "pharmacy_shelf_full", "pharmacy_shelf_half"][i], Vector3(-1.5 + i * 1.0, 0, 2.28))
	for i in 3: _p(["pharmacy_shelf_half", "pharmacy_shelf_empty", "pharmacy_shelf_full"][i], Vector3(-2.28, 0, 1.3 - i * 1.02), -90)
	_p("medicine_fridge", Vector3(2.15, 0, 1.1), 90); _p("medicine_cabinet", Vector3(2.25, 0, 0.1), 90); _p("cartons_spilled", Vector3(0.2, 0, 1.0)); _p("pharmacy_shelf_low", Vector3(0.6, 0, -0.4)); _p("batten_125_lit", Vector3(0, 2.7, 1.0)); _p("step_ladder", Vector3(-0.9, 0, 0.9), 40); _p("cardboard_boxes_stack", Vector3(1.4, 0, -1.6), 200)
	return [[Vector3(1.3, 1.6, -1.2), Vector3(-0.7, 1.05, 2.2)], [Vector3(0.15, 1.45, 1.05), Vector3(-0.5, 1.25, 2.3), 50.0]]
func _hall() -> Array:
	_env(0.05); _room(2.6, 14.0, 2.7, "wall_ward_green", "vinyl_ward", "ceiling_ward")
	for i in 5: _p("handrail_200", Vector3(1.3, 0.9, 5.5 - i * 2.0), 90); _p("handrail_200", Vector3(-1.3, 0.9, 5.5 - i * 2.0), -90)
	_p("stretcher_jammed", Vector3(0, 0, 1.4), 10); _p("troffer_120_lit", Vector3(0, 2.68, 4.6), 90); _p("troffer_120_hanging", Vector3(0, 2.68, -1.2), 90); _p("troffer_120_flicker", Vector3(0, 2.68, -4.2), 90); _p("elevator_doors", Vector3(0, 0, 6.93)); _p("sign_w17_overhead_b", Vector3(0, 2.7, 2.7)); _p("cleaning_cart", Vector3(0.85, 0, -1.8), 0); _p("linen_shelf", Vector3(-1.0, 0, -2.6), -90); _p("ceiling_open_120", Vector3(0, 2.69, 0.4)); _p("laundry_cart", Vector3(-0.85, 0, 4.0), 90); _p("wet_floor_sign_fallen", Vector3(0.6, 0, -3.3), 60); _p("sign_exit_ceiling_right_lit", Vector3(0, 2.7, 5.6)); _p("sign_w17_room_04", Vector3(1.3, 1.6, 0.8), 90); _p("emergency_light", Vector3(-1.3, 2.35, 0.0), -90); _p("sheet_heap", Vector3(-0.5, 0, -0.5))
	return [[Vector3(0.35, 1.6, -5.6), Vector3(-0.1, 1.2, 3.0)], [Vector3(-0.5, 1.55, -1.0), Vector3(0.2, 0.8, 2.6)]]
