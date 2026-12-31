"""tools/bl source/maps/residence_flora.py   grows the courtyard maple, ferns, grass, boulders -> build/world/residence/flora.glb"""
import math, os, random, sys
import numpy as np
H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [H, os.path.join(H, "../kit")]
import archkit
k = archkit.Kit("flora"); rnd = random.Random(21); rng = np.random.default_rng(21)


def grow():
    """Space colonisation: branches compete for points in a wide, flat, layered crown."""
    pts = []
    while len(pts) < 1500:
        p = rng.uniform([-2.55, 1.7, -2.55], [2.55, 5.7, 2.55]); r = math.hypot(p[0], p[2]); e = (r / 2.5) ** 2 + ((p[1] - 3.55) / 1.95) ** 2
        if e < 1 and (e > 0.18 or rng.random() < 0.35) and math.sin(p[1] * 5.2 + r * 1.3) > -0.55: pts.append(p)
    A = np.array(pts); nodes = [np.array([0, 0.0, 0])]; par = [-1]
    for s, (dx, dz) in enumerate(((0.42, 0.16), (-0.36, 0.30), (0.02, -0.44))):           # three stems from the ground
        p = np.array([0.0, 0, 0]); last = 0
        for i in range(15): p = p + np.array([dx * 0.13 * (1 + 0.5 * math.sin(i * 0.7 + s)), 0.128, dz * 0.13 * (1 + 0.4 * math.cos(i * 0.9 + s))]) + rng.normal(0, 0.006, 3); nodes.append(p); par.append(last); last = len(nodes) - 1
    D, di, dk = 0.12, 0.95, 0.24
    for it in range(110):
        N = np.array(nodes); d = np.linalg.norm(A[:, None] - N[None], axis=2); near = d.argmin(1); m = d[np.arange(len(A)), near]; act = m < di
        if not act.any(): di *= 1.2; continue
        G = {}
        for a, n in zip(A[act], near[act]): v = a - N[n]; G.setdefault(n, []).append(v / np.linalg.norm(v))
        for n, vs in G.items():
            v = np.sum(vs, 0) + np.array([0, 0.10, 0]) + rng.normal(0, 0.12, 3); l = np.linalg.norm(v)
            if l > 0.05: nodes.append(N[n] + v / l * D); par.append(n)
        N = np.array(nodes); d = np.linalg.norm(A[:, None] - N[None], axis=2).min(1); A = A[d > dk]
        if len(A) < 25 or len(nodes) > 5200: break
    return np.array(nodes), par


def tree():
    N, par = grow(); n = len(N); ch = [[] for _ in range(n)]
    for i, p in enumerate(par):
        if p >= 0: ch[p].append(i)
    rad = np.zeros(n)
    for i in range(n - 1, -1, -1): rad[i] = 0.0042 if not ch[i] else sum(rad[c] ** 2.35 for c in ch[i]) ** (1 / 2.35)
    rad *= 0.058 / max(rad[1:16]); rad[0] = rad[1]; done = set(); tips = []
    for s in [c for c in ch[0]]:
        stack = [(0, s)]
        while stack:
            a, b = stack.pop(); path, rr = [a, b], [min(rad[a], rad[b] * 1.12), rad[b]]; c = b
            while ch[c]: nx = max(ch[c], key=lambda q: rad[q]); stack += [(c, q) for q in ch[c] if q != nx]; path.append(nx); rr.append(rad[nx]); c = nx
            tips.append(c); P = [N[i].copy() for i in path]
            if a == 0: P[0][1] = -0.15; rr[0] = rad[b] * 1.7; rr[1] = rad[b] * 1.25
            sides = 10 if rr[1] > 0.03 else 6 if rr[1] > 0.012 else 4; taper(P, rr, sides)
    cards(N, ch, rad); print("TREE nodes", n, "tips", len(tips))


def taper(P, R, seg):
    P = [np.array(p) for p in P]; T = [(P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]) for i in range(len(P))]; T = [t / max(1e-9, np.linalg.norm(t)) for t in T]; x = np.cross([0.31, 0.2, 0.93], T[0]); rings, L = [], 0.0
    for i, p in enumerate(P):
        x = x - T[i] * np.dot(x, T[i]); x /= np.linalg.norm(x); y = np.cross(T[i], x); L += np.linalg.norm(p - P[i - 1]) if i else 0; rings.append([(p + (x * math.cos(a) + y * math.sin(a)) * R[i] * (1 + 0.10 * math.sin(a * 3 + p[1] * 4)), x * math.cos(a) + y * math.sin(a), (a / 6.283 * 0.3, L)) for a in [2 * math.pi * j / seg for j in range(seg + 1)]])
    for A, B in zip(rings, rings[1:]):
        for j in range(seg): q = [A[j], A[j + 1], B[j + 1], B[j]]; k.poly("maple_wood~", "arch_bark", [v[0] for v in q], [v[1] for v in q], [v[2] for v in q], -1, [(0, 0)] * 4)


def card(g, mat, c, right, up, w, h, uv, bend=0.0, centre=None):
    c, right, up = (np.array(v, float) for v in (c, right, up)); P = [c - right * w / 2, c + right * w / 2, c + right * w / 2 + up * h, c - right * w / 2 + up * h]; u0, v0, u1, v1 = uv
    N = [(p - centre) / np.linalg.norm(p - centre) for p in P] if centre is not None else np.cross(right, up); k.poly(g, mat, P, N, [(u0, v1), (u1, v1), (u1, v0), (u0, v0)], -1, [(0, 0)] * 4)


