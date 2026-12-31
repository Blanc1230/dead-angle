extends Node
## Headless checks against real geometry: barrel and walls, penetration and damage, props, utilities, cost per tick.
const Host := preload("res://qa/tools/weapons_host.gd")
var bad := 0
var host: Host
var world: Node3D
class Dummy extends Node3D:
	var alive := true; var health := 100.0; var got: Array[DamageInfo] = []
	func take_damage(i: DamageInfo) -> void:
		got.append(i); health -= i.amount; alive = health > 0.0
	func box(zone: StringName, mult: float, at: Vector3, size: Vector3) -> void:
		var h := Hitbox.new(); h.zone = zone; h.multiplier = mult; h.owner_body = self; var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size; c.shape = b; h.add_child(c); add_child(h); h.position = at
func check(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("FAIL ", what)
func run() -> void:
	var what: String = QA.args.get("only", "all"); world = Node3D.new(); add_child(world); host = Host.new(); world.add_child(host); await get_tree().physics_frame
	if what in ["all", "wall"]: await _wall()
	if what in ["all", "hit"]: await _hit()
	if what in ["all", "util"]: await _util()
	if what in ["all", "cost"]: await _cost()
	if what in ["all", "real"]: await _real()
	print("WEAPONS_WORLD ", what, " failures=", bad); set_meta(&"exit_code", 1 if bad else 0)
func _equip(id: StringName, util: StringName = &"flash") -> void:
	host.release_fire(); host.command = PlayerCommand.new(); host.weapons.equip(Game.weapons[id], null, util, Game.difficulties[&"regular"])
	for i in 60: host.advance(1.0 / 60)
## Walks and turns at random through the training house. Any part of the barrel behind a surface counts.
func _wall() -> void:
	var map: MapRoot = (load("res://maps/training/training.scn") as PackedScene).instantiate(); world.add_child(map)
	for i in 4: await get_tree().physics_frame
	var rng := RandomNumberGenerator.new(); rng.seed = 5; var space := host.get_world_3d().direct_space_state
	for id: StringName in Game.weapons:
		if QA.args.has("weapon") and QA.args.weapon != String(id): continue
		rng.seed = 5 + Game.weapons.keys().find(id)
		_equip(id); var w := host.weapons; var view := w.slots[w.active].view; var frames := 0; var inside := 0; var deepest := 0.0; var raised := 0; var jump := 0.0; var fast := 0; var before := 0.0; var low := 0; var where := ""; var late := 0; var shots: int = w.slots[w.active].fired
		for run_i in 26:
			var m: Marker3D = map.enemy_spawns[rng.randi() % map.enemy_spawns.size()]; host.place(m.global_position, rng.randf() * TAU, rng.randf_range(-0.3, 0.3)); w.motion.wall.clear()
			var turn := 0.0; var nod := 0.0; host.command.aim = rng.randf() < 0.3; host.command.sprint = rng.randf() < 0.4
			for i in 260:
				if i % 40 == 0: turn = rng.randf_range(-3.5, 3.5) if rng.randf() < 0.7 else 0.0; nod = rng.randf_range(-0.5, 0.5); host.walk = Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-5.4 if host.command.sprint else -2.6, 0.5))
				host.advance(1.0 / 60, Vector2(turn, nod - host.pitch * 0.8) / 60.0)
				var step := absf(w.motion.wall.angle - before); before = w.motion.wall.angle
				if i < 20: continue
				jump = maxf(jump, step); fast += int(step > 0.27); late += int(w.motion.wall.pressed)
				frames += 1; var x := w._world(w.motion.pose); var tip := x * view.muzzle.origin; var eye := host.camera.global_position
				# from the eye to the receiver and along the barrel to the muzzle
				var base := x * Vector3(view.muzzle.origin.x, view.muzzle.origin.y, 0.0)
				for pair: Array in [[eye, base], [base, tip]]:
					var q := PhysicsRayQueryParameters3D.create(pair[0], pair[1], WeaponWall.MASK, [host.get_rid()]); var h := space.intersect_ray(q)
					if h.is_empty() or (h.position as Vector3).distance_to(pair[0]) < 0.02: continue
					var depth: float = absf(((pair[1] as Vector3) - (h.position as Vector3)).dot(h.normal))
					if w.motion.wall.pressed: continue      # the arms are still bringing it up; hidden by the depth trick
					inside += 1
					if depth > deepest: deepest = depth; where = "%s yaw %.2f angle %.2f raise %s sprint %.1f aim %.1f" % [host.global_position, host.yaw, w.motion.wall.angle, w.motion.wall.raise, w.motion.sprint_weight(), w.motion.aim]
				if w.motion.wall.angle > 0.2: raised += int(w.motion.wall.raise); low += int(not w.motion.wall.raise)
		print("WALL %s frames=%d muzzle behind a surface=%d deepest=%.1f mm raised=%d lowered=%d  posture steps over 15 deg: %d, largest %.0f deg, frames behind a spin %d  %s" % [id, frames, inside, deepest * 1000.0, raised, low, fast, rad_to_deg(jump), late, where]); check(rad_to_deg(jump) < 15.0, "%s posture jumps" % id); check(deepest < 0.03 and inside < frames * 0.004, "%s barrel enters walls" % id)
	host.command.aim = false; host.command.sprint = false; host.walk = Vector3.ZERO
	map.queue_free(); await get_tree().physics_frame
	# low ready below an overhead obstacle, high ready in the open; looking steeply up, whichever of the two clears the wall
	var front := _slab(Vector3(0, 1.5, -0.62), Vector3(4, 3, 0.2), &"plaster", Layers.WORLD); var above := _slab(Vector3(0, 2.05, 0), Vector3(3, 0.1, 3), &"concrete", Layers.WORLD); await get_tree().physics_frame; await get_tree().physics_frame
	for t: Array in [["under a low ceiling", 0.0, true, false], ["looking up", 0.7, false, null], ["open above", 0.0, false, true]]:
		above.collision_layer = Layers.WORLD if t[2] else 0; await get_tree().physics_frame; await get_tree().physics_frame
		for id: StringName in Game.weapons:
			_equip(id); host.place(Vector3.ZERO, 0.0, t[1]); var w := host.weapons; w.motion.wall.clear(); for i in 90: host.advance(1.0 / 60)
			var tip: Vector3 = w._world(w.motion.pose) * w.slots[0].view.muzzle.origin; print("READY %s, %s: %s, angle %.0f deg, muzzle %.0f mm in front of the wall" % [t[0], id, "high" if w.motion.wall.raise else "low", rad_to_deg(w.motion.wall.angle), (tip.z + 0.52) * 1000.0])
			check((t[3] == null or w.motion.wall.raise == t[3]) and tip.z > -0.52, "%s %s" % [t[0], id])
	front.queue_free(); above.queue_free(); await get_tree().physics_frame
