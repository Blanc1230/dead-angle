extends RefCounted
## Parts of WARD 17 the common assembler does not know: own materials, special glass, curtains, printed signs, stains,
## failing tubes, wall switches with their lamps, seats, and the city outside.
var mr: MapRoot
var own: Callable
var ents: Dictionary
var node: Node3D
const DIR := "res://maps/ward17/"
const DECALS := "res://assets/textures/decals/"
static func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])

func build(root: MapRoot, e: Dictionary, g: RefCounted, o: Callable) -> void:
	mr = root; own = o; ents = e; node = Node3D.new(); own.call(mr, node, "Dressing")
	_materials(g); _panes(e.get("panes", [])); _curtains(e.get("curtains", [])); _signs(e.get("signs", [])); _stains(e.get("stains", [])); _props(e.get("props", [])); _flickers(e.get("flickers", [])); _doors(); _city()
func finish(root: MapRoot) -> void:
	for o in _keep_out: o.free()
	_look_for_lamps(); root.tree_exited.connect(_switches, CONNECT_ONE_SHOT)       # LightSwitch changes its lamps in _ready, so it may only join once the map has left the tree

func _materials(g: RefCounted) -> void:
	for mi: MeshInstance3D in mr.get_node("Geometry").find_children("G_*", "MeshInstance3D", false, false):
		for i in mi.mesh.get_surface_count():
			var n := (mi.mesh as ArrayMesh).surface_get_name(i)
			if n.begins_with("w17_"): var m := load(DIR + "mat/%s.tres" % n) as Material; mi.mesh.surface_set_material(i, m); g.get(&"missing").erase(n); g.get(&"cache")[n] = m
		if String(mi.name) in ["G_outskirts_detail", "G_roof", "G_hangers_detail"]: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _panes(list: Array) -> void:
	var plain: Script = load("res://interact/breakable_glass.gd"); var frost: Script = load(DIR + "frosted_pane.gd"); var p: Node3D = mr.get_node("Interactive")
	for e: Dictionary in list:
		var n := Node3D.new(); n.set_script(frost if e.kind == "frosted" else plain); n.set(&"size", Vector2(e.w, e.h)); n.position = _v(e.pos); n.rotation.y = deg_to_rad(e.yaw)
		match e.kind:
			"wired": n.set(&"wired", true); n.set(&"dirt", 0.4)
			"dirty": n.set(&"dirt", 0.75)
			"clear": n.set(&"dirt", 0.3)
			"frosted": n.set(&"pane_material", load("res://materials/glass_frosted.tres"))
		own.call(p, n, "Pane")

func _curtains(list: Array) -> void:
	for e: Dictionary in list:
		var c := Node3D.new(); c.set_script(load(DIR + "ward_curtain.gd")); c.set(&"size", Vector2(e.w, e.h)); c.set(&"track_height", e.track); c.set(&"gathered", e.gathered); c.set(&"gather_side", int(e.side)); c.set(&"tint", Color(e.tint[0], e.tint[1], e.tint[2])); c.set(&"net_height", 0.42)
		c.position = _v(e.pos); c.rotation.y = deg_to_rad(e.yaw); own.call(mr.get_node("Interactive"), c, "Curtain")

## Printed sheets and plates; yaw is the direction the print looks at.
func _signs(list: Array) -> void:
	var mats := {}; var meshes := {}
	for e: Dictionary in list:
		if not mats.has(e.tex):
			var m := StandardMaterial3D.new(); var t := load(DIR + "tex/%s.png" % e.tex) as Texture2D; m.albedo_texture = t; m.roughness = 0.62; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if e.d == 0.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA        # painted on the wall. Not `t.has_alpha()`: an imported texture always says no
			if e.glow > 0.0: m.emission_enabled = true; m.emission_texture = t; m.emission_energy_multiplier = e.glow
			mats[e.tex] = m
		var key := "%s_%.3f_%.3f_%.3f" % [e.tex, e.w, e.h, e.d]
		if not meshes.has(key):
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var x: float = e.w * 0.5; var y: float = e.h * 0.5; var z: float = -maxf(e.d, 0.0015)
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]: st.set_normal(Vector3.FORWARD); st.set_uv(Vector2(0.5 - c.x * 0.5, 0.5 - c.y * 0.5)); st.add_vertex(Vector3(c.x * x, c.y * y, z))
			st.generate_tangents(); st.set_material(mats[e.tex]); var am := st.commit()
			if e.d > 0.0:
				var b := BoxMesh.new(); b.size = Vector3(e.w, e.h, e.d); var bt := SurfaceTool.new(); bt.append_from(b, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0, -e.d * 0.5 + 0.0006))); bt.set_material(load("res://materials/plastic_white.tres")); bt.commit(am)
			meshes[key] = am
		var mi := MeshInstance3D.new(); mi.mesh = meshes[key]; mi.position = _v(e.pos); mi.rotation.y = deg_to_rad(e.yaw); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; mi.visibility_range_end = clampf(e.w * 45.0, 10.0, 60.0); own.call(node, mi, "Sign")

