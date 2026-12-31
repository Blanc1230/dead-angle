extends Node
## The real player with a weapon in hand at the camera marks of a real map: how metal, polymer and gloves take baked light and probes.
## tools/gd tool -w res://qa/tools/weapons_rooms.gd --map=residence --weapon=halden6[,kitec] [--marks=a,b] [--states=hip,aim,torch,fire] [--cell=640] [--full] [--list]
const OUT := "res://../docs/qa/tmp/weapons/"
class Hand extends RefCounted:
	var c := PlayerCommand.new()
	func poll(_d: float) -> PlayerCommand:
		var o := PlayerCommand.new(); for k: String in ["aim", "fire_held", "fire_pressed", "flashlight", "reload"]: o.set(k, c.get(k))
		c.fire_pressed = false; c.flashlight = false; c.reload = false; return o
var hand := Hand.new()
var cells: Array[Image] = []
var cell := Vector2i(640, 360)
func run() -> void:
	(load("res://qa/tools/weapons_lib.gd") as GDScript).call(&"in_front", get_window())
	var w := str(QA.args.get("cell", "640")).to_int(); cell = Vector2i(w, w * 9 / 16); var id: String = QA.args.get("map", "residence")
	var map: MapRoot = (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate(); add_child(map); Game.map = map; await get_tree().physics_frame
	if QA.args.has("list"): for m in map.camera_marks: print("MARK ", m.name, " ", m.global_position.snapped(Vector3.ONE * 0.1), " light %.2f" % map.light_level(m.global_position))
	if QA.args.has("list"): return
	var p: Player = (load("res://player/player.tscn") as PackedScene).instantiate(); add_child(p); p.controller = hand
	var carried: PackedStringArray = str(QA.args.get("weapon", "halden6")).split(","); var weapon := StringName(carried[0]); p.weapons.equip(Game.weapons[weapon], null, &"flash", Game.difficulties[&"regular"]); p.weapons.fill_scale = str(QA.args.get("fill", "1")).to_float(); var only: PackedStringArray = str(QA.args.get("marks", "")).split(",", false); var states: PackedStringArray = str(QA.args.get("states", "hip,aim")).split(",")
	for m in map.camera_marks:
		if not only.is_empty() and not only.has(String(m.name)): continue
		var q := PhysicsRayQueryParameters3D.create(m.global_position, m.global_position + Vector3.DOWN * 12.0, Layers.SOLID); var h := p.get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty(): continue
		p.teleport(Transform3D(Basis(), h.position + Vector3.UP * 0.02)); var f := -m.global_basis.z; p.set_look(atan2(-f.x, -f.z), 0.0)
		if QA.args.has("lights"):      # what shines on the hands here: live lamps near them, and one picture without any
			var near: Array = map.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return l.visible and l.light_energy > 0.0 and l.global_position.distance_to(p.camera.global_position) < 6.0)
			for l: Light3D in near: print("LIGHT %s %s energy %.2f range %.1f at %s, %.2f m, mode %d" % [l.get_path(), l.get_class(), l.light_energy, l.get(&"spot_range") if l is SpotLight3D else l.get(&"omni_range"), l.global_position.snapped(Vector3.ONE * 0.01), l.global_position.distance_to(p.camera.global_position), l.light_bake_mode])
			await _wait(0.8); await _keep(); for l: Light3D in near: l.visible = false
			await _wait(0.4); await _keep(); for l: Light3D in near: l.visible = true
		for id_in_hand in carried:
			if carried.size() > 1: weapon = StringName(id_in_hand); hand.c.aim = false; p.weapons.equip(Game.weapons[weapon], null, &"flash", Game.difficulties[&"regular"]); await _wait(0.9)
			for s in states:
				hand.c.aim = s in ["aim", "torch", "fire"]
				if s == "torch": hand.c.flashlight = true
				await _wait(1.1)
				if s == "fire":
					hand.c.fire_pressed = true; var n: int = p.weapons.slots[0].fired; var guard := 0
					while p.weapons.slots[0].fired == n and guard < 60: await get_tree().process_frame; guard += 1
					for i in str(QA.args.get("after", "1")).to_int(): await get_tree().process_frame
				await RenderingServer.frame_post_draw; var img := get_viewport().get_texture().get_image(); img.convert(Image.FORMAT_RGB8)
				if QA.args.has("full"): img.save_png(ProjectSettings.globalize_path(OUT) + "room_%s_%s_%s.png" % [weapon, m.name, s])
				img.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS); cells.append(img)
				if s == "torch": hand.c.flashlight = true
		print("ROOM ", m.name, " light %.2f" % map.light_level(p.camera.global_position), " fill %.3f" % p.weapons._fill.light_energy)
	var cols := str(QA.args.get("cols", "4")).to_int(); var rows := ceili(float(cells.size()) / cols); var sheet := Image.create(cols * cell.x, rows * cell.y, false, Image.FORMAT_RGB8)
	for i in cells.size(): sheet.blit_rect(cells[i], Rect2i(Vector2i.ZERO, cell), Vector2i(i % cols * cell.x, i / cols * cell.y))
	sheet.save_png(OUT + "rooms_%s_%s%s.png" % [id, weapon if carried.size() == 1 else &"all", QA.args.get("tag", "")]); print("SHEET rooms ", cells.size())
func _keep() -> void: await RenderingServer.frame_post_draw; var i := get_viewport().get_texture().get_image(); i.convert(Image.FORMAT_RGB8); i.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS); cells.append(i)
func _wait(s: float) -> void:
	var t := 0.0
	while t < s: await get_tree().process_frame; t += get_process_delta_time()