func _slab(at: Vector3, size: Vector3, surf: StringName, layer: int) -> StaticBody3D:
	var b := StaticBody3D.new(); b.collision_layer = layer; b.set_meta(&"surface", surf); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; c.shape = s; b.add_child(c); world.add_child(b); b.global_position = at; return b
func _hit() -> void:
	host.place(Vector3.ZERO, 0.0); var d := Dummy.new(); world.add_child(d); d.position = Vector3(0, 0, -6)
	d.box(&"torso", 1.0, Vector3(0, 1.66, 0), Vector3(0.4, 0.5, 0.22)); var noises: Array = []; var cb := func(_p: Vector3, l: float, k: StringName, _s: Node) -> void: noises.append([k, l])
	Events.noise.connect(cb)
	var results := []; var res := func(z: StringName, k: bool) -> void: results.append([z, k])
	Events.hit_registered.connect(res)
	for id: StringName in Game.weapons:
		_equip(id); var w := host.weapons; host.command.aim = true; for i in 60: host.advance(1.0 / 60)
		w.motion.frozen = true; for i in 60: host.advance(1.0 / 60)
		w.fire.spread_scale = 0.0; var line := ""
		for t: Array in [["open", null], ["door 45 mm", [Vector3(0.95, 2.4, 0.045), &"wood", Layers.DOOR]], ["plaster 160 mm", [Vector3(3, 3, 0.16), &"plaster", Layers.WORLD]], ["glass 10 mm", [Vector3(3, 3, 0.01), &"glass", Layers.GLASS]], ["concrete 200 mm", [Vector3(3, 3, 0.2), &"concrete", Layers.WORLD]], ["steel door", [Vector3(3, 3, 0.05), &"metal", Layers.DOOR]], ["curtain", [Vector3(3, 3, 0.02), &"fabric", Layers.SOFT]]]:
			var b: StaticBody3D = _slab(Vector3(0, 1.3, -3), t[1][0], t[1][1], t[1][2]) if t[1] else null; await get_tree().physics_frame; await get_tree().physics_frame
			d.health = 1000.0; d.alive = true; d.got.clear(); host.place(Vector3.ZERO, 0.0); w.motion.recoil.bind(w.current); var s := w.slots[w.active]; s.chambered = true; s.magazine = 5; s.needs_cycle = false; w._pump_t = -1.0; w._cooldown = 0.0; host.press_fire(); host.advance(1.0 / 120); host.release_fire()
			var sum := 0.0; for i in d.got: sum += i.amount
			line += "  %s %.1f" % [t[0], sum]
			if b: b.queue_free(); await get_tree().physics_frame
			if t[0] == "open": check(absf(sum - w.current.damage * w.current.pellets) < 0.6, "%s full damage at 6 m: %.1f" % [id, sum])
			if t[0] in ["concrete 200 mm", "steel door"]: check(sum == 0.0, "%s passes %s" % [id, t[0]])
			if t[0] in ["glass 10 mm", "curtain"]: check(sum > 0.0, "%s is stopped by %s" % [id, t[0]])
		print("HIT ", id, line); w.fire.spread_scale = 1.0; w.motion.frozen = false
	check(noises.any(func(n: Array) -> bool: return n[0] == &"shot") and noises.any(func(n: Array) -> bool: return n[0] == &"impact"), "shot and impact noises"); check(results.size() > 20, "hit_registered")
	# killing shot, arm in front of the chest, rigid prop
	_equip(&"halden6"); var w2 := host.weapons; host.command.aim = true; for i in 90: host.advance(1.0 / 60)
	d.health = 10.0; d.alive = true; results.clear(); d.box(&"arm", 0.55, Vector3(0, 1.66, 0.25), Vector3(0.12, 0.3, 0.12)); await get_tree().physics_frame; await get_tree().physics_frame; host.press_fire(); host.advance(1.0 / 120); host.release_fire()
	check(results.size() == 1 and results[0][0] == &"torso" and results[0][1] == true, "arm shields the chest wrongly: %s" % [results]); d.queue_free()
	var prop := RigidBody3D.new(); prop.collision_layer = Layers.PROP; prop.collision_mask = 0; prop.gravity_scale = 0.0; prop.mass = 2.0; prop.set_meta(&"surface", &"plastic"); var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(0.4, 0.4, 0.4); c.shape = bs; prop.add_child(c); world.add_child(prop); prop.global_position = Vector3(0, 1.66, -5)
	await get_tree().physics_frame; await get_tree().physics_frame; host.place(Vector3.ZERO, 0.0); for i in 60: host.advance(1.0 / 60)
	host.press_fire(); host.advance(1.0 / 120); host.release_fire(); await get_tree().physics_frame; await get_tree().physics_frame; print("PROP velocity ", prop.linear_velocity); check(prop.linear_velocity.z < -0.5, "prop is pushed"); prop.queue_free(); Events.noise.disconnect(cb); Events.hit_registered.disconnect(res); check(w2 != null, "")
