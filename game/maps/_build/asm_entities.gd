extends RefCounted
## Assembler part 2: lights, glass, doors, probes, rooms, markers and environment from map.json.
var mr: MapRoot
var geo: RefCounted
var own: Callable
var log := PackedStringArray()

static func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
static func look(dir: Vector3, up: Variant = null) -> Basis:
	var d := dir.normalized(); var u: Vector3 = up if up is Vector3 and absf((up as Vector3).normalized().dot(d)) < 0.99 else (Vector3.UP if absf(d.y) < 0.98 else Vector3.FORWARD)
	return Basis.looking_at(d, u)

func lights(list: Array) -> Dictionary:
	var c := {bake = 0, hero = 0, live = 0}
	for e: Dictionary in list:
		var l: Light3D; var pos := v3(e.pos); var dir := v3(e.dir)
		match e.type:
			"omni": var o := OmniLight3D.new(); o.omni_range = e.range; o.omni_attenuation = 1.4; l = o
			"spot": var s := SpotLight3D.new(); s.spot_range = e.range; s.spot_angle = e.angle; s.spot_attenuation = 1.4; s.spot_angle_attenuation = 0.7; l = s
			"area": var a := AreaLight3D.new(); a.area_size = Vector2(maxf(e.size[0], 0.02), maxf(e.size[1], 0.02)); a.area_range = e.range; a.area_attenuation = 1.6; l = a
		if e.type != "omni": l.basis = look(dir, v3(e.up) if e.up else null)
		l.position = pos; l.light_color = Color(e.color[0], e.color[1], e.color[2]); l.light_energy = e.energy; l.light_specular = e.spec; l.light_indirect_energy = e.indirect; l.light_volumetric_fog_energy = e.vol; l.shadow_enabled = e.shadow
		l.shadow_bias = 0.03; l.shadow_normal_bias = 1.0
		var live: bool = e.mode != "bake"
		if live:
			if e.soft and e.type != "area": l.light_size = e.soft
			l.shadow_blur = 1.5
			l.light_bake_mode = Light3D.BAKE_DYNAMIC if e.mode == "hero" else Light3D.BAKE_DISABLED
			l.distance_fade_enabled = true; var fd: float = 25.0 * float(e.get("fade", 0.8)); l.distance_fade_begin = fd; l.distance_fade_length = 5.0; l.distance_fade_shadow = fd
			if e.fx == "fire": l.set_script(load("res://maps/fire_light.gd"))
		else: l.light_bake_mode = Light3D.BAKE_STATIC; l.visible = false       # hidden lights are still baked and cost nothing in play
		if e.switch: l.set_meta(&"switch", StringName(e.switch))
		c[e.mode] += 1; own.call(mr.get_node("Lights"), l, ("Bake_" if not live else "") + (e.name if e.name else e.type).capitalize().replace(" ", ""))
	return c

func glass(list: Array) -> int:
	var script: Script = load("res://interact/breakable_glass.gd") if ResourceLoader.exists("res://interact/breakable_glass.gd") else null; var usable := script != null and script.can_instantiate()
	var meshes := {}
	for e: Dictionary in list:
		var wet: bool = e.rain != 0; var mat: Material = geo.material("arch_glass_rain" if wet else "arch_glass"); var size := Vector2(e.w, e.h); var n: Node3D
		if usable and e.breakable: n = Node3D.new(); n.set_script(script); n.set(&"size", size); n.set(&"pane_material", mat); n.set(&"thickness", 0.012)
		else:
			var key := "%.3f_%.3f_%s" % [size.x, size.y, wet]
			if not meshes.has(key): var b := BoxMesh.new(); b.size = Vector3(size.x, size.y, e.thick); b.material = mat; meshes[key] = b
			n = StaticBody3D.new(); (n as StaticBody3D).collision_layer = Layers.GLASS; (n as StaticBody3D).collision_mask = 0; n.set_meta(&"surface", &"glass")
		n.position = v3(e.pos); n.rotation.y = deg_to_rad(e.yaw + (180.0 if e.rain < 0 else 0.0)); own.call(mr.get_node("Interactive"), n, "Glass")
		if n is StaticBody3D and n.get_child_count() == 0:
			var m := MeshInstance3D.new(); m.mesh = meshes["%.3f_%.3f_%s" % [size.x, size.y, wet]]; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own.call(n, m, "Pane")
			var s := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(size.x, size.y, maxf(e.thick, 0.03)); s.shape = bs; own.call(n, s, "Shape")
	return list.size()

