extends Node
## Pictures of props under neutral studio light, for the catalogue and for close inspection.
##   tools/gd tool -w res://qa/tools/props_hospital_shot.gd --ids=a,b [--size=900x700] [--angles=1] [--yaw=35] [--pitch=16] [--close=1.0] [--man] [--dark] [--out=dir] [--ext=jpg]
## Writes <out>/<id>[_n].png. --man puts a 1.8 m figure next to props taller than 0.5 m.
var cam: Camera3D
var vp: SubViewport
var env: Environment
func _args() -> Dictionary: # own parsing, so a broken QA autoload does not stop asset work
	var d := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"): d[a.get_slice("=", 0).trim_prefix("--")] = a.substr(a.find("=") + 1) if "=" in a else "1"
	return d
var args := _args()
func run() -> void:
	var ids: PackedStringArray = String(args.get("ids", "")).split(",", false); var sz := String(args.get("size", "900x700")).split("x"); var out := String(args.get("out", "res://../docs/qa/tmp/props_hospital")); var n := int(args.get("angles", 1)); var dark := args.has("dark")
	if ids.is_empty():
		for d in DirAccess.get_directories_at("res://assets/models"):
			if FileAccess.file_exists("res://assets/models/%s/%s.tscn" % [d, d]) and FileAccess.file_exists(ProjectSettings.globalize_path("res://").path_join("../build/props_ward/%s.json" % d)): ids.append(d)
	if args.has("part"):
		var q := String(args.part).split("/"); var keep := PackedStringArray()
		for i in ids.size():
			if i % int(q[1]) == int(q[0]): keep.append(ids[i])
		ids = keep
	out = ProjectSettings.globalize_path(out)
	if args.has("fresh"): # only what changed since its last picture
		var keep2 := PackedStringArray()
		for id in ids:
			var f := "%s/%s.png" % [out, id]
			if not FileAccess.file_exists(f) or FileAccess.get_modified_time(f) < FileAccess.get_modified_time("res://assets/models/%s/%s.tscn" % [id, id]): keep2.append(id)
		ids = keep2
	DirAccess.make_dir_recursive_absolute(out); _stage(Vector2i(int(sz[0]), int(sz[1])), dark)
	for id in ids:
		var ps := load("res://assets/models/%s/%s.tscn" % [id, id]) as PackedScene
		if ps == null: print("MISSING ", id); continue
		var p := ps.instantiate() as Node3D; vp.add_child(p); var box := _bounds(p); var mount := String(p.get_meta(&"mount", "floor")); p.position.y = (-box.position.y + (0.0 if mount in ["floor", "table"] else 0.35)) if mount != "ceiling" else 2.6; box.position += p.position
		var floor_n := vp.get_node("Floor") as Node3D; floor_n.visible = mount in ["floor", "table"] or true; var man: Node3D = null; var r := box.size.length() * 0.5; var c := box.get_center()
		if args.has("man") and maxf(box.size.x, maxf(box.size.y, box.size.z)) > 0.62 and mount in ["floor", "wall"]: man = _man(); man.position = Vector3(box.position.x - 0.42, 0, box.get_center().z); vp.add_child(man); var b2 := box.merge(AABB(man.position - Vector3(0.25, 0, 0.15), Vector3(0.5, 1.8, 0.3))); c = b2.get_center(); r = b2.size.length() * 0.5
		for k in n:
			var yaw := deg_to_rad(float(args.get("yaw", 32)) + 360.0 * k / n); var pitch := deg_to_rad(float(args.get("pitch", 15 if mount != "ceiling" else -22))); var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch)); var dist := r / sin(deg_to_rad(cam.fov * 0.5)) * float(args.get("close", 0.92))
			cam.position = c + dir * dist; cam.near = clampf(dist * 0.05, 0.005, 0.05); cam.look_at(c); (vp.get_node("Key") as Node3D).position = c + dir.rotated(Vector3.UP, 0.9) * maxf(r * 2.4, 1.0) + Vector3.UP * maxf(r * 1.6, 0.8); (vp.get_node("Key") as Node3D).look_at(c); var key := vp.get_node("Key") as SpotLight3D; key.light_energy = (7.0 if not dark else 5.0) * pow(maxf(r * 2.9, 1.3), 2.0) / 9.0; key.spot_range = maxf(r * 8.0, 5.0)
			for i in 14: await get_tree().process_frame
			for i in 3: RenderingServer.force_draw(false) # an occluded window would otherwise keep an old frame
			vp.get_texture().get_image().save_png("%s/%s%s.png" % [out, id, "" if n == 1 else "_%d" % k])
		p.queue_free(); if man: man.queue_free()
		await get_tree().process_frame
	print("shots ", ids.size())
