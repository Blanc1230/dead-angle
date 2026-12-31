extends "res://qa/tools/player_common.gd"
## Pictures of the camera and the image pass. tools/gd tool -w res://qa/tools/player_look.gd --part=effects,light,body
const OUT := "res://../docs/qa/tmp/player/"
var map: MapRoot
func run() -> void:
	map = await load_map(QA.args.get("map", "training")); await spawn(Vector3(-11.5, 0, -2.2), -PI * 0.25)
	p.weapons.equip(Game.weapons[&"tern9"], Game.weapons[&"lode9"], &"flash", Game.difficulty(&"regular"))
	for part: String in String(QA.args.get("part", "effects")).split(","): await call("_" + part)
func shot(n: String, wait := 20) -> Image:
	for i in wait: await get_tree().process_frame
	var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_jpg(OUT + n + ".jpg", 0.92); return im
func zero() -> void:
	for k: String in ["motion_blur", "head_bob", "shake", "grain", "chromatic", "distortion", "vignette", "dof", "exposure_adapt"]: Settings.set_value(StringName("camera/" + k), 0.0)
	Settings.set_value(&"graphics/brightness", 1.0); Settings.set_value(&"graphics/gamma", 1.0)
static func mean(im: Image) -> float:
	var s := im.duplicate() as Image; s.resize(64, 36, Image.INTERPOLATE_BILINEAR); var t := 0.0
	for y in 36: for x in 64: t += s.get_pixel(x, y).get_luminance()
	return t / 2304.0
func sheet(names: Array, file: String, cols := 2, w := 960) -> void:
	var h := w * 9 / 16; var rows := ceili(names.size() / float(cols)); var out := Image.create(w * cols, h * rows, false, Image.FORMAT_RGB8)
	for i in names.size():
		var im := Image.load_from_file(ProjectSettings.globalize_path(OUT + names[i] + ".jpg")); im.resize(w, h, Image.INTERPOLATE_LANCZOS); out.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT + names[i] + ".jpg"))
	out.save_jpg(OUT + file + ".jpg", 0.9)
func _effects() -> void:
	zero(); var base := await shot("e_base", 40); var names := ["e_base"]; print("INFO pass hidden with everything at 0: ", not p.fx._rect.visible, ", mean ", mean(base))
	for k: Array in [["camera/distortion", 1.0], ["camera/chromatic", 1.0], ["camera/vignette", 1.0], ["camera/grain", 1.0], ["camera/dof", 1.0], ["graphics/brightness", 1.4], ["graphics/gamma", 1.4]]:
		zero(); Settings.set_value(StringName(k[0]), k[1]); var n: String = "e_" + k[0].get_slice("/", 1); names.append(n); var im := await shot(n, 40); print("INFO %s=%.1f mean %.4f" % [k[0], k[1], mean(im)])
	sheet(names, "effects")
	zero(); Settings.set_value(&"camera/chromatic", 1.0); Settings.set_value(&"camera/grain", 0.35); await shot("crop_grain_chroma", 30)
func _focus() -> void:
	zero(); for l: Node in map.get_node("Lights").get_children(): (l as Light3D).visible = true
	map.environment.ambient_light_energy = 0.12; place(Vector3(-9.6, 0, -4.6), -0.35); p.set_look(-0.35, -0.42); await shot("d_off", 50); Settings.set_value(&"camera/dof", 1.0); await shot("d_full", 60); Settings.set_value(&"camera/dof", 0.35); await shot("d_cinematic", 40)
	d.cmd.aim = true; Settings.set_value(&"camera/dof", 1.0); p.set_look(-0.6, -0.05); await shot("d_aim", 70); d.still(); sheet(["d_off", "d_full", "d_cinematic", "d_aim"], "focus")
func _blur() -> void:
	zero(); Settings.set_value(&"camera/motion_blur", 1.0)
	d.cmd.look = Vector2(0.05, 0); await shot("blur_full", 14); Settings.set_value(&"camera/motion_blur", 0.3); d.cmd.look = Vector2(-0.05, 0); await shot("blur_cinematic", 14); d.still()
func _profiles() -> void:
	var names := []
	for q: String in ["tactical", "cinematic", "bodycam"]:
		Settings.set_value(&"camera/profile", q); place(Vector3(-11.5, 0, -2.2), -PI * 0.25); await shot("p_" + q, 80); names.append("p_" + q)
	d.cmd.look = Vector2(0.02, 0); await shot("p_turn", 12); names.append("p_turn"); d.still(); sheet(names, "profiles"); Settings.set_value(&"camera/profile", "tactical")
