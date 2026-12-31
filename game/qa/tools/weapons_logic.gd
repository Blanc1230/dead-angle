extends Node
## Headless numeric checks: rate of fire, accuracy of the sight, ammunition arithmetic, reload stages.
var bad := 0
const Host := preload("res://qa/tools/weapons_host.gd")
var host: Host
func check(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("FAIL ", what)
func run() -> void:
	var what: String = QA.args.get("only", "all"); var world := Node3D.new(); add_child(world)
	host = Host.new(); world.add_child(host); await get_tree().physics_frame
	if what in ["all", "rate"]: _rate()
	if what in ["all", "ammo"]: _ammo()
	if what in ["all", "reload"]: _reload()
	if what in ["all", "sight"]: await _sight(world)
	if what in ["all", "sync"]: _fps_match()
	if what in ["all", "recoil"]: _recoil()
	if what in ["all", "settings"]: _settings()
	print("WEAPONS_LOGIC ", what, " failures=", bad); set_meta(&"exit_code", 1 if bad else 0)
func _equip(a: StringName, b: StringName = &"") -> void:
	host.release_fire(); host.command = PlayerCommand.new(); host.weapons.equip(Game.weapons.get(a), Game.weapons.get(b) if b != &"" else null, &"flash", Game.difficulties[&"regular"])
func _idle(seconds: float, dt := 1.0 / 60.0) -> void:
	for i in ceili(seconds / dt): host.advance(dt)
func _until_ready() -> void:
	for i in 900:
		host.advance(1.0 / 60.0)
		if host.weapons.state == WeaponRig.State.READY: return
	check(false, "never ready")
func _rate() -> void:
	var fired := [0]; var cb := func(_d: WeaponData, _b: Node) -> void: fired[0] += 1
	Events.weapon_fired.connect(cb)
	for id: StringName in Game.weapons:
		var d: WeaponData = Game.weapons[id]
		for fps: int in [30, 60, 120]:
			_equip(id); _until_ready(); host.weapons.slots[host.weapons.active].magazine = 500
			var s := host.weapons.slots[host.weapons.active]; var line := ""
			for m in d.modes.size():
				s.mode_index = m; host.release_fire(); _idle(1.5); fired[0] = 0; var dt := 1.0 / fps; var time := 0.0; var first := -1.0; var last := 0.0; var prev := 0; var n := 0
				while time < 6.0:
					# a finger that keeps clicking as fast as frames allow in every mode but automatic
					if d.modes[m] == WeaponData.Mode.AUTO: host.command.fire_held = true; host.command.fire_pressed = time == 0.0
					else: host.press_fire()
					host.advance(dt); time += dt
					if fired[0] != prev: prev = fired[0]; last = time; n = prev; first = time if first < 0.0 else first
				var rpm := (n - 1) / maxf(last - first, 0.001) * 60.0; line += " %s=%.1f" % [WeaponData.Mode.keys()[d.modes[m]], rpm]
				if d.modes[m] != WeaponData.Mode.BURST: check(absf(rpm / d.rounds_per_minute - 1.0) < 0.012, "%s %d fps mode %d: %.1f rpm, data %.0f" % [id, fps, m, rpm, d.rounds_per_minute])
				host.release_fire()
			print("RATE %s %d fps data=%.0f%s" % [id, fps, d.rounds_per_minute, line])
	Events.weapon_fired.disconnect(cb)
## Random commands for a simulated quarter of an hour per weapon pair; every frame the rounds must add up.
func _ammo() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 7; var shots := [0]; var cb := func(_d: WeaponData, _b: Node) -> void: shots[0] += 1
	Events.weapon_fired.connect(cb); var frames := 0; var reloads := 0; var switches := 0
	for pair: Array in [[&"tern9", &"lode9"], [&"orsk12", &"lode9"], [&"halden6", &"lode9"], [&"kitec", &"lode9"]]:
		_equip(pair[0], pair[1]); var w := host.weapons; var start := [w.slots[0].total(), w.slots[1].total()]; shots[0] = 0; var added := [0, 0]; var was := false
		for i in 40000:
			var c := host.command; var dt: float = [1.0 / 30, 1.0 / 60, 1.0 / 120, 1.0 / 97][rng.randi() % 4]
			if rng.randf() < 0.06: c.fire_held = not c.fire_held; c.fire_pressed = c.fire_held
			c.reload = rng.randf() < 0.012; c.slot = (1 + rng.randi() % 2) if rng.randf() < 0.004 else 0; c.fire_mode = rng.randf() < 0.004; c.utility = rng.randf() < 0.002; c.aim = rng.randf() < 0.5 if rng.randf() < 0.05 else c.aim; c.sprint = rng.randf() < 0.3 if rng.randf() < 0.02 else c.sprint
			if rng.randf() < 0.0006: var k := rng.randi() % 2; var n := rng.randi_range(1, 40); w.add_ammo(k + 1, n); added[k] += n
			var before := w.active; host.advance(dt); frames += 1
			if w.active != before: switches += 1
			if w.is_reloading() and not was: reloads += 1
			was = w.is_reloading(); var fired := 0
			for k in 2:
				var s := w.slots[k]; fired += s.fired
				if s.total() != start[k] + added[k]: check(false, "%s rounds %d, expected %d at step %d" % [s.data.id, s.total(), start[k] + added[k], i]); return
				if s.magazine < 0 or s.spare < 0 or s.magazine > s.data.magazine or (not s.mag_in and s.magazine > 0): check(false, "%s impossible state mag %d spare %d" % [s.data.id, s.magazine, s.spare]); return
			if fired != shots[0]: check(false, "events %d, fired %d" % [shots[0], fired]); return
			if w.ammo_in_magazine != w.slots[w.active].magazine or w.ammo_spare != w.slots[w.active].spare: check(false, "published ammo differs at step %d" % i); return
		print("AMMO ", pair, " fired=", shots[0], " left=", w.slots[0].loaded(), "+", w.slots[0].spare, " / ", w.slots[1].loaded(), "+", w.slots[1].spare)
	print("AMMO frames=%d reloads=%d switches=%d exact" % [frames, reloads, switches]); Events.weapon_fired.disconnect(cb); check(reloads > 100 and switches > 100, "too few reloads or switches to mean anything")
func _reload() -> void:
	for id: StringName in Game.weapons:
		var d: WeaponData = Game.weapons[id]; _equip(id); _until_ready(); var w := host.weapons; var s := w.slots[w.active]; var cap := d.magazine
		check(s.magazine == cap and s.chambered, "%s starts topped up" % id); s.magazine = 3; s.spare = cap * 2; var t := 0.0
		host.command.reload = true; host.advance(1.0 / 60); host.command.reload = false
		while w.is_reloading() and t < 12.0: host.advance(1.0 / 60); t += 1.0 / 60
		check(s.magazine == cap and s.chambered and s.spare == cap * 2 - (cap - 3), "%s partial: %d+%d spare %d" % [id, s.magazine, int(s.chambered), s.spare]); var partial := t
		s.magazine = 0; s.chambered = false; s.fired = 0; s.spare = cap * 2; _idle(0.2); t = 0.0; host.command.reload = true; host.advance(1.0 / 60); host.command.reload = false; var chamber_at := -1.0
		while w.is_reloading() and t < 12.0:
			host.advance(1.0 / 60); t += 1.0 / 60
			if s.chambered and chamber_at < 0: chamber_at = t
		check(s.chambered and s.magazine == cap - 1, "%s empty: %d+%d" % [id, s.magazine, int(s.chambered)]); print("RELOAD %s partial=%.2f s (data %.2f) empty=%.2f s (data %.2f) chambered at %.2f" % [id, partial, d.reload_time, t, d.reload_empty_time, chamber_at])
		if not d.per_shell_reload: check(absf(partial - d.reload_time) < 0.04 and absf(t - d.reload_empty_time) < 0.04, "%s reload times" % id)
		if d.per_shell_reload:
			_idle(0.5); s.magazine = 2; host.command.reload = true; host.advance(1.0 / 60); host.command.reload = false; _idle(1.3); var f := s.fired; host.press_fire(); host.advance(1.0 / 60); host.release_fire(); _idle(0.05); check(s.fired == f + 1, "shell reload interrupted by firing")
		else:
			_idle(0.5); s.magazine = 5; s.spare = cap; var sum := s.total(); host.command.reload = true; host.advance(1.0 / 60); host.command.reload = false; _idle(d.reload_time * 0.4); check(not s.mag_in, "%s magazine is out" % id)
			w._select(0 if w.active == 1 else 1); check(s.total() == sum, "%s sum kept" % id)
	# dry fire
	_equip(&"tern9"); _until_ready(); var q := host.weapons.slots[0]; q.magazine = 0; q.chambered = false; host.press_fire(); host.advance(1.0 / 60); host.release_fire(); _idle(0.5); check(host.weapons.motion._weights.value.y > 0.8, "lowered after a dry trigger")
## The aimed round against the point the sight covers, with the living motion on and only the spread switched off.
func _sight(world: Node3D) -> void:
	var wall := StaticBody3D.new(); wall.collision_layer = Layers.WORLD; var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(40, 40, 0.5); cs.shape = bs; wall.add_child(cs); world.add_child(wall); wall.set_meta(&"surface", &"concrete")
	host.place(Vector3.ZERO, 0.0)
	for id: StringName in Game.weapons:
		_equip(id); _until_ready(); var w := host.weapons; host.command.aim = true; var line := ""; w.fire.spread_scale = 0.0; w.motion.frozen = true; _idle(2.5)
		var sight := host.camera.global_transform.affine_inverse() * w._world(w.motion.pose) * w.slots[w.active].view.sight
		var off := Vector2(sight.origin.x, sight.origin.y).length() * 1000.0; var angle := rad_to_deg((-sight.basis.z).angle_to(Vector3.FORWARD)); check(off < 0.05 and angle < 0.005 and absf(sight.origin.z + w.current.sight_eye_distance) < 0.0001, "%s settled sight %.4f mm %.5f deg z %.4f" % [id, off, angle, sight.origin.z]); w.motion.frozen = false
		for dist: float in [5.0, 15.0, 30.0]:
			wall.position = Vector3(0, 0, -dist - 0.25); await get_tree().physics_frame; await get_tree().physics_frame; var worst := 0.0; var wide := 0.0
			for k in 12:
				host.place(Vector3.ZERO, 0.0); _idle(0.7 + k * 0.013); var x := host.camera.global_transform * w.motion.compose() * w.slots[w.active].view.sight; var pl := Plane(Vector3.BACK, Vector3(0, 0, -dist)); var hit: Variant = pl.intersects_ray(x.origin, -x.basis.z)
				w.slots[w.active].magazine = 10; w.slots[w.active].chambered = true; w._cooldown = 0.0; w._pump_t = -1.0; w.slots[w.active].needs_cycle = false; var cam := host.camera.global_transform; var expect := Vector3.ZERO; var got := Vector3.ZERO
				var seen := [Vector3.ZERO]; var cb := func(_d: WeaponData, _b: Node) -> void: seen[0] = w.fire.last.end
				Events.weapon_fired.connect(cb); host.press_fire(); host.advance(1.0 / 1000.0); host.release_fire(); Events.weapon_fired.disconnect(cb); got = seen[0]; expect = hit; worst = maxf(worst, got.distance_to(expect)); wide = maxf(wide, Vector2(got.x - cam.origin.x, got.y - cam.origin.y).length())
			line += "  %2.0f m: %.2f mm (sway %.1f cm)" % [dist, worst * 1000.0, wide * 100.0]
			if w.current.pellets == 1: check(worst < 0.01, "%s at %.0f m misses the sight by %.1f mm" % [id, dist, worst * 1000.0])
		host.command.aim = false; var hip := ""
		for dist: float in [2.5, 5.0, 12.0]:
			wall.position = Vector3(0, 0, -dist - 0.25); await get_tree().physics_frame; await get_tree().physics_frame; host.place(Vector3.ZERO, 0.0); var sum := 0.0
			for k in 10:
				host.place(Vector3.ZERO, 0.0); _idle(1.1); var s := w.slots[w.active]; s.magazine = 10; s.chambered = true; s.needs_cycle = false; w._pump_t = -1.0; host.press_fire(); host.advance(0.001); host.release_fire(); sum += rad_to_deg((w.fire.last.end - host.camera.global_position).angle_to(Vector3.FORWARD))
			hip += " %.1f m %.2f" % [dist, sum / 10.0]; check(sum / 10.0 < 1.2, "%s hip fire leaves the crosshair by %.2f deg at %.1f m" % [id, sum / 10.0, dist])
		print("SIGHT ", id, line, "  settled off %.4f mm  | hip, degrees from the middle of the view:" % off, hip); w.fire.spread_scale = 1.0
	wall.queue_free()
## The same burst at three frame rates must leave the weapon in the same place.
func _fps_match() -> void:
	for id: StringName in [&"tern9", &"halden6", &"lode9"]:
		var marks: Array[Vector3] = []; var kicks: Array[Vector2] = []
		for fps: int in [30, 60, 120, 240]:
			_equip(id); host.weapons.seed_with(99); _until_ready(); host.weapons.motion.frozen = true; host.place(Vector3.ZERO, 0.0); host.kick_total = Vector2.ZERO; host.command.aim = true; host.follow_kick = false; _idle(1.5); host.weapons._cooldown = 0.0
			host.press_fire(); host.command.fire_held = true; var steps := fps / 2
			for i in steps: host.advance(1.0 / fps)
			host.release_fire(); marks.append(host.weapons.motion.recoil.rotation() * 57.2958); kicks.append(host.kick_total * 57.2958)
		host.follow_kick = true; print("SYNC %s weapon rotation after 0.5 s of fire (deg) %s  view climb %s" % [id, marks, kicks])
		for m in marks: check(m.distance_to(marks[3]) < 0.12, "%s recoil depends on the frame rate" % id)
## Peak and duration of every recoil part for a single aimed shot, and the climb of a ten-round string.
func _recoil() -> void:
	for id: StringName in Game.weapons:
		_equip(id); _until_ready(); var w := host.weapons; w.seed_with(4); w.motion.frozen = true; host.place(Vector3.ZERO, 0.0); host.follow_kick = false; host.command.aim = true; _idle(1.2)
		host.kick_total = Vector2.ZERO; host.press_fire(); host.advance(0.0001); host.release_fire(); var up := 0.0; var up_at := 0.0; var back := 0.0; var back_at := 0.0; var view := 0.0; var calm := 0.0; var under := 0.0
		for i in 1200:
			host.advance(0.001); var r := w.motion.recoil.rotation() * 57.2958; var o := w.motion.recoil.offset() * 1000.0
			if r.x > up: up = r.x; up_at = i
			if o.z > back: back = o.z; back_at = i
			view = maxf(view, host.kick_total.y * 57.2958); under = minf(under, r.x)
			if absf(r.x) > up * 0.06 or absf(o.z) > back * 0.06: calm = i
		var rest := host.kick_total.y * 57.2958; var s := w.slots[w.active]; s.magazine = 60; s.chambered = true; _idle(1.0); host.kick_total = Vector2.ZERO; var fired := s.fired; var steps := 0; var top := 0.0
		while s.fired < fired + 10 and steps < 3000:
			if s.mode() == WeaponData.Mode.AUTO: host.command.fire_held = true; host.command.fire_pressed = steps == 0
			else: host.press_fire()
			host.advance(0.004); steps += 1; top = maxf(top, w.motion.recoil.rotation().x * 57.2958)
		host.release_fire(); print("RECOIL %s muzzle up %.2f deg at %.0f ms, undershoot %.2f, back %.1f mm at %.0f ms, calm after %.0f ms, view peak %.2f rest %.2f deg | 10 rounds in %.2f s: view %.2f deg, side %.2f deg, weapon up to %.2f deg" % [id, up, up_at, under, back, back_at, calm, view, rest, steps * 0.004, host.kick_total.y * 57.2958, host.kick_total.x * 57.2958, top])
		check(up > 0.3 * w.current.kick_up_deg and up < 1.4 * w.current.kick_up_deg, "%s muzzle rise %.2f against data %.2f" % [id, up, w.current.kick_up_deg]); host.follow_kick = true
## The options that belong to the weapon really change it: spread of the muzzle while walking, and head jolt per shot.
func _settings() -> void:
	var out := {}
	for t: Array in [["default", {}], ["reduced motion", {&"access/reduced_motion": true}], ["shake 0", {&"camera/shake": 0.0}], ["shake 1", {&"camera/shake": 1.0}], ["head bob 0", {&"camera/head_bob": 0.0}], ["head bob 1", {&"camera/head_bob": 1.0}]]:
		Settings.reset_to_defaults(false)
		for k: StringName in t[1]: Settings.set_value(k, t[1][k])
		host.weapons._on_setting(&"", null); _equip(&"halden6"); _until_ready(); host.weapons.seed_with(3); host.place(Vector3.ZERO, 0.0); host.walk = Vector3(0, 0, -2.4); var sum := 0.0; var mean := Vector3.ZERO; var tips: Array[Vector3] = []
		for i in 600: host.advance(1.0 / 60); tips.append(host.weapons.motion.pose * host.weapons.slots[0].view.muzzle.origin)
		for v in tips: mean += v / tips.size()
		for v in tips: sum += v.distance_squared_to(mean)
		host.walk = Vector3.ZERO; _idle(1.0); host.command.aim = true; _idle(1.0); host.kick_total = Vector2.ZERO; host.follow_kick = false; host.press_fire(); host.advance(0.0001); host.release_fire(); var peak := 0.0
		for i in 100: host.advance(0.002); peak = maxf(peak, host.kick_total.y)
		host.follow_kick = true; out[t[0]] = Vector2(sqrt(sum / tips.size()) * 1000.0, rad_to_deg(peak)); print("SETTING %-15s muzzle sway while walking %.1f mm, view kick peak %.2f deg" % [t[0], out[t[0]].x, out[t[0]].y])
	check(out["reduced motion"].x < out["default"].x * 0.65, "reduced motion calms the weapon"); check(out["shake 0"].y < out["shake 1"].y - 0.05, "camera shake changes the jolt"); check(out["head bob 0"].x < out["head bob 1"].x, "head bob changes the walk cycle"); Settings.reset_to_defaults(false)
