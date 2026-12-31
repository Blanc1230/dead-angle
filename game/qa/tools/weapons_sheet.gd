extends Node
## Contact sheets from the player's eye. --set=poses,recoil,reload,empty,wall,utility,sprint,walk,aimpath [--weapon=id,id] [--cell=640] [--stand_in]
const Host := preload("res://qa/tools/weapons_host.gd")
const OUT := "res://../docs/qa/tmp/weapon_rig/"
var host: Host
var cells: Array[Image] = []
var names: PackedStringArray = []
var cell := Vector2i(640, 360)
var map: MapRoot
func run() -> void:
	(load("res://qa/tools/weapons_lib.gd") as GDScript).call(&"in_front", get_window())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)); var w: int = str(QA.args.get("cell", "640")).to_int(); cell = Vector2i(w, w * 9 / 16)
	var vp := get_viewport(); vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = 1.0; vp.use_taa = false; vp.msaa_3d = Viewport.MSAA_4X; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	map = (load("res://maps/training/training.scn") as PackedScene).instantiate(); add_child(map); host = Host.new(); add_child(host); host.camera.current = true
	if QA.args.has("bright"):       # readable mechanisms in the dark: soft fill from beside the head
		map.environment.ambient_light_energy = 1.1; var f := OmniLight3D.new(); f.position = Vector3(-0.5, 0.45, 0.35); f.omni_range = 3.0; f.light_energy = 0.55; f.light_size = 0.3; host.camera.add_child(f)
	for i in 4: await get_tree().physics_frame
	for k: String in ["sl", "sr"]:       # trial shoulder and elbow: --sl=x,y,z,ease,pole x,pole z
		if QA.args.has(k): var a := host.weapons.arms.left if k == "sl" else host.weapons.arms.right; var q := str(QA.args[k]).split_floats(","); a.shoulder = Vector3(q[0], q[1], q[2]); a.ease = q[3]; a.hang = Vector3(q[4], -1.0, q[5]); a.pole = a.hang; host.weapons.arms.set_meta(&"trial", true)
	var list: PackedStringArray = str(QA.args.get("weapon", "tern9,halden6,kitec,orsk12,lode9")).split(",")
	for kind in str(QA.args.get("set", "poses")).split(","):
		for id in list:
			await call("_" + kind, StringName(id))
			if kind != "poses": _save("%s_%s" % [kind, id], str(QA.args.get("cols", "4")).to_int())
		if kind == "poses": _save("poses", str(QA.args.get("cols", "5")).to_int())
func _equip(id: StringName, util: StringName = &"flash") -> void:
	host.command = PlayerCommand.new(); host.walk = Vector3.ZERO; host.lean = 0.0; host.stance = &"stand"; host.place(Vector3(-11.0, 0, 0.0), -PI * 0.5); host.weapons.equip(Game.weapons[id], null, util, Game.difficulties[&"regular"]); host.weapons.seed_with(11)
	for i in 120: host.advance(1.0 / 60)
func _go(seconds: float, dt := 1.0 / 120) -> void:
	for i in roundi(seconds / dt): host.advance(dt)
func _shot(label: String) -> void:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image(); img.convert(Image.FORMAT_RGB8)
	if QA.args.has("full"): img.save_png(OUT + "full_%s_%s.png" % [host.weapons.current.id, label.replace(" ", "_")])
	img.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS); cells.append(img); names.append(label)
func _save(file: String, cols: int) -> void:
	var rows := ceili(float(cells.size()) / cols); var sheet := Image.create(cols * cell.x, rows * cell.y, false, Image.FORMAT_RGB8)
	for i in cells.size(): sheet.blit_rect(cells[i], Rect2i(Vector2i.ZERO, cell), Vector2i(i % cols * cell.x, i / cols * cell.y))
	sheet.save_png(OUT + file + ".png"); print("SHEET ", file, " ", cols, "x", rows, " ", ", ".join(names)); cells.clear(); names.clear()
func _poses(id: StringName) -> void:
	_equip(id); await _shot("hip"); host.command.aim = true; _go(1.6); await _shot("aim"); host.command.aim = false; _go(0.8)
	host.walk = Vector3(0, 0, -5.4); host.command.sprint = true; _go(0.55); await _shot("sprint"); host.walk = Vector3.ZERO; host.command.sprint = false; _go(0.6)
	host.stance = &"crouch"; host.camera.position.y = 1.1; _go(0.6); await _shot("crouch"); host.stance = &"stand"; host.camera.position.y = 1.66
	host.place(Vector3(-11.0, 0, 0.35), 0.0); host.place(Vector3(-11.0, 0, -0.62), 0.0); _go(0.7); await _shot("wall")
func _recoil(id: StringName) -> void:
	_equip(id); host.follow_kick = true; host.command.aim = QA.args.get("hip", "") == ""; _go(1.2); host.press_fire(); host.advance(0.0001); host.release_fire()
	for i in 9: await _shot("f%d" % i); _go(1.0 / 60, 1.0 / 240)
	_go(0.15); await _shot("+0.15"); _go(0.25); await _shot("+0.4"); _go(0.5); await _shot("+0.9")