func _stains(list: Array) -> void:
	for e: Dictionary in list:
		var base: String = DECALS + e.tex; if not ResourceLoader.exists(base + "_c.webp"): push_error("decal %s is missing" % e.tex); continue
		var d := Decal.new(); d.texture_albedo = load(base + "_c.webp")
		if ResourceLoader.exists(base + "_n.webp"): d.texture_normal = load(base + "_n.webp")
		if ResourceLoader.exists(base + "_orm.webp"): d.texture_orm = load(base + "_orm.webp")
		var yaw := deg_to_rad(e.yaw)
		match e.on:
			"floor": d.basis = Basis(Vector3.UP, yaw)
			"ceil": d.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.LEFT, Vector3.DOWN, Vector3.BACK)
			_: var n := Vector3(-sin(yaw), 0, -cos(yaw)); d.basis = Basis(n.cross(Vector3.DOWN), n, Vector3.DOWN)
		d.size = Vector3(e.w, 0.16, e.h); d.position = _v(e.pos); d.modulate = Color(e.tint[0], e.tint[1], e.tint[2], e.a); d.normal_fade = 0.4; d.upper_fade = 0.05; d.lower_fade = 0.05
		d.distance_fade_enabled = true; d.distance_fade_begin = 13.0; d.distance_fade_length = 4.0; own.call(node, d, "Stain")

func _nearest(at: Vector3, kinds: Array, reach := 0.4) -> Node3D:
	var best: Node3D = null; var bd := reach
	for n: Node3D in mr.get_node("Props").get_children():
		var id := n.scene_file_path.get_file()
		if kinds.any(func(k: String) -> bool: return id.begins_with(k)) and n.position.distance_to(at) < bd: bd = n.position.distance_to(at); best = n
	return best
func _flickers(list: Array) -> void:
	for e: Dictionary in list:
		var at := _v(e.pos); var f := Node3D.new(); f.set_script(load(DIR + "tube_flicker.gd")); f.position = at; own.call(node, f, "FailingTube"); var lamp: Light3D = null
		for l: Light3D in mr.get_node("Lights").get_children(): if l.position.distance_to(at) < 0.05: lamp = l
		var p := _nearest(at, ["troffer_120", "batten_125"]); if lamp == null or p == null: push_error("a failing tube has no lamp at %s" % at); continue
		f.set(&"lamp", lamp); f.set(&"tube", p.find_children("*", "MeshInstance3D", true, false)[0])

## Furniture: which pieces take part in the bake and how finely, how far they are drawn, and lamps whose louvres catch their own light.
const LIT := {"hospital_bed_": 0.6, "exam_couch": 0.7, "operating_table": 0.7, "nursing_station": 0.8, "reception_counter": 0.7, "waiting_chairs_": 0.55, "ward_desk": 0.65, "lockers_4": 0.55, "kitchenette": 0.7, "boiler": 0.6, "electrical_cabinet": 0.5, "stretcher": 0.5, "medicine_cabinet": 0.5, "scrub_sink": 0.7, "worktop_": 0.6, "vending_machine_window": 0.6, "filing_cabinet_": 0.6, "elevator_doors": 0.6, "anaesthesia": 0.5, "air_handling": 0.5, "toilet_ward": 0.6}
## Surfaces that catch the light of their own lamp: [prop, surface name] -> [colour, energy].
const GLOW := {"troffer_120_lit/alu": [Color(0.90, 0.96, 1.0), 0.20], "troffer_120_lit/enamel_white": [Color(0.90, 0.96, 1.0), 1.25], "batten_125_lit/enamel_white": [Color(0.90, 0.96, 1.0), 0.5], "surgical_lamp/lens": [Color(1.0, 0.98, 0.93), 6.0], "emergency_light/lit_diffuser": [Color(1.0, 0.80, 0.52), 3.4], "ph_bulkhead_lamp/ph_industrial_wall_lamp_glass": [Color(1.0, 0.76, 0.46), 4.0]}
var _glowing := {}
func _glow_of(key: String) -> Material:
	if not _glowing.has(key): var g := StandardMaterial3D.new(); g.resource_name = key.get_slice("/", 1) + "_lit"; g.albedo_color = Color(0.62, 0.62, 0.60); g.roughness = 0.5; g.emission_enabled = true; g.emission = GLOW[key][0]; g.emission_energy_multiplier = GLOW[key][1]; _glowing[key] = g
	return _glowing[key]
