extends Node3D
## Behaviour checks of doors, glass, switches, props, curtains and supplies.  tools/gd tool res://qa/tools/interact_logic.gd [--part=doors|rest]
class Person extends CharacterBody3D:
	var command := PlayerCommand.new(); var stance: StringName = &"stand"; var health := 40.0; var max_health := 100.0; var walk := Vector3.ZERO
	func _init() -> void:
		collision_layer = Layers.PLAYER; collision_mask = Layers.SOLID; var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.30; s.height = 1.8; c.shape = s; c.position.y = 0.92; add_child(c)
	func _physics_process(_d: float) -> void:
		velocity = walk; command.move = Vector2(walk.x, -walk.z).limit_length(1.0); move_and_slide()
var bad := 0
var done := 0
var heard: Array = []
var changes: Array = []
func check(ok: bool, what: String) -> void:
	done += 1
	if not ok: bad += 1; print("FAIL ", what)
	elif QA.args.has("verbose"): print("ok   ", what)
func ticks(n: int) -> void: for i in n: await get_tree().physics_frame
func ray(a: Vector3, b: Vector3, mask: int) -> Dictionary: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, mask))
func door(style: String, x: float, setup := {}) -> Door:
	var d: Door = (load("res://interact/door.tscn") as PackedScene).instantiate(); d.style = style; d.position.x = x
	if style == "hospital_double": d.leaf_width = 1.6
	for k: String in setup: d.set(k, setup[k])
	add_child(d); return d
func run() -> void:
	Events.noise.connect(func(p: Vector3, l: float, k: StringName, _s: Node) -> void: heard.append([k, l, p])); Events.door_changed.connect(func(d: Node, o: bool, _b: Node) -> void: changes.append([d, o]))
	preload("res://qa/tools/interact_doors.gd")._slab(self, Vector3(0, -0.1, 0), Vector3(120, 0.2, 30), StandardMaterial3D.new(), &"concrete")
	if QA.args.get("part", "doors") == "doors": await doors()
	else: await rest()
	print("LOGIC checks %d failed %d" % [done, bad]); set_meta(&"exit_code", 1 if bad else 0)
