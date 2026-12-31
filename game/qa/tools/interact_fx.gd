extends Node3D
## Impacts on every surface inside the training map: during the hit and afterwards.  tools/gd tool -w res://qa/tools/interact_fx.gd [--part=impacts|flash|glass]
const OUT := "res://../docs/qa/tmp/interact/"
var cam := Camera3D.new()
var light := SpotLight3D.new()
func run() -> void:
	var map: MapRoot = (load("res://maps/training/training.scn") as PackedScene).instantiate(); add_child(map); Game.map = map
	add_child(cam); cam.fov = 40; cam.current = true; light.spot_range = 9; light.spot_angle = 40; light.light_energy = 5; light.shadow_enabled = true; light.light_size = 0.05; add_child(light)
	for i in 20: await get_tree().process_frame
	match String(QA.args.get("part", "impacts")):
		"impacts": await impacts()
		"flash": await flashes()
		"glass": await glass()
		"detail": await detail()
		"all": await flashes(); await impacts()
func shot(n: String, region := Rect2i()) -> Image:
	await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
	if region.size.x > 0: im = im.get_region(region)
	if n != "": im.save_png(OUT + n + ".png")
	return im
func panel(at: Vector3, size: Vector3, surf: StringName, layer := Layers.WORLD) -> StaticBody3D:
	var cols := {&"concrete": Color(0.40, 0.395, 0.38), &"stone": Color(0.30, 0.30, 0.31), &"plaster": Color(0.70, 0.68, 0.63), &"wood": Color(0.30, 0.19, 0.12), &"metal": Color(0.20, 0.23, 0.24), &"glass": Color(0.10, 0.13, 0.13), &"tile": Color(0.75, 0.76, 0.74), &"vinyl": Color(0.35, 0.40, 0.38), &"plastic": Color(0.12, 0.12, 0.13), &"carpet": Color(0.16, 0.15, 0.17), &"fabric": Color(0.30, 0.34, 0.30), &"paper": Color(0.66, 0.62, 0.52), &"soil": Color(0.10, 0.08, 0.06), &"wet": Color(0.09, 0.10, 0.11)}
	var m := StandardMaterial3D.new(); m.albedo_color = cols[surf]; m.roughness = {&"tile": 0.18, &"glass": 0.08, &"metal": 0.42, &"wet": 0.1, &"plastic": 0.35}.get(surf, 0.85)
	var b := StaticBody3D.new(); b.collision_layer = layer; b.collision_mask = 0; b.set_meta(&"surface", surf); b.position = at; var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = size; cs.shape = bs; b.add_child(cs); var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; mi.mesh = bm; mi.material_override = m; b.add_child(mi); add_child(b); return b
func impacts() -> void:
	light.visible = true; cam.fov = 40; Fx.clear()
	var list: Array[StringName] = [&"concrete", &"stone", &"plaster", &"wood", &"metal", &"glass", &"tile", &"vinyl", &"plastic", &"carpet", &"fabric", &"paper", &"soil", &"wet"]; var burst: Array[Image] = []; var after: Array[Image] = []; var close: Array[Image] = []
	for i in list.size():
		var c := Vector3(-11.5 + (i % 7) * 1.1, 1.45, -8.75 if i < 7 else -3.2); panel(c, Vector3(1.05, 1.1, 0.06), list[i])
	for i in 10: await get_tree().process_frame
	for i in list.size():
		var c := Vector3(-11.5 + (i % 7) * 1.1, 1.45, -8.72 if i < 7 else -3.17); cam.global_position = c + Vector3(0.45, 0.10, 1.25); cam.look_at(c); light.global_position = c + Vector3(-0.9, 0.9, 1.3); light.look_at(c)
		for k in 12: await get_tree().process_frame
		var col := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3(0, 0, 0.5), c - Vector3(0, 0, 0.3), Layers.WORLD)); var body: Node3D = col.get("collider")
		for o: Vector2 in [Vector2(0, 0), Vector2(0.21, 0.13), Vector2(-0.24, 0.12), Vector2(0.13, -0.2), Vector2(-0.12, -0.17)]:
			Fx.impact(Vector3(c.x + o.x, c.y + o.y, c.z), Vector3(0, 0, 1), list[i], body, 1.0)
			if o == Vector2(-0.24, 0.12): for k in 3: await get_tree().process_frame
		for k in 4: await get_tree().process_frame
		burst.append((await shot("")).get_region(Rect2i(420, 0, 1080, 1080)))
		await get_tree().create_timer(1.6).timeout
		after.append((await shot("")).get_region(Rect2i(420, 0, 1080, 1080)))
		cam.global_position = c + Vector3(0.10, 0.03, 0.30); cam.look_at(c); for k in 8: await get_tree().process_frame
		close.append((await shot("")).get_region(Rect2i(420, 0, 1080, 1080)))
	sheet(burst, "impacts_burst"); sheet(after, "impacts_after"); sheet(close, "impacts_close"); print("STATS ", Fx.stats())