func doors(list: Array) -> void:
	var scene: PackedScene = load("res://interact/door.tscn")
	for e: Dictionary in list:
		var d: Node3D = scene.instantiate(); d.position = v3(e.pos); d.rotation.y = deg_to_rad(e.yaw)
		var st: String = {"pivot": "walnut", "steel": "garage_side"}.get(e.style, e.style)
		for kv: Array in [[&"leaf_width", e.w], [&"leaf_height", e.h], [&"style", st], [&"hinge_left", e.hinge_left], [&"locked", e.locked], [&"start_openness", e.open], [&"wall_thickness", e.depth], [&"swing", e.get("swing", "away")], [&"hardware", e.get("hardware", "auto")]]:
			if kv[0] in d: d.set(kv[0], kv[1])
		d.set_meta(&"rooms", PackedStringArray(e.rooms)); own.call(mr.get_node("Interactive"), d, "Door"); mr.doors.append(d)

func rooms(list: Array) -> void:
	for r: Dictionary in list:
		if r.get("volume", true) == false: continue                  # built space that nobody enters, such as the top of a box
		var v := RoomVolume.new(); var lo := Vector3(r.x0 - 0.15, r.y0 - 0.1, r.z0 - 0.15); var hi := Vector3(r.x1 + 0.15, r.y1 + 0.1, r.z1 + 0.15)
		v.room_id = StringName(r.id); v.name_key = StringName(r.get("name", "ROOM_UNKNOWN")); v.size = hi - lo; v.position = (lo + hi) * 0.5; v.reverb = StringName(r.get("reverb", "room_medium")); v.ambience = StringName(r.get("ambience", "")); v.exterior = r.ext
		v.base_light = r.get("light", 0.4); v.dark_light = minf(0.12, v.base_light * 0.4); own.call(mr.get_node("Rooms"), v, String(r.id)); mr.rooms.append(v)
		if r.get("probe", true) and (not r.ext or r.get("probe_ext", false)):
			var p := ReflectionProbe.new(); p.size = Vector3(r.x1 - r.x0, r.y1 - r.y0, r.z1 - r.z0) + Vector3.ONE * (0.0 if r.ext else 0.28);       # full strength on the walls and panes themselves
			p.position = Vector3(r.x0 + r.x1, r.y0 + r.y1, r.z0 + r.z1) * 0.5
			var h := minf(1.5, (r.y1 - r.y0) * 0.5); p.origin_offset = Vector3(0, h - (r.y1 - r.y0) * 0.5, 0); p.box_projection = true; p.interior = not r.ext; p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; p.update_mode = ReflectionProbe.UPDATE_ONCE; p.blend_distance = 0.06 if not r.ext else 0.5; p.max_distance = 40.0
			if r.has("probe_at"): p.origin_offset = v3(r.probe_at) - p.position
			own.call(mr.get_node("Probes"), p, "Probe_" + String(r.id))

## Light probes for characters, weapons and small props: a grid in every room, denser near the floor and eye line.
func light_probes(parent: Node, list: Array) -> int:
	var n := 0
	for r: Dictionary in list:
		var sx: float = r.x1 - r.x0; var sz: float = r.z1 - r.z0; var step := 3.0 if r.ext else 1.7; var nx := maxi(2, int(ceil(sx / step))); var nz := maxi(2, int(ceil(sz / step))); var ys := [0.25, 1.4, 2.25]
		if r.y1 - r.y0 > 4.0: ys.append_array([4.2, r.y1 - r.y0 - 0.5])
		if r.ext: ys = [0.4, 1.8]
		for y: float in ys:
			for i in nx:
				for j in nz:
					var p := LightmapProbe.new(); p.position = Vector3(r.x0 + sx * (i + 0.5) / nx, r.y0 + y, r.z0 + sz * (j + 0.5) / nz); own.call(parent, p, "P"); n += 1
	return n