func _util() -> void:
	var floor_ := _slab(Vector3(0, -0.1, 0), Vector3(60, 0.2, 60), &"concrete", Layers.WORLD); await get_tree().physics_frame; host.place(Vector3.ZERO, 0.0); var seen: Array = []
	Events.flash_detonated.connect(func(p: Vector3, r: float, by: Node) -> void: seen.append(["flash", p, r, by == host])); Events.noise.connect(func(p: Vector3, l: float, k: StringName, _s: Node) -> void: if k == &"decoy": seen.append(["decoy", p, l]))
	for u: StringName in [&"flash", &"decoy", &"dressing"]:
		_equip(&"tern9", u); seen.clear(); host.health = 40.0; var before := host.weapons.utility_count; host.command.utility = true; host.advance(1.0 / 60); host.command.utility = false; var t := 0.0
		while t < 4.6: host.advance(1.0 / 60); t += 1.0 / 60; await get_tree().physics_frame; await get_tree().physics_frame
		print("UTIL ", u, " count ", before, " -> ", host.weapons.utility_count, " health ", host.health, " events ", seen.size(), " ", seen.slice(0, 2)); check(host.weapons.utility_count == before - 1 and host.weapons.state == WeaponRig.State.READY, "%s finishes" % u)
		if u == &"dressing": check(host.health > 80.0, "dressing heals to %.1f" % host.health)
		else: check(seen.size() > 0 and (seen[0][1] as Vector3).z < -4.0, "%s works" % u)
	# cancelled before the pin: nothing is spent
	_equip(&"tern9"); var n := host.weapons.utility_count; host.command.utility = true; host.advance(1.0 / 60); host.command.utility = false; for i in 8: host.advance(1.0 / 60)
	host.weapons._interrupt(); check(host.weapons.utility_count == n, "cancelled throw keeps the device"); host.weapons.add_utility(); check(host.weapons.utility_count == n + 1, "add_utility"); floor_.queue_free()
