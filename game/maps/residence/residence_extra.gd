extends RefCounted
## Residence-only parts of the assembly: planting, landscape, rain, fire, lightning, footprints.
var mr: MapRoot
var own: Callable
var geo: RefCounted
var flora: Dictionary
var node: Node3D
const TEX := "res://maps/residence/tex/"

func build(root: MapRoot, ents: Dictionary, g: RefCounted, o: Callable) -> void:
	mr = root; own = o; geo = g; node = Node3D.new(); own.call(mr.get_node("Geometry"), node, "Outdoors")
	_materials(); var doc := ProjectSettings.globalize_path("res://").path_join("../build/world/residence/flora"); flora = geo.meshes(doc + "/geometry.glb", (JSON.parse_string(FileAccess.get_file_as_string(doc + "/map.json")) as Dictionary).meshes)
	for t: Dictionary in ents.get("trees", []):
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(t.yaw)).scaled(Vector3.ONE * t.scale), _v(t.pos)); _mesh(flora["maple_wood~"], xf, "Tree", GeometryInstance3D.SHADOW_CASTING_SETTING_ON); _mesh(flora["maple_leaf~"], xf, "Leaves")
		# moving leaves would redraw every shadow map each frame, so a still copy casts for them
		var still := StandardMaterial3D.new(); still.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; still.alpha_scissor_threshold = 0.42; still.albedo_texture = load(TEX + "maple_c.png"); still.cull_mode = BaseMaterial3D.CULL_DISABLED; _mesh(flora["maple_leaf~"], xf, "LeafShadow", GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY).material_override = still
	var groups := {}
	for p: Dictionary in ents.get("plants", []):
		var pick: Array = {"fern": ["fern_a~", "fern_b~"], "grass": ["grass_a~", "grass_b~"], "hosta": ["fern_a~", "grass_b~"]}[p.kind]; var k: String = pick[int(absf(p.pos[0] * 100.0)) % 2]
		if not groups.has(k): groups[k] = []
		groups[k].append(Transform3D(Basis(Vector3.UP, deg_to_rad(p.yaw)).scaled(Vector3.ONE * p.scale), _v(p.pos)))
	for b: Dictionary in ents.get("boulders", []):
		var k := "boulder_a~" if int(b.yaw) % 2 else "boulder_b~"
		if not groups.has(k): groups[k] = []
		groups[k].append(Transform3D(Basis(Vector3.UP, deg_to_rad(b.yaw)).scaled(Vector3.ONE * b.r), _v(b.pos)))
	for k: String in groups: _multi(flora[k], groups[k], k.trim_suffix("~").capitalize().replace(" ", ""), 26.0)
	_mirrors(ents.get("glass", [])); _curtains(ents.get("curtains", [])); _loose(); _things(); _litter(ents.get("litter", [])); _landscape(); _rain(ents.get("rain", [])); _fire(ents.get("fires", [])); _prints(ents.get("footprints", []))
	var l := MapLightning.new(); l.light_color = Color(0.72, 0.82, 1.0); l.rotation_degrees = Vector3(-24, 180, 0); l.shadow_enabled = true; l.light_bake_mode = Light3D.BAKE_DISABLED; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = 45.0; l.environment = load("res://maps/residence/environment.tres"); l.visible = false; own.call(mr, l, "Lightning")

static func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])

