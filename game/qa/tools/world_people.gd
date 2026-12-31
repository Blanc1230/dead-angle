extends Node
## Can a person be read in this light, and do seated opponents sit on something?
## tools/gd tool -w res://qa/tools/world_people.gd --map=residence [--only=hall] [--seats] [--out=people]
## Readability: lightness (CIE L*) of the body against the wall around its outline, for head, torso and legs.
## 5 units are clearly visible on an ordinary screen; two of the three parts must reach that.
const LIST := {"residence": "hall_east:12.2,0,6.9,20.0,0,6.6;hall_west:20.0,0,7.6,12.2,0,7.4;hall_garden:16.4,0,5.4,16.6,0,9.0;hall_north:14.6,0,9.2,15.4,0,5.4;passage_s:12.1,0,6.6,12.1,0,13.9;passage_n:12.1,0,14.6,12.1,0,7.4;c2_s:19.95,0,8.0,19.95,0,15.2;c2_n:19.95,0,16.4,19.95,0,8.8;stair_down:21.6,0,10.1,25.6,-1.7,10.1;stair_up:25.7,-1.7,10.2,21.7,0,9.8;stair_low:25.7,-1.7,9.0,21.7,-3.4,9.0;stair_top:25.7,1.7,10.3,21.7,3.4,9.7;media_tv:21.7,0,13.7,26.0,0,12.2;media_door:26.2,0,12.0,21.8,0,13.7;c3:21.5,0,7.2,28.2,0,7.2;c3_w:28.3,0,7.2,21.6,0,7.2;u_e:19.9,3.4,15.6,19.9,3.4,9.2;u_n:12.4,3.4,9.2,20.0,3.4,9.2;u_s:22.8,3.4,16.7,14.6,3.4,16.7;wardrobe:26.4,3.4,12.6,21.8,3.4,12.7;living_glass:3.0,0,15.0,10.4,0,21.0;living_stair:11.6,0,17.6,2.6,0,18.2;snug:10.2,0,11.0,2.4,0,11.3;gallery:12.0,3.4,10.8,4.6,3.4,10.9;garage:22.6,-3.4,13.2,31.0,-3.4,14.0;garage_s:31.6,-3.4,13.0,24.0,-3.4,17.0;guest1:14.0,3.4,18.2,17.0,3.4,21.0;terrace:14.0,0,24.6,21.8,0,23.6;court:2.2,0,1.2,9.0,0,5.6",
	"training": "hall_n:-15.0,0,10.0,-15.0,0,1.5;hall_s:-15.0,0,-1.0,-15.2,0,8.0;brief:-17.5,0,-8.6,-15.6,0,-1.0;course:-25.9,0,-1.6,-18.2,0,-1.6;course_b:-25.4,0,0.4,-18.2,0,0.6;doors:-18.0,0,8.0,-19.6,0,3.6;peek:-24.0,0,8.6,-24.4,0,3.6;range:-13.4,0,18.6,-5.6,0,18.0;range_far:-13.4,0,18.6,4.0,0,19.0;tables:-20.0,0,13.0,-19.0,0,21.0;dark:-10.2,0,14.4,-8.0,0,13.4;throw:-2.2,0,13.2,5.4,0,13.2;ready:16.0,0,10.0,10.4,0,14.8;east:15.2,0,9.4,15.2,0,1.4;corridor:-11.0,0,0.0,-3.0,0,0.0;room1:-12.2,0,-2.0,-5.0,0,-7.6;room2:4.2,0,-2.0,-2.4,0,-4.2;room3:12.2,0,-8.0,6.4,0,-2.2;room4:-12.0,0,2.0,-5.0,0,7.6;room5:6.0,0,2.0,-0.6,0,7.4;room6:7.8,0,1.8,12.0,0,7.6;lobby:-14.8,0,-10.2,-20.0,0,-12.8"}
var vp: SubViewport
var cam: Camera3D
var root: Node3D
func arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="): return a.get_slice("=", 1)
		if a == "--" + k: return "1"
	return d
