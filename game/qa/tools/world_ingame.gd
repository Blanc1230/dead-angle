extends Node
## Pictures out of the running game: the real main scene, a real mission, the player's own camera, weapon and interface.
## tools/gd tool -w -t 150 res://qa/tools/world_ingame.gd --map=residence --views=mark;name:x,y,z,tx,ty,tz;... [--light] [--rainmark] [--training] [--out=ingame]
## A view is a camera mark of the map or an own name with the place of the feet and the point looked at; a "+" after the name
## switches the flashlight on. --rainmark takes a second picture in which every drop glows violet: indoors none may appear.
class Still:                               ## a person who stands and looks
	var light := false; var player: Player
	func poll(_d: float) -> PlayerCommand: var c := PlayerCommand.new(); c.flashlight = player.is_light_on() != light; return c
var args := {}
func run() -> void:
	for a in OS.get_cmdline_user_args(): var p := a.trim_prefix("--").split("=", true, 1); args[p[0]] = p[1] if p.size() > 1 else "1"
	var id: String = args.get("map", "residence"); var out := ProjectSettings.globalize_path("res://").path_join("../docs/qa/tmp/world/" + str(args.get("out", "ingame"))); DirAccess.make_dir_recursive_absolute(out)
	var main := (load("res://main.tscn") as PackedScene).instantiate(); main.set_script(null); add_child(main); Game.world = main.get_node("World"); get_window().always_on_top = true
	var c := MissionConfig.new(); c.map_id = StringName(id); c.mode = StringName(args.get("mode", "clearance")); c.difficulty = Game.difficulty(&"regular"); c.primary = StringName(args.get("primary", "halden6")); c.rng_seed = 5; c.training = args.has("training"); Game.start_mission(c)
	var t := Time.get_ticks_msec()
	while Game.state != Game.State.PLAYING: await get_tree().process_frame; if Time.get_ticks_msec() - t > 90000: print("INGAME FAIL not playing after 90 s"); set_meta(&"exit_code", 1); return
	var pl := Game.player as Player; var hand := Still.new(); hand.player = pl; pl.controller = hand; var map := Game.map as MapRoot
	for e in Game.world.find_children("*", "Enemy", true, false): e.process_mode = Node.PROCESS_MODE_DISABLED; (e as Node3D).visible = false
	var rain := map.find_children("*", "RainSystem", true, false); print("INGAME playing after %.1f s, rain nodes %d" % [(Time.get_ticks_msec() - t) / 1000.0, rain.size()])
	for v: String in str(args.get("views", "library;living")).split(";", false):
		var nm := v.get_slice(":", 0).trim_suffix("+"); hand.light = v.get_slice(":", 0).ends_with("+") or args.has("light"); var feet: Vector3; var aim: Vector3
		if ":" in v: var n := v.get_slice(":", 1).split_floats(","); feet = Vector3(n[0], n[1], n[2]); aim = Vector3(n[3], n[4], n[5])
		else: var k := map.camera_mark(nm); feet = k.global_position - Vector3.UP * 1.66; aim = k.global_position - k.global_basis.z * 5.0
		var h := pl.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.9, feet + Vector3.DOWN * 3.0, Layers.WORLD)); feet = h.position + Vector3.UP * 0.02 if h else feet
		pl.teleport(Transform3D(Basis.IDENTITY, feet)); await _wait(0.3); var d := (aim - pl.eye_position()).normalized(); pl.set_look(atan2(-d.x, -d.z), asin(d.y)); await _wait(1.6)
		var name_out := nm + ("_light" if hand.light else ""); var a := await _shot(out.path_join(name_out + ".jpg"))
		print("INGAME %-14s eye %s  mean L* %.1f  darkest tenth %.1f  under open sky %s  light %s" % [name_out, pl.eye_position().snappedf(0.01), a[0], a[1], (rain[0] as RainSystem).is_exposed(pl.eye_position()) if rain else false, pl.is_light_on()])
		if args.has("rainmark") and rain:
			var r := rain[0] as RainSystem; for m: ShaderMaterial in r._mats: m.set_shader_parameter(&"ambient", Vector3(30, 0, 30))
			await _wait(0.4); await _shot(out.path_join(nm + "_rainmark.jpg")); for m: ShaderMaterial in r._mats: m.set_shader_parameter(&"ambient", r.ambient)
	print("INGAME end"); await Game.call(&"_clear_world"); main.queue_free(); await _wait(0.2)

func _wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _shot(file: String) -> Array:
	await WorldStage.frames(get_tree(), 2); var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_jpg(file, 0.93); im.resize(96, 54, Image.INTERPOLATE_BILINEAR); var l := PackedFloat32Array(); var s := 0.0
	for y in 54: for x in 96: var c := im.get_pixel(x, y).srgb_to_linear(); var q := c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722; var v := 116.0 * pow(q, 1.0 / 3.0) - 16.0 if q > 0.008856 else 903.3 * q; l.append(v); s += v
	l.sort(); return [s / l.size(), l[l.size() / 10]]
