extends Node
## Lightmap check of the surface shaders. Step 1 (headless is fine): --make   Step 2: tools/gd editor -- -- --bake=res://materials/_bake_test/room.scn
## Step 3 (window): --shot --out=dir   The room mixes every shader family; the red-white pair shows colour bleeding, the panel shows baked emission.
const B = preload("res://qa/tools/materials_booth.gd")
const DIR := "res://materials/_bake_test/"
func run() -> void:
	var A := B.args()
	if A.has("make"): _make(A)
	if A.has("shot"): await _shot(A)
func _wall(root: Node3D, size: Vector2, x: Transform3D, mat: String, name_: String) -> void:
	var am := B.grid_mesh(size, x); var e := am.lightmap_unwrap(Transform3D.IDENTITY, 0.05); if e != OK: print("unwrap ", e)
	var m := MeshInstance3D.new(); m.name = name_; m.mesh = am; am.surface_set_material(0, load("res://materials/%s.tres" % mat)); m.gi_mode = GeometryInstance3D.GI_MODE_STATIC; root.add_child(m); m.owner = root
func _make(A: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR)); var r := Node3D.new(); r.name = "Room"; var H := 2.8; var up := -PI / 2; var set_ := String(A.get("mats", "concrete_board,wall_ward_green,plaster_white,walnut_panel,walnut_floor,ceiling_tile")).split(",")
	var W := 5.0; var D := 6.0
	_wall(r, Vector2(W, H), Transform3D(Basis.IDENTITY, Vector3(0, H / 2, -D / 2)), set_[0], "North"); _wall(r, Vector2(D, H), Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-W / 2, H / 2, 0)), set_[1], "West"); _wall(r, Vector2(D, H), Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(W / 2, H / 2, 0)), set_[2], "East"); _wall(r, Vector2(W, H), Transform3D(Basis(Vector3.UP, PI), Vector3(0, H / 2, D / 2)), set_[3], "South")
	_wall(r, Vector2(W, D), Transform3D(Basis(Vector3.RIGHT, up), Vector3.ZERO), set_[4], "Floor"); _wall(r, Vector2(W, D), Transform3D(Basis(Vector3.RIGHT, -up), Vector3(0, H, 0)), set_[5], "Ceiling"); _wall(r, Vector2(1.2, 0.3), Transform3D(Basis(Vector3.RIGHT, -up), Vector3(0.6, H - 0.02, -0.6)), "light_panel_cool", "Panel"); _wall(r, Vector2(0.9, 0.9), Transform3D(Basis(Vector3.UP, -0.7).rotated(Vector3.RIGHT, 0.0), Vector3(1.4, 0.5, -1.8)), "leather_cognac", "Board")
	var l := AreaLight3D.new(); l.name = "Window"; l.area_size = Vector2(1.6, 1.4); l.area_range = 12; l.light_energy = 1.6; l.light_color = Color(0.75, 0.85, 1.0); l.shadow_enabled = true; l.light_bake_mode = Light3D.BAKE_STATIC; r.add_child(l); l.owner = r; l.look_at_from_position(Vector3(-1.2, 1.5, 2.9), Vector3(0.2, 0.7, -2), Vector3.UP)
	var o := SpotLight3D.new(); o.name = "Lamp"; o.spot_range = 7; o.spot_angle = 48; o.light_energy = 2.4; o.light_color = Color(1, 0.78, 0.55); o.shadow_enabled = true; o.light_bake_mode = Light3D.BAKE_STATIC; r.add_child(o); o.owner = r; o.look_at_from_position(Vector3(1.6, 2.7, -2.0), Vector3(1.5, 0, -2.4), Vector3.UP)
	var lm := LightmapGI.new(); lm.name = "LightmapGI"; lm.quality = LightmapGI.BAKE_QUALITY_MEDIUM; lm.bounces = 4; lm.directional = true; lm.specular_intensity = 1.0; lm.interior = true; lm.environment_mode = LightmapGI.ENVIRONMENT_MODE_DISABLED; lm.use_denoiser = true; r.add_child(lm); lm.owner = r
	var pr := ReflectionProbe.new(); pr.name = "Probe"; pr.size = Vector3(W, H, D); pr.position = Vector3(0, H / 2, 0); pr.interior = true; pr.box_projection = true; pr.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; r.add_child(pr); pr.owner = r
	var ps := PackedScene.new(); ps.pack(r); ResourceSaver.save(ps, DIR + A.get("room", "room") + ".scn"); print("room written")
func _shot(A: Dictionary) -> void:
	var vp := get_viewport(); B.clean_view(vp); var r := (load(DIR + String(A.get("room", "room")) + ".scn") as PackedScene).instantiate(); add_child(r); var we := WorldEnvironment.new(); we.environment = B.environment(0.0); we.environment.background_color = Color.BLACK; we.environment.ssao_enabled = true; add_child(we); var c := Camera3D.new(); add_child(c); c.fov = 72; c.current = true; c.look_at_from_position(Vector3(-1.6, 1.6, 2.5), Vector3(0.5, 1.05, -2.0), Vector3.UP); if A.has("torch"): var t := B.spot(c, c.position, Vector3.ZERO, 5.0, 24); t.transform = Transform3D(Basis.IDENTITY, Vector3(0.15, -0.12, 0)); t.set_meta(&"keep", true); var lm := r.get_node("LightmapGI") as LightmapGI; print("lightmap users ", lm.light_data.get_user_count() if lm.light_data else -1)
	for l: Light3D in r.find_children("*", "Light3D", true, false): l.visible = l.light_bake_mode != Light3D.BAKE_STATIC
	for k in 60: await get_tree().process_frame
	await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_jpg(String(A.get("out", "res://../docs/qa/tmp/materials")) + "/%s.jpg" % A.get("name", "baked"), 0.92); print("light level probe ok")