func doors() -> void:
	var p := Person.new(); add_child(p); Game.player = p; var x := -50.0
	for style: String in DoorStyle.STYLES:
		for hand: bool in [true, false]:
			for sw: String in ["away", "front", "back"]:
				var d := door(style, x, {hinge_left = hand, swing = sw}); p.position = Vector3(x, 0, 1.2 if sw != "back" else -1.2); await ticks(3); var n := "%s hinge_left=%s %s" % [style, hand, sw]; var solid := ray(Vector3(x + 0.2, 1.0, 1), Vector3(x + 0.2, 1.0, -1), Layers.SIGHT)
				check(solid.is_empty() == (style == "glass_office"), n + ": closed door and sight at 1.0 m"); check(not ray(Vector3(x + 0.2, 1.0, 0.9), Vector3(x + 0.2, 1.0, -1), Layers.SOLID).is_empty(), n + ": closed door blocks bodies")
				if sw == "away": d.request_open(p)
				else: d.request_open(null)
				var t := 0; while not d.is_open() and t < 600: await ticks(1); t += 1
				check(d.is_open(), n + " opens"); check(t < 260, n + " opens in reasonable time (%.2f s)" % (t / 120.0)); await ticks(140)
				check(signf(d.leaves[0].angle) == (-1.0 if sw == "back" else 1.0), n + " swings to the right side"); check(d.openness > 0.97, n + " reaches the end %.2f" % d.openness)
				var q := PhysicsShapeQueryParameters3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.33; cap.height = 1.8; q.shape = cap; q.collision_mask = Layers.SOLID; var c := d.passage_centre(); q.transform = Transform3D(Basis.IDENTITY, Vector3(c.x, 0.93, 1.0)); q.motion = Vector3(0, 0, -2.0); var free := get_world_3d().direct_space_state.cast_motion(q)[0]; check(free > 0.99, n + " passage is free (%.2f)" % free)
				p.position = Vector3(x, 0, 3.0); d.request_close(p); t = 0; while d.openness > 0.001 and t < 700: await ticks(1); t += 1
				check(d.openness <= 0.001, n + " closes (%.3f, phase %d, blocker %s)" % [d.openness, d.leaves[0].phase, d.leaves[0].blocker]); await ticks(110 if style != "hospital_double" else 500); check(not d.is_physics_processing(), n + " goes idle when closed"); d.queue_free(); await ticks(1)
		x += 4.0
	p.position = Vector3(0, 0, -1.2); var e := door("walnut", 0.0); await ticks(2); e.request_open(p); await ticks(200); check(e.leaves[0].angle < 0.0, "opens away from a person on the -Z side"); e.queue_free()
	# loud against quiet
	var res := {}
	for quiet: bool in [false, true]:
		var d := door("office_wood", 6.0); await ticks(2); heard.clear(); d.request_open(p, quiet); var lev := 0; while d.leaves[0].angle == 0.0 and lev < 200: await ticks(1); lev += 1
		var t := lev; while not d.is_open() and t < 800: await ticks(1); t += 1
		res[quiet] = [t / 120.0, heard.map(func(h: Array) -> float: return h[1]).max(), lev / 120.0]; d.queue_free(); await ticks(1)
	print("OPENING loud %.2f s, %.1f m, lever %.2f s   quiet %.2f s, %.1f m, lever %.2f s" % (res[false] + res[true])); check(res[true][0] > res[false][0] * 1.5 and res[true][1] < res[false][1] * 0.5, "quiet is slower and softer"); check(res[false][2] > 0.08, "lever turns before the leaf moves")
	# a body in the way of an opening and of a closing door
	var b := Person.new(); add_child(b); var d1 := door("steel_fire", 12.0); b.position = Vector3(12.15, 0, -0.55); p.position = Vector3(12, 0, 1.3); await ticks(3); var was := b.position; d1.request_open(p); await ticks(420)
	check(d1.openness > 0.03 and d1.openness < 0.75, "stops against a body while opening (%.2f)" % d1.openness); check(b.position.distance_to(was) < 0.03, "body is not pushed (%.3f m)" % b.position.distance_to(was)); check(_overlap(d1, b) < 0.012, "body is not crushed (overlap %.3f)" % _overlap(d1, b))
	b.position = Vector3(14, 0, -3); d1.request_open(p); await ticks(300); check(d1.is_open(), "opens once the way is free"); b.position = Vector3(12.0, 0, -0.30); await ticks(2); was = b.position; d1.request_close(p); await ticks(420); check(d1.openness > 0.05, "closing stops against a body in the doorway (%.2f)" % d1.openness); check(b.position.distance_to(was) < 0.03, "body in the doorway is not pushed")
	# leaning through a door that stands ajar
	b.queue_free(); var d2 := door("hospital", 18.0); p.position = Vector3(18, 0, 1.0); await ticks(2); d2.request_ajar(p, 0.25); await ticks(300); check(absf(d2.openness - 0.25) < 0.03, "stays ajar at a quarter (%.2f)" % d2.openness); p.walk = Vector3(0, 0, -1.2); var k := 0; while p.position.z > -1.0 and k < 900: await ticks(1); k += 1
	p.walk = Vector3.ZERO; check(p.position.z <= -1.0, "a walking person pushes through an ajar door (%.2f after %.1f s, open %.2f)" % [p.position.z, k / 120.0, d2.openness])
	# holding the key eases it, release keeps it, a tap opens
	var d3 := door("office_wood", 24.0); p.position = Vector3(24, 0, 1.0); await ticks(2); heard.clear(); p.command.interact_held = true; (d3.leaves[0].get_node("Focus") as Interactable).interact(p); await ticks(150); p.command.interact_held = false; await ticks(4); var o1 := d3.openness; await ticks(120)
	check(o1 > 0.05 and o1 < 0.6 and absf(d3.openness - o1) < 0.03, "held key eases the door open and it stays (%.2f, %.2f)" % [o1, d3.openness]); check(heard.all(func(h: Array) -> bool: return h[1] < 3.0), "easing is nearly silent"); (d3.leaves[0].get_node("Focus") as Interactable).interact(p); await ticks(250); check(d3.is_open(), "a tap opens it fully"); (d3.leaves[0].get_node("Focus") as Interactable).interact(p); await ticks(300); check(d3.openness < 0.01, "a tap closes it")
	p.command.interact_held = true; (d3.leaves[0].get_node("Focus") as Interactable).interact(p); await ticks(43); p.command.interact_held = false; await ticks(260); check(d3.is_open(), "a slightly long press still opens (QA bot, 0.35 s)")
	var d4 := door("steel_fire", 30.0, {locked = true}); await ticks(2); d4.request_open(p); await ticks(240); check(d4.openness < 0.02, "locked door stays shut"); d4.unlock(); d4.request_open(null); await ticks(300); check(d4.is_open(), "unlocked door opens")
	check(changes.size() > 0 and changes.any(func(c: Array) -> bool: return c[0] == d3 and not c[1]), "door_changed reports closing"); var d5 := door("hospital", 36.0); await ticks(3); var v := d5.leaves[0].get_node("Vision") as Node3D; var vc := v.global_position; check(ray(vc + Vector3(0, 0, 1), vc - Vector3(0, 0, 1), Layers.SIGHT).is_empty(), "sight passes the vision panel"); check(not ray(vc + Vector3(0, 0, 1), vc - Vector3(0, 0, 1), Layers.BULLET).is_empty(), "bullets hit the wired pane")
	# glass door shot out
	var d6 := door("glass_office", 42.0); await ticks(3); var g := d6.leaves[0].pane; g.shatter(g.global_position, Vector3(0, 0, -1), null, 3.0); await ticks(10); check(g.is_broken() and d6.is_open(), "a shattered glass door counts as open"); check(ray(Vector3(42, 1.2, 1), Vector3(42, 1.2, -1), Layers.SOLID).is_empty(), "nothing solid remains of the pane")
