extends Node
## The weapon under the three camera profiles and with reduced motion, with the real player at real frame timing.
## tools/gd tool -w res://qa/tools/weapons_profiles.gd --weapon=halden6 [--map=training] [--cell=640]   rows: tactical, cinematic, bodycam, tactical with reduced motion
const OUT := "res://../docs/qa/tmp/weapons/"
class Hand extends RefCounted:
	var c := PlayerCommand.new()
	func poll(_d: float) -> PlayerCommand:
		var o := PlayerCommand.new(); for k: String in ["move", "look", "sprint", "crouch", "lean", "aim", "fire_held", "fire_pressed"]: o.set(k, c.get(k))
		c.fire_pressed = false; o.look = c.look * _d; return o          # look is a rate here, rad/s
var hand := Hand.new()
var p: Player
var cells: Array[Image] = []
var cell := Vector2i(640, 360)
func run() -> void:
	(load("res://qa/tools/weapons_lib.gd") as GDScript).call(&"in_front", get_window())
	var cw := str(QA.args.get("cell", "640")).to_int(); cell = Vector2i(cw, cw * 9 / 16); var mid: String = QA.args.get("map", "training"); var id: StringName = StringName(QA.args.get("weapon", "halden6"))
	var map: MapRoot = (load("res://maps/%s/%s.scn" % [mid, mid]) as PackedScene).instantiate(); add_child(map); Game.map = map; p = (load("res://player/player.tscn") as PackedScene).instantiate(); add_child(p); p.controller = hand
	var home := map.player_starts[0].global_transform if mid != "training" else Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-11.5, 0.02, 0.0)); var w := p.weapons; w.equip(Game.weapons[id], null, &"flash", Game.difficulties[&"regular"])
	for row: Array in [["tactical", false], ["cinematic", false], ["bodycam", false], ["tactical", true]]:
		Settings.set_value(&"camera/profile", row[0]); Settings.set_value(&"access/reduced_motion", row[1]); hand.c = PlayerCommand.new(); p.teleport(home); w.equip(Game.weapons[id], null, &"flash", Game.difficulties[&"regular"]); await _wait(1.6); await _shot()
		var lines := "PROFILE %s%s %s" % [row[0], " calm" if row[1] else "", id]
		hand.c.look = Vector2(4.0, 0.0); await _wait(0.16); await _shot(); await _wait(0.04); hand.c.look = Vector2.ZERO; var far := 0.0; var t := 0.0; var settle := 0.0
		while t < 1.0: await get_tree().process_frame; t += get_process_delta_time(); var off := _offset(); far = maxf(far, off); if off > 14.0: settle = t
		p.teleport(home); hand.c.move = Vector2(0, 1); await _wait(0.6); var box := Rect2(_muzzle(), Vector2.ZERO); t = 0.0
		while t < 1.0: await get_tree().process_frame; t += get_process_delta_time(); box = box.expand(_muzzle())
		await _shot(); hand.c.move = Vector2.ZERO; p.teleport(home); hand.c.aim = true; await _wait(0.8); await _shot(); var pitch := p.pitch; hand.c.fire_held = true; hand.c.fire_pressed = true; var high := 0.0; var wide := 0.0; t = 0.0
		while t < 0.45: await get_tree().process_frame; t += get_process_delta_time(); var s := _sight(); high = maxf(high, absf(s.y)); wide = maxf(wide, absf(s.x))
		await _shot(); hand.c.fire_held = false; await _wait(0.7)
		print(lines, "  flick: crosshair up to %.0f px from the middle, back after %d ms | walking: muzzle moves %.0f x %.0f px | 0.45 s of aimed fire: dot moves %.0f x %.0f px, view climbs %.2f deg" % [far, settle * 1000, box.size.x, box.size.y, wide, high, rad_to_deg(p.pitch - pitch)])
	Settings.set_value(&"camera/profile", "tactical"); Settings.set_value(&"access/reduced_motion", false)
	var sheet := Image.create(5 * cell.x, 4 * cell.y, false, Image.FORMAT_RGB8)
	for i in cells.size(): sheet.blit_rect(cells[i], Rect2i(Vector2i.ZERO, cell), Vector2i(i % 5 * cell.x, i / 5 * cell.y))
	sheet.save_png(OUT + "profiles_%s.png" % id); print("SHEET profiles ", id)
func _muzzle() -> Vector2: var v := p.weapons.slots[0].view; return p.camera.unproject_position(v.root.global_transform * v.muzzle.origin)
func _offset() -> float: return p.aim_screen_position().distance_to(get_viewport().get_visible_rect().size * 0.5)
func _sight() -> Vector2: var v := p.weapons.slots[0].view; var x := v.root.global_transform * v.sight; return p.camera.unproject_position(x.origin - x.basis.z * 20.0) - p.camera.unproject_position(p.camera.global_position + p.aim_direction() * 20.0)
func _wait(s: float) -> void:
	var t := 0.0
	while t < s: await get_tree().process_frame; t += get_process_delta_time()
func _shot() -> void:
	await RenderingServer.frame_post_draw; var i := get_viewport().get_texture().get_image(); i.convert(Image.FORMAT_RGB8); i.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS); cells.append(i)
