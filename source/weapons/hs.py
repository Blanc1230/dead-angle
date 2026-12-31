"""Hard-surface library for DEAD ANGLE weapon art. Units: millimetres. Frame: +x right, +y forward (barrel), +z up.
Shells are closed manifolds with analytic chamfers; they are joined with exact manifold booleans. Fine edge rounding,
wear and engraving come later from baking (bake.py) and compositing (compose.py)."""
import bpy, bmesh, math, os, sys, json
import numpy as np
from mathutils import Matrix, Vector
MATS = ["alu", "steel", "poly", "rubber", "black", "accent", "glass", "brass", "hull", "alu2", "poly2", "lens", "chrome", "cavity", "matte"]
MI = {m: i for i, m in enumerate(MATS)}
COL = dict(alu=(.10,.11,.115,.42,1), steel=(.16,.155,.15,.45,1), poly=(.028,.029,.028,.62,0), rubber=(.018,.018,.018,.85,0), black=(.05,.05,.052,.35,1), accent=(.62,.28,.05,.4,1),
           glass=(.05,.09,.1,.03,0), brass=(.72,.5,.2,.3,1), hull=(.09,.11,.07,.45,0), alu2=(.2,.2,.195,.4,1), poly2=(.10,.105,.085,.6,0), lens=(.02,.02,.03,.05,0), chrome=(.6,.6,.6,.12,1), cavity=(.004,.004,.004,.9,0), matte=(.09,.095,.1,.6,1))

LITE = False       # world models: coarse curves, no fasteners, no shallow relief (that detail is baked from the view model)
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for m in MATS:
        k = bpy.data.materials.new(m); k.use_nodes = True; b = k.node_tree.nodes["Principled BSDF"]; c = COL[m]
        b.inputs["Base Color"].default_value = (*c[:3], 1); b.inputs["Roughness"].default_value = c[3]; b.inputs["Metallic"].default_value = c[4]
        if m == "glass": b.inputs["Alpha"].default_value = .15

# ---------------------------------------------------------------- 2D
def _ccw(p):
    a = np.sum(p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1]); return p if a > 0 else p[::-1].copy()
def P(*pts, step=11.0):
    """Polygon from (a, b[, r]); r > 0 rounds the corner, r < 0 cuts it."""
    n, out = len(pts), []; step = 40.0 if LITE else step
    for i, q in enumerate(pts):
        v = np.array(q[:2], float); r = q[2] if len(q) > 2 else 0
        if r == 0: out.append(v); continue
        a, b = np.array(pts[i - 1][:2], float), np.array(pts[(i + 1) % n][:2], float)
        d0, d1 = a - v, b - v; l0, l1 = np.linalg.norm(d0), np.linalg.norm(d1); d0, d1 = d0 / l0, d1 / l1
        if r < 0: t = min(-r, l0 * .49, l1 * .49); out += [v + d0 * t, v + d1 * t]; continue
        ang = math.acos(np.clip(d0 @ d1, -1, 1)); t = min(r / math.tan(ang / 2), l0 * .49, l1 * .49); r2 = t * math.tan(ang / 2)
        bis = d0 + d1; bis /= np.linalg.norm(bis); c = v + bis * (r2 / math.sin(ang / 2)); s, e = v + d0 * t - c, v + d1 * t - c
        sweep = math.pi - ang; k = max(1 if LITE else 2, int(math.ceil(math.degrees(sweep) / step)))
        for j in range(k + 1):
            f = j / k; m = (math.sin((1 - f) * sweep) * s + math.sin(f * sweep) * e) / math.sin(sweep); out.append(c + m)
    return _ccw(np.array(out))