func sheet(a: Array[Image], n: String) -> void:
	var s := 380; var o := Image.create(s * 7, s * 2, false, Image.FORMAT_RGB8)
	for i in a.size(): var im := a[i].duplicate() as Image; im.resize(s, s, Image.INTERPOLATE_LANCZOS); o.blit_rect(im, Rect2i(0, 0, s, s), Vector2i(i % 7 * s, i / 7 * s))
	o.save_png(OUT + n + ".png")
func flashes() -> void:
	var fr: Array[Image] = []; cam.fov = 60; cam.global_position = Vector3(-10, 1.6, -4); cam.look_at(Vector3(-6, 1.4, -6)); light.visible = false
	for i in 20: await get_tree().process_frame
	for i in 7:      # seen from the side and from behind
		var m := Transform3D(Basis(Vector3.UP, -0.9), Vector3(-8.2, 1.45, -5.0)) if i < 4 else cam.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.10, -0.10, -0.75)); Fx.muzzle(m, i == 6, i >= 4); await get_tree().process_frame; fr.append((await shot("")).get_region(Rect2i(420, 0, 1080, 1080))); await get_tree().create_timer(0.35).timeout
	for i in 6: Fx.muzzle(Transform3D(Basis(Vector3.UP, -0.9), Vector3(-8.2, 1.45, -5.0)), false, false); await get_tree().create_timer(0.09).timeout
	await get_tree().create_timer(0.7).timeout; fr.append((await shot("")).get_region(Rect2i(420, 0, 1080, 1080)))
	Fx.tracer(Vector3(-11, 1.3, -3), Vector3(-5, 1.5, -8.5)); await get_tree().process_frame; fr.append((await shot("")).get_region(Rect2i(420, 0, 1080, 1080)))
	Fx.blood(Vector3(-8, 1.3, -8.3), Vector3(0.1, 0, -1)); for k in 4: await get_tree().process_frame
	cam.global_position = Vector3(-7.4, 1.5, -6.9); cam.look_at(Vector3(-8, 1.25, -8.9)); for k in 2: await get_tree().process_frame
	fr.append((await shot("")).get_region(Rect2i(420, 0, 1080, 1080))); await get_tree().create_timer(1.0).timeout; fr.append((await shot("")).get_region(Rect2i(420, 0, 1080, 1080)))
	for i in 14: Fx.casing(Transform3D(Basis(Vector3.UP, 0.3), Vector3(-8, 1.4, -7.4)), Vector3(randf_range(0.6, 1.4), 1.5, -0.4), [&"rifle", &"pistol", &"shell"][i % 3]); await get_tree().create_timer(0.05).timeout
	await get_tree().create_timer(2.6).timeout; var p := Vector3.ZERO; var n := 0
	for c in Fx.casings._all: if c.node.visible: p += c.at; n += 1
	p /= maxi(n, 1); cam.fov = 35; cam.global_position = p + Vector3(0.35, 0.55, 0.65); cam.look_at(p); light.visible = true; light.global_position = p + Vector3(-0.8, 1.6, 0.5); light.look_at(p); for k in 12: await get_tree().process_frame
	fr.append((await shot("")).get_region(Rect2i(420, 0, 1080, 1080))); cam.fov = 60; cam.global_position = Vector3(-11, 1.6, -3); cam.look_at(Vector3(-8, 0.8, -7)); light.visible = false; for k in 5: await get_tree().process_frame
	Fx.dust(Vector3(-8, 2.85, -7), 3.0); await get_tree().create_timer(0.55).timeout; fr.append((await shot("")).get_region(Rect2i(420, 0, 1080, 1080)))
	Fx.flash_burst(Vector3(-8, 0.1, -7)); for k in 3: await get_tree().process_frame
	fr.append((await shot("")).get_region(Rect2i(420, 0, 1080, 1080))); await get_tree().create_timer(0.8).timeout; fr.append((await shot("")).get_region(Rect2i(420, 0, 1080, 1080))); print("CASINGS ", n)
	while fr.size() < 14: fr.append(fr[0])
	sheet(fr.slice(0, 14), "flash_sheet"); if fr.size() > 14: fr[14].save_png(OUT + "flash_after.png")