## MapRoot.room_at needs the tree, which the map has not entered yet.
func _room_of(p: Vector3) -> RoomVolume:
	var best: RoomVolume = null
	for r in mr.rooms: if AABB(r.position - r.size * 0.5, r.size).has_point(p) and (best == null or r.volume() < best.volume()): best = r
	return best
## Light things on tables, and a few on the floor, are real rigid bodies. Heavier loose furniture stands still, and the
## navigation goes round it. Chairs that somebody sits on stop the player only, or the sitter could never get up.
const LOOSE_FLOOR: Array[String] = ["wet_floor_sign", "waiting_chair_loose", "oxygen_cylinder_small", "cardboard_box_open"]
var _keep_out: Array[Node] = []
func _bodies(n: Node3D, id: String, seat: bool) -> void:
	var all := n.find_children("*", "StaticBody3D", true, false); var table := String(n.get_meta(&"mount", "floor")) == "table"
	if seat: for b: StaticBody3D in all: b.collision_layer = Layers.ENEMY
	elif ["ceiling_open", "batten_125_fallen", "smoke_detector", "troffer_120_hanging"].any(func(k: String) -> bool: return id.begins_with(k)): for b: StaticBody3D in all: b.collision_layer = 0        # wires and dangling parts
	elif bool(n.get_meta(&"movable", false)) and not all.is_empty() and (table or LOOSE_FLOOR.any(func(k: String) -> bool: return id.begins_with(k))): _loosen(n, all, table)
	else:
		for b: StaticBody3D in all: if b.collision_layer == Layers.PROP: b.collision_layer = Layers.WORLD
		var m := n.find_children("*", "MeshInstance3D", true, false); if table or all.is_empty() or m.is_empty() or String(n.get_meta(&"mount", "floor")) != "floor": return
		var box := (m[0] as MeshInstance3D).mesh.get_aabb(); if box.size.y > 0.05 and box.size.y < 0.34: _avoid(n.position, n.rotation.y, Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(0.3))        # low enough to be taken for a step
func _loosen(n: Node3D, all: Array, table: bool) -> void:
	var r := RigidBody3D.new(); r.set_script(load("res://interact/physics_prop.gd")); r.set(&"kind", "custom"); r.mass = n.get_meta(&"mass", 0.5); r.transform = n.transform; r.sleeping = true; r.set_meta(&"surface", (all[0] as Node).get_meta(&"surface", &"plastic")); own.call(mr.get_node("Interactive"), r, String(n.name)); var box := AABB(); var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var c := MeshInstance3D.new(); c.mesh = m.mesh; c.transform = m.transform; c.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; c.visibility_range_end = m.visibility_range_end; c.visibility_range_end_margin = 0.6; c.cast_shadow = m.cast_shadow; own.call(r, c, "Mesh"); var b := m.transform * m.mesh.get_aabb(); box = b if first else box.merge(b); first = false
	for s: StaticBody3D in all: for q in s.get_children(): if q is CollisionShape3D: var c := CollisionShape3D.new(); c.shape = (q as CollisionShape3D).shape; c.transform = s.transform * (q as CollisionShape3D).transform; own.call(r, c, "Shape")
	if not table: _avoid(n.position, n.rotation.y, Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(0.36))
	n.free()
## A hole in the navigation mesh, needed only while it is baked. area: x and z around `at`, turned by yaw.
func _avoid(at: Vector3, yaw: float, area: Rect2) -> void:
	var o := NavigationObstacle3D.new(); o.avoidance_enabled = false; o.affect_navigation_mesh = true; o.carve_navigation_mesh = true; o.height = 1.0; o.vertices = PackedVector3Array([Vector3(area.position.x, 0, area.position.y), Vector3(area.end.x, 0, area.position.y), Vector3(area.end.x, 0, area.end.y), Vector3(area.position.x, 0, area.end.y)])
	o.position = at - Vector3.UP * 0.1; o.rotation.y = yaw; own.call(mr.get_node("Props"), o, "KeepOut"); _keep_out.append(o)
## An open leaf with a glazed panel stands square to its wall; nobody should plan a way through it.
func _doors() -> void:
	for d: Door in mr.doors:
		if d.style not in ["hospital", "hospital_double"]: continue
		var w := d.leaf_width; var two := d.style == "hospital_double"; var hand := 1.0 if d.hinge_left else -1.0
		for h: float in ([-1.0, 1.0] if two else [-hand]): var x := h * (w * 0.5 - 0.03); var long := w * (0.5 if two else 1.0); _avoid(d.position, d.rotation.y, Rect2(x - 0.31, -long - 0.12, 0.62, long - 0.06))