def offset(p, d):
    """Mitre offset of a CCW polygon; d > 0 grows. Edges that would turn inside out collapse to a point, so any inset is safe."""
    if d == 0: return p.copy()
    e = np.roll(p, -1, 0) - p; ln = np.maximum(np.linalg.norm(e, axis=1, keepdims=True), 1e-9); e = e / ln; nr = np.stack([e[:, 1], -e[:, 0]], 1); n0 = np.roll(nr, 1, 0); n = len(p)
    q = p + (n0 + nr) * (d / np.maximum(1 + np.sum(n0 * nr, 1, keepdims=True), .25)); bad = np.sum((np.roll(q, -1, 0) - q) * e, 1) < -1e-7
    for _ in range(6):
        if not bad.any() or bad.all(): break
        s = int(np.nonzero(~bad)[0][0]); i = 0
        while i < n:
            k = (s + i) % n
            if not bad[k]: i += 1; continue
            r = i
            while bad[(s + r) % n]: r += 1
            a, b = (s + i - 1) % n, (s + r) % n; A, B = p[a] + nr[a] * d, p[b] + nr[b] * d; det = e[a, 0] * e[b, 1] - e[a, 1] * e[b, 0]
            X = A + e[a] * (((B - A)[0] * e[b, 1] - (B - A)[1] * e[b, 0]) / det) if abs(det) > 1e-3 else (q[k] + q[b]) / 2
            for m in range(i, r + 1): q[(s + m) % n] = X
            i = r + 1
        nb = np.sum((np.roll(q, -1, 0) - q) * e, 1) < -1e-7; new = nb & ~bad; bad = bad | nb
        if not new.any(): break
    return q
def csec(w, z0, z1, ct=0, cb=0, x=0):
    """Chamfered rectangle in (x, z). ct/cb: number or (dx, dz)."""
    t = ct if isinstance(ct, tuple) else (ct, ct); b = cb if isinstance(cb, tuple) else (cb, cb); h = w / 2; q = []
    q += [(x + h - b[0], z0), (x + h, z0 + b[1])] if b[0] else [(x + h, z0)]
    q += [(x + h, z1 - t[1]), (x + h - t[0], z1)] if t[0] else [(x + h, z1)]
    q += [(x - h + t[0], z1), (x - h, z1 - t[1])] if t[0] else [(x - h, z1)]
    q += [(x - h, z0 + b[1]), (x - h + b[0], z0)] if b[0] else [(x - h, z0)]
    return _ccw(np.array(q, float))
def ngon(r, n, x=0, z=0, a0=0.0): t = np.radians(a0) + np.arange(n) * 2 * math.pi / n; return np.stack([x + r * np.cos(t), z + r * np.sin(t)], 1)
def superell(w, d, n=2.6, k=24, cx=0, cy=0):
    t = np.arange(k) * 2 * math.pi / k; c, s = np.cos(t), np.sin(t)
    return np.stack([cx + w / 2 * np.sign(c) * np.abs(c) ** (2 / n), cy + d / 2 * np.sign(s) * np.abs(s) ** (2 / n)], 1)

# ---------------------------------------------------------------- shells
def obj(verts, faces, mat="alu", name="s"):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts], [], faces)
    for m in MATS: me.materials.append(bpy.data.materials[m])
    me.polygons.foreach_set("material_index", [MI[mat]] * len(me.polygons))
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o
def rings(rs, mat="alu", cap0=True, cap1=True, name="s"):
    n = len(rs[0]); v = np.concatenate([np.asarray(r, float) for r in rs]); f = []
    for k in range(len(rs) - 1):
        for i in range(n): j = (i + 1) % n; f.append((k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i))
    if cap0: f.append(tuple(range(n))[::-1])
    if cap1: f.append(tuple(range((len(rs) - 1) * n, len(rs) * n)))
    return obj(v, f, mat, name)