func _bounds(p: Node3D) -> AABB:
	var b := AABB(); var first := true
	for m: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false): var a := m.transform * m.mesh.get_aabb(); b = a if first else b.merge(a); first = false
	return b
func _stage(size: Vector2i, dark: bool) -> void:
	vp = SubViewport.new(); vp.size = size; vp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X; vp.own_world_3d = true; vp.positional_shadow_atlas_size = 4096; add_child(vp)
	var sky := Sky.new(); var sm := ShaderMaterial.new(); var sh := Shader.new(); 
	sh.code = "shader_type sky; float panel(vec3 d, vec3 n, vec3 u, vec2 s){ float k=dot(d,n); if(k<=0.0) return 0.0; vec3 p=d/k; vec3 v=cross(n,u); vec2 q=abs(vec2(dot(p,v),dot(p,u)))-s; return smoothstep(0.04,-0.04,max(q.x,q.y)); } void sky(){ vec3 d=EYEDIR; vec3 c=mix(vec3(0.16,0.16,0.155),vec3(0.42,0.43,0.43),smoothstep(-0.2,0.7,d.y)); c+=vec3(3.4,3.5,3.4)*panel(d,normalize(vec3(-0.75,0.7,-0.6)),normalize(vec3(0.0,0.6,-0.7)),vec2(0.42,0.22)); c+=vec3(1.5,1.5,1.55)*panel(d,normalize(vec3(0.95,0.35,-0.1)),vec3(0,1,0),vec2(0.2,0.6)); c+=vec3(1.0,0.98,0.94)*panel(d,normalize(vec3(0.1,0.35,1.0)),vec3(0,1,0),vec2(0.8,0.18)); COLOR=c; }"; sm.shader = sh; sky.sky_material = sm
	env = Environment.new(); env.background_mode = Environment.BG_SKY if not dark else Environment.BG_COLOR; env.background_color = Color(0.60, 0.60, 0.585) if not dark else Color(0.02, 0.022, 0.022); env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.95 if not dark else 0.16; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.15; env.ssao_enabled = true; env.ssao_radius = 0.35; env.ssao_intensity = 1.6; env.ssil_enabled = true
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var k := SpotLight3D.new(); k.name = "Key"; k.shadow_enabled = true; k.spot_angle = 38; k.light_size = 0.12; k.light_color = Color(1.0, 0.985, 0.95); k.spot_attenuation = 1.0; k.shadow_blur = 1.5; vp.add_child(k)
	var f := MeshInstance3D.new(); f.name = "Floor"; var pm := PlaneMesh.new(); pm.size = Vector2(40, 40); f.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.42, 0.42, 0.41) if not dark else Color(0.2, 0.21, 0.2); fm.roughness = 0.75; f.material_override = fm; vp.add_child(f)
	cam = Camera3D.new(); cam.fov = 28; vp.add_child(cam); cam.current = true
func _man() -> Node3D:
	var r := Node3D.new(); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.30, 0.33, 0.36); m.roughness = 0.9
	for q: Array in [[0.105, 0.24, Vector3(0, 1.67, 0)], [0.17, 0.66, Vector3(0, 1.18, 0)], [0.085, 0.92, Vector3(-0.1, 0.46, 0)], [0.085, 0.92, Vector3(0.1, 0.46, 0)], [0.055, 0.68, Vector3(-0.24, 1.12, 0)], [0.055, 0.68, Vector3(0.24, 1.12, 0)]]:
		var i := MeshInstance3D.new(); var c := CapsuleMesh.new(); c.radius = q[0]; c.height = q[1]; i.mesh = c; i.position = q[2]; i.material_override = m; r.add_child(i)
	return r
