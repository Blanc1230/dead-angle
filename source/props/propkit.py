"""propkit: hard-surface and soft-surface prop library for Blender (run with tools/bl).

  import sys, os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
  from propkit import *
  @prop("side_table", tags="residence any", surface="wood", desc="walnut side table")
  def side_table(p):
      p.add(box(.5, .5, .03, mat="walnut").at(0, 0, .45))
      p.add(tube([(0, 0, .02), (0, 0, .45)], .02, mat="metal_black"))
  if __name__ == "__main__": build()

  tools/bl source/props/villa/x.py [--only=side_table,bed] [--preview]   writes build/props/<id>.json + .bin (and a quick picture)
  tools/gd tool res://qa/tools/props_build.gd --ids=side_table    makes game/assets/models/<id>/<id>.res + .tscn
  tools/gd tool -w res://qa/tools/props_shot.gd --ids=side_table  pictures in docs/qa/tmp/props/

Axes in Blender: metres, +Z up, the FRONT of a prop faces +Y (this becomes -Z in Godot), +X is the prop's right.
Every builder returns a Part resting with its BOTTOM at z=0 and centred in x and y (tubes, lofts and surfs stay where their points are).
Parts chain: .at(x,y,z) moves by, .rot(x=,y=,z=) degrees about the origin (or pivot=), .scale(), .copy(), .mirror("x"), .tint(r,g,b).
UVs are in metres (1 UV unit = 1 m), wood grain along V = the longest side unless grain="x|y|z" is given.
Vertex colour: alpha = baked ambient occlusion. For materials named tint_* rgb is the part's .tint(); for all others rgb follows
game/shaders/surf_common.gdshaderinc (R grime from occlusion, G 1 - wear, B 1 - wetness, set with .wet()).
Material names: see source/props/materials.json (add your own source/props/<area>/materials.json) or any game/materials/<name>.tres."""
import bpy, bmesh, math, os, sys, json, random, time, zlib
import numpy as np
from mathutils import Vector, Matrix, Euler, noise as mnoise
from mathutils.bvhtree import BVHTree
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
OUT = os.path.join(ROOT, "build/props")
D = math.radians
R = random.Random(7)                       # reseeded per prop, so every prop is reproducible on its own
def rnd(a, b): return R.uniform(a, b)
def lerp(a, b, t): return a + (b - a) * t
def smooth(t): t = min(1, max(0, t)); return t * t * (3 - 2 * t)
def nz(x, y=0., z=0., s=1.): return mnoise.noise(Vector((x * s, y * s, z * s)))
# ---------------------------------------------------------------------------------------------- Part
class Part:
    """Polygon soup in numpy: v (N,3); ln loops per face; lv vertex of each loop; uv per loop; fm material index per face."""
    def __init__(s, v, ln, lv, uv, mats, fm=None, angle=38., col=(1, 1, 1)):
        s.v = np.asarray(v, np.float64).reshape(-1, 3); s.ln = np.asarray(ln, np.int32); s.lv = np.asarray(lv, np.int32)
        s.uv = np.asarray(uv, np.float64).reshape(-1, 2); s.mats = [mats] if isinstance(mats, str) else list(mats)
        s.fm = np.zeros(len(s.ln), np.int32) if fm is None else np.asarray(fm, np.int32); s.angle = angle
        s.col = np.tile(np.asarray(col, np.float32), (len(s.v), 1)); s.ao = True; s.wetness = 0.
    def copy(s):
        q = Part(s.v.copy(), s.ln, s.lv, s.uv.copy(), list(s.mats), s.fm.copy(), s.angle); q.col = s.col.copy(); q.ao = s.ao; q.wetness = s.wetness; return q
    def m(s, mat): s.v = s.v @ np.array(mat.to_3x3()).T + np.array(mat.to_translation()); return s
    def at(s, x=0, y=0, z=0): s.v = s.v + np.array((x, y, z)); return s
    def rot(s, x=0, y=0, z=0, pivot=(0, 0, 0)):
        p = Vector(pivot); return s.m(Matrix.Translation(p) @ Euler((D(x), D(y), D(z))).to_matrix().to_4x4() @ Matrix.Translation(-p))
    def scale(s, x=1, y=None, z=None):
        y = x if y is None else y; z = x if z is None else z; s.v = s.v * np.array((x, y, z))
        return s.flip() if x * y * z < 0 else s
    def flip(s):
        e = np.cumsum(s.ln); b = e - s.ln; o = np.concatenate([np.arange(j - 1, i - 1, -1) for i, j in zip(b, e)]) if len(e) else np.zeros(0, int)
        s.lv = s.lv[o]; s.uv = s.uv[o]; return s
    def mirror(s, ax="x"): return s.copy().scale(*[-1 if a == ax else 1 for a in "xyz"])
    def tint(s, r, g=None, b=None): s.col = np.tile(np.array((r, r if g is None else g, r if b is None else b), np.float32), (len(s.v), 1)); return s
    def wet(s, k=1.): s.wetness = k; return s
    def mat(s, m): s.mats = [m]; s.fm[:] = 0; return s
    def soft(s, angle=180.): s.angle = angle; return s
    def uvfit(s, rect=(0, 0, 1, 1), axes="xz"):
        """Map the part's bounding rectangle in two axes to an atlas rectangle (u0,v0,u1,v1), v measured from the top of the picture."""
        a, b = ["xyz".index(c) for c in axes]; lo, hi = s.v.min(0), s.v.max(0); p = s.v[s.lv]
        u = (p[:, a] - lo[a]) / max(1e-9, hi[a] - lo[a]); w = (p[:, b] - lo[b]) / max(1e-9, hi[b] - lo[b])
        s.uv = np.stack([lerp(rect[0], rect[2], u), -lerp(rect[3], rect[1], w)], 1); return s
    def warp(s, f):
        """f(x,y,z) -> (x,y,z) on every vertex."""
        s.v = np.array([f(*p) for p in s.v], np.float64).reshape(-1, 3); return s
    def lump(s, amp, size=.1, seed=0):
        """Organic irregularity: displaces along a 3D noise field."""
        k = 1 / size
        s.v = s.v + amp * np.array([[mnoise.noise(Vector(p * k) + Vector((seed + 11.3 * i, seed * .7, i * 5.1))) for i in range(3)] for p in s.v]); return s
    def bounds(s): return s.v.min(0), s.v.max(0)
    def normals(s):
        e = np.cumsum(s.ln); return np.array([_newell(s.v[s.lv[b:c]]) for b, c in zip(e - s.ln, e)])
class Group(list):
    def _each(s, n, *a, **k):
        for q in s: getattr(q, n)(*a, **k)
        return s
    def at(s, *a, **k): return s._each("at", *a, **k)
    def rot(s, *a, **k): return s._each("rot", *a, **k)
    def scale(s, *a, **k): return s._each("scale", *a, **k)
    def tint(s, *a, **k): return s._each("tint", *a, **k)
    def warp(s, f): return s._each("warp", f)
    def m(s, x): return s._each("m", x)
    def copy(s): return Group(q.copy() for q in s)
    def mirror(s, ax="x"): return Group(q.mirror(ax) for q in s)
    def bounds(s): b = [q.bounds() for q in s]; return np.min([i[0] for i in b], 0), np.max([i[1] for i in b], 0)