## Wall switches; call after lights and rooms. Glowing lamp bodies live in meshes called G_led_<room>_detail or are props with the same `switch` as their light.
func switches(list: Array) -> void:
	if not ResourceLoader.exists("res://interact/light_switch.tscn"): return
	for e: Dictionary in list:
		var s := (load("res://interact/light_switch.tscn") as PackedScene).instantiate() as LightSwitch; s.position = v3(e.pos); s.rotation.y = deg_to_rad(e.yaw); s.finish = "steel"; s.start_on = e.on; var id := StringName(e.room)
		var ls: Array[Light3D] = []; for l in mr.get_node("Lights").get_children(): if l.get_meta(&"switch", &"") == id and l.visible: ls.append(l)
		var em: Array[GeometryInstance3D] = []; var g := mr.get_node("Geometry").get_node_or_null("G_led_%s_detail" % id) as GeometryInstance3D
		if g: em.append(g)
		for n in mr.get_node("Props").get_children():
			if n.get_meta(&"switch", &"") != id: continue
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): em.append(mi)
			if n.scene_file_path.get_file().begins_with("batten_"): s.fluorescent = true
		for r in mr.rooms: if r.room_id == id: s.room = r
		s.lights = ls; s.emissive = em; own.call(mr.get_node("Interactive"), s, "Switch"); if ls.is_empty(): print("ASSEMBLE switch without live lights in ", id)

func marker(nm: String, pos: Vector3, yaw: float, pitch := 0.0) -> Marker3D:
	var m := Marker3D.new(); m.position = pos; m.rotation = Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0); return own.call(mr.get_node("Markers"), m, nm)

func markers(e: Dictionary) -> void:
	for m: Dictionary in e.get("sounds", []): var q := SoundEmitter.new(); q.sound = StringName(m.sound); q.volume_db = m.db; q.position = v3(m.pos); own.call(mr.get_node("Markers"), q, "Sound")
	for m: Dictionary in e.get("starts", []): mr.player_starts.append(marker("Start", v3(m.pos), m.yaw))
	for m: Dictionary in e.get("exits", []): mr.extraction_points.append(marker("Exit", v3(m.pos), m.yaw))
	for m: Dictionary in e.get("objectives", []): mr.objective_points.append(marker("Objective", v3(m.pos), m.yaw))
	for m: Dictionary in e.get("cover", []): mr.cover_points.append(marker("Cover", v3(m.pos), m.yaw))
	for m: Dictionary in e.get("cameras", []):
		var k := marker(m.name, v3(m.pos), m.yaw, m.get("pitch", 0.0)); k.set_meta(&"fov", m.get("fov", 62.0)); mr.camera_marks.append(k)
	for m: Dictionary in e.get("marks", []): marker(m.name, v3(m.pos), m.get("yaw", 0.0), m.get("pitch", 0.0))      # named places for the mission logic
	for m: Dictionary in e.get("spawns", []):
		var s := EnemySpawn.new(); s.position = v3(m.pos); s.rotation.y = deg_to_rad(m.yaw); s.room_id = StringName(m.room); s.group = StringName(m.group); s.posture = StringName(m.posture); s.weight = m.get("weight", 1.0); own.call(mr.get_node("Markers"), s, "Wave" if m.get("wave", false) else "Spawn")
		var pts: Array[Marker3D] = []
		for p: Array in m.get("patrol", []): pts.append(marker("Patrol", v3(p), 0.0))
		s.patrol = pts; (mr.wave_spawns if m.get("wave", false) else mr.enemy_spawns).append(s)

func props(list: Array) -> Dictionary:
	var miss := {}
	for e: Dictionary in list:
		var scene: PackedScene = null; var used := ""
		for id: String in ([e.id] if e.id is String else e.id):
			for p: String in ["res://assets/models/%s/%s.tscn" % [id, id], "res://maps/residence/props/%s.scn" % id]:
				if scene == null and ResourceLoader.exists(p): scene = load(p); used = id
		if scene == null: miss[str(e.id)] = miss.get(str(e.id), 0) + 1; continue
		var n: Node3D = scene.instantiate(); n.position = v3(e.pos); n.rotation = Vector3(deg_to_rad(e.get("pitch", 0.0)), deg_to_rad(e.get("yaw", 0.0)), deg_to_rad(e.get("roll", 0.0))); if e.has("scale"): n.scale = Vector3.ONE * e.scale
		own.call(mr.get_node("Interactive" if n is RigidBody3D else "Props"), n, used.capitalize().replace(" ", "")); _light_mode(n, String(e.get("gi", n.get_meta(&"gi", "dynamic"))) == "static")      # gi="dynamic" in a map: a piece that came after the last bake
		if e.get("switch", "") != "": n.set_meta(&"switch", StringName(e.switch))
	return miss

