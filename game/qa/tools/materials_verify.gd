extends Node
## Contract check: every shared material, decal, sky and downloaded prop loads and carries what other systems read from it.
const NAMES := "concrete_board concrete_smooth concrete_floor walnut_panel walnut_floor plaster_white plaster_warm marble_dark marble_light terrazzo tile_bath tile_wet glass_clear glass_frosted steel_brushed steel_black brass_aged carpet_dark carpet_office vinyl_ward wall_ward_green wall_ward_white tile_ward ceiling_tile asphalt_wet paving_wet soil_garden gravel fabric_linen fabric_wool_grey fabric_curtain leather_black leather_cognac rubber_black plastic_white plastic_black paper paint_door_green metal_painted_grey facade_night facade_dusk"
func run() -> void:
	var bad := 0; var n := 0
	for k in NAMES.split(" "): if not ResourceLoader.exists("res://materials/%s.tres" % k): print("MISSING ", k); bad += 1
	for f in DirAccess.get_files_at("res://materials"):
		if not f.ends_with(".tres") or f.begins_with("arch_"): continue
		var m := load("res://materials/" + f) as Material; n += 1
		if m == null or not Surface.TYPES.has(m.get_meta(&"surface", &"")): print("BAD MATERIAL ", f); bad += 1; continue
		if m is ShaderMaterial:
			for u: Dictionary in (m as ShaderMaterial).shader.get_shader_uniform_list():
				if u.type == TYPE_OBJECT and (m as ShaderMaterial).get_shader_parameter(u.name) == null and not String(u.name) in ["screen", "depth"]: print("NO TEXTURE ", f, " ", u.name); bad += 1
	var idx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/textures/decals/index.json"))
	for k: String in idx: if load("res://assets/textures/decals/%s_c.webp" % k) == null or load("res://assets/textures/decals/%s_orm.webp" % k) == null: print("BAD DECAL ", k); bad += 1
	for k: String in ["dusk", "night", "predawn"]: if load("res://materials/sky/sky_%s.tres" % k) == null or load("res://materials/sky/environment_%s.tres" % k) == null or not (load("res://materials/sky/skyline_%s.tscn" % k) as PackedScene).can_instantiate(): print("BAD SKY ", k); bad += 1
	var props := 0; var tris := 0; var still := 0
	for d in DirAccess.get_directories_at("res://assets/models"):
		if not d.begins_with("ph_"): continue
		var p := (load("res://assets/models/%s/%s.tscn" % [d, d]) as PackedScene).instantiate() as Node3D; props += 1; var mi := p.get_node_or_null("Mesh") as MeshInstance3D; tris += int(p.get_meta(&"tris", 0)); var why := ""
		for k: StringName in [&"size", &"mount", &"tags", &"tris", &"gi"]: if not p.has_meta(k): why += " meta:" + k
		if mi == null or mi.mesh == null: why += " mesh"
		else:
			var st: bool = p.get_meta(&"gi") == "static"; still += int(st)
			for i in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_material(i) == null: why += " material%d" % i
				if st and (mi.mesh as ArrayMesh).surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2 == 0: why += " uv2"
			var s: Vector3 = p.get_meta(&"size"); if (mi.mesh.get_aabb().size - s).length() > 0.02: why += " size %s" % mi.mesh.get_aabb().size
		var b := p.get_node_or_null("Body") as StaticBody3D
		if b and (b.get_child_count() == 0 or not Surface.TYPES.has(b.get_meta(&"surface", &""))): why += " body"
		if why != "": print("BAD PROP ", d, why); bad += 1
		p.free()
	print("VERIFY materials ", n, " decals ", idx.size(), " props ", props, " (", still, " static, ", tris, " tris together) problems ", bad)