func _cost() -> void:
	var map: MapRoot = (load("res://maps/training/training.scn") as PackedScene).instantiate(); world.add_child(map); for i in 3: await get_tree().physics_frame
	var early := AudioDirector.is_loaded(); while not AudioDirector.is_loaded(): await get_tree().process_frame      # the sound bank fills up behind the menu, long before a shot is possible
	print("COST sound bank ready at the start of the test: ", early)
	for id: StringName in Game.weapons:
		_equip(id); host.place(map.player_starts[0].global_position, map.player_starts[0].rotation.y); host.walk = Vector3(0.3, 0, -0.2); var line := ""
		for mode: String in ["walk", "fire", "reload"]:
			var s := host.weapons.slots[host.weapons.active]; s.magazine = 400 if mode == "fire" else 2; s.chambered = true; s.spare = 400
			if mode == "fire": host.press_fire()
			if mode == "reload": host.command.reload = true
			var times: Array[Vector2] = []      # microseconds, index: a first use shows up early or together with a shot
			for i in 400: var f := host.weapons.slots[host.weapons.active].fired; var a := Time.get_ticks_usec(); host.weapons.tick(host.command, 1.0 / 120); times.append(Vector2(Time.get_ticks_usec() - a, i + (0.5 if host.weapons.slots[host.weapons.active].fired != f else 0.0))); host.command.fire_pressed = false
			var sum := 0.0; for v in times: sum += v.x
			times.sort(); line += "  %s %.0f us, median %.0f, 99%% %.0f, worst" % [mode, sum / times.size(), times[times.size() / 2].x, times[int(times.size() * 0.99)].x]
			for k in 3: line += " %.0f@%s" % [times[-1 - k].x, times[-1 - k].y]
			host.release_fire(); host.command.reload = false
			for i in 400: host.advance(1.0 / 60)
		print("COST ", id, line)
## The real pane, the real door and somebody pressed against the muzzle.
func _real() -> void:
	var d := Dummy.new(); world.add_child(d); d.position = Vector3(0, 0, -5); d.box(&"torso", 1.0, Vector3(0, 1.5, 0), Vector3(0.8, 0.8, 0.22))
	_equip(&"halden6"); host.command.aim = true; host.place(Vector3.ZERO, 0.0); for i in 60: host.advance(1.0 / 60)
	var pane := BreakableGlass.new(); pane.size = Vector2(1.4, 1.4); pane.position = Vector3(0, 1.6, -2.5); world.add_child(pane); for i in 3: await get_tree().physics_frame
	var shots := 0; d.health = 1e6; d.alive = true
	while not pane.is_broken() and shots < 6: _one(); shots += 1; for i in 12: host.advance(1.0 / 60)
	var sum := 0.0
	for i in d.got: sum += i.amount
	print("REAL pane broken after ", shots, " rounds, each reached the target: ", d.got.size() == shots, " mean damage %.1f" % (sum / maxi(d.got.size(), 1))); check(pane.is_broken() and d.got.size() == shots, "glass"); pane.queue_free()
	var door: Door = (load("res://interact/door.tscn") as PackedScene).instantiate(); door.position = Vector3(0, 0, -2.5); world.add_child(door); for i in 5: await get_tree().physics_frame
	d.got.clear(); host.place(Vector3(0.12, 0, 0), 0.0); for i in 40: host.advance(1.0 / 60)
	_one(); print("REAL door: ", "passed with %.1f damage" % d.got[0].amount if d.got.size() else "stopped"); check(d.got.size() == 1, "door is passed"); door.queue_free(); await get_tree().physics_frame
	for aim: bool in [false, true]:
		d.position = Vector3(0, 0, -0.48); host.command.aim = aim; host.place(Vector3.ZERO, 0.0); d.got.clear(); for i in 3: await get_tree().physics_frame
		for i in 60: host.advance(1.0 / 60)
		_one(); print("REAL contact shot aim=", aim, " hits=", d.got.size()); check(d.got.size() == 1, "contact shot")
	d.queue_free()
func _one() -> void:
	var w := host.weapons; var s := w.slots[w.active]; s.magazine = 20; s.chambered = true; w._cooldown = 0.0; host.press_fire(); host.advance(0.001); host.release_fire()