def _x(p, x): return np.stack([np.full(len(p), x), p[:, 0], p[:, 1]], 1)
def _y(p, y): return np.stack([p[:, 0], np.full(len(p), y), p[:, 1]], 1)
def _z(p, z): return np.stack([p[:, 0], p[:, 1], np.full(len(p), z)], 1)
def _prof(a, b, ca, cb, seg):
    """Stations (t, inset) across a slab with rounded or chamfered rims."""
    out = []
    ca, cb = (ca if isinstance(ca, tuple) else (ca, ca)), (cb if isinstance(cb, tuple) else (cb, cb))
    if ca[0]:
        for j in range(seg + 1): q = j / seg * math.pi / 2; out.append((a + ca[1] * (1 - math.cos(q)) if seg > 1 else a + ca[1] * j, ca[0] * (1 - math.sin(q)) if seg > 1 else ca[0] * (1 - j)))
    else: out.append((a, 0))
    if cb[0]:
        for j in range(seg + 1): q = j / seg * math.pi / 2; out.append((b - cb[1] * (1 - math.sin(q)) if seg > 1 else b - cb[1] * (1 - j), cb[0] * (1 - math.cos(q)) if seg > 1 else cb[0] * j))
    else: out.append((b, 0))
    return out
def prism(p, w, x=0, c=1.0, mat="alu", seg=1, cl=None, cr=None):
    """Side profile (y, z) extruded across x. c: rim chamfer, or (in-plane, depth). cl/cr override left/right."""
    seg = 1 if LITE or seg == 1 else seg + 1; st = _prof(x - w / 2, x + w / 2, c if cl is None else cl, c if cr is None else cr, seg); return rings([_x(offset(p, -i), t) for t, i in st], mat)
def facet(p, w, st, x=0, mat="alu", right=None):
    """Prism whose rims follow stations [(inset, depth), ...] from the outer face inwards; right: other stations for +x."""
    r = [_x(offset(p, -i), x - w / 2 + t) for i, t in st] + [_x(offset(p, -i), x + w / 2 - t) for i, t in (right or st)[::-1]]; return rings(r, mat)
def rounding(inset, depth, seg=8, e=2.0):
    """Stations of a (super)elliptic rim."""
    seg = 2 if LITE else seg
    return [(inset * (1 - math.sin(q) ** (2 / e)), depth * (1 - math.cos(q) ** (2 / e))) for q in np.linspace(0, math.pi / 2, seg + 1)]
def ext(sec, y0, y1, c=1.0, mat="alu", seg=1, c0=None, c1=None):
    """Cross-section (x, z) extruded along y."""
    st = _prof(y0, y1, c if c0 is None else c0, c if c1 is None else c1, seg); return rings([_y(offset(sec, -i), t) for t, i in st], mat)
def plate(p, z0, z1, c=.8, mat="alu", seg=1, c0=None, c1=None):
    """Plan outline (x, y) extruded along z."""
    st = _prof(z0, z1, c if c0 is None else c0, c if c1 is None else c1, seg); return rings([_z(offset(p, -i), t) for t, i in st], mat)
def loft(secs, mat="alu", c0=0, c1=0):
    """secs: [(y, section (x, z))]; same point count."""
    r = []
    y0, s0 = secs[0]; y1, s1 = secs[-1]
    if c0: r.append(_y(offset(s0, -c0), y0)); secs = [(y0 + c0, s0)] + list(secs[1:])
    if c1: secs = list(secs[:-1]) + [(y1 - c1, s1)]
    r += [_y(s, y) for y, s in secs]
    if c1: r.append(_y(offset(s1, -c1), y1))
    return rings(r, mat)
def basis(d):
    d = Vector(d).normalized(); u = d.orthogonal() if abs(d.z) > .9 else Vector((0, 0, 1)); u = (u - d * u.dot(d)).normalized(); return u, d.cross(u), d