func _light() -> void:
	zero(); for l: Node in map.get_node("Lights").get_children(): (l as Light3D).visible = false
	map.environment.ambient_light_energy = 0.015; var names := ["l_dark", "l_far", "l_wall", "l_box"]
	await shot("l_dark", 30); d.press("flashlight"); await shot("l_far", 40); print("INFO exposure with torch %.2f" % p.exposure())
	place(Vector3(-11.6, 0, -5.0), PI * 0.5); p.set_look(PI * 0.35, 0.0); await shot("l_wall", 40); place(Vector3(-9, 0, -3.6)); p.set_look(0.12, -0.25); await shot("l_box", 40); sheet(names, "flashlight")
func _exposure() -> void:
	# From a lit room into a dark one and back: what the picture's mean does over time.
	for q: String in ["tactical", "bodycam"]:
		Settings.set_value(&"camera/profile", q); var bright := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-12, 0, 0)); var out := PackedStringArray(); p.teleport(bright); await seconds(3)
		var lit := mean(await shot("x_lit", 1)); for l: Node in map.get_node("Lights").get_children(): (l as Light3D).light_energy = 0.12
		for i in 6: await seconds(0.5); out.append("%.3f" % mean(await shot("x", 1)))
		print("INFO %s lit %.3f, lamps to 7%%: %s" % [q, lit, " ".join(out)]); out.clear()
		await shot("exposure_dark_" + q, 1); for l: Node in map.get_node("Lights").get_children(): (l as Light3D).light_energy = 1.6
		for i in 6: await shot("x", 1); out.append("%.3f" % mean(await shot("x", 1))); await seconds(0.25)
		print("INFO %s lamps back: %s" % [q, " ".join(out)])
	Settings.set_value(&"camera/profile", "tactical")
func _flash() -> void:
	zero()
	for soft: bool in [false, true]:
		Settings.set_value(&"access/reduced_flash", soft); var names := []; place(Vector3(-11.5, 0, -2.2), -PI * 0.25); await seconds(0.4); Events.flash_detonated.emit(p.camera.global_position - p.camera.global_basis.z * 4.5 + Vector3.DOWN * 0.4, 9.0, self); var t := 0.0
		for s: float in [0.05, 1.5, 2.6, 4.0, 5.5, 8.0]: await seconds(s - t); t = s; var n := "f%d" % names.size(); names.append(n); print("INFO flash soft=%s t=%.2f mean %.3f" % [soft, s, mean(await shot(n, 1))])
		await seconds(3.0); print("INFO after 11 s pass hidden: ", not p.fx._rect.visible); sheet(names, "flash_soft" if soft else "flash", 3, 640)
	Settings.set_value(&"access/reduced_flash", false)
func _hurt() -> void:
	zero(); var names := []
	var i := DamageInfo.new(); i.amount = 72.0; i.direction = Vector3(1, 0, 0.4).normalized(); i.source = self; p.take_damage(i); await seconds(1.5); await shot("h0", 1); names.append("h0")
	i = DamageInfo.new(); i.amount = 60.0; i.direction = p.camera.global_basis.z; i.source = self; p.take_damage(i)
	for k in 5: await seconds([0.3, 0.25, 0.3, 0.6, 2.0][k]); var n := "h%d" % (k + 1); await shot(n, 1); names.append(n)
	print("INFO died: %s, eye above floor %.2f, roll %.0f" % [not p.alive, p.camera.global_position.y, rad_to_deg(p.camera.global_rotation.z)]); sheet(names, "hurt_death", 3, 640)
## Profiles and settings in a finished map: --map=residence --part=rooms [--marks=a,b]
func _rooms() -> void:
	var marks := String(QA.args.get("marks", "")).split(",", false); print("INFO marks ", map.camera_marks.map(func(m: Marker3D) -> String: return "%s%s" % [m.name, m.global_position.snapped(Vector3.ONE * 0.1)]))
	if marks.is_empty(): return
	for m in map.camera_marks:
		if not marks.is_empty() and not marks.has(String(m.name)): continue
		var names := []
		for q: String in ["off", "tactical", "cinematic", "bodycam"]:
			if q == "off": Settings.set_value(&"camera/profile", "tactical"); zero()
			else: Settings.set_value(&"camera/profile", "tactical" if q != "tactical" else "cinematic"); Settings.set_value(&"camera/profile", q)
			var feet := m.global_position - Vector3.UP * 1.66; p.teleport(Transform3D(Basis(Vector3.UP, m.global_rotation.y), feet)); await seconds(2.0); var n := "r_" + q; print("INFO %s %s mean %.3f" % [m.name, q, mean(await shot(n, 1))]); names.append(n)
		sheet(names, "room_%s_%s" % [map.map_id, m.name], 2, 960)
