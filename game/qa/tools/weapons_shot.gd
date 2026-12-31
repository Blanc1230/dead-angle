extends Node
## Pictures of weapons and arms. tools/gd tool -w res://qa/tools/weapons_shot.gd --ids=a,b --views=left,right,q,hip,ads,left_hand,... [--map=training] [--out=dir] [--noarms]
const STUDIO := {left = [Vector3(-1, 0, 0), 1.0], right = [Vector3(1, 0, 0), 1.0], q = [Vector3(-.62, .48, .62), 0.0], qr = [Vector3(.7, .35, -.55), 0.0], rq = [Vector3(.6, .45, .65), 0.0], under = [Vector3(-.5, -.7, -.3), 0.0], top = [Vector3(0, 1, .001), 1.0]}
## name: [eye, target, fov] in weapon space (metres), for close looks at details
const CLOSE := {c_left = [Vector3(-.22, .14, .10), Vector3(0, .06, -.06), 38.0], c_right = [Vector3(.24, .13, -.02), Vector3(0, .07, -.08), 38.0], c_grip = [Vector3(-.2, .04, .16), Vector3(0, .01, 0), 38.0], c_front = [Vector3(-.22, .16, -.18), Vector3(0, .07, -.33), 40.0], c_muzzle = [Vector3(-.16, .12, -.62), Vector3(0, .078, -.42), 40.0], c_rear = [Vector3(-.10, .19, .22), Vector3(0, .07, -.06), 45.0],
	h_left = [Vector3(-.24, .10, -.12), Vector3(0, .05, -.28), 42.0], h_right = [Vector3(.24, .14, .10), Vector3(0, .01, .0), 42.0], h_under = [Vector3(-.12, -.18, -.12), Vector3(0, .02, -.2), 55.0], h_grip = [Vector3(-.2, .02, -.10), Vector3(0, .02, 0), 45.0], h_top = [Vector3(.02, .32, .02), Vector3(0, .02, -.16), 55.0],
	r_left = [Vector3(-.26, .05, -.05), Vector3(0, .0, -.02), 40.0], r_right = [Vector3(.26, .06, -.03), Vector3(0, .0, -.02), 40.0], r_back = [Vector3(-.03, .14, .30), Vector3(0, .0, 0), 34.0], r_front = [Vector3(-.12, .02, -.28), Vector3(0, .0, 0), 38.0], r_under = [Vector3(-.10, -.26, -.10), Vector3(0, .0, 0), 40.0], r_top = [Vector3(-.10, .25, .10), Vector3(0, .0, -.01), 40.0]}
const Lib := preload("res://qa/tools/weapons_lib.gd")
var _cache := {}
var cam: Camera3D
var out := "res://../docs/qa/tmp/weapons/"
func run() -> void:
	out = QA.args.get("out", out); var views: PackedStringArray = String(QA.args.get("views", "left,right,q,hip,ads")).split(",")
	cam = Camera3D.new(); add_child(cam); cam.near = 0.01; cam.current = true
	if QA.args.has("map"): var m: Node3D = (load("res://maps/%s/%s.scn" % [QA.args.map, QA.args.map]) as PackedScene).instantiate(); add_child(m); (func() -> void: cam.global_transform = (m.camera_marks[int(QA.args.get("mark", "0"))] as Node3D).global_transform).call()
	else: _studio()
	var base := cam.global_transform; await _wait(30)
	for id in String(QA.args.get("ids", "tern9,halden6,kitec,lode9,orsk12")).split(","):
		var d: WeaponData = load("res://data/weapons/%s.tres" % id)
		if QA.args.has("src"): d = d.duplicate(); d.model = Lib.live(QA.args.src, QA.args.get("tex", ""), id, _cache)
		var v := WeaponView.build(d); var holder := Node3D.new(); add_child(holder); holder.add_child(v.root); var arms: ArmsRig = null
		if not QA.args.has("noarms"): arms = (load("res://assets/weapons/arms/arms.tscn") as PackedScene).instantiate(); add_child(arms); arms.setup(); arms.set_pose(arms.right, v.pose_r, 99.0); arms.set_pose(arms.left, v.pose_l, 99.0)
		for k in views:
			var fp := k in ["hip", "ads"]; var hands := fp or (k.begins_with("h_") or k.begins_with("r_"))
			if arms: arms.visible = hands
			if fp:
				cam.projection = Camera3D.PROJECTION_PERSPECTIVE; cam.global_transform = base; cam.fov = _vfov(88.0 * (d.ads_fov_factor if k == "ads" else 1.0)); var local := Transform3D(Basis.from_euler(d.hip_rotation_deg * PI / 180.0), d.hip_position)
				if k == "ads": local = Transform3D(Basis(), Vector3(0, 0, -d.sight_eye_distance)) * v.sight.affine_inverse()
				holder.global_transform = base * local
				if arms: arms.global_transform = base; arms.solve(holder.global_transform * v.grip_r, holder.global_transform * v.grip_l, 1.0)
			else:
				holder.global_transform = base * Transform3D(Basis(), Vector3(0, 0, -1.2))
				if arms and hands: arms.global_transform = holder.global_transform * Transform3D(Basis(), -d.hip_position); arms.solve(holder.global_transform * v.grip_r, holder.global_transform * v.grip_l, 1.0)
				_frame(k, holder, v, d)
			await _wait(8); get_viewport().get_texture().get_image().save_png(out.path_join("g_%s_%s%s.png" % [id, k, "_map" if QA.args.has("map") else ""])); cam.global_transform = base
		if QA.args.has("world"):
			var w: Node3D = (load("res://assets/weapons/%s/%s_world.tscn" % [id, id]) as PackedScene).instantiate(); add_child(w); holder.visible = false
			if arms: arms.visible = false
			for k: Array in [["w_left", Vector3(-.75, .28, .35)], ["w_right", Vector3(.7, .25, -.4)]]:
				w.global_transform = base * Transform3D(Basis(), Vector3(0, 0, -1.2)); cam.projection = Camera3D.PROJECTION_PERSPECTIVE; cam.fov = 40.0; cam.look_at_from_position(w.global_transform * (Vector3(0, .05, v.muzzle.origin.z + d.length_m * .5) + (k[1] as Vector3) * maxf(d.length_m / .8, .4)), w.global_transform * Vector3(0, .05, v.muzzle.origin.z + d.length_m * .5))
				await _wait(8); get_viewport().get_texture().get_image().save_png(out.path_join("g_%s_%s.png" % [id, k[0]]))
			w.queue_free()
		holder.queue_free(); if arms: arms.queue_free()
		await _wait(2)