def cards(N, ch, rad):
    """Twig cards on thin wood, lying in flat layers with normals bent away from the crown centre."""
    c0 = np.array([0, 3.2, 0]); n = 0
    for i in range(1, len(N)):
        if rad[i] > 0.0105 or N[i][1] < 1.7 or rng.random() > 0.72: continue
        for q in range(1 if ch[i] else 2):
            a = rng.uniform(0, 6.283); o = N[i] - c0; a = math.atan2(o[2], o[0]) + rng.normal(0, 0.9); tilt = rng.normal(-0.10, 0.28); up = np.array([math.cos(a) * math.cos(tilt), math.sin(tilt), math.sin(a) * math.cos(tilt)]); r = np.cross(up, [0, 1, 0]); r /= np.linalg.norm(r); roll = rng.normal(0, 0.4); nn = np.cross(r, up); r = r * math.cos(roll) + nn * math.sin(roll)
            s = rng.uniform(0.30, 0.46); qx, qy = rng.integers(0, 2), rng.integers(0, 2); card("maple_leaf~", "arch_maple", N[i], r, up, s, s, (qx * 0.5 + 0.004, qy * 0.5 + 0.004, qx * 0.5 + 0.496, qy * 0.5 + 0.496), centre=c0 - np.array([0, 1.2, 0])); n += 1
    print("LEAF cards", n)


def fern(name, n, L, seed):
    r = random.Random(seed)
    for i in range(n):
        a = 6.283 * i / n + r.uniform(-0.25, 0.25); l = L * r.uniform(0.75, 1.1); e0 = r.uniform(0.95, 1.25); w = l * 0.30; p = np.array([0.02 * math.cos(a), 0.0, 0.02 * math.sin(a)]); side = np.array([-math.sin(a), 0, math.cos(a)]); S = 6; pr = None
        for j in range(S + 1):
            u = j / S; e = e0 - 1.75 * u ** 1.2; d = np.array([math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)]); nn = np.cross(side, d) * (1 if np.cross(side, d)[1] > 0 else -1); q = [p - side * w / 2, p + side * w / 2, nn, 1 - u]
            if pr: k.poly(name + "~", "arch_fern", [pr[0], pr[1], q[1], q[0]], [pr[2], pr[2], q[2], q[2]], [(0, pr[3]), (1, pr[3]), (1, q[3]), (0, q[3])], -1, [(0, 0)] * 4)
            pr = q; p = p + d * l / S


def grass(name, n, L, seed):
    r = random.Random(seed)
    for i in range(n):
        a = r.uniform(0, 6.283); l = L * r.uniform(0.55, 1.1); e0 = r.uniform(1.0, 1.45); w = r.uniform(0.005, 0.009); b = r.uniform(0, 0.07); p = np.array([b * math.cos(a * 1.7), -0.02, b * math.sin(a * 1.7)]); side = np.array([-math.sin(a), 0, math.cos(a)]); S = 4; pr = None; v = r.random()
        for j in range(S + 1):
            u = j / S; e = e0 - r.uniform(1.6, 2.1) * u ** 1.4; d = np.array([math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)]); ww = w * (1 - u ** 2) + 0.0006; nn = np.cross(side, d) * (1 if np.cross(side, d)[1] > 0 else -1); q = [p - side * ww, p + side * ww, nn * 0.6 + np.array([0, 0.5, 0]), u]
            if pr: k.poly(name + "~", "arch_grass", [pr[0], pr[1], q[1], q[0]], [pr[2], pr[2], q[2], q[2]], [(v, pr[3]), (v, pr[3]), (v, q[3]), (v, q[3])], -1, [(0, 0)] * 4)
            pr = q; p = p + d * l / S


def boulder(name, seed):
    r = np.random.default_rng(seed); import bmesh, bpy; bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1.0); F = r.normal(0, 1, (7, 3)); F /= np.linalg.norm(F, axis=1)[:, None]; cut = r.uniform(0.62, 0.9, 7)
    for v in bm.verts:
        p = np.array(v.co)
        for f, c in zip(F, cut): d = p @ f; p = p - f * max(0, d - c) * 0.86
        n = sum(math.sin(p @ F[i] * (5 + 3 * i) + i) * 0.016 / (1 + i * 0.5) for i in range(7)); v.co = (p * (1 + n) * [1.0, 0.82, 0.62]).tolist()
    bm.normal_update()
    for f in bm.faces: P = [(v.co.x, v.co.z, -v.co.y) for v in f.verts]; N = [(v.normal.x, v.normal.z, -v.normal.y) for v in f.verts]; ax = int(np.argmax(np.abs(np.sum(N, 0)))); k.poly(name + "~", "arch_boulder", P, N, [{0: (p[2], -p[1]), 1: (p[0], p[2]), 2: (p[0], -p[1])}[ax] for p in P], -1, [(0, 0)] * 3)


def conifer():
    for i in range(3): a = math.pi * i / 3; card("conifer~", "arch_conifer", (0, 0, 0), (math.cos(a), 0, math.sin(a)), (0, 1, 0), 0.5, 1.0, (0, 0, 1, 1), centre=np.array([0, -0.3, 0]))


tree(); fern("fern_a", 15, 0.62, 1); fern("fern_b", 11, 0.45, 2); grass("grass_a", 90, 0.46, 3); grass("grass_b", 60, 0.34, 4); boulder("boulder_a", 5); boulder("boulder_b", 9); conifer()
out = os.path.join(H, "../../build/world/residence/flora"); k.export(out)
