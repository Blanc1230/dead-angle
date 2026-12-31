"""archkit: architecture kit for DEAD ANGLE, run inside Blender through tools/bl.

Coordinates are Godot's: x east, y up, z south, metres. A map is a set of rectangular ROOMS; every
room emits its own floor, ceiling and wall faces (so nothing is shared across a wall and light cannot
bleed from one room into the next). OPENINGS cut every wall face near their plane and add chamfered
reveals. Solid wall cores become box colliders, occluders and light blockers for the bake.

Lightmap UVs are laid out here, one chart per planar face, because every face is known to be planar:
that avoids unwrap seams and gives exact texel density. uv1 is in metres; materials choose the tile."""
import contextlib, json, math, os
import numpy as np

SURFACE = {"concrete": "concrete", "plaster": "plaster", "walnut": "wood", "oak": "wood", "marble": "stone", "terrazzo": "stone", "tile": "tile",
           "glass": "glass", "steel": "metal", "brass": "metal", "carpet": "carpet", "fabric": "fabric", "leather": "fabric", "vinyl": "vinyl",
           "paving_wet": "wet", "asphalt": "wet", "arch_pool": "wet", "arch_rain": "wet", "soil": "soil", "gravel": "soil", "moss": "soil", "rubber": "plastic", "plastic": "plastic", "paper": "paper", "osb": "wood", "metal": "metal", "ceiling": "plaster", "wall_ward": "plaster"}
AX = {"x": 0, "y": 1, "z": 2}


def surface_of(mat):
    for k in sorted(SURFACE, key=len, reverse=True):
        if k in mat: return SURFACE[k]
    return "concrete"


def rects_minus(a0, a1, y0, y1, holes):
    """Free rectangles of a rectangle with rectangular holes, merged along a."""
    xs = sorted({a0, a1, *[min(max(v, a0), a1) for h in holes for v in (h[0], h[1])]})
    cols = []
    for p, q in zip(xs, xs[1:]):
        if q - p < 1e-5: continue
        m = (p + q) / 2; free = [(y0, y1)]
        for h in holes:
            if h[0] < m < h[1]:
                nf = []
                for lo, hi in free:
                    if h[2] > lo + 1e-5: nf.append((lo, min(hi, h[2])))
                    if h[3] < hi - 1e-5: nf.append((max(lo, h[3]), hi))
                free = [(l, u) for l, u in nf if u - l > 1e-5]
        cols.append([p, q, free])
    out, run = [], {}
    for p, q, free in cols:
        nr = {}
        for f in free:
            if f in run and abs(run[f][1] - p) < 1e-6: nr[f] = [run[f][0], q]
            else: nr[f] = [p, q]
        for f, r in run.items():
            if f not in nr or nr[f][0] != r[0]: out.append((r[0], r[1], f[0], f[1]))
        run = nr
    out += [(r[0], r[1], f[0], f[1]) for f, r in run.items()]
    return out


def grid_minus(a0, a1, y0, y1, holes):
    """The same free area as cells of one shared grid, so coplanar quads never meet in a T-junction."""
    xs = sorted({round(min(max(v, a0), a1), 6) for v in [a0, a1, *[h[i] for h in holes for i in (0, 1)]]}); ys = sorted({round(min(max(v, y0), y1), 6) for v in [y0, y1, *[h[i] for h in holes for i in (2, 3)]]})
    return [(p, q, u, v) for p, q in zip(xs, xs[1:]) for u, v in zip(ys, ys[1:]) if not any(h[0] < (p + q) / 2 < h[1] and h[2] < (u + v) / 2 < h[3] for h in holes)]


class Buf:
    __slots__ = ("p", "n", "u", "c", "s")
    def __init__(self): self.p, self.n, self.u, self.c, self.s = [], [], [], [], []