func _sweep(id: StringName, empty: bool) -> void:
	_equip(id); var s := host.weapons.slots[host.weapons.active]; s.magazine = 0 if empty else 4
	if empty: s.chambered = false; host.weapons._open = not s.data.per_shell_reload; _go(0.2)
	if s.data.per_shell_reload: s.magazine = s.data.magazine - 2
	if empty and s.data.per_shell_reload: s.magazine = 0; s.spare = 2
	host.command.reload = true; host.advance(1.0 / 120); host.command.reload = false; var total := s.data.reload_empty_time if empty else s.data.reload_time
	if s.data.per_shell_reload: total = 0.5 + 1.2 + (0.8 if empty else 0.35)
	var n := str(QA.args.get("n", "16")).to_int(); var t0 := str(QA.args.get("from", "0")).to_float() * total; var t1 := str(QA.args.get("to", "1")).to_float() * total; _go(t0, 1.0 / 240)
	for i in n: await _shot("%.2f" % (t0 + (t1 - t0) * i / (n - 1))); _go((t1 - t0) / (n - 1), 1.0 / 240)
func _reload(id: StringName) -> void: await _sweep(id, false)
func _empty(id: StringName) -> void: await _sweep(id, true)
func _wall(id: StringName) -> void:
	_equip(id)
	for d: float in [1.6, 1.2, 0.9, 0.7, 0.55, 0.42, 0.33]: host.place(Vector3(-11.0, 0, -1.02 + d), 0.0); _go(0.8); await _shot("wall %.2f" % d)
	host.command.aim = true
	for d: float in [1.2, 0.9, 0.7, 0.5]: host.place(Vector3(-11.0, 0, -1.02 + d), 0.0); _go(0.9); await _shot("aim %.2f" % d)
	host.command.aim = false; host.place(Vector3(-11.0, 0, -0.5), 0.6); _go(0.8); await _shot("oblique")
func _utility(id: StringName) -> void:
	for u: StringName in [&"flash", &"decoy", &"dressing"]:
		if QA.args.has("util") and QA.args.util != u: continue
		_equip(id, u); host.health = 40.0; host.command.utility = true; host.advance(1.0 / 120); host.command.utility = false; var total: float = WeaponUtilities.DEFS[u].time
		for i in 12: await _shot("%s %.2f" % [u, total * i / 11.0]); _go(total / 11.0, 1.0 / 240)
func _sprint(id: StringName) -> void:
	_equip(id); host.walk = Vector3(0, 0, -5.4); host.command.sprint = true
	for i in 8: _go(0.1); await _shot("%.1f" % (0.1 * i + 0.1))
	host.press_fire()
	for i in 8: _go(0.05); await _shot("fire +%.2f" % (0.05 * i + 0.05))
func _walk(id: StringName) -> void:
	_equip(id); host.walk = Vector3(0, 0, -2.4); _go(1.0)
	for i in 8: _go(0.08); await _shot("walk %d" % i)
	host.walk = Vector3(2.0, 0, 0); _go(0.25)
	for i in 4: _go(0.05); await _shot("strafe")
	host.walk = Vector3.ZERO
	for i in 4: host.advance(1.0 / 60, Vector2(0.10, 0.0)); host.advance(1.0 / 60, Vector2(0.10, 0.0)); await _shot("turn")
func _aimpath(id: StringName) -> void:
	_equip(id); host.command.aim = true
	for i in 12: await _shot("%d" % i); _go(1.0 / 36.0, 1.0 / 240)
func _swap(id: StringName) -> void:
	_equip(id); host.weapons.equip(Game.weapons[id], Game.weapons[&"lode9"], &"flash", Game.difficulties[&"regular"]); _go(1.2); host.command.slot = 2; host.advance(1.0 / 240); host.command.slot = 0
	for i in 8: await _shot("to sidearm %d" % i); _go(0.105, 1.0 / 240)
	host.command.slot = 1; host.advance(1.0 / 240); host.command.slot = 0
	for i in 8: await _shot("back %d" % i); _go(0.13, 1.0 / 240)
func _hipaim(id: StringName) -> void:
	_equip(id); await _shot("hip"); host.command.aim = true; _go(1.6); await _shot("aim"); host.command.aim = false
## The empty magazine on the floor, seen by the player who let it fall.
func _dropped(id: StringName) -> void:
	_equip(id); var s := host.weapons.slots[host.weapons.active]; s.magazine = 0; s.chambered = false; host.weapons._open = true; host.place(Vector3(-11.0, 0, 0.0), -PI * 0.5, -0.95); host.command.reload = true; host.advance(1.0 / 120); host.command.reload = false
	for i in 4:
		for k in 24: host.advance(1.0 / 60); await get_tree().physics_frame; await get_tree().physics_frame
		await _shot("%.1f s" % (0.4 * (i + 1)))
	_go(2.5); var m := host.weapons.debris._pieces.filter(func(p: Node3D) -> bool: return p.visible); if m.is_empty(): return
	host.weapons.visible = false; var at: Vector3 = (m[-1] as Node3D).global_position; host.camera.look_at_from_position(at + Vector3(-0.22, 0.30, 0.16), at); await _shot("close"); host.weapons.visible = true
## Hands needed elsewhere, and the look at a full magazine.
func _vault(id: StringName) -> void:
	_equip(id)
	for i in 6: host.vaulting = i < 4; _go(0.09); await _shot("vault %d" % i)
	_go(0.6); host.command.reload = true; host.advance(1.0 / 120); host.command.reload = false; _go(0.10); await _shot("check"); _go(0.25); await _shot("check +0.25")