## What the panes mirror at night. A window in the facade stands further out than the wall, so the box of the room's reflection
## probe grows until it reaches past the pane; outside of it glass mirrors the sky. The floor lamp stands between the glass wall
## and the probe, which therefore cannot show it there: the panes of that room draw its shade themselves.
func _mirrors(list: Array) -> void:
	var own_glass := {}
	for n: Node3D in mr.get_node("Props").get_children():
		if n.scene_file_path.get_file() != "floor_lamp_arc.tscn": continue
		var m := (load("res://materials/arch_glass_rain.tres") as ShaderMaterial).duplicate() as ShaderMaterial; var c := n.position + Vector3.UP * 1.405; var linen: BaseMaterial3D = null
		var mesh := (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh; for i in mesh.get_surface_count(): if mesh.surface_get_material(i).resource_name == "shade_linen": linen = mesh.surface_get_material(i)
		var l := linen.emission.srgb_to_linear() * linen.emission_energy_multiplier; m.set_shader_parameter(&"shade", Vector4(c.x, c.y, c.z, 0.2)); m.set_shader_parameter(&"shade_glow", Vector4(l.r, l.g, l.b, 0.135)); own_glass["living"] = m
	for e: Dictionary in list:
		var p := mr.get_node("Probes/Probe_" + String(e.rooms[0])) as ReflectionProbe; var at := _v(e.pos); var eye := p.position + p.origin_offset; var lo := p.position - p.size * 0.5; var hi := p.position + p.size * 0.5
		var i := 2 if e.yaw == 0 else 0; var past: float = at[i] + signf(at[i] - p.position[i]) * 0.1; lo[i] = minf(lo[i], past); hi[i] = maxf(hi[i], past); p.size = hi - lo; p.position = (lo + hi) * 0.5; p.origin_offset = eye - p.position
		if e.breakable and own_glass.has(e.rooms[0]): for g: Node3D in mr.get_node("Interactive").get_children(): if g is BreakableGlass and g.position.distance_to(at) < 0.01: g.set(&"pane_material", own_glass[e.rooms[0]])

## Live cloth is built when the game starts, so the bake meets a still sheet in its place.
func _curtains(list: Array) -> void:
	for e: Dictionary in list:
		var c := Node3D.new(); c.set_script(load("res://maps/residence/drape.gd")); c.position = _v(e.pos); c.rotation.y = deg_to_rad(e.yaw); c.set(&"size", Vector2(e.w, e.track - 0.012)); c.set(&"track_height", e.track); c.set(&"gathered", e.gathered); c.set(&"gather_side", int(e.side)); c.set(&"tint", Color(0.66, 0.62, 0.57)); c.set(&"net_height", 0.0); c.set(&"translucency", 0.1); own.call(mr.get_node("Interactive"), c, "Curtain")
		var w: float = e.w * (1.0 - 0.8 * e.gathered); var b := BoxMesh.new(); b.size = Vector3(w, e.track - 0.012, 0.1); b.add_uv2 = true; var mi := MeshInstance3D.new(); mi.mesh = b; mi.position = c.transform * Vector3(e.side * (e.w - w) * 0.5, b.size.y * 0.5 + 0.012, 0); mi.rotation.y = c.rotation.y; mi.set_script(load("res://maps/_build/bake_only.gd")); mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC; own.call(mr.get_node("Geometry"), mi, "BakeDrape")

## Light things that stand free on tables, counters and floors are real bodies, as in WARD 17: they can be pushed, shot and knocked over,
## and glass and china break. Only pieces that take their light from the light probes; books and vases in the shelves stay where they are.
const LOOSE := ["bowl_small", "bread_board", "candle_holder", "coffee_table_books", "cutting_board_veg", "espresso_cup", "fruit_bowl", "frying_pan", "jerrycan", "kettle", "knife_block", "magazines_fan", "mug_white", "paint_can", "plate_dinner", "plate_stack", "saucepan", "serving_dish", "soap_bottles", "toiletries", "tumbler", "tumbler_water", "waste_bin", "whisky_bottle", "wine_bottle", "wine_bottle_open", "wine_glass", "wine_glass_fallen", "wine_glass_red"]
var _keep_out: Array[Node] = []
func _loose() -> void:
	for n: Node3D in mr.get_node("Props").get_children():
		var id := n.scene_file_path.get_file().get_basename()
		if id.begins_with("place_setting"): _lay_table(n); continue
		if id not in LOOSE: continue
		var body := n.find_children("*", "StaticBody3D", true, false)[0] as StaticBody3D; var parts := []; var shapes := []; var box := AABB(); var mesh := n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		for c: CollisionShape3D in body.find_children("*", "CollisionShape3D", true, false): shapes.append([c.shape, body.transform * c.transform])
		parts.append([mesh.mesh, mesh.transform]); box = mesh.transform * mesh.mesh.get_aabb(); _body(String(n.name), n.transform, parts, shapes, n.get_meta(&"mass", 0.5), body.get_meta(&"surface", &"plastic"), mesh.visibility_range_end, mesh.cast_shadow)
		if String(n.get_meta(&"mount", "floor")) == "floor":       # what stands on the floor keeps its hole in the navigation mesh, which only exists while that is baked
			var o := NavigationObstacle3D.new(); var a := Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(0.36); o.avoidance_enabled = false; o.affect_navigation_mesh = true; o.carve_navigation_mesh = true; o.height = 1.0; o.vertices = PackedVector3Array([Vector3(a.position.x, 0, a.position.y), Vector3(a.end.x, 0, a.position.y), Vector3(a.end.x, 0, a.end.y), Vector3(a.position.x, 0, a.end.y)])
			o.position = n.position - Vector3.UP * 0.1; o.rotation.y = n.rotation.y; own.call(mr.get_node("Props"), o, "KeepOut"); _keep_out.append(o)
		n.free()
func _body(nm: String, at: Transform3D, parts: Array, shapes: Array, mass: float, surface: StringName, far: float, shadow: int) -> void:
	var r := RigidBody3D.new(); r.set_script(load("res://interact/physics_prop.gd")); r.set(&"kind", "custom"); r.mass = mass; r.transform = at; r.sleeping = true; r.set_meta(&"surface", surface); own.call(mr.get_node("Interactive"), r, nm)
	for p: Array in parts: var m := MeshInstance3D.new(); m.mesh = p[0]; m.transform = p[1]; m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; m.visibility_range_end = far; m.visibility_range_end_margin = 0.6; m.cast_shadow = shadow as GeometryInstance3D.ShadowCastingSetting; own.call(r, m, "Mesh")
	for q: Array in shapes: var c := CollisionShape3D.new(); c.shape = q[0]; c.transform = q[1]; own.call(r, c, "Shape")

## A place at the table is one mesh. It comes apart into the plate with everything on it, the wine glass and the tumbler; the napkin and
## the cutlery beside the plate stay.
var _places := {}
func _lay_table(n: Node3D) -> void:
	var mi := n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D; var id := n.scene_file_path.get_file().get_basename()
	if not _places.has(id):
		var tools := {}
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i); var a := mi.mesh.surface_get_arrays(i); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var split := {}
			for t in range(0, ix.size(), 3):
				var x := (v[ix[t]].x + v[ix[t + 1]].x + v[ix[t + 2]].x) / 3.0; var k := "plate"
				if m.resource_name == "linen_grey": k = "rest"
				elif m.resource_name.begins_with("glass") or m.resource_name.begins_with("liquid"): k = "wine" if x < -0.12 else "water"
				elif m.resource_name == "steel_fine" and absf(x) > 0.14: k = "rest"
				if not split.has(k): split[k] = PackedInt32Array()
				split[k].append_array([ix[t], ix[t + 1], ix[t + 2]])
			for k: String in split:
				if not tools.has(k): tools[k] = ArrayMesh.new()
				a[Mesh.ARRAY_INDEX] = split[k]; var st := SurfaceTool.new(); st.create_from_arrays(a); st.set_material(m); st.deindex(); st.index(); st.commit(tools[k])        # indexed again, so only the vertices in use remain
		_places[id] = tools
	var p: Dictionary = _places[id]
	for q: Array in [["plate", "Plate", 0.45, &"tile"], ["wine", "WineGlass", 0.25, &"glass"], ["water", "Tumbler", 0.3, &"glass"]]:
		var mesh: ArrayMesh = p[q[0]]; var b := mesh.get_aabb(); var foot := Vector3(b.get_center().x, b.position.y, b.get_center().z); var lies: bool = b.size.y < 0.15 and q[0] == "wine"; var shape: Shape3D
		if lies: shape = mesh.create_convex_shape(true, true)
		else: var c := CylinderShape3D.new(); c.radius = (0.135 if q[0] == "plate" else b.size.z * 0.5 - 0.003); c.height = 0.021 if q[0] == "plate" else b.size.y; shape = c
		var at := n.transform * Transform3D(Basis.IDENTITY, foot + Vector3.DOWN * minf(b.position.y, 0.0)); _body(q[1], at, [[mesh, Transform3D(Basis.IDENTITY, -foot)]], [[shape, Transform3D(Basis.IDENTITY, -foot if lies else Vector3.UP * (shape as CylinderShape3D).height * 0.5)]], q[2], q[3], mi.visibility_range_end, mi.cast_shadow)
	mi.mesh = p.rest

