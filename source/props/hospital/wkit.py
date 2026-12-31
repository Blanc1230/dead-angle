"""Modelling kit of the ward and shared props. Runs inside Blender (see build.py).
Blender space: +Z up, FRONT = +Y (becomes -Z in Godot), metres. Materials are names from ward_materials.json.
Vertex colour: R ambient occlusion, G edge wear, B random per part, A dirt near the floor. UV1 is in metres (or atlas cells for printed parts)."""
import bpy, bmesh, json, math, os, random, sys, zlib
import numpy as np
from mathutils import Matrix, Vector, Euler, bvhtree, geometry
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
COMMON = os.path.join(ROOT, "game/assets/models/ward_common")
PROPS = {}
def prop(pid, desc="", tags="ward17", mount="floor", gi="static", surface="metal", mass=0.0, **kw):
	def reg(fn): PROPS[pid] = (fn, dict(desc=desc, tags=tags.split(), mount=mount, gi=gi, surface=surface, mass=mass, **kw)); return fn
	return reg
CELLS = {}
def cell(name):
	if not CELLS:
		for f in sorted(os.listdir(COMMON)):
			if f.startswith("atlas_") and f.endswith(".json"): CELLS.update(json.load(open(os.path.join(COMMON, f))))
	return CELLS[name]
def rad(*a): return tuple(math.radians(x) for x in a)
def xf(at=(0, 0, 0), rot=(0, 0, 0), scale=None):
	m = Matrix.Translation(Vector(at)) @ Euler(rad(*rot)).to_matrix().to_4x4()
	return m @ Matrix.Diagonal((*scale, 1)) if scale else m
def rrect(w, d, r, n=4, x=0, y=0):
	"""Rounded rectangle, counter-clockwise from above."""
	r = min(r, w / 2 - 1e-4, d / 2 - 1e-4); out = []
	for cx, cy, a0 in ((w / 2 - r, d / 2 - r, 0), (-w / 2 + r, d / 2 - r, 90), (-w / 2 + r, -d / 2 + r, 180), (w / 2 - r, -d / 2 + r, 270)):
		for i in range(n + 1): a = math.radians(a0 + 90 * i / n); out.append((x + cx + r * math.cos(a), y + cy + r * math.sin(a)))
	return out
def circle(r, n=16, x=0, y=0, r2=None): return [(x + r * math.cos(2 * math.pi * i / n), y + (r2 or r) * math.sin(2 * math.pi * i / n)) for i in range(n)]
def fillet(pts, r, n=5):
	"""Rounds the corners of a polyline."""
	p = [Vector(q) for q in pts]; out = [p[0]]
	for i in range(1, len(p) - 1):
		a = p[i - 1] - p[i]; b = p[i + 1] - p[i]; la, lb = a.length, b.length; a.normalize(); b.normalize(); ang = a.angle(b)
		if ang > math.pi - .02: out.append(p[i]); continue
		t = min(r / math.tan(ang / 2), la * .49, lb * .49); s, e = p[i] + a * t, p[i] + b * t
		for k in range(n + 1): u = k / n; out.append((1 - u) ** 2 * s + 2 * u * (1 - u) * (p[i] * .92 + (s + e) * .04) + u * u * e)
	out.append(p[-1]); return out
def cuts(L, sub, end):
	"""Interior cut positions (0..L): close to both ends, then regular, so vertex shading stays local."""
	if L < max(end * 3, .12): return []
	c = [end, L - end]; m = L - 2 * end; k = int(math.ceil(m / sub)); return sorted(c + [end + m * i / k for i in range(1, k)])
class Part:
	def __init__(s, name, pivot): s.name, s.pivot, s.v, s.f, s.uv, s.m, s.w, s.rnd, s.low = name, Vector(pivot), [], [], [], [], [], [], []