class Kit:
    def __init__(self, map_id, texel=0.05, bevel=0.005):
        self.id, self.texel, self.b = map_id, texel, bevel
        self.rooms, self.faces, self.openings, self.solids, self.hulls = {}, [], [], [], []
        self.meshes, self.charts, self.ents, self.group_texel = {}, {}, {}, {}
        self.wall_rects = []                      # (room, box) kept for occluders, blockers and the plan
        self.linings = {}                         # (room, axis, sign) -> thickness of panelling in front of the wall
        self.xf = None                            # (3x3 rotation, translation) applied to everything emitted inside `with kit.at(...)`

    # ------------------------------------------------------------ low level geometry
    def buf(self, group, mat): return self.meshes.setdefault(group, {}).setdefault(mat, Buf())

    def chart(self, group, w, h, texel=None):
        """A lightmap rectangle of w x h metres. Groups ending in '~' are lit by probes and get none."""
        if group.endswith("~"): return -1
        t = texel or self.group_texel.get(group, self.texel); L = self.charts.setdefault(group, [])
        L.append([max(w, 1e-4), max(h, 1e-4), t, 0, 0]); return len(L) - 1

    def poly(self, group, mat, P, N, U, c, S):
        """Convex polygon, any winding; the normals decide which side is the front."""
        P = np.asarray(P, float); N = np.asarray(N, float)
        if N.ndim == 1: N = np.tile(N, (len(P), 1))
        if self.xf: P = P @ self.xf[0].T + self.xf[1]; N = N @ self.xf[0].T
        g = np.zeros(3)
        for i in range(1, len(P) - 1): g += np.cross(P[i] - P[0], P[i + 1] - P[0])
        if np.dot(g, g) < 1e-16: return
        idx = list(range(len(P)))
        if np.dot(g, N.sum(0)) < 0: idx.reverse()
        b = self.buf(group, mat)
        for i in range(1, len(idx) - 1):
            for j in (idx[0], idx[i], idx[i + 1]):
                b.p.append(tuple(P[j])); b.n.append(tuple(N[j])); b.u.append(tuple(U[j])); b.c.append(c); b.s.append(tuple(S[j]))

    @staticmethod
    def wuv(p, axis, sign, rot=0, off=(0.0, 0.0)):
        if axis == 1: u, v = p[0], p[2]
        elif axis == 0: u, v = -p[2] * sign, -p[1]
        else: u, v = p[0] * sign, -p[1]
        if rot: u, v = v, -u
        return (u + off[0], v + off[1])

    def grain_rot(self, axis, grain):
        """Textures with a direction run along v. grain = world axis the fibres should follow."""
        if not grain: return 0
        g = AX[grain]
        if axis == 1: return 1 if g == 0 else 0
        return 0 if g == 1 else 1

    # ------------------------------------------------------------ boxes
    def box(self, group, mat, lo, hi, b=None, skip="", grain=None, off=(0.0, 0.0), mats=None, texel=None, solid=False, occlude=False, surface=None):
        lo, hi = [min(p, q) for p, q in zip(lo, hi)], [max(p, q) for p, q in zip(lo, hi)]
        size = [hi[i] - lo[i] for i in range(3)]; b = self.b if b is None else b; b = min(b, min(size) * 0.45)
        sk = {skip[i:i + 2] for i in range(0, len(skip), 2)}; name = "xyz"; F = {}
        for a in range(3):
            for s in (1, -1):
                k = ("+" if s > 0 else "-") + name[a]
                if k not in sk: F[(a, s)] = k
        E = {}
        for a in range(3): E[a] = (lo[a] + (b if (a, -1) in F else 0), hi[a] - (b if (a, 1) in F else 0))
        ch, m_of = {}, {}
        for (a, s), k in F.items():
            j, l = [i for i in range(3) if i != a]; m = (mats or {}).get(k, mat); m_of[(a, s)] = m
            c = self.chart(group, size[j], size[l], texel); ch[(a, s)] = c; at = hi[a] if s > 0 else lo[a]; rot = self.grain_rot(a, grain)
            P = []
            for (u, v) in ((0, 0), (1, 0), (1, 1), (0, 1)):
                p = [0, 0, 0]; p[a] = at; p[j] = E[j][u]; p[l] = E[l][v]; P.append(p)
            n = [0, 0, 0]; n[a] = s
            self.poly(group, m, P, n, [self.wuv(p, a, s, rot, off) for p in P], c, [(p[j] - lo[j], p[l] - lo[l]) for p in P])
        if b > 1e-5:
            keys = list(F)
            for i, (a, s) in enumerate(keys):
                for (d, r) in keys[i + 1:]:
                    if d == a: continue
                    k = 3 - a - d; j, l = [q for q in range(3) if q != a]; rot = self.grain_rot(a, grain)
                    na = [0, 0, 0]; na[a] = s; nd = [0, 0, 0]; nd[d] = r; A = hi[a] if s > 0 else lo[a]; D = hi[d] if r > 0 else lo[d]
                    P, N = [], []
                    for kk, side in ((0, 0), (1, 0), (1, 1), (0, 1)):
                        p = [0, 0, 0]; p[k] = E[k][kk]
                        if side == 0: p[a] = A; p[d] = D - r * b; N.append(na)
                        else: p[a] = A - s * b; p[d] = D; N.append(nd)
                        P.append(p)
                    self.poly(group, m_of[(a, s)], P, N, [self.wuv(p, a, s, rot, off) for p in P], ch[(a, s)], [(p[j] - lo[j], p[l] - lo[l]) for p in P])
            for sx in (1, -1):
                for sy in (1, -1):
                    for sz in (1, -1):
                        if (0, sx) in F and (1, sy) in F and (2, sz) in F:
                            c0 = [hi[0] if sx > 0 else lo[0], hi[1] if sy > 0 else lo[1], hi[2] if sz > 0 else lo[2]]; S = (sx, sy, sz); P, N = [], []
                            for a in range(3):
                                p = [c0[i] - S[i] * b for i in range(3)]; p[a] = c0[a]; P.append(p); n = [0, 0, 0]; n[a] = S[a]; N.append(n)
                            self.poly(group, m_of[(1, sy)], P, N, [self.wuv(p, 1, sy) for p in P], ch[(1, sy)], [(p[0] - lo[0], p[2] - lo[2]) for p in P])
        if solid: self.solid(lo, hi, surface or surface_of(mat), occlude)

    @contextlib.contextmanager
    def at(self, pos, yaw=0.0, pitch=0.0, roll=0.0):
        """Local frame: everything emitted inside is rotated (degrees; yaw about +y, then pitch about x, roll about z) and moved."""
        y, p, r = (math.radians(v) for v in (yaw, pitch, roll)); cy, sy, cp, sp, cr, sr = math.cos(y), math.sin(y), math.cos(p), math.sin(p), math.cos(r), math.sin(r)
        R = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cp, -sp], [0, sp, cp]]) @ np.array([[cr, -sr, 0], [sr, cr, 0], [0, 0, 1]]); t = np.array(pos, float); old = self.xf
        self.xf = (old[0] @ R, old[0] @ t + old[1]) if old else (R, t)
        try: yield self
        finally: self.xf = old

    def world(self, p): return [float(v) for v in ((self.xf[0] @ np.array(p, float) + self.xf[1]) if self.xf else p)]
    def world_dir(self, d): return [float(v) for v in ((self.xf[0] @ np.array(d, float)) if self.xf else d)]

    def solid(self, lo, hi, surface="concrete", occlude=False, kind="world", block=False):
        if self.xf: self.hull([(x, y, z) for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])], surface, kind); return
        self.solids.append(dict(lo=[round(min(a, b), 4) for a, b in zip(lo, hi)], hi=[round(max(a, b), 4) for a, b in zip(lo, hi)], s=surface, o=bool(occlude), b=bool(block), k=kind))

    def hull(self, pts, surface="concrete", kind="world"): pts = [self.world(p) for p in pts]; self.hulls.append(dict(p=[[round(float(v), 4) for v in p] for p in pts], s=surface, k=kind))

    # ------------------------------------------------------------ round things
    def lathe(self, group, mat, c, prof, seg=24, axis="y", uvscale=1.0, smooth=35.0, texel=None):
        """Revolve profile [(radius, height), ...]; hard corners are kept above `smooth` degrees."""
        a = AX[axis]; j, l = [(1, 2), (0, 2), (0, 1)][a]
        pr = [np.array(p, float) for p in prof]; R = max(p[0] for p in pr); L = sum(np.linalg.norm(q - p) for p, q in zip(pr, pr[1:]))
        ch = self.chart(group, 2 * math.pi * R, L, texel); segn = []
        for p, q in zip(pr, pr[1:]):
            d = q - p; ln = np.linalg.norm(d); segn.append(np.array([d[1], -d[0]]) / ln if ln > 1e-9 else np.array([1.0, 0]))
        run = 0.0
        def pt(r, h, ang):
            p = [0, 0, 0]; p[a] = c[a] + h; p[j] = c[j] + r * math.cos(ang); p[l] = c[l] + r * math.sin(ang); return p
        def nr(v, ang):
            n = [0, 0, 0]; n[a] = v[1]; n[j] = v[0] * math.cos(ang); n[l] = v[0] * math.sin(ang); return n
        lim = math.cos(math.radians(smooth))
        for i, (p, q) in enumerate(zip(pr, pr[1:])):
            ln = float(np.linalg.norm(q - p))
            if ln < 1e-9: continue
            n0 = n1 = segn[i]
            if i > 0 and np.dot(segn[i], segn[i - 1]) > lim: n0 = segn[i] + segn[i - 1]; n0 = n0 / np.linalg.norm(n0)
            if i + 1 < len(segn) and np.dot(segn[i], segn[i + 1]) > lim: n1 = segn[i] + segn[i + 1]; n1 = n1 / np.linalg.norm(n1)
            for k in range(seg):
                t0, t1 = 2 * math.pi * k / seg, 2 * math.pi * (k + 1) / seg
                P = [pt(p[0], p[1], t0), pt(p[0], p[1], t1), pt(q[0], q[1], t1), pt(q[0], q[1], t0)]; N = [nr(n0, t0), nr(n0, t1), nr(n1, t1), nr(n1, t0)]
                S = [(t0 * R, run), (t1 * R, run), (t1 * R, run + ln), (t0 * R, run + ln)]; U = [(s * uvscale, -v * uvscale) for s, v in S]
                if p[0] < 1e-6: P, N, S, U = P[1:], N[1:], S[1:], U[1:]
                elif q[0] < 1e-6: P, N, S, U = P[:3], N[:3], S[:3], U[:3]
                self.poly(group, mat, P, N, U, ch, S)
            run += ln

    def cyl(self, group, mat, c, r, h, axis="y", seg=24, b=0.003, **kw):
        b = min(b, r * 0.4, h * 0.4); self.lathe(group, mat, c, [(0, 0), (r - b, 0), (r, b), (r, h - b), (r - b, h), (0, h)], seg, axis, smooth=50.0, **kw)

    def tube(self, group, mat, path, r, seg=10, closed=False):
        """Round bar along a polyline with mitred joints and flat caps."""
        P = [np.array(p, float) for p in path]; n = len(P); T = []
        for i in range(n):
            d0 = P[i] - P[i - 1] if (i > 0 or closed) else P[1] - P[0]; d1 = P[(i + 1) % n] - P[i] if (i < n - 1 or closed) else P[-1] - P[-2]
            d0 = d0 / np.linalg.norm(d0); d1 = d1 / np.linalg.norm(d1); t = d0 + d1; T.append((t / np.linalg.norm(t), d0, d1))
        up = np.array([0, 1.0, 0]) if abs(T[0][1][1]) < 0.9 else np.array([1.0, 0, 0]); rings = []; L = [0.0]
        x = np.cross(up, T[0][1]); x /= np.linalg.norm(x)
        for i in range(n):
            t, d0, d1 = T[i]; x = x - t * np.dot(x, t); x /= np.linalg.norm(x); y = np.cross(t, x); mit = 1.0 / max(0.35, math.sqrt((1 + np.dot(d0, d1)) / 2)); bend = d1 - d0; bl = np.linalg.norm(bend); ring = []
            for k in range(seg):
                a = 2 * math.pi * k / seg; o = x * math.cos(a) + y * math.sin(a); e = o.copy()
                if bl > 1e-6: bn = bend / bl; e = o + bn * np.dot(o, bn) * (mit - 1)
                ring.append((P[i] + e * r, o))
            rings.append(ring)
            if i: L.append(L[-1] + float(np.linalg.norm(P[i] - P[i - 1])))
        ch = self.chart(group, 2 * math.pi * r, L[-1] + 0.01)
        for i in range(n if closed else n - 1):
            A, B = rings[i], rings[(i + 1) % n]; l0 = L[i]; l1 = L[i + 1] if i + 1 < n else L[-1] + 0.01
            for k in range(seg):
                q = (k + 1) % seg; s0, s1 = 2 * math.pi * r * k / seg, 2 * math.pi * r * (k + 1) / seg; S = [(s0, l0), (s1, l0), (s1, l1), (s0, l1)]
                self.poly(group, mat, [A[k][0], A[q][0], B[q][0], B[k][0]], [A[k][1], A[q][1], B[q][1], B[k][1]], S, ch, S)
        if not closed:
            for ring, d in ((rings[0], -T[0][1]), (rings[-1], T[-1][2])):
                S = [(r + r * math.cos(2 * math.pi * k / seg), r + r * math.sin(2 * math.pi * k / seg)) for k in range(seg)]; self.poly(group, mat, [p for p, _ in ring], d, S, ch, [(r, r)] * seg)

    def prism(self, group, mat, pts, plane, lo, hi, b=None, cap_mat=None, grain=None, skip_caps=(), skip_edges=(), texel=None):
        """Extrude a 2D polygon. plane 'xz' extrudes along y, 'xy' along z, 'zy' along x. Convex corners and cap edges are chamfered."""
        from mathutils.geometry import tessellate_polygon
        from mathutils import Vector
        b = self.b if b is None else b; ax = {"xz": 1, "xy": 2, "zy": 0}[plane]; i0, i1 = {"xz": (0, 2), "xy": (0, 1), "zy": (2, 1)}[plane]
        P = [np.array(p, float) for p in pts]; area = sum(P[i][0] * P[(i + 1) % len(P)][1] - P[(i + 1) % len(P)][0] * P[i][1] for i in range(len(P)))
        if area < 0: P.reverse(); skip_edges = [len(P) - 2 - e if e < len(P) - 1 else len(P) - 1 for e in skip_edges]
        n = len(P); D = [(P[(i + 1) % n] - P[i]) / np.linalg.norm(P[(i + 1) % n] - P[i]) for i in range(n)]; O = [np.array([d[1], -d[0]]) for d in D]
        Q, E = [], []                                 # chamfered outline and, per edge, (normal a, normal b, skipped)
        for i in range(n):
            d0, d1 = D[i - 1], D[i]; cross = d0[0] * d1[1] - d0[1] * d1[0]; lim = min(b, np.linalg.norm(P[i] - P[i - 1]) * 0.4, np.linalg.norm(P[(i + 1) % n] - P[i]) * 0.4)
            if cross > 0.35 and b > 0: Q += [P[i] - d0 * lim, P[i] + d1 * lim]; E += [(O[i - 1], O[i], False), (O[i], O[i], i in skip_edges)]
            else: Q.append(P[i]); E.append((O[i], O[i], i in skip_edges))
        m = len(Q); I = []
        for i in range(m):                                # gentle curves share their normals
            a, c = E[i - 1], E[i]; q = a[1] + c[0]; l = np.linalg.norm(q)
            if np.dot(a[1], c[0]) > 0.86 and not np.allclose(a[1], c[0]): q = q / l; E[i - 1] = (a[0], q, a[2]); E[i] = (q, c[1], c[2])
        for i in range(m):
            o0, o1 = E[i - 1], E[i]; e0 = Q[i] - Q[i - 1]; e1 = Q[(i + 1) % m] - Q[i]; e0 = e0 / np.linalg.norm(e0); e1 = e1 / np.linalg.norm(e1)
            q0, q1 = np.array([e0[1], -e0[0]]), np.array([e1[1], -e1[0]]); s = q0 + q1; s = s / max(1e-6, np.dot(s, q0)); I.append(Q[i] - s * b)
        def mk(p, h): v = [0, 0, 0]; v[i0], v[i1], v[ax] = p[0], p[1], h; return v
        def nm(o): v = [0, 0, 0]; v[i0], v[i1] = o[0], o[1]; return v
        mn = np.min(np.array(Q), 0); mx = np.max(np.array(Q), 0); tri = tessellate_polygon([[Vector((p[0], p[1], 0)) for p in I]])
        capn = {}
        for s, h in ((1, hi), (-1, lo)):
            if s in skip_caps: continue
            c = self.chart(group, *(mx - mn), texel); capn[s] = c; nv = [0, 0, 0]; nv[ax] = s; rot = self.grain_rot(ax, grain)
            for t in tri: W = [mk(I[k], h) for k in t]; self.poly(group, cap_mat or mat, W, nv, [self.wuv(p, ax, s, rot) for p in W], c, [tuple(I[k] - mn) for k in t])
        peri = 0.0
        for i in range(m):
            p, q = Q[i], Q[(i + 1) % m]; ln = float(np.linalg.norm(q - p)); na, nb, sk = E[i]
            if sk: continue
            y0 = lo + (b if -1 not in skip_caps else 0); y1 = hi - (b if 1 not in skip_caps else 0); c = self.chart(group, ln, hi - lo, texel); W = [mk(p, y0), mk(q, y0), mk(q, y1), mk(p, y1)]; S = [(0, y0 - lo), (ln, y0 - lo), (ln, y1 - lo), (0, y1 - lo)]
            o = (na + nb) / 2; dom = int(np.argmax(np.abs(nm(o)))); sg = 1 if nm(o)[dom] > 0 else -1; rot = self.grain_rot(dom, grain)
            self.poly(group, mat, W, [nm(na), nm(nb), nm(nb), nm(na)], [self.wuv(v, dom, sg, rot) for v in W], c, S)
            for s, h, yy in ((1, hi, y1), (-1, lo, y0)):
                if s in skip_caps: continue
                nv = [0, 0, 0]; nv[ax] = s; a0, a1 = I[i], I[(i + 1) % m]; W = [mk(p, yy), mk(q, yy), mk(a1, h), mk(a0, h)]
                self.poly(group, mat, W, [nm(na), nm(nb), nv, nv], [self.wuv(v, dom, sg, rot) for v in W], c, [(0, yy - lo), (ln, yy - lo), (ln, h - lo), (0, h - lo)])

    # ------------------------------------------------------------ rooms, walls, openings
    def room(self, rid, x0, z0, x1, z1, y0, y1, floor="concrete_floor", ceil="concrete_smooth", wall="plaster_white", walls=None, open=None, texel=None, ext=False, floor_holes=(), ceil_holes=(), gap=True, thick=0.15, **meta):
        """open: {'N': True | [(a0, a1, y0, y1), ...]} marks sides that continue into the neighbouring space."""
        if texel: self.group_texel[rid] = texel
        self.rooms[rid] = r = dict(id=rid, x0=x0, z0=z0, x1=x1, z1=z1, y0=y0, y1=y1, floor=floor, ceil=ceil, ext=ext, fh=list(floor_holes), ch=list(ceil_holes), meta=meta)
        for side, (axis, at, s, a0, a1) in {"N": ("x", z0, 1, x0, x1), "S": ("x", z1, -1, x0, x1), "W": ("z", x0, 1, z0, z1), "E": ("z", x1, -1, z0, z1)}.items():
            o = (open or {}).get(side)
            if o is True: continue
            m = (walls or {}).get(side, wall)
            if m: self.face(rid, m, axis, at, s, a0, a1, y0, y1, gaps=o or [], gap=gap and not ext, thick=thick)
        return r

    def face(self, group, mat, axis, at, sign, a0, a1, y0, y1, gaps=(), gap=False, thick=0.15, grain=None, b=None, solid=True, off=(0.0, 0.0)):
        f = dict(g=group, m=mat, axis=axis, at=at, s=sign, a0=a0, a1=a1, y0=y0, y1=y1, holes=[], gaps=[tuple(g) for g in gaps], gap=gap, t=thick, grain=grain, b=self.b if b is None else b, solid=solid, off=off); self.faces.append(f); return f

    def opening(self, axis, at, c, w, y0, y1, reach=0.46, reveal=None, floor=None, b=None, only=None, **meta):
        o = dict(axis=axis, at=at, a0=c - w / 2, a1=c + w / 2, y0=y0, y1=y1, reach=reach, reveal=reveal, floor=floor, b=self.b if b is None else b, only=only, meta=meta); self.openings.append(o); return o

    def _cut(self):
        for o in self.openings:
            pair = {}
            for f in self.faces:
                if f["axis"] != o["axis"] or abs(f["at"] - o["at"]) > o["reach"] or (o["only"] and f["g"] not in o["only"]): continue
                if f["a0"] > o["a1"] - 1e-4 or f["a1"] < o["a0"] + 1e-4 or f["y0"] > o["y1"] - 1e-4 or f["y1"] < o["y0"] + 1e-4: continue
                f["holes"].append((o["a0"], o["a1"], o["y0"], o["y1"], o["b"])); mid = (o["a0"] + o["a1"]) / 2
                if f["a0"] <= mid <= f["a1"] and (f["s"] not in pair or f["y0"] <= (o["y0"] + o["y1"]) / 2 <= f["y1"]): pair[f["s"]] = f
            o["pair"] = pair
            if not pair: print("ARCHKIT warning: opening cuts nothing", o["axis"], o["at"], o["a0"], o["meta"])

    def _reveals(self, o):
        lo, hi = o["pair"].get(-1), o["pair"].get(1)   # sign -1 = lower side plane, facing away from the wall
        if not lo and not hi: return
        z0 = lo["at"] if lo else o["at"]; z1 = hi["at"] if hi else o["at"]
        if z1 - z0 < 1e-3: return
        k = 0 if o["axis"] == "x" else 2; d = 2 - k
        halves = [(lo, z0 + o["b"], (z0 + z1) / 2), (hi, (z0 + z1) / 2, z1 - o["b"])] if lo and hi else [(lo or hi, z0 + (o["b"] if lo else 0), z1 - (o["b"] if hi else 0))]
        a0, a1, y0, y1 = o["a0"], o["a1"], o["y0"], o["y1"]
        if o["meta"].get("kind") in ("door", "passage", "gate", "garage") or any(abs(y0 - f["y0"]) < 0.06 for f in (lo, hi) if f and f["g"] in self.rooms):   # the floor runs through the wall
            c0, c1 = [0, y0 - 0.2, 0], [0, y0, 0]; c0[k], c1[k], c0[d], c1[d] = a0, a1, z0 - 0.05, z1 + 0.05; self.solid(c0, c1, surface_of(self.rooms[(lo or hi)["g"]]["floor"] if (lo or hi)["g"] in self.rooms and self.rooms[(lo or hi)["g"]]["floor"] else "concrete"), kind="floor", block=True)
        for f, p, q in halves:
            m = o["reveal"] or f["m"]; g = f["g"]; atfloor = y0 <= f["y0"] + 1e-3
            def quad(pts, n, axis, sign, mat, w, h, S):
                c = self.chart(g, w, h); self.poly(g, mat, pts, n, [self.wuv(v, axis, sign) for v in pts], c, S)
            for a, s in ((a0, 1), (a1, -1)):
                P = []
                for zz, yy in ((p, y0), (q, y0), (q, y1), (p, y1)): v = [0, yy, 0]; v[k] = a; v[d] = zz; P.append(v)
                n = [0, 0, 0]; n[k] = s; quad(P, n, k, s, m, q - p, y1 - y0, [(0, 0), (q - p, 0), (q - p, y1 - y0), (0, y1 - y0)])
            for yy, s in ((y1, -1), (y0, 1)):
                if s == 1 and atfloor and o["floor"] is None and f["g"] in self.rooms: mm = self.rooms[f["g"]]["floor"]
                else: mm = o["floor"] if s == 1 and o["floor"] else m
                e = o["b"] if s == 1 and atfloor else 0; p2, q2 = (p - e if f is lo else p), (q + e if f is hi else q); P = []
                for zz, aa in ((p2, a0), (q2, a0), (q2, a1), (p2, a1)): v = [0, yy, 0]; v[k] = aa; v[d] = zz; P.append(v)
                quad(P, [0, s, 0], 1, s, mm, q2 - p2, a1 - a0, [(0, 0), (q2 - p2, 0), (q2 - p2, a1 - a0), (0, a1 - a0)])

    def _wall(self, f):
        k = 0 if f["axis"] == "x" else 2; d = 2 - k; a0, a1, y0, y1, s, at, g, m = f["a0"], f["a1"], f["y0"], f["y1"], f["s"], f["at"], f["g"], f["m"]
        c = self.chart(g, a1 - a0, y1 - y0); rot = self.grain_rot(d, f["grain"]); n = [0, 0, 0]; n[d] = s
        def pt(a, y, dep=0.0): v = [0, y, 0]; v[k] = a; v[d] = at - s * dep; return v
        def emit(cs, N=None): P = [pt(*q) for q in cs]; self.poly(g, m, P, N or n, [self.wuv(p, d, s, rot, f["off"]) for p in P], c, [(q[0] - a0, q[1] - y0) for q in cs])
        big = [(h[0] - h[4], h[1] + h[4], h[2] - (h[4] if h[2] > y0 + 1e-3 else 0), h[3] + h[4]) for h in f["holes"]] + [q for q in f["gaps"]]
        for r in grid_minus(a0, a1, y0, y1, big): emit([(r[0], r[2]), (r[1], r[2]), (r[1], r[3]), (r[0], r[3])])
        for h in f["holes"]:
            p, q, u, v, b = h
            if b <= 0: continue
            low = u > y0 + 1e-3; ub = u - (b if low else 0)
            def nn(dk, dy): w = [0, dy, 0]; w[k] = dk; return w
            emit([(p - b, ub), (p, u, b), (p, v, b), (p - b, v + b)], [n, nn(1, 0), nn(1, 0), n]); emit([(q + b, ub), (q, u, b), (q, v, b), (q + b, v + b)], [n, nn(-1, 0), nn(-1, 0), n])
            emit([(p - b, v + b), (p, v, b), (q, v, b), (q + b, v + b)], [n, nn(0, -1), nn(0, -1), n])
            if low: emit([(p - b, ub), (p, u, b), (q, u, b), (q + b, ub)], [n, nn(0, 1), nn(0, 1), n])
        cut = [h[:4] for h in f["holes"]] + f["gaps"]
        for r in rects_minus(a0, a1, y0, y1, cut):
            if f["solid"]:
                lo, hi = [0, r[2], 0], [0, r[3], 0]; lo[k], hi[k] = r[0], r[1]; e = sorted((at, at - s * f["t"])); lo[d], hi[d] = e
                self.solid(lo, hi, surface_of(m), (r[1] - r[0]) * (r[3] - r[2]) > 1.2, block=True)
                self.wall_rects.append((g, lo, hi))
        if f["gap"]:                                    # 14 mm dark reveal where the wall meets the floor
            for r in rects_minus(a0, a1, y0, y0 + 0.02, cut):
                lo, hi = [0, y0, 0], [0, y0 + 0.016, 0]; lo[k], hi[k] = r[0], r[1]; e = sorted((at, at + s * 0.004)); lo[d], hi[d] = e
                self.box(g, "steel_black", lo, hi, b=0, skip="-y" + ("-" if s > 0 else "+") + ("z" if d == 2 else "x"), texel=0.1)

    def _slab(self, r):
        g = r["id"]; area = (r["x0"], r["x1"], r["z0"], r["z1"])
        for mat, y, s, holes in ((r["floor"], r["y0"], 1, r["fh"]), (r["ceil"], r["y1"], -1, r["ch"])):
            if not mat: continue
            H = [(h[0], h[2], h[1], h[3]) for h in holes]; c = self.chart(g, area[1] - area[0], area[3] - area[2])
            for q in rects_minus(*area, H):
                P = [(q[0], y, q[2]), (q[1], y, q[2]), (q[1], y, q[3]), (q[0], y, q[3])]
                self.poly(g, mat, P, (0, s, 0), [self.wuv(p, 1, s) for p in P], c, [(p[0] - area[0], p[2] - area[2]) for p in P])
                self.solid((q[0], y - (0.2 if s > 0 else 0), q[2]), (q[1], y + (0 if s > 0 else 0.2), q[3]), surface_of(mat), (q[1] - q[0]) * (q[3] - q[2]) > 1.2, kind="floor" if s > 0 else "world", block=True)

    # ------------------------------------------------------------ entities
    def ent(self, table, **kw): L = self.ents.setdefault(table, []); L.append(kw); return kw

    # ------------------------------------------------------------ build and export
    def build(self):
        self._cut()
        for f in self.faces: self._wall(f)
        for o in self.openings: self._reveals(o)
        for r in self.rooms.values(): self._slab(r)

    def _pack(self, charts, margin=2):
        """Skyline packing of all charts of one mesh; returns the atlas size in texels."""
        R = []
        for i, c in enumerate(charts): R.append((math.ceil(c[0] / c[2]) + 1 + margin * 2, math.ceil(c[1] / c[2]) + 1 + margin * 2, i))
        rot = [False] * len(R)
        for k, (w, h, i) in enumerate(R):
            if h > w: rot[i] = True; R[k] = (h, w, i)
        R.sort(key=lambda r: (-r[1], -r[0])); total = sum(w * h for w, h, _ in R); W = max(max(w for w, _, _ in R), int(math.sqrt(total) * 1.02)); W = min(4096, (W + 3) // 4 * 4)
        sky = [[0, W, 0]]; H = 0
        for w, h, i in R:
            best = None
            for j in range(len(sky)):
                x = sky[j][0]
                if x + w > W: break
                y = 0; k = j; left = w
                while left > 0: y = max(y, sky[k][2]); left -= sky[k][1] - (max(0, x - sky[k][0])); k += 1
                if best is None or (y, x) < best[:2]: best = (y, x)
            y, x = best; charts[i][3], charts[i][4] = x + margin + 0.5, y + margin + 0.5; H = max(H, y + h); ns = []
            for a, l, t in sky:
                e = a + l
                if e <= x or a >= x + w: ns.append([a, l, t]); continue
                if a < x: ns.append([a, x - a, t])
                if e > x + w: ns.append([x + w, e - x - w, t])
            ns.append([x, w, y + h]); ns.sort(); sky = [ns[0]]
            for q in ns[1:]:
                if q[2] == sky[-1][2] and abs(sky[-1][0] + sky[-1][1] - q[0]) < 1e-6: sky[-1][1] += q[1]
                else: sky.append(q)
        return W, (H + 3) // 4 * 4, rot

    def export(self, out):
        import bpy, time
        t0 = time.time(); os.makedirs(out, exist_ok=True); bpy.ops.wm.read_factory_settings(use_empty=True); info = {}; tris = 0
        for g, mats in self.meshes.items():
            size = None
            if g in self.charts: W, H, rot = self._pack(self.charts[g]); size = (W, H); C = self.charts[g]
            P, N, U, V, MI = [], [], [], [], []
            for mi, (mat, b) in enumerate(mats.items()):
                P += b.p; N += b.n; U += b.u; MI += [mi] * (len(b.p) // 3)
                if size:
                    for c, (s, t) in zip(b.c, b.s):
                        q = C[c]; a, e = s / q[2], t / q[2]
                        if rot[c]: a, e = e, a
                        V.append(((q[3] + a) / W, (q[4] + e) / H))
            P, N, U = np.array(P, np.float64), np.array(N, np.float64), np.array(U, np.float64); n = len(P); tris += n // 3
            key = np.round(np.hstack([P, N, U] + ([np.array(V)] if size else [])), 5); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1)
            me = bpy.data.meshes.new(g); co = P[first][:, [0, 2, 1]] * [1, -1, 1]
            me.from_pydata(co.tolist(), [], inv.reshape(-1, 3).tolist())
            for mat in mats: me.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat))
            me.polygons.foreach_set("material_index", MI); me.polygons.foreach_set("use_smooth", [True] * len(MI))
            uv = me.uv_layers.new(name="UVMap"); uv.data.foreach_set("uv", np.column_stack([U[:, 0], 1 - U[:, 1]]).ravel())
            if size: uv2 = me.uv_layers.new(name="UV2"); V = np.array(V); uv2.data.foreach_set("uv", np.column_stack([V[:, 0], 1 - V[:, 1]]).ravel())
            ln = N / np.maximum(1e-9, np.linalg.norm(N, axis=1, keepdims=True)); me.normals_split_custom_set((ln[:, [0, 2, 1]] * [1, -1, 1]).tolist())
            bpy.context.scene.collection.objects.link(bpy.data.objects.new(g, me)); info[g] = dict(lm=size, tris=n // 3, mats=list(mats))
        bpy.ops.export_scene.gltf(filepath=os.path.join(out, "geometry.glb"), export_format="GLB", export_materials="EXPORT", export_animations=False, export_yup=True, export_apply=False, export_extras=False)
        rooms = [{**{k: v for k, v in r.items() if k not in ("meta",)}, **r["meta"]} for r in self.rooms.values()]
        ops = [dict(axis=o["axis"], at=o["at"], a0=o["a0"], a1=o["a1"], y0=o["y0"], y1=o["y1"], **o["meta"]) for o in self.openings]
        data = dict(id=self.id, meshes=info, rooms=rooms, openings=ops, solids=self.solids, hulls=self.hulls, walls=[[g, *lo, *hi] for g, lo, hi in self.wall_rects], entities=self.ents)
        json.dump(data, open(os.path.join(out, "map.json"), "w"), indent=0, default=float)
        tex = sum(i["lm"][0] * i["lm"][1] for i in info.values() if i["lm"]); print(f"ARCHKIT {self.id}: {len(info)} meshes, {tris} triangles, {tex / 1e6:.2f} M lightmap texels, {len(self.solids)} solids, {time.time() - t0:.1f}s")
