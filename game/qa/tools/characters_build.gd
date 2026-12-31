extends Node
## Turns the arrays written by source/characters/*.py into meshes with LODs and an animation library.
## tools/gd tool res://qa/tools/characters_build.gd [--only=clips,jacket,...]
const SRC := "res://../downloads/characters/build/"; const OUT := "res://assets/characters/"
func run() -> void:
	var only: PackedStringArray = String(QA.args.get("only", "")).split(",", false); DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for f in DirAccess.get_files_at(ProjectSettings.globalize_path(SRC)):
		if not f.ends_with(".bin") or (not only.is_empty() and not only.has(f.get_basename())): continue
		if f == "clips.bin": _clips(f)
		else: _mesh(f)
func _open(f: String) -> Array:
	var b := FileAccess.get_file_as_bytes(ProjectSettings.globalize_path(SRC + f)); var n := b.decode_u32(0); return [JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8()), b.slice(4 + n)]
func _part(s: Dictionary, k: String, blob: PackedByteArray) -> PackedByteArray: var d: Array = s[k]; return blob.slice(int(d[0]), int(d[0]) + int(d[1]))
func _mesh(f: String) -> void:
	var r := _open(f); var head: Dictionary = r[0]; var blob: PackedByteArray = r[1]; var im := ImporterMesh.new(); var names := PackedStringArray()
	for s: Dictionary in head.surfaces:
		var a := []; a.resize(Mesh.ARRAY_MAX); var v := _part(s, "v", blob).to_float32_array(); var n := _part(s, "n", blob).to_float32_array(); var uv := _part(s, "uv", blob).to_float32_array()
		var V := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var c := v.size() / 3; V.resize(c); N.resize(c); U.resize(c)
		for i in c: V[i] = Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2]); N[i] = Vector3(n[i * 3], n[i * 3 + 1], n[i * 3 + 2]); U[i] = Vector2(uv[i * 2], uv[i * 2 + 1])
		var idx := _part(s, "i", blob).to_int32_array(); for i in range(0, idx.size(), 3): var t := idx[i + 1]; idx[i + 1] = idx[i + 2]; idx[i + 2] = t   # Godot's front faces are clockwise
		a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_BONES] = _part(s, "bi", blob).to_int32_array(); a[Mesh.ARRAY_WEIGHTS] = _part(s, "bw", blob).to_float32_array(); a[Mesh.ARRAY_INDEX] = idx
		if s.has("c"):
			var cf := _part(s, "c", blob).to_float32_array(); var C := PackedColorArray(); C.resize(c); for i in c: C[i] = Color(cf[i * 4], cf[i * 4 + 1], cf[i * 4 + 2], cf[i * 4 + 3])
			a[Mesh.ARRAY_COLOR] = C
		var st := SurfaceTool.new(); st.create_from_arrays(a, Mesh.PRIMITIVE_TRIANGLES); st.generate_tangents(); a = st.commit_to_arrays(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, s.name); names.append(s.name)
	im.generate_lods(20.0, -1.0, []); var m := im.get_mesh(); m.resource_name = f.get_basename()
	var J := PackedVector3Array(); for j: Array in head.meta.joints: J.append(Vector3(j[0], j[1], j[2]))
	m.set_meta(&"joints", J); m.set_meta(&"parts", names); var e := ResourceSaver.save(m, OUT + f.get_basename() + ".res", ResourceSaver.FLAG_COMPRESS)
	var lods := []; for i in im.get_surface_count(): lods.append([im.get_surface_name(i), im.get_surface_arrays(i)[Mesh.ARRAY_INDEX].size() / 3, range(im.get_surface_lod_count(i)).map(func(k: int) -> int: return im.get_surface_lod_indices(i, k).size() / 3)])
	print("MESH ", f.get_basename(), " err ", e, " ", lods)
func _clips(f: String) -> void:
	var r := _open(f); var head: Dictionary = r[0]; var blob: PackedByteArray = r[1]; var lib := AnimationLibrary.new(); var info := {}
	for s: Dictionary in head.surfaces:
		var c: Dictionary = head.meta.clips[s.name]; var q := _part(s, "q", blob).to_float32_array(); var p := _part(s, "p", blob).to_float32_array(); var x := _part(s, "aux", blob).to_float32_array(); var a := Animation.new(); var F := int(c.frames); var B: Array = c.bones; a.length = c.length; a.loop_mode = Animation.LOOP_LINEAR if c.loop else Animation.LOOP_NONE; var step := a.length / F if c.loop else a.length / maxi(F - 1, 1); a.step = step
		var n := F + 1 if c.loop else F
		for k in B.size():
			var t := a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(t, "S:" + B[k])
			for i in n: var o := ((i % F) * B.size() + k) * 4; a.rotation_track_insert_key(t, i * step, Quaternion(q[o], q[o + 1], q[o + 2], q[o + 3]).normalized())
		for k in 3:
			var t := a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(t, "S:" + ["hips", "aux0", "aux1"][k])
			for i in n: var j := i % F; a.position_track_insert_key(t, i * step, Vector3(p[j * 3], p[j * 3 + 1], p[j * 3 + 2]) if k == 0 else Vector3(x[j * 6 + k * 3 - 3], x[j * 6 + k * 3 - 2], x[j * 6 + k * 3 - 1]))
		a.compress() if F > 60 else null; lib.add_animation(s.name, a); info[s.name] = {T = c.T, stride = Vector3(c.stride[0], c.stride[1], c.stride[2]), length = a.length}
	var bones := []; for b: Array in head.meta.bones: bones.append([StringName(b[0]), StringName(b[1] if b[1] else ""), Vector3(b[2][0], b[2][1], b[2][2])])
	lib.set_meta(&"info", info); lib.set_meta(&"bones", bones); print("CLIPS err ", ResourceSaver.save(lib, OUT + "clips.res", ResourceSaver.FLAG_COMPRESS), " ", lib.get_animation_list().size())