func _overlap(d: Door, b: Node3D) -> float:
	var l := d.leaves[0].global_transform.affine_inverse() * b.global_position; return maxf(0.0, 0.30 + d.spec.t * 0.5 - absf(l.z - d.leaves[0]._shape_at.origin.z)) if l.x * d.leaves[0].hand > 0.0 and l.x * d.leaves[0].hand < d.leaves[0]._span else 0.0
func rest() -> void:
	var p := Person.new(); add_child(p); p.position = Vector3(0, 0, 3); Game.player = p
	var g: BreakableGlass = (load("res://interact/breakable_glass.tscn") as PackedScene).instantiate(); g.position = Vector3(0, 1.1, 0); add_child(g); await ticks(3); var broke := [0]; Events.glass_broken.connect(func(_p: Vector3, _b: Node) -> void: broke[0] += 1); check(ray(Vector3(0, 1, 1), Vector3(0, 1, -1), Layers.SIGHT).is_empty(), "glass does not block sight"); g.shatter(Vector3(0.1, 1.2, 0), Vector3(0, 0, -1), null); check(g.is_cracked() and not g.is_broken(), "first bullet cracks"); g.shatter(Vector3(0.2, 1.0, 0), Vector3(0, 0, -1), null); check(g.is_broken() and broke[0] == 1, "second bullet shatters, glass_broken once"); await ticks(20); check(ray(Vector3(0, 1, 1), Vector3(0, 1, -1), Layers.SOLID).is_empty(), "collision is gone")
	var room := RoomVolume.new(); room.room_id = &"test"; add_child(room); var l := OmniLight3D.new(); l.light_energy = 2.0; add_child(l); var m := MeshInstance3D.new(); var bm := BoxMesh.new(); var em := StandardMaterial3D.new(); em.emission_enabled = true; bm.material = em; m.mesh = bm; add_child(m); var ev := []; Events.light_switched.connect(func(r: StringName, on: bool, _b: Node) -> void: ev.append([r, on]))
	var s1: LightSwitch = (load("res://interact/light_switch.tscn") as PackedScene).instantiate(); var s2: LightSwitch = s1.duplicate(); for s: LightSwitch in [s1, s2]: s.room = room; s.lights = [l]; s.emissive = [m]; add_child(s)
	(s1.get_node("Focus") as Interactable).interact(p); await ticks(4); check(not room.lights_on and not l.visible and ev == [[&"test", false]], "switch turns the room off"); check(not (m.get_active_material(0) as StandardMaterial3D).emission_enabled, "lamp stops glowing"); check(not s2.is_on(), "second switch follows"); (s2.get_node("Focus") as Interactable).interact(p); await ticks(4); check(room.lights_on and l.visible and is_equal_approx(l.light_energy, 2.0) and (m.get_active_material(0) as StandardMaterial3D).emission_enabled, "second switch turns it on again"); check(s1.is_on(), "first switch follows")
	var props: Array[PhysicsProp] = []; heard.clear(); var kinds := ["bottle", "can", "carton", "bin", "mug", "tray", "book"]
	for i in 35: var q: PhysicsProp = (load("res://interact/physics_prop.tscn") as PackedScene).instantiate(); q.kind = kinds[i % 7]; q.position = Vector3(8 + (i % 7) * 0.7, 0.6 + 0.001 * i, (i / 7) * 0.7); add_child(q); q.sleeping = false; props.append(q)
	var most := 0
	for i in 360: await ticks(1); most = maxi(most, PhysicsProp.awake_count())
	print("PROPS awake most %d, after 3 s %d, noises %d" % [most, PhysicsProp.awake_count(), heard.size()]); check(most <= PhysicsProp.MAX_AWAKE, "awake limit holds"); check(PhysicsProp.awake_count() <= 2, "props fall asleep"); var can: PhysicsProp = (load("res://interact/physics_prop.tscn") as PackedScene).instantiate(); can.position = Vector3(20, 0, 0); add_child(can); await ticks(20); var at := can.global_position; can.hit_by_bullet(at + Vector3(0, 0.08, 0), Vector3(1, 0, 0), 2.0); await ticks(60); check(can.global_position.distance_to(at) > 0.2, "a bullet knocks a can away (%s to %s v %s)" % [at, can.global_position, can.linear_velocity]); props[0].hit_by_bullet(props[0].global_position, Vector3(1, 0, 0), 2.0); check(not props[0].visible, "a bullet breaks a bottle")
	var c: Curtain = (load("res://interact/curtain.tscn") as PackedScene).instantiate(); c.position = Vector3(-8, 0, 0); add_child(c); await ticks(3); var a0 := Vector3(-7.6, 1.2, 1); var a1 := Vector3(-7.6, 1.2, -1); check(not ray(a0, a1, Layers.SIGHT).is_empty() and ray(a0, a1, Layers.SOLID).is_empty(), "curtain blocks sight, not movement"); c.toggle(p); await ticks(300); check(ray(a0, a1, Layers.SIGHT).is_empty(), "drawn back it no longer blocks sight")
	var item: MissionItem = (load("res://interact/mission_item.tscn") as PackedScene).instantiate(); add_child(item); var got := []; item.connect(&"taken", func(b: Node) -> void: got.append(b)); (item.get_node("Focus") as Interactable).interact(p); (item.get_node("Focus") as Interactable).interact(p); check(got == [p], "mission item is taken exactly once")
	var pk: Pickup = (load("res://interact/pickup.tscn") as PackedScene).instantiate(); pk.set(&"kind", &"medical"); add_child(pk); pk.focus.interact(p); check(p.health == 85.0 and pk.is_taken, "dressing restores health"); p.health = 100.0; var pk2: Pickup = (load("res://interact/pickup.tscn") as PackedScene).instantiate(); pk2.kind = "medical"; add_child(pk2); pk2.focus.interact(p); check(not pk2.is_taken, "dressing is not wasted at full health")
