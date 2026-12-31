"""Exact unfolding of hard-surface meshes: triangles are laid flat across smooth edges until a chart would overlap itself.
Zero distortion, few islands, chamfers stay attached to their plane. Hidden faces get little texture space."""
from hs import *
import heapq
from mathutils.bvhtree import BVHTree
def exposure(co, tri, nrm, rays=20, reach=260.0, seed=3):
    """Fraction of hemisphere rays that leave the part, per triangle."""
    bvh = BVHTree.FromPolygons(co.tolist(), tri.tolist()); rng = np.random.default_rng(seed); out = np.zeros(len(tri), np.float32); d = rng.normal(size=(rays, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True); w = np.array([[.34, .33, .33], [.8, .1, .1], [.1, .8, .1], [.1, .1, .8]])
    for i, t in enumerate(tri):
        n = nrm[i]; hit = 0; p = co[t]; dd = d + n * 1.0; dd /= np.maximum(np.linalg.norm(dd, axis=1, keepdims=True), 1e-6)
        for k in range(rays):
            q = w[k % 4] @ p + n * .03
            if bvh.ray_cast(Vector(q), Vector(dd[k]), reach)[0] is None: hit += 1
        out[i] = hit / rays
    return out
def _overlap(T, B, new, tol):
    """True when the triangle `new` (3,2) penetrates any stored triangle by more than tol."""
    lo, hi = new.min(0), new.max(0); c = np.nonzero((B[:, 0] < hi[0] - tol) & (B[:, 2] > lo[0] + tol) & (B[:, 1] < hi[1] - tol) & (B[:, 3] > lo[1] + tol))[0]
    if not len(c): return False
    S = T[c]; sep = np.zeros(len(c), bool); e = np.roll(new, -1, 0) - new; nn = np.stack([e[:, 1], -e[:, 0]], 1); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
    for a in nn: u = new @ a; v = S @ a; sep |= (v.min(1) > u.max() - tol) | (v.max(1) < u.min() + tol)
    e = np.roll(S, -1, 1) - S; m = np.stack([e[..., 1], -e[..., 0]], 2); m /= np.maximum(np.linalg.norm(m, axis=2, keepdims=True), 1e-9)
    for k in range(3): a = m[:, k]; u = new @ a.T; v = np.einsum("nij,nj->ni", S, a); sep |= (v.min(1) > u.max(0) - tol) | (v.max(1) < u.min(0) + tol)
    return not sep.all()
def unfold(co, tri, maxspan=420.0, tol=.012, fill=.52, small=260.0):
    """Returns uv (n,3,2) in millimetres and the chart index per triangle."""
    n = len(tri); edges = {}; nb = [[-1, -1, -1] for _ in range(n)]
    for i, t in enumerate(tri):
        for k in range(3):
            a, b = int(t[k]), int(t[(k + 1) % 3]); key = (a, b) if a < b else (b, a); o = edges.get(key)
            if o is None: edges[key] = (i, k)
            else: nb[i][k] = o[0]; nb[o[0]][o[1]] = i
    p = co[tri]; cr = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); ar = np.linalg.norm(cr, axis=1) / 2; nr = cr / np.maximum(ar[:, None] * 2, 1e-12); L = np.linalg.norm(np.roll(p, -1, 1) - p, axis=2); uv = np.zeros((n, 3, 2)); ch = np.full(n, -1); order = np.argsort(-ar); c = 0
    for s in order:
        if ch[s] >= 0: continue
        # lay the seed along its longest real edge so that charts grow square to the texture
        real = [L[s][k] * (1.0 if nb[s][k] < 0 or nr[s] @ nr[nb[s][k]] < .9998 else .001) for k in range(3)]; r = int(np.argmax(real)); l = np.roll(L[s], -r); x = (l[0] ** 2 + l[2] ** 2 - l[1] ** 2) / (2 * max(l[0], 1e-9)); q0 = np.array([[0, 0], [l[0], 0], [x, math.sqrt(max(l[2] ** 2 - x * x, 0))]]); uv[s] = np.roll(q0, r, 0); ch[s] = c; filled = ar[s]; cap = 64; T = np.zeros((cap, 3, 2)); B = np.zeros((cap, 4)); m = 1; T[0] = uv[s]; B[0] = [*uv[s].min(0), *uv[s].max(0)]; h = []; lo, hi = uv[s].min(0), uv[s].max(0)
        def push(i):
            for k in range(3):
                j = nb[i][k]
                if j >= 0 and ch[j] < 0: heapq.heappush(h, (-(L[i][k] + (1e5 if nr[i] @ nr[j] > .9998 else 0)), i, k, j))
        push(s)
        while h:
            _, i, k, j = heapq.heappop(h)
            if ch[j] >= 0: continue
            a, b = tri[i][k], tri[i][(k + 1) % 3]; A, D = uv[i][k], uv[i][(k + 1) % 3]; tj = tri[j]; o = [q for q in range(3) if tj[q] != a and tj[q] != b][0]; ia = [q for q in range(3) if tj[q] == a][0]; ib = [q for q in range(3) if tj[q] == b][0]
            e = D - A; le = max(np.hypot(*e), 1e-9); e = e / le; la = np.linalg.norm(co[tj[o]] - co[a]); lb = np.linalg.norm(co[tj[o]] - co[b]); x = (le * le + la * la - lb * lb) / (2 * le); y = math.sqrt(max(la * la - x * x, 0)); q = np.zeros((3, 2)); q[ia] = A; q[ib] = D; q[o] = A + e * x + np.array([e[1], -e[0]]) * y
            l2, h2 = np.minimum(lo, q.min(0)), np.maximum(hi, q.max(0))
            flat = nr[i] @ nr[j] > .9998; box = np.prod(np.maximum(h2 - l2, .5))
            if not flat and box > small and box > np.prod(np.maximum(hi - lo, .5)) * 1.0001 and (filled + ar[j]) / box < fill: continue
            if (h2 - l2).max() > max(maxspan, (hi - lo).max()) or _overlap(T[:m], B[:m], q, tol): continue
            if m == cap: cap *= 2; T = np.concatenate([T, np.zeros_like(T)]); B = np.concatenate([B, np.zeros_like(B)])
            T[m] = q; B[m] = [*q.min(0), *q.max(0)]; m += 1; uv[j] = q; ch[j] = c; lo, hi = l2, h2; filled += ar[j]; push(j)
        c += 1
    return uv, ch
def align(uv, ch):
    """Turns every chart so that its longest straight extent is horizontal or vertical (minimum bounding box)."""
    for c in range(ch.max() + 1):
        i = ch == c; q = uv[i].reshape(-1, 2); best = None
        for a in np.radians(np.arange(0, 90, 3.0)):
            R = np.array([[math.cos(a), -math.sin(a)], [math.sin(a), math.cos(a)]]); e = np.ptp(q @ R.T, axis=0); s = e[0] * e[1]
            if best is None or s < best[0] * .999: best = (s, R)
        uv[i] = (uv[i] @ best[1].T)
    return uv