func _props(list: Array) -> void:
	var i := 0; var seats: Array[Vector3] = []; for e: Dictionary in list: if e.get("seat", false): seats.append(_v(e.pos))
	for n: Node3D in mr.get_node("Props").get_children():
		i += 1; var id := n.scene_file_path.get_file().get_basename(); var fine := 0.0; for k: String in LIT: if id.begins_with(k): fine = LIT[k]
		if id in ["hospital_bed_tilted", "stretcher_sheet"]: fine = 0.0        # a hanging sheet is seen from both sides, a lightmap knows only one
		var room := _room_of(n.position + Vector3.UP * 0.4); var open := room == null or room.exterior or String(room.room_id).left(2) in ["mc", "uc", "sc", "bc", "ve"] or room.room_id in [&"hall", &"aisle", &"lobby", &"lobu"]
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.set_instance_shader_parameter(&"wear_seed", fmod(i * 3.7, 10.0))
			if fine > 0.0 and mi.gi_mode == GeometryInstance3D.GI_MODE_STATIC: mi.gi_lightmap_texel_scale = fine
			elif mi.gi_mode == GeometryInstance3D.GI_MODE_STATIC: mi.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			if id.begins_with("troffer_") or id.begins_with("batten_") or id.begins_with("ceiling_lamp"): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF        # a failing tube changes its material; as a caster it would make every lamp in reach redraw
			if not open: mi.visibility_range_end = minf(mi.visibility_range_end, Vector2(room.size.x, room.size.z).length() + 5.0)
			for s in mi.mesh.get_surface_count():
				var m := mi.get_active_material(s); var key := "%s/%s" % [id, m.resource_name if m else ""]; if GLOW.has(key): mi.set_surface_override_material(s, _glow_of(key))
		_bodies(n, id, seats.any(func(p: Vector3) -> bool: return p.distance_to(n.position) < 0.01))
	for l: Light3D in mr.get_node("Lights").get_children(): if l is SpotLight3D and "attery" in String(l.name): (l as SpotLight3D).spot_angle_attenuation = 2.2        # reflectors of battery lamps have no hard rim

func _switches() -> void:
	_hold_lamps()
	for e: Dictionary in ents.get("wall_switches", []):
		var s := (load("res://interact/light_switch.tscn") as PackedScene).instantiate() as LightSwitch; var id := StringName(e.room); s.position = _v(e.pos); s.rotation.y = deg_to_rad(e.yaw); s.start_on = e.on; s.fluorescent = true
		var ls: Array[Light3D] = []; for l: Light3D in mr.get_node("Lights").find_children("*", "Light3D", true, false): if l.get_meta(&"switch", &"") == id and l.light_bake_mode != Light3D.BAKE_STATIC: ls.append(l)
		var em: Array[GeometryInstance3D] = []; var g := mr.get_node("Geometry").get_node_or_null("G_led_%s_detail" % id) as GeometryInstance3D; if g: em.append(g)
		for p: Dictionary in ents.get("props", []):
			if p.get("switch", "") == e.room: var n := _nearest(_v(p.pos), ["troffer_120", "batten_125", "surgical"], 0.05); if n: for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): em.append(mi)
		for r in mr.rooms: if r.room_id == id: s.room = r
		s.lights = ls; s.emissive = em; own.call(mr.get_node("Interactive"), s, "Switch"); if ls.is_empty(): print("ASSEMBLE switch without live lights in ", id)