func glass() -> void:
	var g: BreakableGlass = (load("res://interact/breakable_glass.tscn") as PackedScene).instantiate(); g.size = Vector2(1.8, 2.2); g.position = Vector3(-8.5, 1.12, -5.2); add_child(g); var frame := StandardMaterial3D.new(); frame.albedo_color = Color(0.05, 0.05, 0.05); frame.metallic = 0.8; frame.roughness = 0.4
	for f: Array in [[Vector3(-0.92, 0, 0), Vector3(0.04, 2.28, 0.06)], [Vector3(0.92, 0, 0), Vector3(0.04, 2.28, 0.06)], [Vector3(0, 1.12, 0), Vector3(1.88, 0.04, 0.06)], [Vector3(0, -1.11, 0), Vector3(1.88, 0.02, 0.06)]]: var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = f[1]; m.mesh = b; m.material_override = frame; m.position = g.position + f[0]; add_child(m)
	cam.fov = 55; cam.global_position = Vector3(-7.4, 1.55, -2.5); cam.look_at(Vector3(-8.5, 1.05, -5.2)); light.global_position = Vector3(-10.5, 2.4, -3.0); light.look_at(Vector3(-8.5, 0.8, -5.2)); var fr: Array[Image] = []
	for k in 20: await get_tree().process_frame
	fr.append(await shot("")); g.shatter(Vector3(-8.25, 1.5, -5.2), Vector3(0, 0, -1), null, 1.0); Fx.impact(Vector3(-8.25, 1.5, -5.2), Vector3(0, 0, 1), &"glass", g.body); for k in 3: await get_tree().process_frame
	fr.append(await shot("")); await get_tree().create_timer(0.6).timeout
	g.shatter(Vector3(-8.7, 1.25, -5.2), Vector3(0.1, 0, -1).normalized(), null, 1.0)
	for t: float in [0.05, 0.12, 0.25, 0.5]: await get_tree().create_timer(t).timeout; fr.append(await shot(""))
	await get_tree().create_timer(1.5).timeout; fr.append(await shot("")); cam.global_position = Vector3(-7.6, 0.9, -4.0); cam.look_at(Vector3(-8.5, 0.0, -6.0)); for k in 10: await get_tree().process_frame
	fr.append(await shot("")); var o := Image.create(960 * 2, 540 * 4, false, Image.FORMAT_RGB8)
	for i in 8: fr[i].resize(960, 540, Image.INTERPOLATE_LANCZOS); o.blit_rect(fr[i], Rect2i(0, 0, 960, 540), Vector2i(i % 2 * 960, i / 2 * 540))
	o.save_png(OUT + "glass_break.png")
func detail() -> void:      # tracer in three consecutive frames, ceiling dust, first-person flash, flash device with and without reduced flash
	light.visible = false; cam.fov = 60; cam.global_position = Vector3(-12, 1.6, 0.2); cam.look_at(Vector3(0, 1.4, 0)); var fr: Array[Image] = []; var cut := func() -> void: fr.append((await shot("")))
	for i in 20: await get_tree().process_frame
	for i in 3:
		Fx.tracer(Vector3(-11.6, 1.45, 0.35), Vector3(10, 1.3, -0.4)); for k in i: await get_tree().process_frame
		await cut.call(); fr[-1].get_region(Rect2i(480, 270, 960, 540)).save_png(OUT + "tracer_%d.png" % i); await get_tree().create_timer(0.3).timeout
	Fx.muzzle(cam.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.11, -0.10, -0.72)), false, true); await cut.call(); await get_tree().create_timer(0.5).timeout; await cut.call()
	Fx.dust(Vector3(-9, 2.85, 0), 3.0); await get_tree().create_timer(0.35).timeout; await cut.call(); await get_tree().create_timer(0.7).timeout; await cut.call()
	Fx.flash_burst(Vector3(-7, 0.05, 0)); for k in 2: await get_tree().process_frame
	await cut.call(); await get_tree().create_timer(0.25).timeout; await cut.call(); await get_tree().create_timer(1.5).timeout; await cut.call(); await get_tree().create_timer(4.0).timeout; Settings.set_value(&"access/reduced_flash", true); Fx.flash_burst(Vector3(-7, 0.05, 0)); await get_tree().create_timer(0.35).timeout; await cut.call(); Settings.set_value(&"access/reduced_flash", false)
	await get_tree().create_timer(3.0).timeout; await cut.call(); var o := Image.create(960 * 3, 540 * 4, false, Image.FORMAT_RGB8)
	for i in fr.size(): fr[i].resize(960, 540, Image.INTERPOLATE_LANCZOS); o.blit_rect(fr[i], Rect2i(0, 0, 960, 540), Vector2i(i % 3 * 960, i / 3 * 540))
	o.save_png(OUT + "fx_detail.png")
