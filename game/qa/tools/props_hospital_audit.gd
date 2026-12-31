extends Node
## Loads every ward and shared prop and checks the prop conventions; prints one line per problem and totals.
func run() -> void:
	var src := ProjectSettings.globalize_path("res://").path_join("../build/props_ward/"); var n := 0; var bad := 0; var lods := 0; var surfs := 0; var tris := 0; var stat := 0; var shapes := 0; var movable := 0; var texels := 0
	for f in DirAccess.get_files_at(src):
		if not f.ends_with(".json"): continue
		var id := f.get_basename(); var ps := load("res://assets/models/%s/%s.tscn" % [id, id]) as PackedScene; n += 1
		if ps == null: print("NO SCENE ", id); bad += 1; continue
		var r := ps.instantiate() as Node3D; var err := PackedStringArray()
		for k: StringName in [&"size", &"mount", &"tags", &"tris", &"gi", &"description"]: if not r.has_meta(k): err.append("no " + k)
		if String(r.get_meta(&"description", "")) == "" : err.append("no text")
		var gi := String(r.get_meta(&"gi", "")); tris += int(r.get_meta(&"tris", 0)); stat += int(gi == "static"); movable += int(r.has_meta(&"movable"))
		for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			var ms := m.mesh as ArrayMesh
			if (m.gi_mode == GeometryInstance3D.GI_MODE_STATIC) != (gi == "static"): err.append("gi mode")
			if gi == "static": texels += ms.lightmap_size_hint.x * ms.lightmap_size_hint.y
			if gi == "static" and ms.lightmap_size_hint.x < 8: err.append("no lightmap size")
			for i in ms.get_surface_count():
				surfs += 1
				if ms.surface_get_material(i) == null: err.append("no material " + str(i))
				if gi == "static" and not ms.surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2: err.append("no uv2 " + str(i))
				var d := RenderingServer.mesh_get_surface(ms.get_rid(), i); lods += (d.get("lods", []) as Array).size()
		for b: StaticBody3D in r.find_children("*", "StaticBody3D", true, false):
			if not b.has_meta(&"surface") or b.get_meta(&"surface") not in Surface.TYPES: err.append("surface " + str(b.get_meta(&"surface", "")))
			if b.collision_layer == 0: err.append("layer")
			for c: CollisionShape3D in b.find_children("*", "CollisionShape3D", true, false):
				shapes += 1
				if c.shape == null: err.append("shape")
				if absf(c.transform.basis.determinant() - 1.0) > 0.01: err.append("scaled shape")
		if not err.is_empty(): bad += 1; print(id, ": ", ", ".join(err))
		r.free()
	print("AUDIT props %d bad %d tris %d static %d movable %d surfaces %d lods %d shapes %d lightmap texels %.2f M" % [n, bad, tris, stat, movable, surfs, lods, shapes, texels / 1e6])