## The three profiles in the middle of a turn, and a vault: --map=residence --part=turns
func _turns() -> void:
	var m := map.camera_mark(QA.args.get("marks", "living")); var names := []
	for q: String in ["tactical", "cinematic", "bodycam"]:
		Settings.set_value(&"camera/profile", "bodycam" if q != "bodycam" else "tactical"); Settings.set_value(&"camera/profile", q); p.teleport(Transform3D(Basis(Vector3.UP, m.global_rotation.y - 0.9), m.global_position - Vector3.UP * 1.66)); await seconds(1.5)
		var t := 0.0
		while t < 0.33: d.cmd.look = Vector2(-3.2, 0.0) * get_process_delta_time(); await get_tree().process_frame; t += get_process_delta_time()
		await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_jpg(OUT + "t_" + q + ".jpg", 0.92); names.append("t_" + q); print("INFO %s turning %.1f rad/s, picture behind aim by %.1f deg" % [q, p.rig.angular_velocity.length(), rad_to_deg(p.aim_direction().angle_to(-p.camera.global_basis.z))]); d.still()
	sheet(names, "turns", 2, 960); Settings.set_value(&"camera/profile", "tactical")
func _jump() -> void:
	place(Vector3(-9, 0, -4.95)); var names := []; Settings.set_value(&"camera/profile", "tactical"); await seconds(1.5); d.press("vault"); await ticks(6)
	for i in 6: names.append("v%d" % i); await shot("v%d" % i, 1); await seconds(0.11)
	sheet(names, "vault", 3, 640); print("INFO vault ended at ", p.global_position)
## GPU cost of the image pass, measured in alternation so that other load cancels out.
func _cost() -> void:
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true); var sets := ["zero", "tactical", "cinematic", "bodycam"]; var sum := {}; var cpu := {}; d.cmd.look = Vector2(0.004, 0)
	for round_ in 14:
		for q: String in sets:
			if q == "zero": zero()
			else: Settings.set_value(&"camera/profile", "bodycam" if q != "bodycam" else "tactical"); Settings.set_value(&"camera/profile", q); Settings.set_value(&"camera/dof", 0.0); Settings.set_value(&"camera/exposure_adapt", 0.0)
			for i in 8: await get_tree().process_frame
			for i in 40: await get_tree().process_frame; sum.get_or_add(q, []).append(RenderingServer.viewport_get_measured_render_time_gpu(vp)); var t0 := Time.get_ticks_usec(); p.rig.update(0.0); p.fx.update(0.0); cpu.get_or_add(q, []).append(Time.get_ticks_usec() - t0)
	for q: String in sets: sum[q].sort(); cpu[q].sort(); print("INFO cost %s: gpu fastest tenth %.2f ms, median %.2f ms, rig and fx script %.0f us, output %s" % [q, sum[q][56], sum[q][280], cpu[q][280], get_viewport().get_texture().get_size()])
func _menu() -> void:
	# The image pass on a camera that is not the player's, as the menu stage would use it.
	var c := Camera3D.new(); add_child(c); c.global_transform = map.camera_marks[0].global_transform; c.make_current(); var f := (load("res://player/camera_fx.tscn") as PackedScene).instantiate() as CameraFx; add_child(f); f.bind(c); p.fx.queue_free(); p.set_process(false)
	zero(); var a := mean(await shot("m0", 30)); Settings.set_value(&"graphics/brightness", 1.4); var b := mean(await shot("m1", 10)); Settings.set_value(&"graphics/brightness", 1.0); Settings.set_value(&"camera/vignette", 1.0); var e := mean(await shot("m2", 10)); print("INFO standalone pass: plain %.3f, brightness 1.4 %.3f, vignette %.3f, own attributes kept %s" % [a, b, e, c.attributes == null])
	for n: String in ["m0", "m1", "m2"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT + n + ".jpg"))
