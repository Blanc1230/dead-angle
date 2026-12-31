extends Node
## The five weapons side by side in numbers, and traces for a chart.  --out=<folder for feel.json>  [--calm] reduced motion
## Every number is what the eye sees: movement of the muzzle against the view, in degrees and millimetres.
const Host := preload("res://qa/tools/weapons_host.gd")
var host: Host
var traces := {}
func run() -> void:
	if QA.args.has("calm"): Settings.set_value(&"access/reduced_motion", true)
	host = Host.new(); add_child(host); await get_tree().physics_frame
	for id: StringName in [&"tern9", &"halden6", &"kitec", &"lode9", &"orsk12"]: _one(id)
	if QA.args.has("calm"): Settings.set_value(&"access/reduced_motion", false)
	if QA.args.has("out"): var f := FileAccess.open(String(QA.args.out).path_join("feel.json"), FileAccess.WRITE); f.store_string(JSON.stringify(traces)); f.close()
func _equip(id: StringName) -> void:
	host.release_fire(); host.command = PlayerCommand.new(); host.walk = Vector3.ZERO; host.place(Vector3.ZERO, 0.0); host.weapons.equip(Game.weapons[id], null, &"flash", Game.difficulties[&"regular"]); host.weapons.seed_with(21); _go(1.4)
func _go(s: float, dt := 1.0 / 240) -> void: for i in roundi(s / dt): host.advance(dt)
## Direction of the bore and place of the grip in view space: degrees right, degrees up, roll; millimetres.
func _look() -> Array: var x := host.weapons.motion.pose; var f := -x.basis.z; return [Vector3(rad_to_deg(atan2(f.x, -f.z)), rad_to_deg(asin(f.y)), rad_to_deg(x.basis.get_euler().z)), x.origin * 1000.0]
func _one(id: StringName) -> void:
	var line := "FEEL %-8s" % id; var w := host.weapons
	# one aimed shot, then a second with the hands still
	_equip(id); host.command.aim = true; _go(1.2); w.motion.frozen = true; _go(0.6); host.follow_kick = false; var a := _look(); host.press_fire(); host.advance(0.0001); host.release_fire(); var shot := []; var up := 0.0; var up_at := 0; var back := 0.0; var back_at := 0; var low := 0.0; var half := 0; var calm := 0; var roll := 0.0; var side := 0.0
	for i in 1000:
		host.advance(0.001); var b := _look(); var d: Vector3 = b[0] - a[0]; var m: Vector3 = b[1] - a[1]
		if i % 4 == 0: shot.append([d.x, d.y, d.z, m.z])
		if d.y > up: up = d.y; up_at = i
		if m.z > back: back = m.z; back_at = i
		if d.y > up * 0.5: half = i
		if absf(d.y) > up * 0.08 or absf(m.z) > back * 0.08: calm = i
		low = minf(low, d.y); roll = maxf(roll, absf(d.z)); side = maxf(side, absf(d.x))
	line += " shot: up %.2f deg at %d ms, half gone %d ms, still %d ms, dip %.2f, side %.2f, roll %.2f, back %.1f mm at %d ms |" % [up, up_at, half, calm, low, side, roll, back, back_at]
	# a second of fire
	_equip(id); host.command.aim = true; _go(1.2); w.motion.frozen = true; host.follow_kick = false; host.kick_total = Vector2.ZERO; var string := []; a = _look(); host.press_fire(); var spread := 0.0; var worst := 0.0
	for i in 250:
		if w.fire_mode() == WeaponData.Mode.SEMI or w.fire_mode() == WeaponData.Mode.PUMP: host.press_fire()
		host.advance(0.004); var b := _look(); var d: Vector3 = b[0] - a[0]; string.append([d.x, d.y, d.z, (b[1] - a[1] as Vector3).z, host.kick_total.x * 57.2958, host.kick_total.y * 57.2958]); worst = maxf(worst, d.y); spread = maxf(spread, absf(d.x))
	host.release_fire(); line += " 1 s of fire: view climbs %.2f, walks %.2f, muzzle up to %.2f, side %.2f |" % [host.kick_total.y * 57.2958, host.kick_total.x * 57.2958, worst, spread]; w.motion.frozen = false; host.follow_kick = true
	# a quick look to the right: 60 degrees in 0.2 s
	_equip(id); w.motion.frozen = true; w.motion.free_aim = Vector2.ZERO; _go(0.5); a = _look(); var turn := []; var lag := 0.0; var over := 0.0; var quiet := 0
	for i in 300:
		host.advance(0.004, Vector2(deg_to_rad(60.0) / 50.0, 0) if i < 50 else Vector2.ZERO); var d: Vector3 = _look()[0] - a[0]; turn.append([d.x, d.y, d.z]); lag = minf(lag, d.x); if i > 50: over = maxf(over, d.x)
		if i > 50 and absf(d.x) > 0.25: quiet = i - 50
	line += " turn: trails %.2f deg, swings past %.2f, quiet after %d ms |" % [-lag, over, quiet * 4]; w.motion.frozen = false
	# walking and standing
	_equip(id); var box := AABB(); var tilt := AABB(); host.walk = Vector3(0, 0, -2.4); _go(1.0); var walk := []
	for i in 500: host.place(Vector3.ZERO, 0.0); host.advance(0.004); var b := _look(); walk.append([b[1].x, b[1].y, b[0].z]); box = AABB(b[1], Vector3.ZERO) if i == 0 else box.expand(b[1]); tilt = AABB(b[0], Vector3.ZERO) if i == 0 else tilt.expand(b[0])
	line += " walk: %.1f x %.1f mm, roll %.1f |" % [box.size.x, box.size.y, tilt.size.z]; host.walk = Vector3.ZERO; _go(1.0); var rest := []
	for i in 1500: host.advance(0.004); var b := _look(); if i % 4 == 0: rest.append([b[0].x, b[0].y]); 
	for i in 1500: pass
	var r := Rect2(rest[0][0], rest[0][1], 0, 0); for q: Array in rest: r = r.expand(Vector2(q[0], q[1]))
	line += " still: %.2f x %.2f deg in 6 s | aim %.2f s, draw %.2f s, mass %.2f kg" % [r.size.x, r.size.y, w.current.ads_time, w.current.draw_time, w.current.mass_kg]
	print(line); traces[id] = {shot = shot, string = string, turn = turn, walk = walk, rest = rest}