def group(*a):
    g = Group()
    for q in a: g.extend(q) if isinstance(q, (list, tuple)) else g.append(q)
    return g
def _newell(p): q = np.roll(p, -1, 0); n = np.cross(p, q).sum(0); l = np.linalg.norm(n); return n / l if l > 1e-14 else np.array((0, 0, 1.))
def _uvbox(p, grain=None, seed=None):
    """Box projection in metres on the part's own axes, V along the grain."""
    lo, hi = p.bounds(); g = "xyz".index(grain) if grain else int(np.argmax(hi - lo)); n = p.normals(); ax = np.argmax(np.abs(n) - np.array((0, .001, .002)), 1)
    o = np.array((R.random() * 7, R.random() * 7)); P = p.v[p.lv]; ax = np.repeat(ax, p.ln); uv = np.zeros((len(P), 2))
    for a in range(3):
        i = [k for k in range(3) if k != a]
        if g == i[0]: i = i[::-1]
        k = ax == a; uv[k, 0] = P[k, i[0]]; uv[k, 1] = P[k, i[1]]
    p.uv = uv + o; return p
def from_bm(bm, mat, grain=None, angle=38., uv=True, free=True):
    bm.verts.index_update(); v = [x.co[:] for x in bm.verts]; ln = [len(f.verts) for f in bm.faces]; lv = [x.index for f in bm.faces for x in f.verts]
    p = Part(v, ln, lv, np.zeros((len(lv), 2)), mat, [f.material_index for f in bm.faces], angle)
    if free: bm.free()
    return _uvbox(p, grain) if uv else p
def _bevel(bm, w, seg=1, angle=35., profile=.7):
    if w <= 0: return
    bm.normal_update(); e = [x for x in bm.edges if len(x.link_faces) == 2 and x.calc_face_angle(0) > D(angle)]
    if e: bmesh.ops.bevel(bm, geom=e, offset=w, offset_type="OFFSET", segments=seg, profile=profile, affect="EDGES", clamp_overlap=True, miter_outer="SHARP")
# ---------------------------------------------------------------------------------------------- hard surface
def box(w, d, h, bevel=.003, seg=1, mat="metal_black", grain=None):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.)
    for v in bm.verts: v.co = (v.co.x * w, v.co.y * d, (v.co.z + .5) * h)
    _bevel(bm, min(bevel, .45 * min(w, d, h)), seg); return from_bm(bm, mat, grain)
def rrect(w, d, r=.02, n=4):
    """Rounded rectangle outline, counter-clockwise. r may be a list of four radii (+x+y, -x+y, -x-y, +x-y)."""
    r = [r] * 4 if not isinstance(r, (list, tuple)) else r; o = []
    for i, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        q = min(r[i], w / 2 - 1e-5, d / 2 - 1e-5); c = (sx * (w / 2 - q), sy * (d / 2 - q))
        if q <= 1e-5: o.append((sx * w / 2, sy * d / 2)); continue
        for k in range(n + 1): a = math.pi / 2 * (i + k / n); o.append((c[0] + q * math.cos(a), c[1] + q * math.sin(a)))
    return o