## From which rooms can the light of a lamp be seen? Points where its light lands are tested against eyes on a grid in every
## room and in every doorway.
var _live: Array[Light3D] = []
var _seen: Dictionary[StringName, PackedInt32Array] = {}
func _look_for_lamps() -> void:
	var space := mr.get_world_3d().direct_space_state; var ray := PhysicsRayQueryParameters3D.new(); ray.collision_mask = Layers.WORLD; var eyes := {}; var hit := func(a: Vector3, b: Vector3) -> Dictionary: ray.from = a; ray.to = b; return space.intersect_ray(ray)
	for l: Light3D in mr.get_node("Lights").get_children(): if l.visible and l.light_bake_mode != Light3D.BAKE_STATIC: _live.append(l)
	for r in mr.rooms:
		var L := PackedVector3Array(); var nx := maxi(2, ceili(r.size.x / 1.5)); var nz := maxi(2, ceili(r.size.z / 1.5))
		for i in nx: for j in nz: for h: float in [1.1, 1.65]: L.append(r.position + Vector3((i + 0.5) / nx - 0.5, 0, (j + 0.5) / nz - 0.5) * r.size * Vector3(0.94, 0, 0.94) + Vector3.UP * (h + 0.1 - r.size.y * 0.5))
		if String(r.room_id).left(2) in ["sa", "sb"]: for z: float in [-2.2, -1.0, 0.2, 1.4, 2.3]: for x: float in [-0.7, 0.7]: L.append(r.position + Vector3(x, 0.4, z)); L.append(r.position + Vector3(x, 1.3, z))
		eyes[r.room_id] = L; _seen[r.room_id] = PackedInt32Array()
	for w: Dictionary in ents.get("ways", []): if eyes.has(StringName(w.room)): (eyes[StringName(w.room)] as PackedVector3Array).append(_v(w.pos))
	for k in _live.size():
		var l := _live[k]; var o := l.position; var reach := 6.0; var cone := PI; if l is SpotLight3D: reach = (l as SpotLight3D).spot_range; cone = deg_to_rad((l as SpotLight3D).spot_angle)
		elif l is OmniLight3D: reach = (l as OmniLight3D).omni_range
		var spots := PackedVector3Array([o])
		for i in 26: var y := 1.0 - (i + 0.5) / 26.0 * (1.0 - cos(cone)); var a := i * 2.39996; var s := sqrt(maxf(1.0 - y * y, 0.0)); var d := (l.basis * Vector3(cos(a) * s, sin(a) * s, -y)).normalized(); var h: Dictionary = hit.call(o + d * 0.06, o + d * reach); spots.append((h.position as Vector3) - d * 0.05 if h else o + d * reach * 0.9)
		var fade := l.distance_fade_begin + l.distance_fade_length
		for id: StringName in eyes:
			var found := false
			for p: Vector3 in eyes[id]:
				if p.distance_to(o) > fade: continue
				for q in spots: if (hit.call(p, q) as Dictionary).is_empty(): found = true; break
				if found: break
			if found: _seen[id].append(k)
func _hold_lamps() -> void:
	var z := Node.new(); z.set_script(load(DIR + "lamp_zones.gd")); own.call(mr, z, "LampZones"); var L := mr.get_node("Lights"); var holders: Array[Node3D] = []; var most := 0
	for l in _live: var h := Node3D.new(); own.call(L, h, String(l.name) + "Zone"); L.remove_child(l); h.add_child(l); l.owner = mr; holders.append(h)
	z.set(&"lamps", holders); z.set(&"seen", _seen); for id in _seen: most = maxi(most, _seen[id].size())
	print("INFO lamps: %d live, at most %d seen from one room" % [_live.size(), most])

## Neighbouring blocks at real distance, all inside the 400 m the player's camera sees.
func _city() -> void:
	var sky := (load("res://materials/sky/skyline_predawn.tscn") as PackedScene).instantiate(); var mats: Array[Material] = []
	for c in sky.get_children(): if c is MultiMeshInstance3D: var m := (c as MultiMeshInstance3D).material_override as ShaderMaterial; if m and m.get_shader_parameter(&"bay") != null: mats.append(m)
	sky.free(); var r := RandomNumberGenerator.new(); r.seed = 17; var box := BoxMesh.new()
	for i in 34:
		var a := i * TAU / 34.0 + r.randf_range(-0.05, 0.05); var near := i % 3 == 0; var d := r.randf_range(62.0, 92.0) if near else r.randf_range(120.0, 330.0); var w := r.randf_range(18.0, 34.0); var h := r.randf_range(14.0, 26.0) if near else r.randf_range(30.0, 110.0)
		var mi := MeshInstance3D.new(); mi.mesh = box; var m := (mats[r.randi() % mats.size()] as ShaderMaterial).duplicate() as ShaderMaterial; m.set_shader_parameter(&"seed", float(i) * 7.3); m.set_shader_parameter(&"haze_color", Vector3(0.062, 0.078, 0.094)); m.set_shader_parameter(&"haze_sun", Vector3(0.062, 0.078, 0.094)); m.set_shader_parameter(&"haze_density", 0.0030); m.set_shader_parameter(&"lit", 0.26); mi.material_override = m
		mi.transform = Transform3D(Basis(Vector3.UP, snappedf(r.randf() * 0.5, 0.1)).scaled_local(Vector3(w, h, r.randf_range(14.0, 26.0))), Vector3(28.0 + cos(a) * d * 1.15, h * 0.5 - 0.3, 14.0 + sin(a) * d)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; own.call(node, mi, "Block")
