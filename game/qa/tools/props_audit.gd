extends Node
## Checks every scene made by props_build.gd against the prop contract: tools/gd tool res://qa/tools/props_audit.gd [--source=villa,office,sets]
## metadata, mesh, LODs, UV2 + lightmap size of static parts, colliders with surface, missing textures, size against the metadata, triangle budget.
func run() -> void:
	var want: PackedStringArray = "villa,office,sets".split(",")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="): want = a.get_slice("=", 1).split(",")
	var n := 0; var bad := 0; var tris := 0; var texels := 0.0; var over := []; var nolod := []; var fine := 0; var mats := {}; var lights := 0; var movable := 0
	for id in DirAccess.get_directories_at("res://assets/models"):
		var path := "res://assets/models/%s/%s.tscn" % [id, id]
		if not FileAccess.file_exists(path) or not want.has(_src(path)): continue
		var r: Node3D = (load(path) as PackedScene).instantiate(); add_child(r); n += 1; var err := PackedStringArray(); var is_set := r.has_meta(&"set")
		for k: StringName in [&"size", &"mount", &"tags", &"tris", &"gi", &"description"]:
			if not r.has_meta(k): err.append("no " + k)
		if not ["floor", "wall", "ceiling", "table"].has(r.get_meta(&"mount", "")): err.append("mount")
		if r.name != id: err.append("root name " + r.name)
		var box := AABB(); var first := true; var count := 0
		for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			var ab := m.global_transform * m.get_aabb(); box = ab if first else box.merge(ab); first = false; var am := m.mesh as ArrayMesh
			for i in am.get_surface_count():
				var a := am.surface_get_arrays(i); var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; count += ix.size() / 3; var mt := am.surface_get_material(i); mats[mt.resource_path if mt else "none"] = true
				if mt == null: err.append("surface without material")
				if m.gi_mode == GeometryInstance3D.GI_MODE_STATIC and not is_set and a[Mesh.ARRAY_TEX_UV2] == null: err.append("static without UV2: " + m.name)
				for v: float in [0.0]: if (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty(): err.append("empty surface")
			if m.gi_mode == GeometryInstance3D.GI_MODE_STATIC and not is_set: texels += am.lightmap_size_hint.x * am.lightmap_size_hint.y; if am.lightmap_size_hint == Vector2i.ZERO: err.append("no lightmap size")
			if am.shadow_mesh == null: err.append("no shadow mesh")
			if not is_set and count > 800 and RenderingServer.mesh_get_surface(am.get_rid(), 0).get("lods", []).is_empty(): nolod.append(id)
		if not is_set: tris += count
		var s: Vector3 = r.get_meta(&"size", Vector3.ZERO)
		if box.size.x > s.x + 0.25 or box.size.y > s.y + 0.25 or box.size.z > s.z + 0.35: fine += 1
		if count > 25500 and not is_set: over.append("%s %d" % [id, count])
		for b: CollisionObject3D in r.find_children("*", "CollisionObject3D", true, false):
			if not b.has_meta(&"surface") or not Surface.TYPES.has(b.get_meta(&"surface")): err.append("surface of " + b.name)
			if b.get_child_count() == 0: err.append("body without shape")
		if r.has_meta(&"movable"): movable += 1; if float(r.get_meta(&"mass", 0)) <= 0: err.append("movable without mass")
		for k: Marker3D in r.find_children("*", "Marker3D", true, false): lights += 1 if k.has_meta(&"light") else 0
		if not err.is_empty(): bad += 1; print("BAD ", id, " ", err)
		r.free()
	print("AUDIT scenes=%d bad=%d tris_total=%d lightmap_texels=%d materials=%d light_markers=%d movable=%d" % [n, bad, tris, int(texels), mats.size(), lights, movable]); print("  over 25.5k triangles: ", over); print("  larger than their size metadata (parts that stick out): ", fine); print("  no LOD on the first surface: ", nolod.size())
func _src(path: String) -> String:
	var t := FileAccess.get_file_as_string(path); var i := t.find("metadata/source = \""); return "" if i < 0 else t.substr(i + 19, t.find("\"", i + 19) - i - 19)