## The light probes know little of a lamp right above a table. When a wall switch puts out the live half of pendant and hood, the plates would
## turn black on a table that the other half still lights, so that half has lamps of its own for the things on the table alone.
const THINGS := 1 << 10
func _things() -> void:
	for g: String in ["G_dining_detail", "G_led_dining_detail"]: (mr.get_node("Geometry/" + g) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF        # the lamps sit inside these little housings
	for l: Light3D in mr.get_node("Lights").get_children(): if String(l.name).begins_with("Things"): l.light_cull_mask = THINGS
	for n: Node3D in mr.get_node("Props").get_children() + mr.get_node("Interactive").get_children():
		if AABB(Vector3(15.3, 0.7, 18.2), Vector3(3.2, 0.7, 1.4)).has_point(n.position) or AABB(Vector3(23.7, 0.9, 18.3), Vector3(3.9, 0.7, 1.2)).has_point(n.position): for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false): g.layers |= THINGS

func _materials() -> void:
	var leaf := func(tex: String, p: Dictionary) -> ShaderMaterial:
		var m := ShaderMaterial.new(); m.shader = load("res://maps/shaders/arch_leaf.gdshader")
		if tex and ResourceLoader.exists(TEX + tex): m.set_shader_parameter(&"tex", load(TEX + tex))
		m.set_shader_parameter(&"textured", tex != ""); for k: String in p: m.set_shader_parameter(k, p[k])
		return m
	geo.cache["arch_maple"] = leaf.call("maple_c.png", {tint = Color(0.92, 1.0, 0.72), tint_b = Color(1.0, 0.86, 0.55), sway = 0.018, through = 0.85, gloss = 0.62}); geo.cache["arch_fern"] = leaf.call("fern_c.png", {sway = 0.008, tint_b = Color(0.8, 0.9, 0.7), through = 0.5, gloss = 0.36}); geo.cache["arch_grass"] = leaf.call("", {sway = 0.03, through = 0.5, gloss = 0.4})
	var con := leaf.call("conifer_c.png", {sway = 0.0, through = 0.1, gloss = 0.9, cut = 0.35}) as ShaderMaterial; geo.cache["arch_conifer"] = con
	var bark := StandardMaterial3D.new(); bark.albedo_color = Color(0.085, 0.07, 0.06); bark.roughness = 0.62; bark.uv1_scale = Vector3(3, 3, 1)
	var bn := "res://assets/textures/surf/concrete_cast_n.webp"
	if ResourceLoader.exists(bn): bark.normal_enabled = true; bark.normal_texture = load(bn); bark.normal_scale = 0.9
	geo.cache["arch_bark"] = bark; geo.cache["arch_boulder"] = geo.material("concrete_smooth") if not ResourceLoader.exists("res://materials/arch_boulder.tres") else load("res://materials/arch_boulder.tres")