def circle(r, n=24, cx=0, cy=0, ry=None): return [(cx + r * math.cos(2 * math.pi * i / n), cy + (ry or r) * math.sin(2 * math.pi * i / n)) for i in range(n)]
def plate(outline, h, holes=(), bevel=.002, seg=1, mat="metal_black", grain=None, angle=35.):
    """Extruded 2D outline (x,y) with optional holes (lists of points): worktops, frames, panels, brackets."""
    bm = bmesh.new()
    if holes:
        for ring in [outline, *holes]:
            vs = [bm.verts.new((x, y, 0)) for x, y in ring]
            for i in range(len(vs)): bm.edges.new((vs[i - 1], vs[i]))
        bmesh.ops.triangle_fill(bm, use_beauty=True, use_dissolve=False, edges=bm.edges[:]); bm.normal_update()
        bmesh.ops.dissolve_limit(bm, angle_limit=.01, verts=bm.verts[:], edges=bm.edges[:], delimit=set())
    else: bm.faces.new([bm.verts.new((x, y, 0)) for x, y in outline])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.normal_update()
    if bm.faces and sum(f.normal.z * f.calc_area() for f in bm.faces) > 0: bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    g = bmesh.ops.extrude_face_region(bm, geom=bm.faces[:], use_keep_orig=True); bmesh.ops.translate(bm, vec=(0, 0, h), verts=[x for x in g["geom"] if isinstance(x, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); _bevel(bm, min(bevel, h * .45), seg, angle)
    return from_bm(bm, mat, grain)
def slab(w, d, h, r=.02, bevel=.003, seg=1, n=5, mat="metal_black", grain=None): return plate(rrect(w, d, r, n), h, (), bevel, seg, mat, grain)
def frame(w, h, b, t, bevel=.002, mat="metal_black", r=0, bb=None):
    """Upright rectangular frame in the XZ plane, bar width b, depth t, bottom at z=0, front at +y."""
    p = plate(rrect(w, h, r), t, [rrect(w - 2 * b, h - 2 * (bb or b), max(0, r - b))], bevel, 1, mat); return p.rot(x=90).at(0, t / 2, h / 2)
def lathe(prof, n=32, mat="ceramic_white", angle=38., close=False, arc=360.):
    """Revolves [(r, z), ...] (bottom to top along the outside) around Z. close=True joins the last point to the first (hollow vessels)."""
    pr = [(max(0, a), b) for a, b in prof]; full = arc >= 359.9; m = n if full else n + 1; v = []; idx = []; L = [0]
    for i in range(1, len(pr)): L.append(L[-1] + math.dist(pr[i], pr[i - 1]))
    for r, z in pr:
        if r < 1e-6: idx.append([len(v)] * (n + 1)); v.append((0, 0, z)); continue
        b = len(v); v += [(r * math.cos(D(arc) * k / n), r * math.sin(D(arc) * k / n), z) for k in range(m)]; idx.append([b + (k % m if full else k) for k in range(n + 1)])
    ln, lv, uv = [], [], []; rm = max(r for r, _ in pr); o = (R.random() * 5, R.random() * 5); prs = list(zip(range(len(pr) - 1), range(1, len(pr)))) + ([(len(pr) - 1, 0)] if close else [])
    for i, j in prs:
        for k in range(n):
            q = [(idx[i][k], k, i), (idx[i][k + 1], k + 1, i), (idx[j][k + 1], k + 1, j), (idx[j][k], k, j)]; f = []
            for a in q:
                if a[0] not in [x[0] for x in f]: f.append(a)
            if len(f) < 3: continue
            ln.append(len(f)); lv += [a[0] for a in f]; uv += [(o[0] + a[1] / n * D(arc) * rm, o[1] + L[a[2]]) for a in f]
    return Part(v, ln, lv, uv, mat, None, angle)
def cyl(r, h, bevel=.002, n=24, mat="metal_black", r2=None, seg=1):
    r2 = r if r2 is None else r2; b = min(bevel, h * .45, r * .9, r2 * .9 if r2 > 0 else 1)
    if b <= 0: return lathe([(0, 0), (r, 0), (r2, h), (0, h)], n, mat)
    c = [(b * (1 - math.cos(math.pi / 2 * k / seg)), b * (1 - math.sin(math.pi / 2 * k / seg))) for k in range(seg + 1)]     # quarter round
    return lathe([(0, 0), *[(r - b + b * math.sin(math.pi / 2 * k / seg), b - b * math.cos(math.pi / 2 * k / seg)) for k in range(seg + 1)],
                  *[(r2 - b + b * math.cos(math.pi / 2 * k / seg), h - b + b * math.sin(math.pi / 2 * k / seg)) for k in range(seg + 1)], (0, h)], n, mat)
def cup(r, h, t=.003, n=28, mat="ceramic_white", r0=None, lip=.6, foot=0.):
    """Open vessel of wall thickness t; r0 = radius at the bottom."""
    r0 = r if r0 is None else r0; b = min(.4 * h, r0 * .35)
    out = [(0, foot), (r0 - b, foot), (r0 - b * .3, foot + b * .25), (lerp(r0, r, b / h), foot + b), (r, h - t * .3)]
    return lathe([*out, (r - t * .5, h), (r - t, h - t * .3), (lerp(r0, r, b / h) - t, foot + b), (r0 - b * .3 - t, foot + b * .3 + t), (max(.001, r0 - b - t), foot + t), (0, foot + t)], n, mat, 50)
def ball(r, n=20, mat="metal_black", squash=1.): return lathe([(r * math.sin(math.pi * i / (n // 2)), r * squash * (1 - math.cos(math.pi * i / (n // 2)))) for i in range(n // 2 + 1)], n, mat, 180)
def fillet(path, r, n=5, closed=False):
    """Rounds the corners of a polyline."""
    P = [Vector(p) for p in path]; o = []; N = len(P)
    for i, p in enumerate(P):
        if not closed and i in (0, N - 1): o.append(p); continue
        a, b = P[i - 1] - p, P[(i + 1) % N] - p; la, lb = a.length, b.length
        if la < 1e-6 or lb < 1e-6: continue
        a.normalize(); b.normalize(); t = math.acos(max(-1, min(1, a.dot(b))))
        if t > D(178) or r <= 0: o.append(p); continue
        k = min(r / math.tan(t / 2), la * .49, lb * .49); q = k * math.tan(t / 2); c = p + (a + b).normalized() * (q / math.sin(t / 2)); s, e = p + a * k - c, p + b * k - c
        sn, en = s.normalized(), e.normalized()
        for j in range(n + 1): o.append(c + sn.slerp(en, j / n) * q)
    return o
def bez(p0, p1, p2, p3, n=12): p0, p1, p2, p3 = map(Vector, (p0, p1, p2, p3)); return [p0 * (1 - t) ** 3 + 3 * p1 * t * (1 - t) ** 2 + 3 * p2 * t * t * (1 - t) + p3 * t ** 3 for t in [i / n for i in range(n + 1)]]
def spline(pts, n=6, closed=False):
    """Catmull-Rom through the points."""
    P = [Vector(p) for p in pts]; N = len(P); o = []
    for i in range(N if closed else N - 1):
        a, b, c, d = (P[(i - 1) % N], P[i], P[(i + 1) % N], P[(i + 2) % N]) if closed else (P[max(0, i - 1)], P[i], P[i + 1], P[min(N - 1, i + 2)])
        for k in range(n): t = k / n; o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return o if closed else o + [P[-1]]
def sweep(prof, path, mat="metal_black", closed=False, up=(0, 0, 1), caps=True, scale=None, angle=38., twist=0.):
    """Sweeps a closed 2D outline (side, up) along a 3D path with a rotation-minimising frame. scale(t) optional."""
    P = [Vector(p) for p in path]; N = len(P); T = []
    for i in range(N):
        a = P[(i - 1) % N] if closed else P[max(0, i - 1)]; b = P[(i + 1) % N] if closed else P[min(N - 1, i + 1)]; T.append((b - a).normalized())
    u = Vector(up); u = u - T[0] * u.dot(T[0])
    if u.length < 1e-4: u = Vector((0, 1, 0)); u = u - T[0] * u.dot(T[0])
    if u.length < 1e-4: u = Vector((1, 0, 0))
    u.normalize(); U = [u]
    for i in range(1, N): u = (T[i - 1].rotation_difference(T[i]) @ u); u = (u - T[i] * u.dot(T[i])).normalized(); U.append(u)
    tw = 0.
    if closed: e = T[-1].rotation_difference(T[0]) @ U[-1]; tw = math.atan2(e.cross(U[0]).dot(T[0]), e.dot(U[0]))
    v, L = [], [0]; m = len(prof); per = [0]
    for i in range(1, m + 1): per.append(per[-1] + math.dist(prof[i % m], prof[i - 1]))
    for i in range(N):
        if i: L.append(L[-1] + (P[i] - P[i - 1]).length)
        t = i / max(1, N - 1); a = tw * i / N + D(twist) * t; uu = Matrix.Rotation(a, 3, T[i]) @ U[i] if a else U[i]; s = T[i].cross(uu); k = scale(t) if scale else 1.; kx, ky = k if isinstance(k, tuple) else (k, k)
        v += [P[i] + s * (x * kx) + uu * (y * ky) for x, y in prof]
    ln, lv, uv = [], [], []; o = (R.random() * 5, R.random() * 5); L.append(L[-1] + (P[0] - P[-1]).length)
    for i in range(N if closed else N - 1):
        for k in range(m):
            a, b = i * m, ((i + 1) % N) * m; q = (k + 1) % m; ln.append(4); lv += [a + k, a + q, b + q, b + k]; uv += [(o[0] + x, o[1] + y) for x, y in ((per[k], L[i]), (per[k + 1], L[i]), (per[k + 1], L[i + 1]), (per[k], L[i + 1]))]
    if caps and not closed:
        for b, r in ((0, True), ((N - 1) * m, False)): i = list(range(m)); i = i[::-1] if r else i; ln.append(m); lv += [b + j for j in i]; uv += [prof[j] for j in i]
    p = Part([x[:] for x in v], ln, lv, uv, mat, None, angle); area = sum(prof[i - 1][0] * prof[i][1] - prof[i][0] * prof[i - 1][1] for i in range(m))
    return p.flip() if area > 0 else p
def tube(path, r, n=10, bend=0., mat="metal_black", closed=False, caps=True, bn=5, scale=None):
    if bend: path = fillet(path, bend, bn, closed)
    return sweep(circle(r, n), path, mat, closed, caps=caps, scale=scale, angle=50)
def bar(path, w, h, bend=0., mat="metal_black", closed=False, up=(0, 0, 1), r=.0015, bn=4):
    """Flat or square bar along a path: w sideways, h along up."""
    if bend: path = fillet(path, bend, bn, closed)
    return sweep(rrect(w, h, min(r, w * .3, h * .3), 1), path, mat, closed, up)
def surf(f, nu, nv, mat="fabric_grey", wu=False, wv=False, thick=0., uv=None, angle=180.):
    """Grid surface f(u, v) -> (x, y, z), u and v in 0..1. thick > 0 makes a closed sheet. UV follows the arc length unless uv(u, v) is given."""
    g = np.array([[f(i / nu, j / nv) for j in range(nv + (0 if wv else 1))] for i in range(nu + (0 if wu else 1))], np.float64); a, b = g.shape[:2]
    G = np.concatenate([g, g[:1]], 0) if wu else g; G = np.concatenate([G, G[:, :1]], 1) if wv else G
    du = np.concatenate([np.zeros((1, G.shape[1])), np.cumsum(np.linalg.norm(np.diff(G, axis=0), axis=2), 0)]); dv = np.concatenate([np.zeros((G.shape[0], 1)), np.cumsum(np.linalg.norm(np.diff(G, axis=1), axis=2), 1)], 1)
    du = np.repeat(du.mean(1)[:, None], G.shape[1], 1); dv = np.repeat(dv.mean(0)[None], G.shape[0], 0)
    ln, lv, uvs = [], [], []
    for i in range(nu):
        for j in range(nv):
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; ln.append(4); lv += [(x % a) * b + y % b for x, y in q]; uvs += [uv(x / nu, y / nv) if uv else (du[x, y], dv[x, y]) for x, y in q]
    p = Part(g.reshape(-1, 3), ln, lv, uvs, mat, None, angle); return thicken(p, thick) if thick else p
def thicken(p, t, rim=True):
    """Adds a back side at distance t against the vertex normals, closed at open borders."""
    fn = p.normals(); vn = np.zeros_like(p.v); np.add.at(vn, p.lv, np.repeat(fn, p.ln, 0)); vn /= np.maximum(1e-9, np.linalg.norm(vn, axis=1))[:, None]
    n = len(p.v); q = p.copy().flip(); e = {}; b = 0; ln, lv, uv = [p.ln, q.ln], [p.lv, q.lv + n], [p.uv, q.uv]; fm = [p.fm, p.fm]
    for f, k in enumerate(p.ln):
        l = p.lv[b:b + k]
        for i in range(k): e.setdefault((l[i], l[(i + 1) % k]), (p.uv[b + i], p.uv[b + (i + 1) % k]))
        b += k
    r = [(a, c, w) for (a, c), w in e.items() if (c, a) not in e] if rim else []
    if r: ln.append([4] * len(r)); lv.append([x for a, c, _ in r for x in (c, a, a + n, c + n)]); uv.append([x for _, _, w in r for x in (w[1], w[0], w[0] + .002, w[1] + .002)]); fm.append([0] * len(r))
    o = Part(np.concatenate([p.v, p.v - vn * t]), np.concatenate(ln), np.concatenate(lv), np.concatenate(uv), p.mats, np.concatenate(fm), min(p.angle, 80)); o.col = np.concatenate([p.col, p.col]); return o
def loft(rings, mat="plastic_black", caps=True, closed=False, angle=38., up=True):
    """Skins a list of point rings of equal length (counter-clockwise seen from the end)."""
    m = len(rings[0]); v = [tuple(x) for r in rings for x in r]; N = len(rings); ln, lv, uv = [], [], []; L = [0]
    for i in range(1, N): L.append(L[-1] + float(np.linalg.norm(np.mean(np.array(rings[i]), 0) - np.mean(np.array(rings[i - 1]), 0))))
    per = [0]
    for k in range(m): per.append(per[-1] + math.dist(rings[0][k], rings[0][(k + 1) % m]))
    for i in range(N if closed else N - 1):
        for k in range(m): a, b, q = i * m, ((i + 1) % N) * m, (k + 1) % m; ln.append(4); lv += [a + k, a + q, b + q, b + k]; j = min(i + 1, N - 1); uv += [(per[k], L[i]), (per[k + 1], L[i]), (per[k + 1], L[j]), (per[k], L[j])]
    if caps and not closed:
        ln += [m, m]; lv += list(range(m))[::-1] + [(N - 1) * m + k for k in range(m)]; uv += [(v[k][0], v[k][1]) for k in list(range(m))[::-1]] + [(v[(N - 1) * m + k][0], v[(N - 1) * m + k][1]) for k in range(m)]
    return Part(v, ln, lv, uv, mat, None, angle)
def stack(levels, mat="plastic_black", n=4, angle=38., caps=True, grain=None):
    """Lofts rounded rectangles [(w, d, r, z[, dx, dy]), ...] from bottom to top: moulded housings, tubs, soft plinths, keycaps."""
    p = loft([[(x + (l[4] if len(l) > 4 else 0), y + (l[5] if len(l) > 5 else 0), l[3]) for x, y in rrect(l[0], l[1], max(l[2], 1.1e-5), n)] for l in levels], mat, caps, False, angle); return _uvbox(p, grain)
def puffbox(w, d, h, r=.03, b=.02, mat="fabric_grey", seg=3, sag=.004, cells=6):
    """Cheap upholstered block: rounded edges and a slight swell, for sofa bases, arms, headboards, mattresses."""
    lv = [(w - 2 * b * (1 - math.sin(a)), d - 2 * b * (1 - math.sin(a)), r, b * (1 - math.cos(a))) for a in [math.pi / 2 * i / seg for i in range(seg + 1)]]; lv += [(l[0], l[1], l[2], h - l[3]) for l in lv[::-1]]
    p = stack([(max(.01, l[0]), max(.01, l[1]), max(.002, r - (w - l[0]) / 2), l[3]) for l in lv], mat, 4, 180); s = R.random() * 50
    return p.lump(sag, max(w, d) / cells, s) if sag else p
def card(w, h, mat, uv=(0, 0, 1, 1), back=False):
    """Upright picture rectangle facing +Y, bottom at z=0. uv = rectangle in the texture, v from the top."""
    p = Part([(w / 2, 0, 0), (-w / 2, 0, 0), (-w / 2, 0, h), (w / 2, 0, h)], [4], [0, 1, 2, 3], [(uv[0], -uv[3]), (uv[2], -uv[3]), (uv[2], -uv[1]), (uv[0], -uv[1])], mat); p.ao = False
    return group(p, p.copy().flip()) if back else p
def flat(w, d, mat, uv=(0, 0, 1, 1), t=0., side=None):
    """Sheet lying on the table, readable from -Y... the picture's top points to +Y. t adds thickness (side = edge material)."""
    p = Part([(-w / 2, -d / 2, t), (w / 2, -d / 2, t), (w / 2, d / 2, t), (-w / 2, d / 2, t)], [4], [0, 1, 2, 3], [(uv[0], -uv[3]), (uv[2], -uv[3]), (uv[2], -uv[1]), (uv[0], -uv[1])], mat)
    return group(p, box(w, d, t - .0002, min(.0008, t * .3), 1, side)) if t > .0005 and side else p
# ---------------------------------------------------------------------------------------------- Blender round trips
def to_obj(p, name="tmp", link=True):
    me = bpy.data.meshes.new(name); me.vertices.add(len(p.v)); me.vertices.foreach_set("co", p.v.astype(np.float32).ravel()); me.loops.add(len(p.lv)); me.loops.foreach_set("vertex_index", p.lv)
    me.polygons.add(len(p.ln)); me.polygons.foreach_set("loop_start", (np.cumsum(p.ln) - p.ln).astype(np.int32)); me.polygons.foreach_set("material_index", p.fm)
    u = me.uv_layers.new(name="UVMap"); u.uv.foreach_set("vector", p.uv.astype(np.float32).ravel()); a = me.attributes.new("tint", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.concatenate([p.col, np.ones((len(p.v), 1), np.float32)], 1).ravel())
    me.update(calc_edges=True); me.polygons.foreach_set("use_smooth", np.ones(len(p.ln), bool)); o = bpy.data.objects.new(name, me)
    if link: bpy.context.scene.collection.objects.link(o)
    return o
def from_obj(o, mats, angle=38., keep=False):
    dg = bpy.context.evaluated_depsgraph_get(); e = o.evaluated_get(dg); me = e.to_mesh(); n = len(me.vertices); v = np.zeros(n * 3, np.float32); me.vertices.foreach_get("co", v); lv = np.zeros(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", lv)
    ln = np.zeros(len(me.polygons), np.int32); me.polygons.foreach_get("loop_total", ln); fm = np.zeros(len(me.polygons), np.int32); me.polygons.foreach_get("material_index", fm); uv = np.zeros(len(me.loops) * 2, np.float32)
    if me.uv_layers: me.uv_layers[0].uv.foreach_get("vector", uv)
    p = Part(v, ln, lv, uv, mats, np.minimum(fm, (1 if isinstance(mats, str) else len(mats)) - 1), angle); a = me.attributes.get("tint")
    if a and a.domain == "POINT": c = np.zeros(n * 4, np.float32); a.data.foreach_get("color", c); p.col = c.reshape(-1, 4)[:, :3]
    p.m(o.matrix_world); e.to_mesh_clear()
    if not keep: d = o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(d)
    return p
def weld(p, d=1e-5):
    bm = bmesh.new(); o = to_obj(p, link=False); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=d); bm.to_mesh(o.data); bm.free(); bpy.context.scene.collection.objects.link(o); return from_obj(o, p.mats, p.angle)
def subdiv(p, lv=2, crease=None):
    """Catmull-Clark. crease = angle in degrees above which cage edges stay sharp-ish."""
    o = to_obj(weld(p)); m = o.modifiers.new("s", "SUBSURF"); m.levels = m.render_levels = lv
    if crease:
        bm = bmesh.new(); bm.from_mesh(o.data); c = bm.edges.layers.float.get("crease_edge") or bm.edges.layers.float.new("crease_edge"); bm.normal_update()
        for e in bm.edges:
            if len(e.link_faces) == 2 and e.calc_face_angle(0) > D(crease): e[c] = .7
        bm.to_mesh(o.data); bm.free()
    return from_obj(o, p.mats, 180)
def reduce(p, ratio):
    o = to_obj(p); m = o.modifiers.new("d", "DECIMATE"); m.ratio = ratio; m.use_collapse_triangulate = False; return from_obj(o, p.mats, p.angle)
def cut(p, *tools, grain=None):
    """Boolean difference (exact). UVs are projected again."""
    o = to_obj(p); ts = []
    for t in tools:
        for q in (t if isinstance(t, list) else [t]): k = to_obj(q); k.hide_set(True); m = o.modifiers.new("b", "BOOLEAN"); m.object = k; m.operation = "DIFFERENCE"; m.solver = "EXACT"; ts.append(k)
    r = from_obj(o, p.mats, p.angle)
    for k in ts: d = k.data; bpy.data.objects.remove(k); bpy.data.meshes.remove(d)
    r.fm[:] = 0; return _uvbox(r, grain)
# ---------------------------------------------------------------------------------------------- soft goods
def _simulate(o, colliders, frames, pressure, gravity, shrink, stiff, bend, quality, mass, air, self_col, friction, dist, pin):
    sc = bpy.context.scene; sc.gravity = (0, 0, -9.81 * gravity); sc.use_gravity = gravity > 0; sc.frame_start = 1; sc.frame_end = frames; cs = []
    for c in colliders:
        k = to_obj(c); k.modifiers.new("c", "COLLISION"); k.collision.thickness_outer = dist; k.collision.cloth_friction = friction; k.collision.damping = .8; k.collision.use_culling = False; cs.append(k)
    m = o.modifiers.new("cloth", "CLOTH"); s = m.settings; s.quality = quality; s.mass = mass; s.air_damping = air; s.tension_stiffness = s.compression_stiffness = stiff; s.shear_stiffness = stiff * .4; s.bending_stiffness = bend; s.tension_damping = s.compression_damping = 8; s.shear_damping = 6; s.bending_damping = .8
    s.use_pressure = pressure > 0; s.uniform_pressure_force = pressure; s.shrink_min = shrink; s.shrink_max = shrink; s.time_scale = 1.
    if pin: s.vertex_group_mass = pin; s.pin_stiffness = 2
    c = m.collision_settings; c.use_collision = bool(cs); c.distance_min = dist; c.collision_quality = 3; c.use_self_collision = self_col; c.self_distance_min = dist * 1.2; c.self_friction = 8; m.point_cache.frame_start = 1; m.point_cache.frame_end = frames
    for f in range(1, frames + 1): sc.frame_set(f)
    return cs
def _boxgrid(w, d, h, res, r=.0, nh=None):
    """Closed quad box with even cells, corners rounded in plan by r. Returns the Part and the seam loops (top ring, bottom ring) as vertex indices."""
    nx, ny = max(3, round(w / res)), max(3, round(d / res)); nh = nh or max(1, round(h / res)); id = {}; v = []; ln, lv, uv = [], [], []
    def V(i, j, k):
        if (i, j, k) not in id:
            x, y = (i / nx - .5) * w, (j / ny - .5) * d
            if r > 0:
                cx, cy = w / 2 - r, d / 2 - r; ax, ay = max(0, abs(x) - cx), max(0, abs(y) - cy)
                if ax > 0 and ay > 0: q = max(ax, ay) / math.hypot(ax, ay); x = math.copysign(cx + ax * q, x); y = math.copysign(cy + ay * q, y)
            id[(i, j, k)] = len(v); v.append((x, y, k / nh * h))
        return id[(i, j, k)]
    def F(q, t): ln.append(4); lv.extend(V(*a) for a in q); uv.extend(t)
    for i in range(nx):
        for j in range(ny):
            t = [((a / nx) * w, (b / ny) * d) for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]; F([(i, j, nh), (i + 1, j, nh), (i + 1, j + 1, nh), (i, j + 1, nh)], t); F([(i, j + 1, 0), (i + 1, j + 1, 0), (i + 1, j, 0), (i, j, 0)], [t[3], t[2], t[1], t[0]])
    ring = [(i, 0) for i in range(nx)] + [(nx, j) for j in range(ny)] + [(i, ny) for i in range(nx, 0, -1)] + [(0, j) for j in range(ny, 0, -1)]; P = len(ring); s = [0]
    for a in range(P): p, q = ring[a], ring[(a + 1) % P]; s.append(s[-1] + math.hypot((p[0] - q[0]) / nx * w, (p[1] - q[1]) / ny * d))
    for a in range(P):
        p, q = ring[a], ring[(a + 1) % P]
        for k in range(nh): F([(*p, k), (*q, k), (*q, k + 1), (*p, k + 1)], [(s[a], k / nh * h), (s[a + 1], k / nh * h), (s[a + 1], (k + 1) / nh * h), (s[a], (k + 1) / nh * h)])
    return v, ln, lv, uv, [V(*a, nh) for a in ring], [V(*a, 0) for a in ring]
def cushion(w, d, h, mat="fabric_grey", puff=3., grow=.025, piping=.0035, pipemat=None, res=.045, r=.03, dent=0., flop=0., keep=.7, boxed=True, frames=26, stiff=14., settle=False, base=.85, bend=.35, crown=.55, seed=0, pn=5):
    """Simulated upholstery cushion (cloth with inner pressure). boxed = seat cushion with a side band, otherwise a two-panel pillow.
    crown = how much of the simulated bulge above the seam is kept (foam core), h = finished height,
    dent = depth in metres of a sat-in hollow, flop = side-to-side slump, keep = decimation ratio. Returns a Group: body and piping."""
    hh = h * .8 if boxed else .012
    v, ln, lv, uv, top, bot = _boxgrid(w, d, hh, res, r, None if boxed else 1); rr = random.Random(seed + int(w * 1000) + int(d * 777)); p = Part(v, ln, lv, uv, mat, None, 180.)
    p.v += np.array([[nz(*q, 9.) * .004 for _ in (0,)] * 3 for q in (p.v + rr.random() * 50)]); p.v += np.array([[rr.uniform(-1, 1) * .0012 for _ in range(3)] for _ in p.v])
    o = to_obj(p); fl = [box(w * 3, d * 3, .05, 0).at(0, 0, -.053)] if settle else []; _k = _simulate(o, fl, frames, puff, .35 if settle else 0., -grow, stiff, bend, 6, .25, 1., False, 6., .003, None)
    q = from_obj(o, mat, 180)
    for k in _k: me = k.data; bpy.data.objects.remove(k); bpy.data.meshes.remove(me)
    if boxed and not settle:
        z = q.v[:, 2]; st = q.v[top][:, 2].mean(); z = np.where(z < 0, z * (1 - base), z); z = np.where(z > st, st + (z - st) * crown, z); q.v[:, 2] = z * (h / z.max())        # rests on something flat, foam core on top
    sx, sy = rr.uniform(-.08, .08), rr.uniform(-.06, .06); H = q.v[:, 2].max()
    if dent or flop:
        x, y, z = q.v.T; g = np.exp(-(((x / w - sx) / .27) ** 2 + ((y / d - sy) / .3) ** 2)); q.v[:, 2] = z - np.clip(z / H, 0, 1) * (dent * g + flop * (x / w) * np.clip(z / H, 0, 1))
    pt, pb = q.v[top].copy(), q.v[bot].copy(); g = group(reduce(q, keep) if keep < .99 else q)
    if piping:
        for ring in ((pt, pb) if boxed else ((pt + pb) / 2,)):
            c = ring.mean(0); a = ring - c; a[:, 2] = 0; a /= np.maximum(1e-6, np.linalg.norm(a, axis=1))[:, None]; ring = ring + a * piping * .4
            ring = (np.roll(ring, 1, 0) + 2 * ring + np.roll(ring, -1, 0)) / 4; g.append(tube([tuple(x) for x in ring], piping, pn, 0, pipemat or mat, True))
    z = min(q.v[:, 2].min() for q in g); return g.at(0, 0, -z)
def pillow(w=.5, d=.5, h=.16, **k): k = {"res": .032, "keep": 1., "puff": 7., "grow": .015, "boxed": False, "piping": 0., "r": .02, "settle": False, "stiff": 11., **k}; return cushion(w, d, h, **k)
def drape(w, d, onto, at=(0, 0, 1), mat="linen_white", res=.03, frames=60, thick=0., bend=.15, stiff=9., mass=.25, rotz=0., self_col=False, keep=1., grow=0., crumple=.006, friction=12., shape=None, dist=.006, pressure=0., pin=None):
    """Drops a cloth rectangle (or outline function shape(u,v)->(x,y[,z])) onto the parts in `onto` and returns the settled Part."""
    nu, nv = max(4, round(w / res)), max(4, round(d / res)); s = R.random() * 90
    def f(u, v): q = shape(u, v) if shape else ((u - .5) * w, (v - .5) * d); return q[0], q[1], (q[2] if len(q) > 2 else 0.) + crumple * 4 * nz(u * w * 5 + s, v * d * 5, s)
    p = surf(f, nu, nv, mat, uv=lambda u, v: (u * w, v * d)).rot(z=rotz).at(*at)
    o = to_obj(p); vg = None
    if pin:
        g = o.vertex_groups.new(name="pin"); vg = "pin"
        for i in range(nu + 1):
            for j in range(nv + 1):
                k = pin(i / nu, j / nv)
                if k > 0: g.add([i * (nv + 1) + j], k, "REPLACE")
    ks = _simulate(o, group(onto) if isinstance(onto, Part) else group(*onto), frames, pressure, 1., -grow, stiff, bend, 7, mass, 1.5, self_col, friction, dist, vg); q = from_obj(o, mat, 180)
    for k in ks: me = k.data; bpy.data.objects.remove(k); bpy.data.meshes.remove(me)
    if keep < .99: q = reduce(q, keep)
    return thicken(q, thick) if thick else q
def curtain(w, h, folds=None, depth=.11, mat="curtain_heavy", seed=0, nv=16, per=12, gather=1.):
    """Heavy pleated drape hanging in the XZ plane from z=h to z=0: pinched at the head, round folds that wander and open towards the hem. One layer, needs a two-sided material."""
    folds = folds or max(3, round(w / .165)); rr = random.Random(seed); am = [rr.uniform(.72, 1.18) for _ in range(folds + 2)]; lean_ = [rr.uniform(-.5, .5) for _ in range(folds + 2)]; wd = np.cumsum([0] + [rr.uniform(.8, 1.25) for _ in range(folds)]); wd = wd / wd[-1]
    def f(u, v):
        t = 1 - v; x = u * folds; i = min(folds - 1, int(x)); q = x - i; X = lerp(wd[i], wd[i + 1], q); a = lerp(am[i], am[i + 1], q); le = lerp(lean_[i], lean_[i + 1], q); k = lerp(.42, 1., smooth(t * 1.6)) * (1 + .12 * nz(X * 7, t * 2.2, seed)); c = w / folds
        s_ = math.sin(2 * math.pi * q); y = depth * .5 * a * k * s_ + .035 * t * t * nz(X * 2.3 + seed, t, seed); xx = (X - .5) * w * lerp(gather, 1, smooth(t * 1.5)) - c * .075 * k * math.sin(4 * math.pi * q) + c * .25 * le * t * s_ * .5
        return (xx, y, v * h + (0 if v else .006 * nz(X * 9, 1, seed)))
    return group(surf(f, folds * per, nv, mat))
def leaf(l, w, bend=.4, n=5, mat="leaf_green", uv=(0, 0, 1, 1), fold=.15):
    """Alpha-tested leaf blade from the origin along +Y, drooping; the picture's bottom is the stem."""
    def f(u, v): a = bend * v; r = l / max(.001, bend); return ((u - .5) * w, r * math.sin(a), -r * (1 - math.cos(a)) + abs(u - .5) * fold * w * 2)
    p = surf(f, 2, n, mat, uv=lambda u, v: (lerp(uv[0], uv[2], u), -lerp(uv[3], uv[1], v))); return p
# ---------------------------------------------------------------------------------------------- Prop
class Prop:
    def __init__(s, id, **k): s.id = id; s.k = k; s.nodes = {}; s.cur = "Mesh"; s.gi = {}; s.cols = []; s.marks = []; s.size = None; s.meta = {}; s.pivot = {}
    def add(s, *parts, node=None):
        l = s.nodes.setdefault(node or s.cur, [])
        for q in parts:
            if isinstance(q, (list, tuple)): s.add(*q, node=node)
            elif q is not None: l.append(q)
        return parts[0] if len(parts) == 1 else group(*parts)
    def node(s, name, gi=None, pivot=None):
        """Following add() calls go to this MeshInstance3D. gi="dynamic" keeps it out of the lightmap; pivot = its origin."""
        s.cur = name; s.nodes.setdefault(name, [])
        if gi: s.gi[name] = gi
        if pivot: s.pivot[name] = pivot
        return s
    def solid(s, w, d, h, x=0, y=0, z=0, rz=0, surface=None, rx=0): s.cols.append({"box": [w, d, h], "at": [x, y, z + h / 2], "rz": rz, "rx": rx, "surface": surface}); return s
    def hull(s, *parts, surface=None): g = group(*parts); s.cols.append({"hull": np.concatenate([q.v for q in g]), "surface": surface}); return s
    def mark(s, name, x, y, z, **meta): s.marks.append({"name": name, "at": [x, y, z], "meta": meta}); return s
    def light(s, name, x, y, z, **m):
        """Where a mapper should put the real light: kind=omni|spot|area, kelvin, lumens, range, angle, size."""
        return s.mark(name, x, y, z, light=m)
ALPHA = ("glass", "leaf", "water", "liquid", "mesh_", "perforated", "screen_", "cable_card")          # never occlude
def _mesh_arrays(parts, name):
    """Joins parts of equal smoothing angle, computes area-weighted normals, returns per-corner arrays."""
    out = []
    for ang in sorted({q.angle for q in parts}):
        ps = [q for q in parts if q.angle == ang]; mats = sorted({m for q in ps for m in q.mats}); vo = 0; V, C, LN, LV, UV, FM, AO, WE = [], [], [], [], [], [], [], []
        for q in ps: V.append(q.v); C.append(q.col); LN.append(q.ln); LV.append(q.lv + vo); UV.append(q.uv); FM.append(np.array([mats.index(m) for m in q.mats], np.int32)[q.fm]); AO.append(np.full(len(q.v), q.ao)); WE.append(np.full(len(q.v), q.wetness)); vo += len(q.v)
        p = Part(np.concatenate(V), np.concatenate(LN), np.concatenate(LV), np.concatenate(UV), mats, np.concatenate(FM), ang); p.col = np.concatenate(C); p.wet = np.concatenate(WE); o = to_obj(p, name)
        if ang < 179: o.data.set_sharp_from_angle(angle=D(ang)); w = o.modifiers.new("w", "WEIGHTED_NORMAL"); w.mode = "FACE_AREA_WITH_ANGLE"; w.weight = 60; w.keep_sharp = True
        e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = e.to_mesh(); me.calc_loop_triangles(); nt = len(me.loop_triangles); tl = np.zeros(nt * 3, np.int32); me.loop_triangles.foreach_get("loops", tl); tm = np.zeros(nt, np.int32); me.loop_triangles.foreach_get("material_index", tm)
        cn = np.zeros(len(me.loops) * 3, np.float32); me.corner_normals.foreach_get("vector", cn); lv = np.zeros(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", lv)
        out.append((p, mats, tl.reshape(-1, 3), tm, cn.reshape(-1, 3), lv, np.concatenate(AO))); e.to_mesh_clear(); d = o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(d)
    return out
_DIRS = None
def _ao(points, normals, tree, reach, floor):
    global _DIRS
    if _DIRS is None: g = math.pi * (3 - math.sqrt(5)); _DIRS = [(math.sqrt((i + .5) / 36) * math.cos(g * i), math.sqrt((i + .5) / 36) * math.sin(g * i), math.sqrt(1 - (i + .5) / 36)) for i in range(36)]
    o = np.ones(len(points), np.float32)
    for i, (p, n) in enumerate(zip(points, normals)):
        n = Vector(n); p = Vector(p) + n * .0015; t = n.orthogonal().normalized(); b = n.cross(t); h = 0.
        for x, y, z in _DIRS:
            d = t * x + b * y + n * z; r = tree.ray_cast(p, d, reach)[3]
            if r is None and floor and d.z < -1e-3: r = -p.z / d.z; r = r if 0 <= r < reach else None
            if r is not None: h += 1 - r / reach
        o[i] = 1 - h / 36
    return o
def _relax(q, n=3):
    """Occlusion of soft goods is averaged over neighbouring vertices, so cushions show no blotches."""
    e = np.cumsum(q.ln); nx = np.arange(len(q.lv)) + 1; nx[e - 1] = e - q.ln; a, b = q.lv, q.lv[nx]; w = q.aov; d = np.bincount(a, minlength=len(w)) + np.bincount(b, minlength=len(w))
    for _ in range(n): w = .4 * w + .6 * (np.bincount(a, w[b], len(w)) + np.bincount(b, w[a], len(w))) / np.maximum(1, d)
    return w
def export(p):
    t0 = time.time(); nodes = {n: _mesh_arrays(q, n) for n, q in p.nodes.items() if q}; allv = np.concatenate([a[0].v for q in nodes.values() for a in q]); lo, hi = allv.min(0), allv.max(0); reach = p.k.get("ao_reach", min(.35, max(.04, float((hi - lo).max()) * .35))); mount = p.k.get("mount", "floor")
    V, F, vo = [], [], 0
    for q in nodes.values():
        for a, mats, tl, tm, cn, lv, _ in q:
            ok = np.array([not m.startswith(ALPHA) for m in mats])[tm]; V.append(a.v); F.append(lv[tl[ok]] + vo); vo += len(a.v)
    tree = BVHTree.FromPolygons(np.concatenate(V).tolist(), np.concatenate(F).tolist()) if sum(map(len, F)) else None; blob = bytearray(); meta = []; tris = 0
    def put(a): o = len(blob); blob.extend(a.tobytes()); return [o, a.nbytes]
    for n, q in nodes.items():
        pv = np.array(p.pivot.get(n, (0, 0, 0)), np.float64); by = {}
        for a, mats, tl, tm, cn, lv, aof in q:
            for k, m in enumerate(mats):
                t = tl[tm == k]
                if len(t): by.setdefault(m, []).append((a, t.ravel(), cn, lv, aof))
        surfs = []
        for m in sorted(by):
            PO, NO, UV, CO, IX, b = [], [], [], [], [], 0
            for a, l, cn, lv, aof in by[m]:
                vi = lv[l]; key = np.concatenate([a.v[vi].round(6), cn[l].round(3), a.uv[l].round(5)], 1); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); f = l[first]; vv = lv[f]
                pos, nor = a.v[vv], cn[f]; c = a.col[vv].astype(np.float32).copy()
                if tree and not m.startswith(ALPHA) and a.angle > 179:
                    if not hasattr(a, "aov"):
                        nn = np.zeros((len(a.v), 3)); np.add.at(nn, lv, cn); nn /= np.maximum(1e-9, np.linalg.norm(nn, axis=1))[:, None]; a.aov = _ao(a.v, nn, tree, reach, mount == "floor"); a.aov = _relax(a)
                    w = np.where(aof[vv], a.aov[vv], 1.); c = c
                elif tree and not m.startswith(ALPHA):
                    u, ui, uv_ = np.unique(np.concatenate([pos.round(4), nor.round(1)], 1), axis=0, return_index=True, return_inverse=True); w = _ao(pos[ui], nor[ui], tree, reach, mount == "floor")[uv_.ravel()]; w = np.where(aof[vv], w, 1.)
                else: w = np.ones(len(pos))
                tv = a.v[vi].reshape(-1, 3, 3); ed = np.maximum(1e-6, np.max(np.linalg.norm(tv - np.roll(tv, 1, 1), axis=2), 1)); k = np.ones(len(f)); np.minimum.at(k, inv.ravel(), np.repeat(np.clip(1.4 * reach / ed, .06, 1), 3)); w = 1 - (1 - w) * k          # a long face must not carry the shade of its corners across
                c *= (1 - p.k.get("ao", .4) * (1 - w))[:, None]; PO.append(pos - pv); NO.append(nor); UV.append(a.uv[f]); CO.append(np.concatenate([c if m.startswith(('tint_', 'leaf_', 'coat_')) else np.stack([1 - .85 * (1 - w), np.ones(len(w)), 1 - a.wet[vv]], 1), w[:, None]], 1).astype(np.float32)); IX.append(inv.ravel() + b); b += len(f)
            po, no, uv, co, ix = (np.concatenate(x) for x in (PO, NO, UV, CO, IX)); T = lambda x: np.stack([x[:, 0], x[:, 2], -x[:, 1]], 1).astype(np.float32)                # Blender -> Godot axes
            if m in GRAIN_U: uv = uv[:, ::-1]
            uv = uv * np.array((1, -1)); ix = ix.reshape(-1, 3)[:, [0, 2, 1]].astype(np.int32); tris += len(ix)
            surfs.append({"mat": m, "n": len(po), "tris": len(ix), "pos": put(T(po)), "nor": put(T(no)), "uv": put(uv.astype(np.float32)), "col": put(co.astype(np.float32)), "idx": put(ix)})
        meta.append({"name": n, "gi": p.gi.get(n, p.k.get("gi", "static")), "pivot": [pv[0], pv[2], -pv[1]], "surfaces": surfs})
    G = lambda x: [float(x[0]), float(x[2]), float(-x[1])]; cols = []
    if not p.cols and p.k.get("collide", True): s = hi - lo; c = (hi + lo) / 2; p.cols.append({"box": list(s), "at": list(c), "rz": 0, "rx": 0, "surface": None})
    for c in p.cols:
        if "box" in c: cols.append({"box": [c["box"][0], c["box"][2], c["box"][1]], "at": G(c["at"]), "ry": c["rz"], "rx": c["rx"], "surface": c["surface"]})
        else: cols.append({"hull": put(np.stack([c["hull"][:, 0], c["hull"][:, 2], -c["hull"][:, 1]], 1).astype(np.float32)), "surface": c["surface"]})
    k = p.k; tags = k.get("tags", "any"); s = p.size or (hi - lo)
    j = {"id": p.id, "size": [float(s[0]), float(s[2]), float(s[1])], "lo": G(lo), "hi": G(hi), "mount": mount, "tags": tags.split() if isinstance(tags, str) else tags, "tris": tris, "surface": k.get("surface", "wood"), "gi": k.get("gi", "static"), "texel": k.get("texel", .08), "movable": k.get("movable", False), "mass": k.get("mass", 0.), "desc": k.get("desc", ""), "area": k.get("area", os.path.basename(os.path.dirname(os.path.abspath(sys.argv[sys.argv.index("--python") + 1]))) if "--python" in sys.argv else ""),
         "layer": k.get("layer", "world"), "nodes": meta, "colliders": cols, "marks": [{"name": m["name"], "at": G(m["at"]), "meta": m["meta"]} for m in p.marks], "meta": p.meta, "crc": zlib.crc32(bytes(blob))}
    os.makedirs(OUT, exist_ok=True); open(os.path.join(OUT, p.id + ".bin"), "wb").write(blob); json.dump(j, open(os.path.join(OUT, p.id + ".json"), "w"))
    print(f"PROP {p.id}: {tris} tris, {len(meta)} nodes, size {s[0]:.2f} x {s[1]:.2f} x {s[2]:.2f}, {time.time() - t0:.1f}s export", flush=True)
def preview(p): import propkit_preview; propkit_preview.preview(p)
GRAIN_U = set()                            # materials whose picture has the grain running horizontally
REG = {}
def prop(id, **k):
    """Registers a builder f(p). Keywords: mount floor|wall|ceiling|table, tags, surface, desc, gi static|dynamic, texel, movable, mass, ao, collide."""
    def d(f): REG[id] = (f, k); return f
    return d
def build():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []; only = [x for q in a if q.startswith("--only=") for x in q[7:].split(",")]; bad = 0
    for x in list(bpy.data.objects): bpy.data.objects.remove(x)
    for id, (f, k) in list(REG.items()):
        if (only and id not in only) or f.__module__ != "__main__": continue      # props of imported modules stay theirs
        R.seed(zlib.crc32(id.encode())); t = time.time(); p = Prop(id, **k)
        try: f(p); export(p); preview(p) if "--preview" in a else None
        except Exception: import traceback; traceback.print_exc(); print("PROP FAILED", id, flush=True); bad += 1
        for c in (bpy.data.objects, bpy.data.meshes):
            for x in list(c): c.remove(x)
    if only and set(only) - set(REG): print("unknown ids:", *sorted(set(only) - set(REG)))
    print(f"propkit: {len(REG)} known, {bad} failed", flush=True)
    if bad: sys.exit(1)
