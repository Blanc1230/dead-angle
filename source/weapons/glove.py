"""Builds the tactical glove around the base hand: loose fabric body, seams, moulded knuckle guard, finger pads, wrist strap.
Works on the LEFT hand in the hand frame, millimetres (x to the thumb side, y out of the back of the hand, -z along the fingers)."""
from hs import *
from arms_base import *
from mathutils.bvhtree import BVHTree
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
class Chains:
    """Finger coordinates of points: finger id, distance t along the finger from the knuckle, angle phi around it (0 = back)."""
    def __init__(s, joints, axes):
        s.J = joints * 1000; s.ax = axes; s.L = np.linalg.norm(np.diff(s.J, axis=1), axis=2)
        s.d = np.diff(s.J, axis=1) / s.L[..., None]; s.up = np.zeros((5, 3, 3))
        for i in range(5):
            for k in range(3): u = np.cross(s.ax[i, k], s.d[i, k]); u = u - s.d[i, k] * (u @ s.d[i, k]); s.up[i, k] = unit(u)
        if s.up[1, 0][1] < 0: s.up = -s.up
    def coords(s, p, f):
        """t (mm), cos phi, sin phi, radius for points p that belong to fingers f."""
        t = np.zeros(len(p)); c = np.zeros(len(p)); sn = np.zeros(len(p)); r = np.zeros(len(p))
        for i in range(5):
            q = np.nonzero(f == i)[0]
            if not len(q): continue
            best = np.full(len(q), 1e9); x = p[q]; T = np.zeros(len(q)); R = np.zeros((len(q), 3)); U = np.zeros((len(q), 3)); D = np.zeros((len(q), 3))
            for k in range(3):
                a = (x - s.J[i, k]) @ s.d[i, k]; a2 = np.clip(a, -60 if k == 0 else 0, s.L[i, k] + (40 if k == 2 else 0)); v = x - s.J[i, k] - a2[:, None] * s.d[i, k]; e = np.linalg.norm(v, axis=1) + np.abs(a - a2) * .001; m = e < best; best[m] = e[m]; T[m] = (s.L[i, :k].sum() + a2)[m]; R[m] = v[m]
            # smooth frame along the finger so that seams do not kink at the joints
            kn = np.concatenate([[-30], np.cumsum(s.L[i]) - s.L[i] / 2, [s.L[i].sum() + 20]]); fr = np.vstack([s.up[i, :1], s.up[i], s.up[i, -1:]]); dr = np.vstack([s.d[i, :1], s.d[i], s.d[i, -1:]])
            for z in range(3): U[:, z] = np.interp(T, kn, fr[:, z]); D[:, z] = np.interp(T, kn, dr[:, z])
            D /= np.linalg.norm(D, axis=1, keepdims=True); U -= D * np.sum(U * D, 1, keepdims=True); U /= np.linalg.norm(U, axis=1, keepdims=True); S = np.cross(D, U); a, b = np.sum(R * U, 1), np.sum(R * S, 1); l = np.maximum(np.hypot(a, b), 1e-6); t[q], c[q], sn[q], r[q] = T, a / l, b / l, l
        return t, c, sn, r
def edges_of(faces): return np.array(sorted({(min(f[i], f[(i + 1) % len(f)]), max(f[i], f[(i + 1) % len(f)])) for f in faces for i in range(len(f))}))
def smooth(v, E, n, k, keep=None):
    c = np.bincount(E.ravel(), minlength=len(v)).astype(float); v = v.copy()
    for _ in range(n):
        s = np.zeros_like(v); np.add.at(s, E[:, 0], v[E[:, 1]]); np.add.at(s, E[:, 1], v[E[:, 0]]); d = (s / c[:, None] - v) * k; v += d if keep is None else d * keep[:, None]
    return v
def vnorm(v, F):
    n = np.zeros_like(v)
    for f in F:
        for i in range(len(f)): a, b, c = v[f[i - 1]], v[f[i]], v[f[(i + 1) % len(f)]]; n[f[i]] += np.cross(c - b, a - b)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
