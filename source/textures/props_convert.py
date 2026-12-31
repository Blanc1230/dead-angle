"""tools/bl source/textures/props_convert.py [id ...]   downloads/props/* -> game/assets/models/ph_<id>/ph_<id>.glb + work/<id>.json
Joins the wanted parts, turns the front to -Z, puts the origin on the footprint, decimates, measures, finds collision boxes."""
import bpy, json, math, os, sys
import numpy as np
from mathutils import Matrix, Vector
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE)); sys.path.insert(0, HERE); sys.dont_write_bytecode = True
from props_table import P
WORK = os.path.join(ROOT, "downloads/props_work"); os.makedirs(WORK, exist_ok=True)
def merge_boxes(bs, n):
	"""greedy: join the two boxes whose union wastes least volume until n remain"""
	bs = [np.array(b, float) for b in bs]; vol = lambda b: float(np.prod(np.maximum(b[1] - b[0], .015)))
	bs = [b for b in bs if max(b[1] - b[0]) > .04] or bs
	bs.sort(key=vol, reverse=True); bs = bs[:140]
	while len(bs) > 1:
		best = (1e9, 0, 1)
		for i in range(len(bs)):
			for j in range(i + 1, len(bs)):
				u = np.array([np.minimum(bs[i][0], bs[j][0]), np.maximum(bs[i][1], bs[j][1])]); w = vol(u) - vol(bs[i]) - vol(bs[j])
				if w < best[0]: best = (w, i, j)
		if len(bs) <= n and best[0] > 0: break
		w, i, j = best; bs[i] = np.array([np.minimum(bs[i][0], bs[j][0]), np.maximum(bs[i][1], bs[j][1])]); bs.pop(j)
	return bs
def parts(me):
	parent = list(range(len(me.vertices)))
	def find(a):
		while parent[a] != a: parent[a] = parent[parent[a]]; a = parent[a]
		return a
	for e in me.edges:
		a, b = find(e.vertices[0]), find(e.vertices[1])
		if a != b: parent[a] = b
	co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3); r = np.array([find(i) for i in range(len(parent))]); out = []
	for k in np.unique(r): c = co[r == k]; out.append((c.min(0), c.max(0)))
	return out