func _mesh(m: Mesh, t: Transform3D, nm: String, shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.transform = t; mi.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; mi.cast_shadow = shadow; own.call(node, mi, nm); return mi
## Repeated plants. MultiMesh transforms live in the rendering server and are lost when a scene is saved without a
## window, so a few copies become nodes and large groups one merged mesh.
func _multi(m: Mesh, xf: Array, nm: String, far := 0.0) -> void:
	if xf.size() <= 60:
		for t: Transform3D in xf: var mi := _mesh(m, t, nm); mi.visibility_range_end = far
		return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t: Transform3D in xf: for i in m.get_surface_count(): st.append_from(m, i, t)
	st.set_material(m.surface_get_material(0)); _mesh(st.commit(), Transform3D.IDENTITY, nm)

## Fallen maple leaves lying on wet stone.
func _litter(list: Array) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rng := RandomNumberGenerator.new(); rng.seed = 5
	for e: Dictionary in list:
		for i in int(e.n):
			var a := rng.randf() * TAU; var r: float = e.r * sqrt(rng.randf()); var p := _v(e.pos) + Vector3(cos(a) * r, 0.003 + rng.randf() * 0.004, sin(a) * r * e.get("flat", 1.0)); var s := rng.randf_range(0.05, 0.085); var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)); var q := Vector2(rng.randi() % 2, rng.randi() % 2) * 0.5
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: st.set_normal(b.y); st.set_uv(q + c * 0.5); st.add_vertex(p + b * Vector3(c.x - 0.5, 0, c.y - 0.5) * s)
	var m := ShaderMaterial.new(); m.shader = load("res://maps/shaders/arch_leaf.gdshader"); m.set_shader_parameter(&"tex", load(TEX + "leaf_fallen_c.png")); m.set_shader_parameter(&"sway", 0.0); m.set_shader_parameter(&"gloss", 0.18); m.set_shader_parameter(&"tint", Color(0.7, 0.62, 0.55)); m.set_shader_parameter(&"through", 0.0)
	if list.is_empty(): return
	st.set_material(m); _mesh(st.commit(), Transform3D.IDENTITY, "Litter")

