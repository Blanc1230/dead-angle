extends QASuite
## Pictures from the camera marks of a map: --map= --mark=<name>|all --out=<dir> [--fov=65] [--frames=60]
func run() -> void:
	var id := QA.arg("map", "training"); var info: MapInfo = Game.maps.get(StringName(id))
	if DisplayServer.get_name() == "headless": report({map = id, status = "fail", reason = "pictures need a window (tools/gd run)"}); return
	if info == null or not ResourceLoader.exists(info.scene_path): report({map = id, status = "fail", reason = "the map does not exist"}); return
	var map: MapRoot = (load(info.scene_path) as PackedScene).instantiate(); Game.world.add_child(map); Game.map = map
	var cam := Camera3D.new(); cam.fov = QA.number("fov", 65.0); Game.world.add_child(cam); cam.make_current()
	var mark := QA.arg("mark", "all"); var marks := map.camera_marks.filter(func(m: Marker3D) -> bool: return mark == "all" or String(m.name) in mark.split(","))
	if marks.is_empty(): report({map = id, status = "fail", reason = "no camera mark '%s', there are: %s" % [mark, ", ".join(map.camera_marks.map(func(m: Marker3D) -> String: return m.name))]}); return
	await frames(30)
	for m: Marker3D in marks:
		cam.global_transform = m.global_transform; cam.reset_physics_interpolation(); await frames(int(QA.number("frames", 60)))
		var file := await picture("%s_%s" % [id, m.name]); var img := Image.load_from_file(file) if FileAccess.file_exists(file) else null
		var why := "the file was not written" if img == null else ("the picture is empty" if _flat(img) else "")
		report({map = id, mark = m.name, file = file, status = "pass" if why == "" else "fail", reason = why, errors = QA.watch.take_errors()})

func _flat(img: Image) -> bool:
	var s := img.duplicate() as Image; s.resize(16, 9, Image.INTERPOLATE_BILINEAR); var low := 1.0; var high := 0.0
	for k in 144:
		var l := s.get_pixel(k % 16, k / 16).get_luminance(); low = minf(low, l); high = maxf(high, l)
	return high - low < 0.01