def lathe(prof, n=32, o=(0, 0, 0), d=(0, 1, 0), mat="steel", a0=0.0):
    """Profile [(t, r)] revolved about the axis d through o."""
    n = int(round(n * 1.7 / 2)) * 2 if n >= 20 and not LITE else (max(8, n // 3 // 2 * 2) if LITE and n >= 12 else n)      # below 20 the facets are intended
    u, v, d = (np.array(k) for k in basis(d)); o = np.array(o, float); t = np.radians(a0) + np.arange(n) * 2 * math.pi / n; r = []
    for s, q in prof: r.append(o + d * s + np.outer(np.cos(t), u) * q + np.outer(np.sin(t), v) * q)
    return rings(r, mat)
def cyl(o, d, l, r, c=.5, n=24, mat="steel", a0=0.0): return lathe([(0, r - c), (c, r), (l - c, r), (l, r - c)] if c else [(0, r), (l, r)], n, o, d, mat, a0)
def box(x, y, z, w, l, h, c=.6, mat="alu"): return ext(csec(w, z - h / 2, z + h / 2, c, c, x), y - l / 2, y + l / 2, c, mat)
def frame(o, u, v): u = Vector(u).normalized(); v = Vector(v).normalized(); n = u.cross(v); return Matrix(((u.x, v.x, n.x, o[0]), (u.y, v.y, n.y, o[1]), (u.z, v.z, n.z, o[2]), (0, 0, 0, 1)))
def xf(o, m):
    if o is None: return None
    o.data.transform(m); (o.data.flip_normals() if m.to_3x3().determinant() < 0 else None); return o
def rot(o, axis, deg, about=(0, 0, 0)): t = Matrix.Translation(about); return xf(o, t @ Matrix.Rotation(math.radians(deg), 4, Vector(axis)) @ t.inverted())
def move(o, x=0, y=0, z=0): return xf(o, Matrix.Translation((x, y, z)))
def mirror(o): c = copy(o); return xf(c, Matrix.Diagonal((-1, 1, 1, 1)))
def copy(o): c = o.copy(); c.data = o.data.copy(); bpy.context.scene.collection.objects.link(c); return c
def warp(o, fn):
    """Moves vertices: fn(array n x 3) -> array."""
    n = len(o.data.vertices); a = np.empty(n * 3); o.data.vertices.foreach_get("co", a); o.data.vertices.foreach_set("co", np.asarray(fn(a.reshape(-1, 3)), float).ravel()); o.data.update(); return o
def taper(o, knots, x0=0.0):
    """Moves the flanks inwards by dx(y), piecewise linear between knots [(y, dx)]. Cuts the mesh at the knots so faces stay flat."""
    bm = bmesh.new(); bm.from_mesh(o.data)
    for y, _ in knots: bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-4, plane_co=(0, y, 0), plane_no=(0, 1, 0))
    for v in bm.verts:
        if abs(v.co.x) > x0: v.co.x -= math.copysign(float(np.interp(v.co.y, [k[0] for k in knots], [k[1] for k in knots])), v.co.x)
    bm.to_mesh(o.data); bm.free(); return o
def paint(o, mat, fn):
    """Assigns a material to faces where fn(centre, normal) is true."""
    for f in o.data.polygons:
        if fn(f.center, f.normal): f.material_index = MI[mat]
    return o

# ---------------------------------------------------------------- cutters
def pocket(p, m, depth, c=.6, mat="alu", out=40.0, floor=.0, oc=None):
    """Cutter for a pocket with a chamfered rim: outline p in the (u, v) plane of frame m, surface at n = 0, going to -depth."""
    if LITE and depth <= 2.6: return None
    oc = c if oc is None else oc; r = []
    if floor: r.append((-depth, -floor)); r.append((-depth + floor, 0))
    else: r.append((-depth, 0))
    if c: r += [(-c, 0), (0, oc), (out, oc)] if c < depth else [(0, oc), (out, oc)]
    else: r.append((out, 0))
    return xf(rings([np.stack([*offset(p, i).T, np.full(len(p), t)], 1) for t, i in r], mat), m)
def side(x, s=1):
    """Frame on the plane x = s*x whose (u, v) are weapon (y, z) for either side (the left one is mirrored, handled by callers through R/L)."""
    return Matrix(((0, 0, s, s * x), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
def through(p, x, c=.6, mat="alu", out=40.0):
    """Cutter through both flanks at +-x with chamfered rims."""
    return rings([_x(offset(p, i), t) for t, i in ([(-x - out, c), (-x, c), (-x + c, 0), (x - c, 0), (x, c), (x + out, c)] if c else [(-x - out, 0), (x + out, 0)])], mat)
def through_z(p, z0, z1, c=.6, mat="alu", out=30.0):
    return rings([_z(offset(p, i), t) for t, i in [(z0 - out, c), (z0, c), (z0 + c, 0), (z1 - c, 0), (z1, c), (z1 + out, c)]], mat)
def _bool(a, b, op):
    n0 = len(a.data.vertices); sig = lambda m: (len(m.vertices), round(sum(v.co.length_squared for v in m.vertices), 2)); s0 = sig(a.data)
    for solver in ("MANIFOLD", "EXACT"):
        md = a.modifiers.new("b", "BOOLEAN"); md.object = b; md.operation = op; md.solver = solver
        dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(a.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg); a.modifiers.remove(md)
        same = op != "UNION" and sig(me) == s0
        if len(me.polygons) and not same: break
        if solver == "EXACT": print("BOOL no effect", op, a.name, b.name, n0)
    old = a.data; a.data = me; bpy.data.meshes.remove(old)
def kill(o): me = o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(me)
def cut(a, *cs):
    if a is None: [kill(c) for c in cs if c]; return None
    for c in filter(None, cs): _bool(a, c, "DIFFERENCE"); kill(c)
    return a
def fuse(a, *bs):
    for b in filter(None, bs): _bool(a, b, "UNION"); kill(b)
    return a
def common(a, b): _bool(a, b, "INTERSECT"); kill(b); return a

# ---------------------------------------------------------------- features
def slot(yc, zc, l, h, lean=30.0, r=2.0):
    """The house slot: a parallelogram whose ends follow the 30 degree 'kant' line."""
    k = math.tan(math.radians(lean)) * h / 2; return P((yc - l / 2 - k, zc - h / 2, r), (yc + l / 2 - k, zc - h / 2, r), (yc + l / 2 + k, zc + h / 2, r), (yc - l / 2 + k, zc + h / 2, r))
def rail(y0, y1, z, mat="matte", pitch=10.0, gap=5.2, w=21.0, h=5.0, x=0):
    """Accessory rail whose top is at z."""
    if LITE: return [ext(csec(w - 3, z - h - 3.5, z - 1.2, 1, 0, x), y0, y1, .5, mat)]
    s = csec(w, z - h, z, (2.3, 2.3), (3.0, 2.4), x); base = [ext(csec(w - 5.6, z - h - 3.5, z - 2.9, .5, 0, x), y0 + .4, y1 - .4, .4, mat)]
    n = int((y1 - y0 + gap) // pitch); off = (y1 - y0 - (n * pitch - gap)) / 2
    return base + [ext(s, y0 + off + i * pitch, y0 + off + i * pitch + pitch - gap, .35, mat) for i in range(n)]
def tube(path, r, n=12, mat="steel", bend=10.0, step=4):
    """Round bar swept along a polyline whose corners are rounded with radius bend."""
    p = [np.array(q, float) for q in path]; c = [p[0]]
    for i in range(1, len(p) - 1):
        a, b = p[i - 1] - p[i], p[i + 1] - p[i]; la, lb = np.linalg.norm(a), np.linalg.norm(b); t = min(bend, la * .49, lb * .49); s, e = p[i] + a / la * t, p[i] + b / lb * t
        c += [(1 - f) ** 2 * s + 2 * f * (1 - f) * p[i] + f * f * e for f in np.linspace(0, 1, step + 1)]
    c.append(p[-1]); u, _, d = basis(c[1] - c[0]); u = np.array(u); rs = []; q = np.arange(n) * 2 * math.pi / n
    for i in range(len(c)):
        d = c[min(i + 1, len(c) - 1)] - c[max(i - 1, 0)]; d /= np.linalg.norm(d); u = u - d * (u @ d); u /= np.linalg.norm(u); v = np.cross(d, u); rs.append(c[i] + r * (np.outer(np.cos(q), u) + np.outer(np.sin(q), v)))
    return rings(rs, mat)
def screw(o, d, r=2.6, h=1.6, mat="steel", hexr=None, sink=0.0):
    if LITE: return None
    """Socket head screw standing h above the surface point o along d."""
    hexr = hexr or r * .52; a = lathe([(-1.5, r), (h - .35, r), (h, r - .35)], 20, o, d, mat); return cut(a, lathe([(h - r * .8, hexr), (h + 2, hexr)], 6, o, d, "cavity"))
def lug(o, d, r=3.2, h=2.4, mat="steel"):
    if LITE: return None
    """Low cap screw with a leaning cross-drilled slot, the house fastener for covers."""
    a = lathe([(-1.5, r), (h - .5, r), (h, r - .5)], 24, o, d, mat); u, v, w = basis(d); m = Matrix(((u.x, v.x, w.x, o[0] + w.x * h), (u.y, v.y, w.y, o[1] + w.y * h), (u.z, v.z, w.z, o[2] + w.z * h), (0, 0, 0, 1))); return cut(a, xf(pocket(slot(0, 0, r * 1.15, r * .42, 30, .2), Matrix.Identity(4), h * .5, .15, "cavity", out=3), m))
def pin(o, d, r=2.2, h=.5, mat="steel"):
    if LITE: return None
    return lathe([(-1.5, r), (h - .25, r), (h, r - .25), (h, r * .5), (h - .35, r * .32)], 20, o, d, mat)
def socket(o, d, r=4.8, h=1.0, mat="steel"):
    if LITE: return None
    """Sling socket: raised ring with a round recess."""
    a = lathe([(-2, r + 1.6), (h - .5, r + 1.6), (h, r + 1.1)], 24, o, d, mat); return cut(a, lathe([(h - 6, r), (h - .4, r), (h + .01, r + .4), (h + 3, r + .4)], 24, o, d, "cavity"))
def serrations(ys, z0, z1, x, depth=.9, w=1.8, lean=20.0, s=0):
    """Slanted V grooves on the flanks at +-x (s: 0 both, 1 right, -1 left)."""
    out = []
    if LITE: return out
    k = math.tan(math.radians(lean)) * (z1 - z0) / 2
    for y in ys:
        p = P((y - w / 2 - k, z0), (y + w / 2 - k, z0), (y + w / 2 + k, z1), (y - w / 2 + k, z1))
        for q in ([1, -1] if s == 0 else [s]):
            m = side(x, q); r = [np.stack([*offset(p, i).T, np.full(len(p), t)], 1) for t, i in [(-depth, -w * .36), (0, 0), (4, 0)]]; out.append(xf(rings(r, "alu"), m))
    return out
def grip(sections, tilt=17.0, mat="poly", n=2.7, k=28, top_c=0, bot_c=2.2, name="s"):
    """Pistol grip: sections [(height, width, depth, y offset)] from top to bottom along an axis tilted rearwards."""
    t = math.tan(math.radians(tilt)); r = []
    for h, w, d, y in sections: r.append(_z(superell(w, d, n, k, 0, y + t * h), h))
    h, w, d, y = sections[-1]; r[-1][:, 2] += bot_c; r.append(_z(superell(w - 2 * bot_c, d - 2 * bot_c, n, k, 0, y + t * h), h))
    return rings(r, mat)

# ---------------------------------------------------------------- weapon container
class Weapon:
    def __init__(s, wid, length): s.id, s.length, s.nodes, s.markers, s.meta, s.decals, s.attach, s.wear = wid, length, {}, {}, {}, [], [], []
    def node(s, name, parts, pivot=(0, 0, 0), parent=None, scale=1.0, sep=False):
        """Fuses the parts of one moving group. scale: relative texel density."""
        parts = [p for p in (parts if isinstance(parts, (list, tuple)) else [parts]) if p]; a = parts[0]
        fuse(a, *parts[1:]); a.name = name; s.nodes[name] = dict(obj=a, pivot=tuple(pivot), parent=parent, scale=scale); return a
    def marker(s, name, pos, fwd=(0, 1, 0), up=(0, 0, 1), parent=None): s.markers[name] = dict(pos=list(pos), fwd=list(fwd), up=list(up), parent=parent)
    def text(s, node, sd, at, h, txt, depth=.12, fill=None, align=0, rot=0): s.decals.append(dict(t="text", node=node, side=sd, at=at, h=h, s=txt, depth=depth, fill=fill, align=align, rot=rot))
    def stipple(s, node, sd, poly, pitch=1.5, depth=.28, border=.8, style="kant"): s.decals.append(dict(t="stipple", node=node, side=sd, poly=np.asarray(poly).tolist(), pitch=pitch, depth=depth, border=border, style=style))
    def groove(s, node, sd, pts, w=.7, depth=.3, closed=False, fill=None): s.decals.append(dict(t="groove", node=node, side=sd, pts=np.asarray(pts).tolist(), w=w, depth=depth, closed=closed, fill=fill))
    def worn(s, *zones):
        """Handled places (x, y, z, radius, strength) where edges lose their finish sooner."""
        s.wear += [list(map(float, z)) for z in zones]
    def fillc(s, node, sd, poly, colour, depth=0): s.decals.append(dict(t="fill", node=node, side=sd, poly=np.asarray(poly).tolist(), fill=colour, depth=depth))
NARROW = 2.7
def clean(o):
    """Welds, dissolves, splits every hard edge and stores normals so that large planes stay flat and chamfers carry the highlight."""
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.004); bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=.004)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(.4), use_dissolve_boundaries=False, verts=bm.verts, edges=bm.edges, delimit={"MATERIAL"})
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_area() < 1e-6], context="FACES_ONLY")
    bm.normal_update(); bent = [f for f in bm.faces if len(f.verts) > 3 and max(abs((v.co - f.verts[0].co).dot(f.normal)) for v in f.verts) > .04]
    if bent: bmesh.ops.triangulate(bm, faces=bent, quad_method="SHORT_EDGE", ngon_method="BEAUTY")
    bm.normal_update(); bm.faces.ensure_lookup_table(); bm.faces.index_update(); nf = len(bm.faces); area = np.array([f.calc_area() for f in bm.faces]); thin = np.array([2 * f.calc_area() / max(f.calc_perimeter(), 1e-6) for f in bm.faces]); up = list(range(nf))
    def root(i):
        while up[i] != i: up[i] = up[up[i]]; i = up[i]
        return i
    hard = []
    for e in bm.edges:
        if len(e.link_faces) != 2: hard.append(e); continue
        a, b = e.link_faces; g = math.degrees(a.normal.angle(b.normal, 0)) if a.normal.length > .1 and b.normal.length > .1 else 0
        if g < .6: up[root(a.index)] = root(b.index)
        if g > 52 or (g > 23 and min(thin[a.index], thin[b.index]) > NARROW): hard.append(e)
    grp = np.zeros(nf)
    for i in range(nf): grp[root(i)] += area[i]
    w = np.array([grp[root(i)] for i in range(nf)]); fl = bm.faces.layers.int.new("fid")
    for f in bm.faces: f.smooth = True; f[fl] = f.index
    bmesh.ops.split_edges(bm, edges=[e for e in hard if e.is_valid]); bm.normal_update(); fan = {}
    for v in bm.verts: fan[v] = [(lp.face.normal.copy(), w[lp.face[fl]] ** 2 * max(lp.calc_angle(), .02)) for lp in v.link_loops]
    nrm = []; lim = math.cos(math.radians(23.5))
    for f in bm.faces:
        big = thin[f[fl]] > NARROW; fn = f.normal
        for lp in f.loops:      # a real facet keeps to itself and to gently turning neighbours; chamfers take the mean of their surroundings
            n = Vector((0, 0, 0))
            for q, k in fan[lp.vert]:
                if not big or q.dot(fn) > lim: n += q * k
            nrm.append(n.normalized() if n.length > 1e-12 else fn.copy())
    bm.to_mesh(o.data); bm.free(); o.data.normals_split_custom_set(nrm); return o
def tris(o): return sum(len(p.vertices) - 2 for p in o.data.polygons)
