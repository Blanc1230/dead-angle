"""Fits the gloved hand to the real weapon models: finger joints and palm placement are optimised against a distance field of
the weapon so that skin touches without sinking in.  tools/venv/bin/python source/weapons/solve.py <rawdir> [grip ...]
Writes <rawdir>/poses.json and source/weapons/grips.json (palm targets per weapon, read by weapons_build.gd)."""
import sys, os; os.environ.setdefault("VECLIB_MAXIMUM_THREADS", "1"); import json, math, time, numpy as np
from scipy import ndimage as nd
from scipy.optimize import least_squares
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import poses
np.seterr(all="ignore"); HERE = os.path.dirname(os.path.abspath(__file__)); RAW = sys.argv[1]; FN = poses.FINGERS
unit = lambda v: np.asarray(v, float) / np.linalg.norm(v)
def rotv(a, deg):
    """Rotation matrices for angles (deg) about unit axis a."""
    t = np.radians(deg); K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]]); return np.eye(3) + math.sin(t) * K + (1 - math.cos(t)) * K @ K
def load(wid, nodes, skip=(), offset=None):
    """Triangles per node in weapon space, millimetres, Godot axes."""
    j = json.load(open(f"{RAW}/{wid}.json")); b = open(f"{RAW}/{wid}.bin", "rb").read(); out = []
    for n in j["nodes"]:
        if (nodes and n["name"] not in nodes) or n["name"] in skip: continue
        T = []
        for s in n["surfaces"]:
            g = lambda k, t, w: np.frombuffer(b, t, s[k][1] // 4, s[k][0]).reshape(-1, w); T.append(g("p", np.float32, 3)[g("i", np.int32, 3)])
        out.append((np.concatenate(T) + np.array(n.get("pivot", [0, 0, 0]))) * 1000)
    if offset:
        for src, pos in offset:
            jo = json.load(open(f"{RAW}/optics.json")); bo = open(f"{RAW}/optics.bin", "rb").read()
            for n in jo["nodes"]:
                if n["name"] == src: out.append(np.concatenate([(lambda g: g("p", np.float32, 3)[g("i", np.int32, 3)])(lambda k, t, w: np.frombuffer(bo, t, s[k][1] // 4, s[k][0]).reshape(-1, w)) for s in n["surfaces"]]) * 1000 + np.array(pos) * 1000)
    return j, out
class Field:
    """Signed distance grid (mm, negative inside) of closed shells, filled by column parity along x."""
    def __init__(s, shells, lo, hi, h=1.0, flip=False):
        s.h = h; s.lo = np.array(lo, float); n = np.ceil((np.array(hi) - lo) / h).astype(int); occ = np.zeros(n, bool)
        for T in shells:
            T = T.copy()
            if flip: T[..., 0] *= -1
            a = T[..., 1:]; mn, mx = a.min(1), a.max(1); keep = (mx[:, 0] > lo[1]) & (mn[:, 0] < hi[1]) & (mx[:, 1] > lo[2]) & (mn[:, 1] < hi[2]); cross = {}
            jit = np.array([.0137, .0071])
            for t in T[keep]:
                q = (t[:, 1:] - s.lo[1:] - jit) / h - .5; i0 = np.maximum(np.ceil(q.min(0)), 0).astype(int); i1 = np.minimum(np.floor(q.max(0)), n[1:] - 1).astype(int)
                if (i1 < i0).any(): continue
                gy, gz = np.meshgrid(np.arange(i0[0], i1[0] + 1), np.arange(i0[1], i1[1] + 1), indexing="ij"); A, B, C = q; d = (B[1] - C[1]) * (A[0] - C[0]) + (C[0] - B[0]) * (A[1] - C[1])
                if abs(d) < 1e-12: continue
                u = ((B[1] - C[1]) * (gy - C[0]) + (C[0] - B[0]) * (gz - C[1])) / d; v = ((C[1] - A[1]) * (gy - C[0]) + (A[0] - C[0]) * (gz - C[1])) / d; m = (u >= 0) & (v >= 0) & (u + v <= 1); x = u * t[0, 0] + v * t[1, 0] + (1 - u - v) * t[2, 0]
                for y, z, xx in zip(gy[m], gz[m], x[m]): cross.setdefault((y, z), []).append(xx)
            for (y, z), xs in cross.items():
                xs = sorted(xs)
                for a0, a1 in zip(xs[::2], xs[1::2]): i, k = int(math.ceil((a0 - s.lo[0]) / h - .5)), int(math.floor((a1 - s.lo[0]) / h - .5)); occ[max(i, 0):max(min(k + 1, n[0]), 0), y, z] = True
        s.d = (nd.distance_transform_edt(~occ) - nd.distance_transform_edt(occ)).astype(np.float32); s.d = np.where(s.d > 0, s.d - .5, s.d + .5) * h; s.d = nd.gaussian_filter(s.d, .6); s.occ = occ
    def __call__(s, p): return nd.map_coordinates(s.d, ((p - s.lo) / s.h - .5).T, order=1, mode="nearest")
class HandModel:
    """The LEFT glove in the hand frame. x: 20 angles, thumb (flex, side) x 3 joints = (0..5), fingers (flex, spread, flex, flex) = 14."""
    def __init__(s):
        d = np.load(f"{RAW}/glove_rig.npz"); s.v0, s.W, s.J, s.ax, s.palm = d["v"], d["W"], d["J"], d["axes"], d["palm"]; s.fid = d["fid"]; pick = np.zeros(len(s.v0), bool); pick[::3] = True; s.i = np.nonzero(pick & (s.v0[:, 2] < 30))[0]; s.v, s.w, s.f = s.v0[s.i], s.W[s.i], s.fid[s.i]; s.dom = s.w.argmax(1); s.side = np.zeros((5, 3))
        for f in range(5): dr = unit(s.J[f, 3] - s.J[f, 0]); s.side[f] = unit(np.cross(dr, s.ax[f, 0]))
        t = np.zeros(len(s.v))
        for f in range(5):
            q = s.f == f; dr = unit(s.J[f, 1] - s.J[f, 0]); t[q] = (s.v[q] - s.J[f, 0]) @ s.side[f]
        s.up = t      # signed side coordinate: which face of the finger a vertex lies on
        # palmar half of every phalanx
        s.pad = {(f, k): np.nonzero((s.dom == 2 + 3 * f + k) & s._palmar(f, k))[0] for f in range(5) for k in range(3)}; s.palmset = np.nonzero((s.f == 5) & (s.v[:, 1] < -8) & (s.v[:, 2] < -28))[0]
        # the fold between thumb and index finger, which rides high on the back of a pistol grip
        s.web = np.nonzero((s.v[:, 0] > 26) & (s.v[:, 0] < 50) & (s.v[:, 2] < -56) & (s.v[:, 2] > -96) & (s.v[:, 1] < -6))[0]
    def _palmar(s, f, k): dr = unit(s.J[f, k + 1] - s.J[f, k]); n = unit(np.cross(s.ax[f, k], dr)); r = s.v - s.J[f, k]; r = r - np.outer(r @ dr, dr); r /= np.maximum(np.linalg.norm(r, axis=1, keepdims=True), 1e-6); return r @ n > .35
    def rotations(s, x):
        R = np.zeros((5, 3, 3, 3))
        for k in range(3): R[0, k] = rotv(s.side[0], x[2 * k + 1]) @ rotv(s.ax[0, k], x[2 * k])
        for f in range(1, 5): b = 6 + 4 * (f - 1); R[f, 0] = rotv(s.side[f], x[b + 1]) @ rotv(s.ax[f, 0], x[b]); R[f, 1] = rotv(s.ax[f, 1], x[b + 2]); R[f, 2] = rotv(s.ax[f, 2], x[b + 3])
        return R
    def pose(s, x, v=None, w=None):
        v, w = (s.v, s.w) if v is None else (v, w); R = s.rotations(x); out = v * (w[:, 0] + w[:, 1])[:, None]
        for f in range(5):
            G, O = np.eye(3), s.J[f, 0]
            for k in range(3):
                if k: O = O + G @ (s.J[f, k] - s.J[f, k - 1])
                G = G @ R[f, k]; c = w[:, 2 + 3 * f + k]; m = c > 0; out[m] += c[m, None] * ((v[m] - s.J[f, k]) @ G.T + O)
        return out
    def tip(s, x, f, k=2, along=.55):
        """Pad centre of a phalanx and its outward palm normal in the hand frame."""
        R = s.rotations(x); G, O = np.eye(3), s.J[f, 0]
        for q in range(k + 1):
            if q: O = O + G @ (s.J[f, q] - s.J[f, q - 1])
            G = G @ R[f, q]
        dr = unit(s.J[f, k + 1] - s.J[f, k]); n = unit(np.cross(s.ax[f, k], dr)); p = s.J[f, k] + dr * np.linalg.norm(s.J[f, k + 1] - s.J[f, k]) * along + n * 9.0; return G @ (p - s.J[f, k]) + O, G @ n
def euler(v): a = np.linalg.norm(v); return np.eye(3) if a < 1e-9 else rotv(v / a, a)
NAT = dict(rifle=np.array([8, 0, 14, 0, 14, 0, 14, 0, 26, 14, 62, 0, 74, 40, 64, 0, 74, 40, 66, 0, 72, 38], float), hand=np.array([4, 0, 16, 0, 16, 0, 40, 0, 44, 26, 42, 0, 48, 28, 44, 0, 48, 28, 46, 0, 46, 26], float))
LO = np.array([-25, -30, -14, -10, -10, -4] + [-12, -14, 0, 0] * 4, float); HI = np.array([48, 32, 55, 10, 62, 4] + [88, 14, 104, 70] * 4, float)
def solve(hm, field, frame, x0, *a, tries=1, thumb=5, **k):
    """Best of several starts."""
    import multiprocessing as mp
    def one(t, q):
        rng = np.random.default_rng(100 + t); f = frame if t == 0 else (frame[0] @ euler(rng.normal(size=3) * 5), frame[1] + rng.normal(size=3) * 4); q.put(_solve(hm, field, f, x0 + (0 if t == 0 else rng.normal(size=len(x0)) * np.r_[np.full(6, thumb), np.full(16, 5)]), *a, **k))
    cx = mp.get_context("fork"); q = cx.Queue(); ps = [cx.Process(target=one, args=(t, q)) for t in range(tries)]; [p.start() for p in ps]; r = [q.get() for _ in ps]; [p.join() for p in ps]; best = min(r, key=lambda b: b[2]); print("best cost", round(best[2], 1), flush=True)
    return best[0], best[1]
def _solve(hm, field, frame, x0, free=(9, 9, 9, 10, 10, 10), touch=None, targets=(), press=.35, prior=.045, spread=.10, rounds=2, verbose="", web=None):
    """frame = (R (3x3, columns), palm position) in field space. targets: [(finger, phalanx, point, normal or None, weight)]."""
    R0, p0 = frame; free = np.array(free, float); touch = touch or {(f, k): 1.0 for f in range(5) for k in range(3)}; n = len(x0); x0 = np.clip(x0, LO, HI); pr = np.full(n, prior); pr[[7, 11, 15, 19]] = spread; pr[[1, 3, 5]] = .06; sm = lambda d: -np.log(np.mean(np.exp(-np.clip(d, -6, 40) * 1.2))) / 1.2
    def place(z): return R0 @ euler(z[n + 3:n + 6]), p0 + z[n:n + 3]
    def res(z):
        x = z[:n]; R, p = place(z); q = (hm.pose(x) - hm.palm) @ R.T + p; d = field(q); r = [np.maximum(-d - press, 0) * 1.6]
        for (f, k), w in touch.items(): r.append([w * np.clip(sm(d[hm.pad[f, k]]) + press * .5, -4, 26) * .55])
        r.append([np.clip(sm(d[hm.palmset]), -4, 20) * 1.2]); r.append((x - x0) * pr)
        if web is not None: w = q[hm.web]; r.append([np.clip(sm(d[hm.web]), -4, 20) * 1.5]); r.append((np.mean(w, 0) - web[0]) * web[1])
        r.append(z[n:n + 3] / free[:3] * 2.2); r.append(z[n + 3:] / free[3:] * 1.6)
        fl = x[6:].reshape(4, 4); r.append((fl[1:, 0] - fl[:-1, 0])[1:] * .05); r.append((fl[:, 3] - .62 * fl[:, 2]) * .06)
        for f, k, pt, nr, w in targets:
            a, b = hm.tip(x, f, k); a = R @ (a - hm.palm) + p; r.append((a - pt) * w)
            if nr is not None: r.append((R @ b - unit(nr)) * 5 * w)
        # neighbouring fingers must not run into each other
        tips = np.array([R @ (hm.tip(x, f, k)[0] - hm.palm) for f in range(1, 5) for k in (1, 2)]).reshape(4, 2, 3); r.append(np.maximum(17.0 - np.linalg.norm(tips[1:] - tips[:-1], axis=2), 0).ravel() * .8); return np.concatenate([np.ravel(a) for a in r])
    z = np.concatenate([x0, np.zeros(6)]); lo = np.concatenate([LO, -free * 2.5]); hi = np.concatenate([HI, free * 2.5]); z = np.clip(z, lo + 1e-3, hi - 1e-3); sc = np.concatenate([np.full(n, 10.0), [2, 2, 2, 4, 4, 4]])
    for k in range(rounds): s = least_squares(res, z, bounds=(lo, hi), x_scale=sc, diff_step=2e-3, loss="soft_l1", f_scale=3.0, max_nfev=30 if k < rounds - 1 else 45); z = np.clip(s.x + (0 if k == rounds - 1 else np.random.default_rng(k).normal(size=len(z)) * sc * .06), lo + 1e-3, hi - 1e-3)
    x = z[:n]; R, p = place(z); q = (hm.pose(x) - hm.palm) @ R.T + p; d = field(q); print(f"{verbose:22s} cost {s.cost:7.1f} deepest {d.min():5.1f} mm, verts deeper than 1 mm {np.mean(d < -1) * 100:4.1f} %, palm gap {d[hm.palmset].min():4.1f}, pads " + " ".join("/".join(f"{max(d[hm.pad[f, k]].min(), -9.9):.1f}" for k in range(3)) for f in range(5)), " move", (p - p0).round(1), flush=True); return x, (R, p), s.cost
def quats(hm, x, side):
    R = hm.rotations(x); out = {}
    for f, n in enumerate(FN):
        for k in range(3):
            m = R[f, k]; w = math.sqrt(max(1 + np.trace(m), 1e-9)) / 2; q = np.array([m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], 4 * w * w]) / (4 * w); q /= np.linalg.norm(q); out[f"{n}.0{k + 1}.L"] = [round(float(v), 5) for v in q]; out[f"{n}.0{k + 1}.R"] = [round(float(v), 5) for v in poses.mirror(q)]
    return out
def frame_of(fwd, back):
    """Palm basis: -z along the fingers, +y out of the back of the hand."""
    z = -unit(fwd); x = unit(np.cross(back, z)); return np.stack([x, np.cross(z, x), z], 1)
MX = np.diag([-1.0, 1, 1])
def marker(R, p, right):
    """Field space to weapon space; the right hand was solved as a mirrored left hand."""
    if right: R = MX @ R @ MX; p = MX @ p
    return dict(pos=[round(float(v) / 1000, 5) for v in p], fwd=[round(float(v), 5) for v in -R[:, 2]], up=[round(float(v), 5) for v in R[:, 1]])
HOLD = ((.64, .16, -.75), (.10, -.97, -.12))
GRIP_BOX = ([-75, -110, -130], [75, 110, 110])
def right_grip(hm, wid, name, trig, x0=None, fr=None, free=(14, 14, 14, 12, 12, 12), tries=2, more=(), **kw):
    """Firing hand, solved mirrored: palm on the backstrap flank, index pad resting on the trigger."""
    j, sh = load(wid, None, skip=("Trigger", "Selector", "Bolt", "ChargingHandle", "Sight", "Shell")); f = Field(sh, *GRIP_BOX, flip=True); fr = fr or (frame_of([-.10, -.02, -1], [-1, .12, .22]), np.array([-15.0, 6, 12])); x0 = NAT["rifle"].copy() if x0 is None else x0
    touch = {(a, k): 1.0 for a in (2, 3, 4) for k in range(3)}; touch[(0, 1)] = .5; touch[(0, 2)] = .8; return solve(hm, f, fr, x0, free, touch, [(1, 2, np.array([-1.0, trig[0], trig[1]]), [0, 0, 1], .9), *more], tries=tries, verbose=f"{name} {wid}", **kw)
WEB = np.array([41.5, -21.9, -73.4])      # middle of that fold in the hand frame
def behind(hm, yaw, web, pitch=-4.0, roll=6.0):
    """Hand behind the grip: fold of the thumb on the backstrap at `web`, knuckles turned outwards by yaw degrees (mirrored field)."""
    a, b = math.radians(yaw), math.radians(pitch); R = frame_of([-math.sin(a), math.sin(b), -math.cos(a)], [-math.cos(a), math.sin(math.radians(roll)), math.sin(a)]); return R, np.asarray(web, float) - R @ (WEB - hm.palm)
def under(hm, wid, name, z, y, fwd=(.80, .10, -.60), back=(-.30, -.95, .02), x0=None, nodes=("Body",), dx=-3, tries=int(os.environ.get("TRIES", 3))):
    """Support hand from below: palm up, fingers around the right flank, thumb along the left one."""
    j = json.load(open(f"{RAW}/{wid}.json")); j, sh = load(wid, nodes, offset=[(a["src"], a["pos"]) for a in j["attach"] if a["src"] in ("light", "iron_front")]); f = Field(sh, [-75, y - 60, z - 100], [75, y + 110, z + 100]); return solve(hm, f, (frame_of(fwd, back), np.array([dx, y, z], float)), NAT["hand"] if x0 is None else x0, (12, 10, 9, 5, 5, 6), None, tries=tries, verbose=f"{name} {wid}")
if __name__ == "__main__":
    t0 = time.time(); hm = HandModel(); want = sys.argv[2:]; gp = os.path.join(HERE, "grips.json"); grips = json.load(open(gp)) if os.path.exists(gp) else {}; pp = os.path.join(RAW, "poses.json"); P = json.load(open(pp)) if os.path.exists(pp) else {}; base = poses.table(hm.ax); P = {**base, **P}
    do = lambda k: not want or k in want; only = os.environ.get("ONLY", ""); P0, G0 = json.loads(json.dumps(P)), json.loads(json.dumps(grips))
    def save():
        """Merges only what this process changed, so several grips can be solved at the same time."""
        import fcntl
        with open(pp + ".lock", "w") as lk:
            fcntl.flock(lk, fcntl.LOCK_EX); a = json.load(open(pp)) if os.path.exists(pp) else {}; b = json.load(open(gp)) if os.path.exists(gp) else {}
            a.update({k: v for k, v in P.items() if P0.get(k) != v or k not in a})
            for w, d in grips.items(): b.setdefault(w, {}).update({k: v for k, v in d.items() if G0.get(w, {}).get(k) != v})
            json.dump(a, open(pp, "w")); json.dump(b, open(gp, "w"), indent=1)
    web = np.array([-2.0, 28.5, 28.5]); closed = NAT["rifle"].copy(); closed[:6] = (2, 6, 8, 0, 10, 0); closed[6:10] = (22, 6, 52, 28)
    if do("rifle"):       # the bullpup has its magazine behind the hand, so it gets a hand of its own
        for w, nm, users in (("halden6", "rifle_grip", ("halden6", "tern9", "orsk12")), ("kitec", "bullpup_grip", ("kitec",))):
            if only and only != w: continue
            n = int(os.environ.get("TRIES", 5))
            if w == "kitec": q = NAT["rifle"].copy(); q[18:22] = (74, 0, 80, 46); x, (R, p) = right_grip(hm, w, nm, (31.0, -56.5), q, tries=n)      # palm on the flank, beside the magazine
            else: x, (R, p) = right_grip(hm, w, nm, (31.0, -56.5), closed, behind(hm, 18, web), (8, 8, 8, 9, 8, 9), tries=n, web=(web, .6), more=[(0, 2, np.array([20.0, 32, -18]), None, .22)])
            P[nm] = quats(hm, x, "R")
            for u in users: grips.setdefault(u, {}).update(GripR=marker(R, p, True), hand_pose_r=nm)
            save()
    if do("pistol"):
        x, (R, p) = right_grip(hm, "lode9", "pistol_grip", (24.5, -48.5), closed, behind(hm, 18, web), (8, 8, 8, 9, 8, 9), tries=int(os.environ.get("TRIES", 6)), web=(web, .6), more=[(0, 2, np.array([20.0, 34, -20]), None, .22)])
        P["pistol_grip"] = quats(hm, x, "R"); grips.setdefault("lode9", {})["GripR"] = marker(R, p, True); np.save(os.path.join(RAW, "pistol_x.npy"), np.concatenate([x, R.ravel(), p]))
    if do("under"):
        for w, z, y, nm in (("halden6", -282, 44, "handguard"), ("tern9", -186, 50, "handguard_tern9"), ("kitec", -168, 51, "handguard_kitec")):
            if only and only != w: continue
            x, (R, p) = under(hm, w, nm, z, y, *(HOLD if w != "kitec" else ((.70, .15, -.70), (.10, -.98, -.12)))); P[nm] = quats(hm, x, "L"); grips.setdefault(w, {})["GripL"] = marker(R, p, False); grips[w]["hand_pose_l"] = nm; save()
        if only in ("", "orsk12"): x, (R, p) = under(hm, "orsk12", "pump", -338, 27, *HOLD, nodes=("Pump", "Body")); P["pump"] = quats(hm, x, "L"); grips.setdefault("orsk12", {})["GripL"] = marker(R, p, False)
    look = lambda f, u: frame_of(f, u)
    if do("support") and os.path.exists(os.path.join(RAW, "pistol_x.npy")):
        q = np.load(os.path.join(RAW, "pistol_x.npy")); x0, R0, p0 = q[:22], q[22:31].reshape(3, 3), q[31:]; tri = np.load(f"{RAW}/glove_rig.npz")["tri"]; v = (hm.pose(x0, hm.v0, hm.W) - hm.palm) @ R0.T + p0; v[:, 0] *= -1
        e = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), 1); u, c = np.unique(e, axis=0, return_counts=True); rim = u[c == 1]; cen = v[np.unique(rim)].mean(0); cap = np.array([[v[a], v[b], cen] for a, b in rim]); j, sh = load("lode9", None, skip=("Trigger", "Sight")); f = Field(sh + [np.concatenate([v[tri], cap])], [-80, -120, -130], [80, 110, 110])
        aim = [(1 + i, 2, np.array([17.0 - i, 1 - 18.0 * i, -44 + 4.0 * i]), None, .22) for i in range(4)] + [(0, 2, np.array([-19.0, 33, -52]), None, .30)]
        x, (R, p) = solve(hm, f, (look([.30, -.34, -.89], [-.93, .02, -.36]), np.array([-33.0, -20, 2])), NAT["hand"] + np.array([-4, 0, -12, 0, -12, 0] + [8, 0, 10, 4] * 4), (12, 12, 12, 9, 9, 9), {**{(a, k): .6 for a in (1, 2, 3, 4) for k in range(3)}, (0, 1): .2, (0, 2): .4}, aim, press=1.0, tries=int(os.environ.get("TRIES", 5)), thumb=8, verbose="pistol_support"); P["pistol_support"] = quats(hm, x, "L"); grips["lode9"]["GripL"] = marker(R, p, False)
    if do("mag") or do("shell"):
        j, sh = load("halden6", ("Magazine",)); piv = next(n["pivot"] for n in j["nodes"] if n["name"] == "Magazine"); sh = [t - np.array(piv) * 1000 for t in sh]; lo, hi = sh[0].reshape(-1, 3).min(0), sh[0].reshape(-1, 3).max(0); c = (lo + hi) / 2; sz = hi - lo; f = Field(sh, c - [70, 130, 90], c + [70, 130, 90]); at = np.array([c[0] - sz[0] / 2 - 4, lo[1] + sz[1] * .34, c[2] + sz[2] * .1])
        x, _ = solve(hm, f, (look([.12, .62, -.78], [-1, .1, 0]), at), NAT["hand"], (1.5, 1.5, 1.5, 2, 2, 2), None, tries=2, verbose="mag_hold"); P["mag_hold"] = quats(hm, x, "L")
        j, sh = load("orsk12", ("Shell",)); piv = next(n["pivot"] for n in j["nodes"] if n["name"] == "Shell"); sh = [t - np.array(piv) * 1000 for t in sh]; f = Field(sh, [-70, -70, -90], [70, 70, 90]); x, _ = solve(hm, f, (look([.45, .2, -.87], [-.55, -.8, -.1]), np.array([-12.0, -22, 50])), NAT["hand"] + np.array([10, 0, 10, 0, 10, 0] + [0] * 16), (3, 3, 3, 4, 4, 4), {(0, 2): 1.0, (0, 1): .2, (1, 2): 1.0, (2, 2): 1.0, (1, 1): .2, (2, 1): .2, (3, 2): .5}, tries=6, thumb=22, verbose="shell_hold"); P["shell_hold"] = quats(hm, x, "L")
    if do("clamp"):
        j, sh = load("halden6", ("Body",)); f = Field(sh, [-80, -20, -420], [80, 150, -200]); x, _ = solve(hm, f, (look([.56, -.35, -.75], [-.62, -.75, -.12]), np.array([-17.0, 52, -282])), NAT["hand"], (12, 12, 9, 10, 10, 12), None, tries=8, verbose="c_clamp"); P["c_clamp"] = quats(hm, x, "L")
    save(); print(f"{time.time() - t0:.0f}s")
