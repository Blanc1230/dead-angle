extends "res://qa/tools/ui_kit.gd"
## Which picture options can be seen in a real building? The world stands still, every option goes to its lowest and
## its highest value, and both pictures are compared at several places with the noise of an unchanged picture.
## 52 looks take about 90 s on a free machine, so run it in parts:
## tools/gd tool -w -t 150 res://qa/tools/ui_visible.gd [--map=residence] [--part=1/2] [--only=lighting,ao] [--marks=4] [--save]
const PAIRS := {"graphics/render_scale": [0.4, 1.0], "graphics/upscaler": ["bilinear", "metalfx_temporal"], "graphics/textures": ["low", "ultra"], "graphics/shadows": ["low", "ultra"], "graphics/lighting": ["low", "ultra"], "graphics/reflections": ["low", "ultra"], "graphics/aa": ["off", "msaa4"],
	"graphics/ao": ["off", "ultra"], "graphics/post": ["off", "high"], "graphics/brightness": [0.8, 1.2], "graphics/gamma": [0.8, 1.2], "camera/fov": [70.0, 100.0], "camera/grain": [0.0, 1.0], "camera/chromatic": [0.0, 1.0], "camera/distortion": [0.0, 1.0], "camera/vignette": [0.0, 1.0], "camera/dof": [0.0, 1.0]}
var _p: Player
var _places: Array[Transform3D] = []
func run() -> void:
	stay_visible(false)
	main = Node.new(); add_child(main); Game.world = Node3D.new(); main.add_child(Game.world); UiLocale.ensure()
	var c := MissionConfig.new(); c.map_id = StringName(QA.args.get("map", "residence")); c.mode = &"clearance"; c.difficulty = Game.difficulty(&"regular"); c.rng_seed = 7; await Game.start_mission(c); await get_tree().create_timer(1.5).timeout
	_p = Game.player as Player; _p.freeze(true); Game.mission.process_mode = Node.PROCESS_MODE_DISABLED; var marks: Array[Marker3D] = (Game.map as MapRoot).camera_marks; var n := mini(int(QA.args.get("marks", "4")), marks.size())
	for i in n: _places.append(marks[i * marks.size() / n].global_transform)
	print("VISIBLE map ready after %.0f s" % (Time.get_ticks_msec() / 1000.0))
	Settings.set_value(&"graphics/fps_limit", "0"); Settings.set_value(&"graphics/vsync", "off"); Settings.set_value(&"camera/exposure_adapt", 0.0); Engine.time_scale = 0.001; var only: PackedStringArray = str(QA.args.get("only", "")).split(",", false); var silent := PackedStringArray()
	var part: PackedStringArray = str(QA.args.get("part", "1/1")).split("/"); var index := -1
	for key: String in PAIRS:
		index += 1
		if index % int(part[1]) != int(part[0]) - 1: continue
		if not only.is_empty() and not key.get_slice("/", 1) in only: continue
		var k := StringName(key); var was: Variant = Settings.get_value(k); var extra := {}
		if key.begins_with("graphics/aa") or key == "graphics/render_scale": extra = {&"graphics/upscaler": "bilinear"}      # a temporal upscaler hides both on purpose
		for e: StringName in extra: Settings.set_value(e, extra[e])
		Settings.set_value(k, PAIRS[key][0]); var a := await _look(); var again := await _look(); Settings.set_value(k, PAIRS[key][1]); var b := await _look(); var noise := 0.0; var diff := 0.0; var best := 0; var most := -1.0; var places := 0
		for i in a.size():
			var x := _difference(a[i], b[i]); var z := _difference(a[i], again[i]); noise = maxf(noise, z); diff = maxf(diff, x)
			if x - z > most: most = x - z; best = i
			if x > z * 1.6 + 0.0002: places += 1
		var seen := places >= 2; print("VISIBLE %-24s %-8s -> %-16s difference up to %.4f, noise up to %.4f, clear at %d of %d places, %.0f s %s" % [key, PAIRS[key][0], PAIRS[key][1], diff, noise, places, a.size(), Time.get_ticks_msec() / 1000.0, "" if seen else "NOT SEEN"])
		if not seen: silent.append(key)
		if QA.args.has("save"):
			var dir := ProjectSettings.globalize_path("res://../docs/qa/tmp/ui/visible"); DirAccess.make_dir_recursive_absolute(dir)
			for q: Array in [["low", a[best]], ["high", b[best]]]: (q[1] as Image).save_jpg("%s/%s_%s.jpg" % [dir, key.get_slice("/", 1), q[0]], 0.92)
		Settings.set_value(k, was)
		for e: StringName in extra: Settings.set_value(e, "metalfx_temporal")
		Settings.set_value(&"graphics/preset", "high")
	Engine.time_scale = 1.0; print("VISIBLE not seen: %s" % ", ".join(silent)); set_meta(&"exit_code", 1 if silent.size() else 0)

func _look() -> Array[Image]:
	var out: Array[Image] = []
	for t in _places:
		var e := t.basis.get_euler(); _p.teleport(Transform3D(Basis(Vector3.UP, e.y), t.origin - Vector3.UP * 1.66)); _p.set_look(e.y, e.x); await frames(16); await RenderingServer.frame_post_draw; var img := get_viewport().get_texture().get_image(); img.convert(Image.FORMAT_RGB8); out.append(img)
	return out

func _difference(a: Image, b: Image) -> float: return float(a.compute_image_metrics(b, false).mean) / 255.0