func _vfov(h: float) -> float: return rad_to_deg(2.0 * atan(tan(deg_to_rad(h) * 0.5) * 9.0 / 16.0))
func _frame(k: String, h: Node3D, v: WeaponView, d: WeaponData) -> void:
	if CLOSE.has(k):
		var c: Array = CLOSE[k].duplicate()
		if d.length_m < 0.3 and not k.begins_with("r_"): c[0] *= 0.62; c[1] *= 0.62
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE; cam.fov = c[2]; cam.global_position = h.global_transform * (c[0] as Vector3); cam.look_at(h.global_transform * (c[1] as Vector3)); return
	var s: Array = STUDIO[k]; var dir: Vector3 = (s[0] as Vector3).normalized(); var L := d.length_m * (1.0 if d.length_m > 0.3 else 0.95); var mid := Vector3(0, 0.045, v.muzzle.origin.z + L * 0.5); cam.look_at_from_position(h.global_transform * (mid + dir * L * 1.55), h.global_transform * mid, Vector3.UP if absf(dir.y) < .99 else Vector3.LEFT)
	if s[1] > 0.0: cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = L * 1.06 * 9.0 / 16.0
	else: cam.projection = Camera3D.PROJECTION_PERSPECTIVE; cam.fov = 24.0
func _wait(n: int) -> void:
	for i in n: await get_tree().process_frame
func _studio() -> void:
	var e := Environment.new(); var sky := Sky.new(); var pm := ShaderMaterial.new(); var sh := Shader.new()
	sh.code = "shader_type sky; float box(vec3 d, vec3 c, vec3 u, vec2 s, float soft){ vec3 v=normalize(cross(c,u)); vec3 w=cross(v,c); float z=dot(d,c); if(z<=0.0) return 0.0; vec2 p=abs(vec2(dot(d,v),dot(d,w))/z)/s; return (1.0-smoothstep(1.0-soft,1.0+soft,p.x))*(1.0-smoothstep(1.0-soft,1.0+soft,p.y)); } void sky(){ vec3 d=EYEDIR; vec3 c=mix(vec3(0.05,0.052,0.055),vec3(0.16,0.17,0.18),smoothstep(-0.6,0.9,d.y)); c+=vec3(3.2,3.1,2.95)*box(d,normalize(vec3(-0.35,1.0,0.1)),vec3(0,0,1),vec2(0.28,1.1),0.12); c+=vec3(1.5,1.35,1.15)*box(d,normalize(vec3(-1.0,0.25,0.55)),vec3(0,1,0),vec2(0.35,0.8),0.2); c+=vec3(1.1,1.3,1.5)*box(d,normalize(vec3(1.0,0.35,-0.3)),vec3(0,1,0),vec2(0.3,0.9),0.2); c+=vec3(0.7,0.72,0.75)*box(d,normalize(vec3(0.1,0.3,1.0)),vec3(0,1,0),vec2(0.7,0.35),0.25); COLOR=c; }"
	pm.shader = sh; sky.sky_material = pm; sky.radiance_size = Sky.RADIANCE_SIZE_512; e.sky = sky; e.background_mode = Environment.BG_COLOR; e.background_color = Color(.18, .185, .19); e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 1.0
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25; e.ssao_enabled = true; e.ssao_radius = 0.03; e.ssao_intensity = 1.6; e.ssao_power = 1.2; var w := WorldEnvironment.new(); w.environment = e; add_child(w); get_viewport().msaa_3d = Viewport.MSAA_4X
	for l: Array in [[Vector3(-.8, 1.6, .3), Vector3(0, 0, -1.0), 5.0, Color(1, .97, .92)], [Vector3(1.4, .7, -2.0), Vector3(0, 0, -1.2), 3.0, Color(.86, .93, 1)]]:
		var s := SpotLight3D.new(); add_child(s); s.look_at_from_position(l[0], l[1]); s.light_energy = l[2]; s.light_color = l[3]; s.spot_range = 5.0; s.spot_angle = 40.0; s.shadow_enabled = true; s.light_size = 0.06; s.shadow_blur = 1.5