def subdivide(v, F, W):
    """One Catmull-Clark step that carries weights."""
    me = bpy.data.meshes.new("t"); me.from_pydata(v.tolist(), [], F); o = bpy.data.objects.new("t", me); bpy.context.scene.collection.objects.link(o); k = W.shape[1]
    for j in range(0, k, 3): a = me.attributes.new(f"w{j}", "FLOAT_VECTOR", "POINT"); q = np.zeros((len(v), 3), np.float32); q[:, :min(3, k - j)] = W[:, j:j + 3]; a.data.foreach_set("vector", q.ravel())
    m = o.modifiers.new("s", "SUBSURF"); m.levels = 1; dg = bpy.context.evaluated_depsgraph_get(); e = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg); n = len(e.vertices); c = np.empty(n * 3); e.vertices.foreach_get("co", c); w = np.zeros((n, k + 2))
    for j in range(0, k, 3): q = np.empty(n * 3, np.float32); e.attributes[f"w{j}"].data.foreach_get("vector", q); q = q.reshape(-1, 3); w[:, j:j + 3] = q
    f = [list(p.vertices) for p in e.polygons]; bpy.data.objects.remove(o); return c.reshape(-1, 3), f, w[:, :k]
class Glove:
    def __init__(s, detail=1):
        h = s.hand = Hand(cuff=.058); s.axes = flex_axes(h.joints); s.ch = Chains(h.joints, s.axes); v, F, W = h.verts * 1000, h.faces, h.weights; E = edges_of(F)
        fw = W[:, 2:].reshape(-1, 5, 3).sum(2); fid = np.where(fw.max(1) > .5, fw.argmax(1), 5); t, c, sn, r = s.ch.coords(v, fid)
        # soften nails and skin folds, then build up to the girth of a gloved finger
        v = smooth(v, E, 6, .5, np.where(fid < 5, .8, .5)); n = vnorm(v, F); t, c, sn, r = s.ch.coords(v, fid); girth = np.array([[13.6, 12.4, 11.4], [11.6, 10.5, 9.3], [11.9, 10.7, 9.5], [11.3, 10.2, 9.1], [10.0, 9.0, 8.1]]); grow = np.full(len(v), 1.5)
        for i in range(5):
            q = fid == i; L = s.ch.L[i]; tot = L.sum(); tgt = np.interp(t[q], [0, L[0] * .5, L[0] + L[1] * .5, tot - L[2] * .55, tot + 3], [*girth[i, [0, 0, 1]], girth[i, 2], girth[i, 2] * .93]); tip = ss(tot - 4, tot + 3, t[q]); grow[q] = np.clip((tgt - r[q]) * (1 - tip) + 2.0 * tip, .9, 3.4) * ss(-12, 8, t[q]) + 1.5 * (1 - ss(-12, 8, t[q]))
        v = v + n * grow[:, None]; v = smooth(v, E, 3, .45)
        for _ in range(detail): v, F, W = subdivide(v, F, W)
        W = np.clip(W, 0, 1); W /= W.sum(1, keepdims=True); s.F, s.W = F, W; s.E = edges_of(F); fw = W[:, 2:].reshape(-1, 5, 3).sum(2); s.fid = np.where(fw.max(1) > .5, fw.argmax(1), 5); s.v = v; s._shape()
    def _shape(s):
        """Loose cloth forms that must change the outline: seam ridges, joint bulges, folds of the palm."""
        v, fid = s.v, s.fid; n = vnorm(v, s.F); t, c, sn, r = s.ch.coords(v, fid); d = np.zeros(len(v)); rng = np.random.default_rng(4)
        for i in range(5):
            q = np.nonzero(fid == i)[0]; L = np.cumsum(s.ch.L[i]); ph = np.degrees(np.arctan2(sn[q], c[q])); T = t[q]; a = np.abs(ph); seam = np.exp(-((a - 78) / 13) ** 2) * ss(-2, 10, T); d[q] += .50 * seam
            for k, j in enumerate((L[0], L[1])):       # cloth gathers beside each joint, tighter on the inside of the bend
                pal = ss(80, 130, a); w = 4.2; d[q] += pal * (.5 * np.exp(-((T - j - 5.5) / w) ** 2) + .5 * np.exp(-((T - j + 5.5) / w) ** 2) - .85 * np.exp(-((T - j) / 2.6) ** 2)); dor = 1 - ss(55, 85, a); d[q] += dor * (.3 * np.exp(-((T - j) / 6.5) ** 2))
            wob = sum(rng.uniform(.04, .10) * np.sin(T * rng.uniform(.25, .75) + np.radians(ph) * rng.integers(1, 4) + rng.uniform(0, 6.3)) for _ in range(5)); d[q] += wob * ss(0, 12, T)
        p = fid == 5; x, y, z = v[p].T; pal = ss(.1, -.5, n[p][:, 1]); d[p] += pal * (.7 * np.sin(z * .33 + x * .16) * np.exp(-((z + 62) / 26) ** 2)) + (1 - pal) * .35 * np.sin(x * .21 + z * .10) * ss(-10, -50, z)
        s.v = v + n * d[:, None]; s.n = vnorm(s.v, s.F); tr = [[f[0], f[i], f[i + 1]] for f in s.F for i in range(1, len(f) - 1)]; s.tri = np.array(tr); s.bvh = BVHTree.FromPolygons(s.v.tolist(), tr)
    def drop(s, o, d):
        """Point and normal where the ray meets the glove."""
        h = s.bvh.ray_cast(Vector(o), Vector(d)); return (np.array(h[0]), np.array(h[1])) if h[0] is not None else (None, None)
    def weights_at(s, p):
        i = s.bvh.find_nearest(Vector(p))[2]; t = s.tri[i]; w = 1 / np.maximum(np.linalg.norm(s.v[t] - p, axis=1), 1e-3) ** 2; w /= w.sum(); return w @ s.W[t]
    def patch(s, rays, height, sink=1.6):
        """Moulded part on the surface: rays[i][j] = (origin, direction); height[i][j] in mm. Returns verts, faces, weights."""
        nu, nv = len(rays), len(rays[0]); top = np.zeros((nu, nv, 3)); nr = np.zeros((nu, nv, 3))
        for i in range(nu):
            for j in range(nv):
                p, n = s.drop(*rays[i][j])
                if p is None: o = np.array(rays[i][j][0], float) + np.array(rays[i][j][1], float) * 52; p = np.array(s.bvh.find_nearest(Vector(o))[0])
                top[i, j] = p; nr[i, j] = -np.array(rays[i][j][1])
        for _ in range(3):
            q = top.copy(); q[1:-1] = (top[:-2] + 2 * top[1:-1] + top[2:]) / 4; r = q.copy(); r[:, 1:-1] = (q[:, :-2] + 2 * q[:, 1:-1] + q[:, 2:]) / 4; top = r
        gu, gv = np.gradient(top, axis=0), np.gradient(top, axis=1); N = np.cross(gu, gv); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9); N *= np.sign(np.sum(N * nr, 2, keepdims=True)); T = top + N * np.asarray(height)[..., None]; B = top - N * sink; vs = np.concatenate([T.reshape(-1, 3), B.reshape(-1, 3)]); m = nu * nv; f = []; I = lambda i, j: i * nv + j
        for i in range(nu - 1):
            for j in range(nv - 1): f.append([I(i, j), I(i + 1, j), I(i + 1, j + 1), I(i, j + 1)])
        rim = [I(i, 0) for i in range(nu)] + [I(nu - 1, j) for j in range(1, nv)] + [I(i, nv - 1) for i in range(nu - 2, -1, -1)] + [I(0, j) for j in range(nv - 2, 0, -1)]
        for a, b in zip(rim, rim[1:] + rim[:1]): f.append([b, a, a + m, b + m])
        nn = vnorm(vs, f[:(nu - 1) * (nv - 1)])[:m]
        if np.sum(nn * N.reshape(-1, 3)) < 0: f = [q[::-1] for q in f]
        return vs, f, np.array([s.weights_at(p) for p in vs])
    def knuckle_guard(s):
        """One moulded piece across the four knuckles with a dome over each and flex grooves between."""
        J = s.ch.J; kn = J[1:5, 0]; nu, nv = 45, 19; rays, H = [], np.zeros((nu, nv)); xs = np.linspace(kn[0, 0] + 8.0, kn[3, 0] - 6.5, nu)
        for i, x in enumerate(xs):
            zc = np.interp(x, kn[::-1, 0], kn[::-1, 2]); f = np.interp(x, kn[::-1, 0], [3, 2, 1, 0]); row = []; e = np.interp(x, [kn[3, 0] - 8, kn[3, 0], kn[0, 0], kn[0, 0] + 9.5], [.62, 1, 1, .7])
            for j in range(nv):
                g = -1 + 2 * j / (nv - 1); z = zc + 6.5 + g * 13.0 * e; row.append(((x, 60, z), (0, -1, 0))); fr = abs((f + .5) % 1 - .5) * 2; groove = np.exp(-((fr - 1) / .13) ** 2) * (0 < f < 3); edge = min(ss(0, .16, 1 - abs(g)), ss(0, .10, 1 - abs(2 * i / (nu - 1) - 1))); H[i, j] = .3 + edge * (2.0 + 1.9 * math.exp(-(fr / .62) ** 2 - (g / .60) ** 2) - 1.25 * groove - .55 * math.exp(-((abs(g) - .70) / .09) ** 2))
            rays.append(row)
        return s.patch(rays, H)
    def finger_pads(s):
        """Three-rib pads on the back of the first and second phalanx."""
        out = []
        for i in range(0, 5):
            for k in ((1,) if i == 0 else (0, 1)):
                L = s.ch.L[i]; t0 = L[:k].sum() + L[k] * (.36 if k == 0 else .22); t1 = L[:k].sum() + L[k] * (.86 if k == 0 else .80); nu, nv = 19, 11; d, u = s.ch.d[i, k], s.ch.up[i, k]; sd = np.cross(d, u); rays, H = [], np.zeros((nu, nv))
                for a in range(nu):
                    f = a / (nu - 1); row = []; o = s.ch.J[i, k] + d * (t0 - L[:k].sum() + f * (t1 - t0))
                    for b in range(nv): g = -1 + 2 * b / (nv - 1); an = math.radians(47 * g * (1 - .16 * abs(2 * f - 1) ** 2)); r = u * math.cos(an) + sd * math.sin(an); row.append((o + r * 40, -r)); lean = f + .10 * abs(g); rib = .5 + .5 * math.cos((lean * 3 - .5) * 2 * math.pi); edge = min(ss(0, .20, 1 - abs(g)), ss(0, .14, 1 - abs(2 * f - 1))); H[a, b] = .2 + edge * (.75 + .75 * rib)
                    rays.append(row)
                out.append(s.patch(rays, H, 1.0))
        return out
    def ring(s, z0, z1, off, n=64, m=5, edge=1.2, lip=0.0, axis=None):
        """Band around the wrist between two heights, thickness off."""
        c = lambda z: np.array([np.mean([s.v[(np.abs(s.v[:, 2] - z) < 10) & (s.fid == 5)][:, q].min(), s.v[(np.abs(s.v[:, 2] - z) < 10) & (s.fid == 5)][:, q].max()]) for q in (0, 1)]); R = []; zs = np.linspace(z0, z1, m)
        lim = np.sort(s.v[s.fid == 5][:, 2])[-60] - 3
        for k, z0_ in enumerate(zs):
            z = min(z0_, lim); o = c(z); row = []
            for a in np.arange(n) * 2 * math.pi / n:
                d = np.array([math.cos(a), math.sin(a), 0]); h = s.bvh.ray_cast(Vector((*o, z)), Vector(d)); r = np.linalg.norm(np.array(h[0]) - [*o, z]) if h[0] is not None else 26; row.append(r)
            row = np.array(row)
            for _ in range(4): row = (np.roll(row, 1) + 2 * row + np.roll(row, -1)) / 4
            R.append((o, row))
        prof = [(0, -.8), (0, off * .55), (.0, off)] ; rows = []
        for k, z in enumerate(zs):
            o, row = R[k]; e = off if 0 < k < m - 1 else off - .0; rows.append((o, row + e, z))
        first = (R[0][0], R[0][1] - .8, z0); last = (R[-1][0], R[-1][1] - .8, z1); rows = [first, (R[0][0], R[0][1] + off * .5, z0 - np.sign(z1 - z0) * .35), *rows, (R[-1][0], R[-1][1] + off * .5, z1 + np.sign(z1 - z0) * .35), last]; t = np.arange(n) * 2 * math.pi / n; vs = np.concatenate([np.stack([o[0] + r * np.cos(t), o[1] + r * np.sin(t), np.full(n, z)], 1) for o, r, z in rows]); f = [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(len(rows) - 1) for j in range(n)]
        if z1 < z0: f = [q[::-1] for q in f]
        return vs, f, np.array([s.weights_at(p) for p in vs])