class P:
	def __init__(s, pid, info):
		s.id, s.info = pid, info; s.M = Matrix.Identity(4); s.stack = []; s.parts = [Part("Mesh", (0, 0, 0))]; s.cur = s.parts[0]; s.cols = []; s.meta = {}; s.rng = random.Random(zlib.crc32(pid.encode())); s.wear = 1.0; s.nodes = []; s.dirt = 1.0
	# --- placement
	def push(s, at=(0, 0, 0), rot=(0, 0, 0), scale=None): s.stack.append(s.M.copy()); s.M = s.M @ xf(at, rot, scale); return s
	def pop(s): s.M = s.stack.pop()
	def __enter__(s): return s
	def __exit__(s, *a): s.pop()
	def part(s, name, pivot=(0, 0, 0)):
		for q in s.parts:
			if q.name == name: s.cur = q; return s
		s.cur = Part(name, s.M @ Vector(pivot)); s.parts.append(s.cur); return s
	def col(s, size, at, surface=None, rot=(0, 0, 0), layer="world"): s.cols.append((tuple(size), s.M @ xf(at, rot), surface or s.info["surface"], layer))
	def marker(s, name, at, rot=(0, 0, 0)): s.nodes.append((name, s.M @ xf(at, rot)))
	# --- raw geometry
	def add(s, bm, mat, at=(0, 0, 0), rot=(0, 0, 0), uv=None, uvrot=False, wear=None, m=None, uvs=1.0):
		"""Takes a bmesh in part space; box-projects UVs in metres unless the mesh carries its own layer."""
		c = s.cur; M = s.M @ (m if m is not None else xf(at, rot)); base = len(c.v); wk = s.wear if wear is None else wear; r = s.rng.random(); bm.normal_update(); lay = bm.loops.layers.uv.active; ox, oy = s.rng.random() * 3, s.rng.random() * 3; flip = M.determinant() < 0
		for i, v in enumerate(bm.verts):
			v.index = i; a = 0.0
			if wk > 0:
				for e in v.link_edges:
					if len(e.link_faces) == 2 and not e.seam: a = max(a, e.calc_face_angle_signed(0.0))
			q = M @ v.co; c.v.append(q); c.w.append(min(1, max(0, a - .25) / .55) * wk); c.rnd.append(r)
		for f in bm.faces:  # a big flat face whose corners are all worn would chip all over
			if len(f.verts) > 2 and (f.calc_area() > .002 or min(e.calc_length() for e in f.edges) > .0065):
				for v in f.verts: c.w[base + v.index] = min(c.w[base + v.index], .2)
		for f in bm.faces:
			ls = list(f.loops); ls = ls[::-1] if flip else ls; c.f.append([base + l.vert.index for l in ls]); c.m.append(mat)
			if lay: c.uv.append([(l[lay].uv.x * uvs, l[lay].uv.y * uvs) for l in ls]); continue
			n = f.normal; k = max(range(3), key=lambda i: abs(n[i])); u, w = ((1, 2), (0, 2), (0, 1))[k]
			if uvrot: u, w = w, u
			c.uv.append([(l.vert.co[u] * uvs + ox, l.vert.co[w] * uvs + oy) for l in ls])
		bm.free()
	def raw(s, verts, faces, mat, uvs=None, **k):
		"""uvs: one (u,v) per vertex or None."""
		bm = bmesh.new(); vs = [bm.verts.new(v) for v in verts]; lay = bm.loops.layers.uv.new() if uvs else None
		for f in faces:
			if len(set(f)) < 3: continue
			try: q = bm.faces.new([vs[i] for i in f])
			except ValueError: continue
			if lay:
				for l, i in zip(q.loops, f): l[lay].uv = uvs[i]
		s.add(bm, mat, **k)
	# --- primitives
	def box(s, size, at=(0, 0, 0), mat="enamel_white", bevel=.003, seg=2, sub=.45, end=.05, rot=(0, 0, 0), corner=None, taper=None, **k):
		"""corner=(axis, radius, segments) rounds the four edges along that axis first; taper=(sx, sy) scales the top."""
		bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); h = [x / 2 for x in size]
		for v in bm.verts: v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
		if corner:
			ax, r, n = corner; i = "XYZ".index(ax); es = [e for e in bm.edges if abs((e.verts[0].co - e.verts[1].co)[i]) > 1e-6]; bmesh.ops.bevel(bm, geom=es, offset=min(r, min(h[j] for j in range(3) if j != i) * .98), offset_type="OFFSET", segments=n, profile=.5, affect="EDGES")
		for i in range(3):
			for c in cuts(size[i], sub, end): no = Vector((0, 0, 0)); no[i] = 1; bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=no * (c - h[i]), plane_no=no)
		if bevel > 0:
			es = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .6]; bmesh.ops.bevel(bm, geom=es, offset=min(bevel, min(size) * .45), offset_type="OFFSET", segments=seg, profile=.5, affect="EDGES", clamp_overlap=True)
		if taper:
			for v in bm.verts: t = v.co.z / size[2] + .5; v.co.x *= 1 + (taper[0] - 1) * t; v.co.y *= 1 + (taper[1] - 1) * t
		s.add(bm, mat, at, rot, **k)
	def loft(s, loops, mat, at=(0, 0, 0), rot=(0, 0, 0), cap0=True, cap1=True, closed=True, around=False, **k):
		"""Skins a list of equally long 3D loops. closed: each loop is a ring; around: last loop joins the first."""
		n = len(loops[0]); m = len(loops); L = [[Vector(q) for q in lp] for lp in loops]; bm = bmesh.new(); vs = [[bm.verts.new(q) for q in lp] for lp in L]; lay = bm.loops.layers.uv.new()
		per = [0.0]
		for i in range(n): per.append(per[-1] + sum((lp[(i + 1) % n] - lp[i]).length for lp in L) / m)
		ln = [0.0]
		for j in range(m): ln.append(ln[-1] + sum((L[(j + 1) % m][i] - L[j][i]).length for i in range(n)) / n)
		ox, oy = s.rng.random() * 3, s.rng.random() * 3
		for j in range(m if around else m - 1):
			for i in range(n if closed else n - 1):
				a, b = vs[j], vs[(j + 1) % m]; i2 = (i + 1) % n; q = [(a[i], per[i], ln[j]), (a[i2], per[i + 1], ln[j]), (b[i2], per[i + 1], ln[j + 1]), (b[i], per[i], ln[j + 1])]; seen = []; [seen.append(t) for t in q if all((t[0].co - o[0].co).length > 1e-7 for o in seen)]
				if len(seen) < 3: continue
				try: f = bm.faces.new([t[0] for t in seen])
				except ValueError: continue
				for l, t in zip(f.loops, seen): l[lay].uv = (t[1] + ox, t[2] + oy)
		for j in range(m if around else m - 1):
			for i in range(n):
				e = bm.edges.get((vs[j][i], vs[(j + 1) % m][i]))
				if e: e.seam = True  # lengthwise facets of a round part are not worn edges
		if not around and closed:
			for lp, on, rev in ((vs[0], cap0, True), (vs[-1], cap1, False)):
				if not on: continue
				f = bm.faces.new(lp[::-1] if rev else lp); f.normal_update(); nn = f.normal; kx = max(range(3), key=lambda i: abs(nn[i])); u, w = ((1, 2), (0, 2), (0, 1))[kx]
				for l in f.loops: l[lay].uv = (l.vert.co[u] + ox, l.vert.co[w] + oy)
		loose = [v for v in bm.verts if not v.link_faces]; bmesh.ops.delete(bm, geom=loose, context="VERTS") if loose else None
		s.add(bm, mat, at, rot, **k)
	def rloft(s, w, d, r, steps, mat, n=4, **k):
		"""Stack of rounded rectangles: steps = [(z, inset), ...]; the workhorse for trays, bins, cushions, housings."""
		s.loft([[(x, y, z) for x, y in rrect(w - 2 * i, d - 2 * i, max(r - i, .0015), n)] for z, i in steps], mat, **k)
	def lathe(s, prof, mat, at=(0, 0, 0), rot=(0, 0, 0), seg=24, cap0=False, cap1=False, sx=1.0, **k):
		"""prof: [(radius, z), ...] from bottom to top, outside faces out."""
		s.loft([[(r * math.cos(2 * math.pi * i / seg) * sx, r * math.sin(2 * math.pi * i / seg), z) for i in range(seg)] for r, z in prof], mat, at, rot, cap0, cap1, **k)
	def cyl(s, r, h, at=(0, 0, 0), mat="steel", axis="Z", seg=16, bevel=.0015, r2=None, sub=.5, end=.04, rot=None, **k):
		"""Cylinder centred on at."""
		r2 = r if r2 is None else r2; b = min(bevel, r * .4, h * .4); q = [(max(r - b, 1e-4), 0)] if b > 0 else []; q += [(r, b)] + [(r + (r2 - r) * c / h, c) for c in cuts(h, sub, end)] + [(r2, h - b)] + ([(max(r2 - b, 1e-4), h)] if b > 0 else [])
		s.lathe([(a, z - h / 2) for a, z in q], mat, at, rot or {"Z": (0, 0, 0), "X": (0, 90, 0), "Y": (-90, 0, 0)}[axis], seg, True, True, **k)
	def tube(s, pts, r, mat="steel", fil=0.0, seg=10, closed=False, prof=None, caps=True, n=5, end=.035, at=(0, 0, 0), rot=(0, 0, 0), up=None, **k):
		"""Sweeps a circle (or prof, a list of 2D points) along a polyline with parallel transport."""
		p = [Vector(q) for q in pts]
		if closed: p = p + [p[0]]
		if fil: p = fillet(p, fil, n)
		d = [p[0]]
		for a, b in zip(p, p[1:]):
			L = (b - a).length
			if L < 1e-6: continue
			d += [a.lerp(b, c / L) for c in cuts(L, .5, end)] + [b]
		p = d; pr = prof or circle(r, seg); pr = pr if sum(a[0] * c[1] - c[0] * a[1] for a, c in zip(pr, pr[1:] + pr[:1])) > 0 else pr[::-1]; T = [(p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]).normalized() for i in range(len(p))]
		u = Vector(up) if up else (Vector((0, 0, 1)) if abs(T[0].z) < .9 else Vector((0, 1, 0))); x = u.cross(T[0]).normalized(); loops = []
		for q, t in zip(p, T): x = (x - t * x.dot(t)).normalized(); y = t.cross(x); loops.append([q + x * a + y * b for a, b in pr])
		if closed: s.loft(loops[:-1], mat, at, rot, around=True, **k)
		else: s.loft(loops, mat, at, rot, caps, caps, **k)
	def prism(s, pts, depth, at=(0, 0, 0), rot=(0, 0, 0), mat="enamel_white", bevel=.002, seg=2, **k):
		"""Polygon in the XZ plane extruded along Y, centred."""
		bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x, -depth / 2, z)) for x, z in pts]); f.normal_update()
		if f.normal.y > 0: f.normal_flip()
		r = bmesh.ops.extrude_face_region(bm, geom=[f]); bmesh.ops.translate(bm, vec=(0, depth, 0), verts=[v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
		if bevel: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > .6], offset=bevel, offset_type="OFFSET", segments=seg, profile=.5, affect="EDGES", clamp_overlap=True)
		s.add(bm, mat, at, rot, **k)
	def grid(s, nx, ny, fn, mat, uvsize=(1, 1), at=(0, 0, 0), rot=(0, 0, 0), flip=False, **k):
		v = [fn(i / nx, j / ny) for j in range(ny + 1) for i in range(nx + 1)]; w = nx + 1; uv = [(i / nx * uvsize[0], j / ny * uvsize[1]) for j in range(ny + 1) for i in range(nx + 1)]
		f = [[j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i] for j in range(ny) for i in range(nx)]; s.raw(v, [q[::-1] for q in f] if flip else f, mat, uv, at=at, rot=rot, **k)
	def label(s, name, w, h, at=(0, 0, 0), rot=(0, 0, 0), mat=None, bend=0.0, seg=1):
		"""Printed quad facing +Y, atlas cell name; bend = radius when it wraps a cylinder whose axis is Z."""
		c = cell(name); u0, v0, u1, v1 = c["uv"]; vs, uv = [], []; n = seg if not bend else max(seg, 6)
		for j in (0, 1):
			for i in range(n + 1):
				t = i / n; x = (.5 - t) * w; a = x / bend if bend else 0
				vs.append((bend * math.sin(a), bend * math.cos(a) - bend, (j - .5) * h) if bend else (x, 0, (j - .5) * h)); uv.append((u0 + (u1 - u0) * t, v1 + (v0 - v1) * j))
		s.raw(vs, [[i + 1, i, n + 1 + i, n + 2 + i][::-1] for i in range(n)], mat or c["mat"], uv, at=at, rot=rot, wear=0)
	def dial(s, name, r, at=(0, 0, 0), rot=(0, 0, 0), n=28):
		"""Round printed face looking at +Y, cut from a square atlas cell."""
		c = cell(name); u0, v0, u1, v1 = c["uv"]; vs = [(-r * math.sin(2 * math.pi * i / n), 0, r * math.cos(2 * math.pi * i / n)) for i in range(n)]; uv = [((u0 + u1) / 2 + math.sin(2 * math.pi * i / n) * (u1 - u0) * .495, (v0 + v1) / 2 - math.cos(2 * math.pi * i / n) * (v1 - v0) * .495) for i in range(n)]
		s.raw(vs, [list(range(n))], c["mat"], uv, at=at, rot=rot, wear=0)
	def carton(s, name, size, at=(0, 0, 0), rot=(0, 0, 0)):
		"""Printed box standing on at; name is a carton design with front, side and top cells."""
		w, d, h = (x / 2 for x in size); vs = [(x * w, y * d, z * 2 * h) for z in (0, 1) for x, y in ((1, 1), (-1, 1), (-1, -1), (1, -1))]; bm = bmesh.new(); V = [bm.verts.new(v) for v in vs]; lay = bm.loops.layers.uv.new()
		for q, k in (((0, 1, 5, 4), "front"), ((2, 3, 7, 6), "front"), ((1, 2, 6, 5), "side"), ((3, 0, 4, 7), "side"), ((4, 5, 6, 7), "top"), ((3, 2, 1, 0), "top")):
			u0, v0, u1, v1 = cell(name + "." + k)["uv"]; f = bm.faces.new([V[i] for i in q])
			for l, u in zip(f.loops, ((u0, v1), (u1, v1), (u1, v0), (u0, v0))): l[lay].uv = u
		s.add(bm, cell(name + ".front")["mat"], at, rot, wear=0)
	# --- finishing
	def collect(s):
		out = []; dg = bpy.context.evaluated_depsgraph_get()
		for q in s.parts:
			if not q.f: continue
			mats = sorted(set(q.m)); me = bpy.data.meshes.new(s.id + "_" + q.name); me.from_pydata([v - q.pivot for v in q.v], [], q.f); me.polygons.foreach_set("material_index", [mats.index(m) for m in q.m]); me.polygons.foreach_set("use_smooth", [True] * len(q.f))
			uv = me.uv_layers.new(name="UVMap"); uv.data.foreach_set("uv", [c for f in q.uv for t in f for c in t])
			for m in mats: me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
			at = me.attributes.new("wr", "FLOAT_COLOR", "POINT"); at.data.foreach_set("color", [c for a, b in zip(q.w, q.rnd) for c in (0, a, b, 1)])
			me.update(); me.set_sharp_from_angle(angle=math.radians(40)); ob = bpy.data.objects.new(me.name, me); bpy.context.collection.objects.link(ob)
			wn = ob.modifiers.new("wn", "WEIGHTED_NORMAL"); wn.keep_sharp = True; wn.weight = 100; wn.mode = "FACE_AREA"; tr = ob.modifiers.new("tr", "TRIANGULATE"); tr.quad_method = "SHORTEST_DIAGONAL"
			out.append((q, mats, ob))
		return out
	def bake_ao(s, P0, N0, tree, floor, dist=.45, rays=40):
		"""Cosine-weighted hemisphere rays with distance falloff; cheap, deterministic and good enough per vertex."""
		key = np.round(np.concatenate([P0 * 2000, N0 * 8], 1)).astype(np.int64); _, idx, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); g = (np.arange(rays) + .5) / rays; ph = np.pi * (1 + 5 ** .5) * np.arange(rays); r = np.sqrt(g); D = np.stack([r * np.cos(ph), r * np.sin(ph), np.sqrt(1 - g)], 1); ao = np.empty(len(idx)); cast = tree.ray_cast
		for k, i in enumerate(idx):
			n = N0[i]; t = np.array([0, 1, 0]) if abs(n[0]) > .8 else np.array([1, 0, 0]); x = np.cross(n, t); x /= np.linalg.norm(x) + 1e-9; y = np.cross(n, x); W = D[:, :1] * x + D[:, 1:2] * y + D[:, 2:] * n; o = Vector(P0[i] + n * .004); occ = 0.0
			for d in W.tolist():
				h = cast(o, Vector(d), dist)[3]; h = dist if h is None else h
				if floor and d[2] < -1e-3: h = min(h, max(o.z, 0) / -d[2])
				occ += 1 - h / dist
			ao[k] = 1 - occ / rays
		return np.clip(ao, .12, 1)[inv.reshape(-1)]
	def settle(s):
		"""Origin to the centre of the footprint, lowest point to the floor."""
		if s.info["mount"] not in ("floor", "table") or s.info.get("keep_origin"): return
		a = np.array([tuple(v) for q in s.parts for v in q.v]); lo, hi = a.min(0), a.max(0); t = Vector((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2] + getattr(s, "lift", 0) if abs(lo[2]) < .16 else 0))
		for q in s.parts: q.v = [v + t for v in q.v]; q.pivot = q.pivot + (t if q.pivot.length > 0 else Vector((0, 0, 0)))
		m = Matrix.Translation(t); s.cols = [(z, m @ M, sf, ly) for z, M, sf, ly in s.cols]; s.nodes = [(n, m @ M) for n, M in s.nodes]
	def dump(s, folder):
		s.settle()
		obs = s.collect(); dg = bpy.context.evaluated_depsgraph_get(); dg.update(); res = []; allv, allf = [], []
		for q, mats, ob in obs:
			me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg); me.calc_loop_triangles(); base = len(allv); allv += [v.co + q.pivot for v in me.vertices]; allf += [[base + i for i in t.vertices] for t in me.loop_triangles]; res.append((q, mats, me))
		tree = bvhtree.BVHTree.FromPolygons(allv, allf); lo = np.min([tuple(v) for v in allv], 0); hi = np.max([tuple(v) for v in allv], 0); mount = s.info["mount"]; blob = bytearray(); parts = []; tris = 0
		for q, mats, me in res:
			n = len(me.loops); me.calc_tangents(uvmap="UVMap"); g = lambda src, a, d, t=np.float32: (lambda b: (src.foreach_get(a, b), b.reshape(-1, d))[1])(np.empty(len(src) * d, t))
			vi = g(me.loops, "vertex_index", 1, np.int32)[:, 0]; co = g(me.vertices, "co", 3)[vi]; N = g(me.corner_normals, "vector", 3); T = g(me.loops, "tangent", 3); sg = g(me.loops, "bitangent_sign", 1); uv = g(me.uv_layers["UVMap"].data, "uv", 2); wr = g(me.attributes["wr"].data, "color", 4)[vi]; mi = g(me.polygons, "material_index", 1, np.int32)[:, 0]; ls = g(me.polygons, "loop_start", 1, np.int32)[:, 0]
			world = co + np.array(q.pivot, np.float32); ao = s.bake_ao(world, N, tree, mount == "floor", rays=s.info.get("rays", 36)); low = np.clip(1 - world[:, 2] / .3, 0, 1) * s.dirt if mount == "floor" else np.zeros(n)
			col = np.clip(np.stack([ao, wr[:, 1], wr[:, 2], low], 1) * 255 + .5, 0, 255).astype(np.uint8); surf = []
			for k, m in enumerate(mats):
				l = (ls[mi == k][:, None] + np.array([0, 2, 1])).reshape(-1)
				if not len(l): continue
				row = np.concatenate([co[l], N[l], T[l], sg[l], uv[l]], 1).astype(np.float32); key = np.concatenate([np.round(row * 4096).astype(np.int64), col[l].astype(np.int64)], 1); _, idx, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); r = row[idx]; c = col[l][idx]; gx = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1)
				arr = [gx(r[:, 0:3]), gx(r[:, 3:6]), np.concatenate([gx(r[:, 6:9]), r[:, 9:10]], 1), np.stack([r[:, 10], 1 - r[:, 11]], 1) if not cell_mat(m) else r[:, 10:12], c, inv.reshape(-1).astype(np.int32)]; off = len(blob)
				for a in arr: blob += (a.astype(np.float32) if a.dtype.kind == "f" else a).tobytes()
				surf.append(dict(material=m, verts=len(idx), indices=len(l), offset=off)); tris += len(l) // 3
			parts.append(dict(name=q.name, pivot=gv(q.pivot), surfaces=surf))
		cols = s.cols or [((hi - lo).tolist(), Matrix.Translation(Vector((lo + hi) / 2)), s.info["surface"], "world")]
		area = sum((c - a).cross(b - a).length / 2 for a, b, c in ((allv[i], allv[j], allv[k]) for i, j, k in allf)); fine = tris / max(area, .01)
		s.info.setdefault("texel", .08 if fine < 500 else .055 if fine < 1100 else .04)
		J = dict(id=s.id, tris=tris, size=[round(float(x), 3) for x in (hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1])], center=gv((lo + hi) / 2), parts=parts, cols=[dict(size=[max(z[0], .004), max(z[2], .004), max(z[1], .004)], xf=gm(M), surface=sf, layer=ly) for z, M, sf, ly in cols], nodes=[dict(name=a, xf=gm(M)) for a, M in s.nodes], meta=s.meta, **{k: v for k, v in s.info.items() if k != "rays"})
		open(os.path.join(folder, s.id + ".bin"), "wb").write(blob); json.dump(J, open(os.path.join(folder, s.id + ".json"), "w"))
		for q, mats, me in res: bpy.data.meshes.remove(me)
		for q, mats, ob in obs: m = ob.data; bpy.data.objects.remove(ob); bpy.data.meshes.remove(m)
		return J
MATS = json.load(open(os.path.join(HERE, "ward_materials.json")))
def cell_mat(m): return MATS.get(m, {}).get("kind") in ("print", "photo")
def gv(v): return [round(float(v[0]), 5), round(float(v[2]), 5), round(-float(v[1]), 5)]
def gm(M):
	"""Blender matrix to a Godot Transform3D as 12 numbers: three basis columns, then the origin."""
	C = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1))); G = C @ M @ C.inverted(); return [round(G[r][c], 6) for c in range(4) for r in range(3)]