## Hillside falling to the south, a dark line of conifers and ridges behind; only silhouettes at this hour.
func _landscape() -> void:
	var noise := FastNoiseLite.new(); noise.seed = 3; noise.frequency = 0.018; noise.fractal_octaves = 4; var hgt := func(x: float, z: float) -> float:
		var d := maxf(maxf(-6.0 - x, x - 46.0), maxf(-8.0 - z, z - 27.5)); var fall := -maxf(0.0, z - 27.0) * 0.16 + maxf(0.0, -8.0 - z) * 0.10; var y := -4.6 + fall * smoothstep(0.0, 12.0, d) + noise.get_noise_2d(x, z) * 5.0 * smoothstep(0.0, 25.0, d)
		return y + 3.6 * smoothstep(3.0, 9.0, -8.0 - z) + maxf(0.0, Vector2(x - 17.0, z - 12.0).length() - 80.0) * (0.17 + 0.10 * noise.get_noise_2d(x * 0.35 + 50.0, z * 0.35))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 72; var ext := 180.0
	var at := func(i: int, j: int) -> Vector3: var u := (i / float(n) - 0.5) * 2.0; var v := (j / float(n) - 0.5) * 2.0; var x := 17.0 + ext * u * (0.25 + 0.75 * absf(u)); var z := 12.0 + ext * v * (0.25 + 0.75 * absf(v)); return Vector3(x, hgt.call(x, z), z)
	for i in n: for j in n: for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]: var p: Vector3 = at.call(i + c.x, j + c.y); st.set_uv(Vector2(p.x, p.z)); st.add_vertex(p)
	st.generate_normals(); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.025, 0.028, 0.022); m.roughness = 0.95; st.set_material(m); _mesh(st.commit(), Transform3D.IDENTITY, "Hillside")
	var rng := RandomNumberGenerator.new(); rng.seed = 9; var xf := []
	while xf.size() < 1100:
		var a := rng.randf() * TAU; var r := 30.0 + 135.0 * sqrt(rng.randf()); var p := Vector3(17.0 + cos(a) * r, 0, 12.0 + sin(a) * r); if p.x > -9 and p.x < 48 and p.z > -11 and p.z < 36: continue
		if p.z > 30.0 and absf(p.x - 14.0) < 16.0 and r < 62.0 and rng.randf() < 0.9: continue        # an open cut towards the valley
		if noise.get_noise_2d(p.x * 1.6 + 20.0, p.z * 1.6) < -0.12: continue
		p.y = hgt.call(p.x, p.z) - 0.4; var h := rng.randf_range(8.0, 17.0); xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(h * rng.randf_range(0.8, 1.1), h, h * rng.randf_range(0.8, 1.1))), p))
	_multi(flora["conifer~"], xf, "Conifers")

## One rain system for the whole estate; its shelter map is stored by `finish`, when colliders are in the world.
func _rain(list: Array) -> void:
	for e: Dictionary in list:
		var r := (load("res://fx/rain.tscn") as PackedScene).instantiate() as RainSystem; r.bounds = AABB(_v(e.pos), _v(e.size)); r.intensity = e.intensity; r.wind = Vector2(e.wind[0], e.wind[1]); r.ambient = Color(e.ambient[0], e.ambient[1], e.ambient[2]); own.call(mr, r, "Rain")
func finish(root: MapRoot) -> void:
	for o in _keep_out: o.free()
	var r := root.get_node_or_null(^"Rain") as RainSystem
	if r: r.occlusion = r.bake()

func _fire(list: Array) -> void:
	for e: Dictionary in list:
		for i in 3:
			var q := QuadMesh.new(); q.size = Vector2(e.width, e.height); var m := ShaderMaterial.new(); m.shader = load("res://maps/shaders/arch_flame.gdshader"); m.set_shader_parameter(&"width", e.width); m.set_shader_parameter(&"height", e.height); m.set_shader_parameter(&"seed", i * 3.7); q.material = m
			_mesh(q, Transform3D(Basis.IDENTITY, _v(e.pos) + Vector3(0, e.height * 0.5, (i - 1) * 0.045)), "Flames")

func _prints(list: Array) -> void:
	if list.is_empty(): return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Dictionary in list:
		var b := Basis(Vector3.UP, deg_to_rad(e.yaw)); var left: bool = e.left
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: st.set_normal(Vector3.UP); st.set_color(Color(1, 1, 1, e.wet)); st.set_uv(Vector2(c.x if left else 1.0 - c.x, c.y)); st.add_vertex(_v(e.pos) + Vector3(0, 0.0015, 0) + b * Vector3((c.x - 0.5) * 0.15, 0, (c.y - 0.5) * 0.31))
	var m := ShaderMaterial.new(); m.shader = load("res://maps/shaders/arch_footprint.gdshader"); m.set_shader_parameter(&"tex", load(TEX + "footprint_c.png")); st.set_material(m); _mesh(st.commit(), Transform3D.IDENTITY, "Footprints")