def load_dae(path, name):
	"""the one COLLADA file we use: a single triangle mesh with position, normal, uv (Blender 5 has no COLLADA importer)"""
	import xml.etree.ElementTree as ET
	t = ET.parse(path).getroot(); ns = t.tag.split("}")[0] + "}"; src = {s.get("id"): np.array(s.find(ns + "float_array").text.split(), float) for s in t.iter(ns + "source") if s.find(ns + "float_array") is not None and s.find(ns + "float_array").text.strip()}; ver = {v.get("id"): v.find(ns + "input").get("source")[1:] for v in t.iter(ns + "vertices")}
	g = next(t.iter(ns + "triangles")); inp = {i.get("semantic"): (int(i.get("offset")), i.get("source")[1:]) for i in g.findall(ns + "input")}; k = max(o for o, _ in inp.values()) + 1; p = np.array(g.find(ns + "p").text.split(), int).reshape(-1, 3, k); m = np.array(next(t.iter(ns + "matrix")).text.split(), float).reshape(4, 4)
	unit = t.find(f".//{ns}unit"); u = float(unit.get("meter", 1)) if unit is not None else 1.; pos = (src[ver[inp["VERTEX"][1]]].reshape(-1, 3) @ m[:3, :3].T + m[:3, 3]) * u; me = bpy.data.meshes.new(name); me.from_pydata(pos.tolist(), [], p[:, :, inp["VERTEX"][0]].tolist()); uv = src[inp["TEXCOORD"][1]].reshape(len(src[inp["TEXCOORD"][1]]) // 2, 2)[p[:, :, inp["TEXCOORD"][0]].ravel()]
	nor = (src[inp["NORMAL"][1]].reshape(-1, 3) @ m[:3, :3].T)[p[:, :, inp["NORMAL"][0]].ravel()]; l = me.uv_layers.new(name="UVMap"); l.data.foreach_set("uv", uv.ravel()); me.shade_smooth(); me.normals_split_custom_set(nor.tolist()); me.materials.append(bpy.data.materials.new(name)); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o; return o
def run(pid):
	d = P[pid]; src = os.path.join(ROOT, "downloads/props", d["src"]); bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
	if d["src"].startswith("fuel/"): load_dae(next(os.path.join(src, f) for f in os.listdir(src) if f.endswith(".dae")), "fuel_" + pid)
	else: bpy.ops.import_scene.gltf(filepath=os.path.join(src, d["src"] + "_1k.gltf"))
	obs = [o for o in sc.objects if o.type == "MESH"]
	hit = lambda o, keys: any((o.name == k[1:]) if k[0] == "=" else (k in o.name) for k in keys)
	if d["compose"]:
		new = []
		for part, loc in d["compose"]:
			o = next(o for o in obs if o.name.endswith(part)); c = o.copy(); c.data = o.data.copy(); sc.collection.objects.link(c); bb = [o.matrix_world @ Vector(b) for b in o.bound_box]; cx = sum(b.x for b in bb) / 8; cy = sum(b.y for b in bb) / 8; mz = min(b.z for b in bb)
			c.parent = None; c.matrix_world = Matrix.Translation(Vector(loc) - Vector((cx, cy, mz))) @ o.matrix_world; new.append(c)
		keep = new
	elif d["extra"] == "pencup":
		cup = next(o for o in obs if "pencilcup" in o.name); keep = [cup]; cb = [cup.matrix_world @ Vector(b) for b in cup.bound_box]; c0 = Vector((sum(b.x for b in cb) / 8, sum(b.y for b in cb) / 8, min(b.z for b in cb)))
		for i, k in enumerate(("pen_blue", "pen_red", "pen_fancy", "pencil_new_a", "pencil_used")):
			o = next(o for o in obs if o.name.endswith(k)); a = i * 2.1 + .4; bb = [o.matrix_world @ Vector(b) for b in o.bound_box]; mid = sum(bb, Vector()) / 8; ln = max(b.x for b in bb) - min(b.x for b in bb)
			tilt = Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(math.radians(-78 + i * 2), 4, "Y"); o.matrix_world = Matrix.Translation(c0 + Vector((math.cos(a) * .008, math.sin(a) * .008, ln * .49 + .004))) @ tilt @ Matrix.Translation(-mid) @ o.matrix_world; keep.append(o)
	elif d["extra"] == "clock":
		face = next(o for o in obs if o.name == "wall_clock"); bb = [face.matrix_world @ Vector(b) for b in face.bound_box]; c0 = sum(bb, Vector()) / 8; keep = obs
		for o in obs:
			k = {"hours": 4 + 17 / 60, "minute": 17 / 5, "second": 41 / 5}.get(next((q for q in ("hours", "minute", "second") if q in o.name), ""))
			if k is None: continue
			vs = [o.matrix_world @ v.co - c0 for v in o.data.vertices]; tip = max(vs, key=lambda v: math.hypot(v.x, v.z)); now = math.atan2(tip.x, tip.z); want = k / 12 * math.tau   # the dial faces -Y in Blender, clockwise from +Z towards +X
			o.matrix_world = Matrix.Translation(c0) @ Matrix.Rotation(want - now, 4, "Y") @ Matrix.Translation(-c0) @ o.matrix_world
	else: keep = [o for o in obs if (not d["only"] or hit(o, d["only"])) and not (d["drop"] and hit(o, d["drop"]))]
	for o in list(sc.objects):
		if o not in keep: 
			if o.type == "MESH": bpy.data.objects.remove(o)
	bpy.ops.object.select_all(action="DESELECT")
	for o in keep: o.select_set(True); m = o.matrix_world.copy(); o.parent = None; o.matrix_world = m
	bpy.context.view_layer.objects.active = keep[0]
	if len({o.data.name for o in keep}) < len(keep): bpy.ops.object.make_single_user(object=True, obdata=True)
	if len(keep) > 1: bpy.ops.object.join()
	ob = bpy.context.view_layer.objects.active; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); me = ob.data; ob.name = me.name = "ph_" + pid
	for o in list(sc.objects):
		if o != ob: bpy.data.objects.remove(o)
	if d["drop"]:   # materials to remove
		bad = [i for i, m in enumerate(me.materials) if any(k in m.name for k in d["drop"])]
		if bad:
			import bmesh
			bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index in bad], context="FACES"); bm.to_mesh(me); bm.free(); bpy.ops.object.material_slot_remove_unused()
	tri0 = sum(len(p.vertices) - 2 for p in me.polygons)
	me.transform(Matrix.Rotation(math.radians(d["yaw"]), 4, "Z") @ Matrix.Scale(d["scale"], 4))
	if d["extra"] and d["extra"].startswith("dirt"): pass
	target = d["tris"] or tri0
	if tri0 > target * 1.08:
		import bmesh
		bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.00004); bm.to_mesh(me); bm.free()
		if me.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
		if d["src"] == "potted_plant_02":   # 54k triangles of soil crumbs: decimate them alone
			vg = ob.vertex_groups.new(name="dirt"); hi = max(v.co.z for v in me.vertices); keepv = set()
			for q in me.polygons:
				if "pot" in me.materials[q.material_index].name: keepv.update(q.vertices)
			vg.add(list(keepv), 1., "REPLACE"); m = ob.modifiers.new("d", "DECIMATE"); m.ratio = max(.02, (target - 10700) / (tri0 - 10700)); m.vertex_group = "dirt"; m.use_collapse_triangulate = True; m.ratio = target / tri0
		else: m = ob.modifiers.new("d", "DECIMATE"); m.ratio = target / tri0; m.use_collapse_triangulate = True
		bpy.ops.object.modifier_apply(modifier="d"); ob.vertex_groups.clear(); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(42))
	for a in [a.name for a in me.color_attributes]: me.color_attributes.remove(me.color_attributes[a])
	while len(me.uv_layers) > 1: me.uv_layers.remove(me.uv_layers[-1])
	co = np.array([v.co for v in me.vertices]); lo, hi = co.min(0), co.max(0); mid = (lo + hi) / 2
	# Blender: x right, y back (Godot -Z is Blender +Y), z up
	off = {"floor": (mid[0], mid[1], lo[2]), "table": (mid[0], mid[1], lo[2]), "ceiling": (mid[0], mid[1], hi[2]), "wall": (mid[0], lo[1], mid[2])}[d["mount"]]
	if pid.startswith("paper_sheet"): off = (off[0], off[1], off[2] - .002)
	me.transform(Matrix.Translation(-Vector(off))); lo, hi = lo - np.array(off), hi - np.array(off)
	# texture density for shared materials that expect UV in metres
	dens = {}
	uv = me.uv_layers[0].data
	for i, mt in enumerate(me.materials):
		if mt and mt.name in d["mats"]:
			A = U = 0.
			for q in me.polygons:
				if q.material_index == i:
					A += q.area; u = [uv[l].uv for l in q.loop_indices]; U += abs(sum((u[k - 1].x * u[k].y - u[k].x * u[k - 1].y) for k in range(len(u)))) / 2
			s = math.sqrt(A / max(U, 1e-9)); dens[mt.name] = s
			for q in me.polygons:
				if q.material_index == i:
					for l in q.loop_indices: uv[l].uv = uv[l].uv * s
	boxes = merge_boxes(parts(me), d["box"]) if d["box"] else []
	for m in me.materials:
		if m: m.use_nodes = False
	out = WORK; bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True)
	bpy.ops.export_scene.gltf(filepath=os.path.join(out, f"{pid}.glb"), export_format="GLB", use_selection=True, export_image_format="NONE", export_materials="EXPORT", export_yup=True, export_tangents=False, export_animations=False, export_apply=True)
	tris = sum(len(p.vertices) - 2 for p in me.polygons); g = lambda b: [[b[0][0], b[0][2], -b[1][1]], [b[1][0], b[1][2], -b[0][1]]]
	json.dump(dict(id=pid, tris=tris, tris_raw=tri0, size=[float(hi[0] - lo[0]), float(hi[2] - lo[2]), float(hi[1] - lo[1])], bounds=g((lo, hi)), boxes=[[[float(x) for x in y] for y in g(b)] for b in boxes], materials=[m.name if m else "" for m in me.materials], dens=dens), open(os.path.join(WORK, pid + ".json"), "w"), default=float)
	print("PROP", pid, tri0, "->", tris, [round(float(x), 2) for x in hi - lo], "boxes", len(boxes), flush=True)
for pid in (sys.argv[sys.argv.index("--") + 1:] or list(P)):
	try: run(pid)
	except Exception as e: import traceback; traceback.print_exc(); print("PROP FAILED", pid, e, flush=True)