func run() -> void:
	var id := arg("map", "residence"); var m := (load(arg("scene", "res://maps/%s/%s.scn" % [id, id])) as PackedScene).instantiate() as MapRoot; add_child(m); root = Node3D.new(); add_child(root); Game.map = m
	var out := ProjectSettings.globalize_path("res://").path_join("../docs/qa/tmp/world/" + arg("out", "people")); DirAccess.make_dir_recursive_absolute(out)
	vp = WorldStage.open(self); cam = Camera3D.new(); vp.add_child(cam); cam.current = true; cam.near = 0.05; cam.far = 300.0; for i in 20: await get_tree().process_frame
	if arg("seats") != "": await _seats(m, out); return
	var bad := 0; var n := 0
	for e in arg("list", LIST.get(id, "")).split(";", false):
		var nm := e.get_slice(":", 0); var v := e.get_slice(":", 1).split_floats(",")
		if arg("only") != "" and not nm.begins_with(arg("only")): continue
		var eye := Vector3(v[0], v[1] + 1.66, v[2]); var feet := _ground(Vector3(v[3], v[4], v[5])); cam.fov = 40.0; cam.look_at_from_position(eye, feet + Vector3.UP * 1.0); n += 1
		var b := EnemyBody.obtain(); root.add_child(b); var r := RandomNumberGenerator.new(); r.seed = n; b.global_position = feet; b.rotation.y = atan2(eye.x - feet.x, eye.z - feet.z) + PI + 0.5; b.build(n * 4 + 1, &"cautious", [&"halden6", &"kitec", &"tern9"][n % 3], r); if arg("lit") != "": for g: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false): g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		b.locomotion(Vector3.ZERO, &"stand", 0.0)
		await WorldStage.frames(get_tree(), 40); var a := vp.get_texture().get_image(); a.save_jpg(out.path_join(nm + ".jpg"), 0.92)
		var glow := StandardMaterial3D.new(); glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; glow.albedo_color = Color(1, 0, 1); glow.emission_enabled = true; glow.emission = Color(60, 0, 60)
		for g: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false): g.material_override = glow
		await WorldStage.frames(get_tree(), 24); var k := vp.get_texture().get_image(); for g: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false): g.material_override = null
		var res := measure(a, k); var ok: int = res.good; bad += int(ok < 2); print("PERSON %-13s %4.1f m  %s  %s" % [nm, eye.distance_to(feet + Vector3.UP * 1.2), "ok  " if ok >= 2 else "POOR", res.text]); b.recycle(get_tree())
	print("PEOPLE %s: %d places, %d hard to read" % [id, n, bad]); EnemyBody.drain(); set_meta(&"exit_code", 1 if bad else 0)

func _ground(p: Vector3) -> Vector3:
	var h := get_viewport().get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 1.5, Layers.WORLD)); return h.position if h else p

static func lstar(c: Color) -> float:
	var l := c.srgb_to_linear(); var y := l.r * 0.2126 + l.g * 0.7152 + l.b * 0.0722; return 116.0 * pow(y, 1.0 / 3.0) - 16.0 if y > 0.008856 else 903.3 * y
static func measure(a: Image, k: Image) -> Dictionary:
	a = a.duplicate(); k = k.duplicate(); a.resize(960, 540, Image.INTERPOLATE_BILINEAR); k.resize(960, 540, Image.INTERPOLATE_BILINEAR); var w := 960; var h := 540; var mask := PackedByteArray(); mask.resize(w * h); var y0 := h; var y1 := 0
	for y in h: for x in w: var q := k.get_pixel(x, y); var p := a.get_pixel(x, y); if q.r - p.r > 0.25 and q.r - q.g > 0.3: mask[y * w + x] = 1; y0 = mini(y0, y); y1 = maxi(y1, y)
	if y1 <= y0: return {good = 0, text = "not in the picture"}
	var body := [0.0, 0.0, 0.0]; var bn := [0, 0, 0]; var ring := [0.0, 0.0, 0.0]; var rn := [0, 0, 0]
	for y in range(y0, y1 + 1):
		var part := clampi(int((y - y0) / float(y1 - y0 + 1) * 6.5), 0, 6); part = 0 if part == 0 else (1 if part <= 3 else 2)
		for x in range(6, w - 6):
			if mask[y * w + x]: body[part] += lstar(a.get_pixel(x, y)); bn[part] += 1
			elif mask[y * w + x - 6] or mask[y * w + x + 6] or mask[y * w + x - 3] or mask[y * w + x + 3]: ring[part] += lstar(a.get_pixel(x, y)); rn[part] += 1
	var good := 0; var t := ""
	for i in 3: var b: float = body[i] / maxi(bn[i], 1); var r: float = ring[i] / maxi(rn[i], 1); good += int(absf(b - r) >= 5.0); t += "%s %4.1f on %4.1f (%+.1f)  " % [["head", "torso", "legs"][i], b, r, b - r]
	return {good = good, text = t}

func _seats(m: MapRoot, out: String) -> void:
	var i := 0
	for s in m.enemy_spawns:
		if s.posture not in [&"sit", &"lean"]: continue
		i += 1; var b := EnemyBody.obtain(); root.add_child(b); b.global_transform = Transform3D(Basis(Vector3.UP, s.global_rotation.y), s.global_position); var r := RandomNumberGenerator.new(); r.seed = i; b.build(i * 3, &"cautious", &"kitec", r); b.locomotion(Vector3.ZERO, s.posture, 0.0)
		var side := -s.global_basis.z.rotated(Vector3.UP, 1.0); cam.fov = 50.0; cam.look_at_from_position(s.global_position + side * 2.4 + Vector3.UP * 1.35, s.global_position + Vector3.UP * 0.75); var l := OmniLight3D.new(); l.omni_range = 5.0; l.light_energy = 0.5; cam.add_child(l)
		await WorldStage.frames(get_tree(), 40); vp.get_texture().get_image().save_jpg(out.path_join("seat_%d_%s_%s.jpg" % [i, s.room_id, s.posture]), 0.9); print("SEAT %d %s %s %s" % [i, s.room_id, s.posture, s.global_position.snappedf(0.01)]); l.free(); b.recycle(get_tree())
	EnemyBody.drain()