## Projected dirt, paint and wet marks from docs/MATERIAL_CATALOG.md. `on` is the surface: floor, wall (yaw like a wall prop) or ceiling.
var _decal_size := {}
func decals(list: Array) -> int:
	if list.is_empty(): return 0
	var root := own.call(mr, Node3D.new(), "Decals") as Node3D
	if _decal_size.is_empty(): _decal_size = JSON.parse_string(FileAccess.get_file_as_string("res://assets/textures/decals/index.json"))
	for e: Dictionary in list:
		var f := "res://assets/textures/decals/%s_" % e.name; var own_file: bool = e.has("size")      # name = a picture of the map itself, size = [w, h] in metres
		if not ResourceLoader.exists(e.name if own_file else f + "c.webp"): print("MISSING DECAL ", e.name); continue
		var d := Decal.new(); var s: Array = e.size if own_file else _decal_size[e.name].size; var k: Variant = e.get("scale", 1.0); var kx: float = k[0] if k is Array else k; var kz: float = k[1] if k is Array else k; d.size = Vector3(float(s[0]) * kx, e.get("depth", 0.12), float(s[1]) * kz)
		d.texture_albedo = load(e.name if own_file else f + "c.webp"); if ResourceLoader.exists(f + "n.webp"): d.texture_normal = load(f + "n.webp")
		if ResourceLoader.exists(f + "orm.webp"): d.texture_orm = load(f + "orm.webp")
		var turn := Basis(Vector3.UP, deg_to_rad(e.get("yaw", 0.0))); d.basis = {"wall": turn * Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.UP, PI), "ceiling": turn * Basis(Vector3.RIGHT, PI)}.get(e.get("on", "floor"), turn)
		var c: Array = e.get("tint", [1.0, 1.0, 1.0]); d.modulate = Color(c[0], c[1], c[2], e.get("alpha", 1.0)); d.normal_fade = 0.6; d.upper_fade = 0.01; d.lower_fade = 0.01
		var far := clampf(maxf(d.size.x, d.size.z) * 14.0, 8.0, 34.0); d.distance_fade_enabled = true; d.distance_fade_begin = far; d.distance_fade_length = far * 0.25; d.cull_mask = 1; d.position = v3(e.pos); own.call(root, d, String(e.name).get_file().get_basename().capitalize().replace(" ", ""))
	return list.size()

## Static furniture takes part in the bake: its mesh gets lightmap UVs once and is shared by all copies.
## Everything else is lit by the light probes.
var _unwrapped := {}
## A caster whose shader moves it makes every light in reach redraw its shadow map each frame, so it only casts in the bake.
func _moves(mi: MeshInstance3D) -> bool:
	for i in mi.mesh.get_surface_count():
		var m := mi.get_active_material(i) as ShaderMaterial
		if m and m.shader and "TIME" in m.shader.code: return true
	return false
func _light_mode(n: Node3D, stat: bool) -> void:
	var id := n.scene_file_path.get_file().get_basename(); var flat := false
	for k: String in ["books", "art_", "letters", "papers", "rug_", "magazines", "sign_", "bath_mat"]: flat = flat or id.begins_with(k)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null: continue
		var big := mi.mesh.get_aabb().get_longest_axis_size() * n.scale.x; mr.set_editable_instance(n, true)
		mi.visibility_range_end = clampf(big * 30.0 + 5.0, 9.0, 80.0); mi.visibility_range_end_margin = 0.6; if flat or big < 0.13 or _moves(mi): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var am := mi.mesh as ArrayMesh; var ok := stat and am != null and mi.owner != null
		if ok:
			var key := am.get_rid().get_id()
			if not _unwrapped.has(key):
				var ready := am.lightmap_size_hint != Vector2i.ZERO; for i in am.get_surface_count(): ready = ready and bool(am.surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2)
				var res := am
				if not ready:
					res = ArrayMesh.new(); var tris := 0
					for i in am.get_surface_count(): res.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, am.surface_get_arrays(i)); res.surface_set_material(i, am.surface_get_material(i)); tris += am.surface_get_array_index_len(i) / 3
					var e := res.lightmap_unwrap(Transform3D.IDENTITY, 0.045) if tris < 32000 else ERR_SKIP
					if e != OK: res = null
				_unwrapped[key] = res
			var u: ArrayMesh = _unwrapped[key]; ok = u != null
			if ok and u != am: mi.mesh = u
		mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC if ok else GeometryInstance3D.GI_MODE_DYNAMIC
