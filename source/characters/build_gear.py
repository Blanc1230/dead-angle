"""Original gear for the opponents, generated: plate carrier, chest rig, belt with holster, headset, cap. Every piece is wrapped around the
measured torso or head of the avatar that wears it, uses one shared texture atlas and follows the same skeleton.
  python build_gear.py            meshes (build/gear_*.bin) and atlas textures"""
import os, sys, numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree
import rig, meshio, build_avatar as av
from rig import IX, NAMES
from meshio import norm
np.seterr(all='ignore'); N4 = 4; CELL = 1.0 / N4
CELLS = dict(front=0, back=1, mag=2, util=3, cummer=4, strap=5, plain=6, kydex=7, radio=8, rubber=9, cup=10, belt=11, cap=12, brim=13, pistolmag=14, velcro=15)
def cell_uv(name, uv): c = CELLS[name]; u = np.clip(uv, 0, 1) * 0.94 + 0.03; return np.stack([(c % N4 + u[..., 0]) * CELL, (c // N4 + (1 - u[..., 1])) * CELL], -1)
# ---------------------------------------------------------------- measuring a wearer
def cast(o, d, tri):
    """Nearest hit distance for every ray against all triangles (Moeller-Trumbore, brute force)."""
    a, b, c = tri[:, 0], tri[:, 1], tri[:, 2]; e1, e2 = b - a, c - a; out = np.full(len(o), np.inf)
    for i in range(0, len(o), 256):
        O, D = o[i:i + 256, None], d[i:i + 256, None]; p = np.cross(D, e2[None]); det = (e1[None] * p).sum(-1); inv = np.where(np.abs(det) > 1e-12, 1 / det, 0); s = O - a[None]; u = (s * p).sum(-1) * inv; q = np.cross(s, e1[None]); v = (D * q).sum(-1) * inv; t = (e2[None] * q).sum(-1) * inv
        ok = (np.abs(det) > 1e-12) & (u > -1e-6) & (v > -1e-6) & (u + v < 1 + 1e-6) & (t > 1e-4); out[i:i + 256] = np.where(ok, t, np.inf).min(1)
    return out
class Wrap:
    """Radius of a body part around a vertical axis as a smooth map; point(angle, y, height) lies on the cloth. Angle 0 = front, positive = right."""
    def __init__(s, tri, cx, cz, y0, y1, na=120, ny=64, grow=3, blur=1.6):
        s.cx, s.cz, s.y0, s.y1, s.na, s.ny = cx, cz, y0, y1, na, ny; a = np.arange(na) / na * 2 * np.pi; y = np.linspace(y0, y1, ny); A, Y = np.meshgrid(a, y); d = np.stack([np.sin(A), 0 * A, -np.cos(A)], -1).reshape(-1, 3); o = np.stack([cx + 0 * A, Y, cz + 0 * A], -1).reshape(-1, 3); far = 0.6
        t = cast(o + d * far, -d, tri); r = np.where(np.isfinite(t), far - t, np.nan).reshape(ny, na); bad = np.isnan(r) | (r < 0.02)
        if bad.any(): i = nd.distance_transform_edt(np.concatenate([bad] * 3, 1), return_distances=False, return_indices=True); R3 = np.concatenate([r] * 3, 1); r = R3[i[0], i[1]][:, na:2 * na]
        s.raw = r; s.r = nd.gaussian_filter(nd.maximum_filter(r, size=(grow, grow), mode=('nearest', 'wrap')), blur, mode=('nearest', 'wrap'))
    def radius(s, a, y): return nd.map_coordinates(np.pad(s.r, ((0, 0), (0, 2)), mode='wrap'), [np.clip((np.asarray(y) - s.y0) / (s.y1 - s.y0) * (s.ny - 1), 0, s.ny - 1), np.mod(a, 2 * np.pi) / (2 * np.pi) * s.na], order=1)
    def surf(s, a, y): r = s.radius(a, y); return np.stack([s.cx + np.sin(a) * r, np.asarray(y) * np.ones_like(r), s.cz - np.cos(a) * r], -1)
    def point(s, a, y, h):
        e = 0.03; du = s.surf(a + e, y) - s.surf(a - e, y); dv = s.surf(a, y + 0.012) - s.surf(a, y - 0.012); n = norm(np.cross(dv, du)); p = s.surf(a, y); return p + n * np.asarray(h)[..., None]
    def frame(s, a0, y0):
        """Local metres (u right, v up) -> surface; u is arc length at the centre height."""
        k = s.radius(np.array([a0]), np.array([y0]))[0]; return lambda u, v, h: s.point(a0 + u / k, y0 + v, h)
def rigid(W, a0, y0, lift=0.0):
    """A flat local frame for hard objects: they must not bend with the body."""
    o, u, v = W.surf(np.array([a0]), np.array([y0]))[0], None, None; k = W.radius(np.array([a0]), np.array([y0]))[0]; u = norm(W.surf(np.array([a0 + 0.05 / k]), np.array([y0]))[0] - W.surf(np.array([a0 - 0.05 / k]), np.array([y0]))[0]); v = norm(W.surf(np.array([a0]), np.array([y0 + 0.05]))[0] - W.surf(np.array([a0]), np.array([y0 - 0.05]))[0]); n = norm(np.cross(v, u)); v = norm(np.cross(u, n)); o = o + n * lift
    return lambda a, b, h: o + np.asarray(a)[:, None] * u + np.asarray(b)[:, None] * v + np.asarray(h)[:, None] * n
class Mesh:
    def __init__(s): s.v, s.t, s.uv, s.ao, s.w, s.tag = [], [], [], [], [], []; s.n = 0
    def add(s, v, t, uv, ao, w=None):
        t = np.asarray(t); f = v[t]; vol = (np.cross(f[:, 1] - f[:, 0], f[:, 2] - f[:, 0]) * (f.mean(1) - v[:max(len(v) // 6, 3)].mean(0))).sum()
        if vol < 0: t = t[:, ::-1]                      # outward faces, whatever the handedness of the local frame
        s.v.append(v); s.t.append(np.asarray(t) + s.n); s.uv.append(uv); s.ao.append(ao); s.w.append(np.full(len(v), -1) if w is None else np.full(len(v), IX[w])); s.n += len(v)
def outline(w, h, r, k=4):
    """Rounded rectangle, counter-clockwise."""
    r = min(r, w / 2 - 1e-4, h / 2 - 1e-4); p = []
    for cx, cy, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for j in range(k): a = np.radians(a0 + 90 * j / (k - 1)); p.append((cx + r * np.cos(a), cy + r * np.sin(a)))
    p = np.array(p); q = []
    for i in range(len(p)):      # long sides follow the curve of the body
        a, b = p[i], p[(i + 1) % len(p)]; m = max(1, int(np.linalg.norm(b - a) / 0.035)); q += [a + (b - a) * j / m for j in range(m)]
    return np.array(q)
def slab(M, f, w, h, t, cell, r=0.012, bevel=0.005, lift=0.002, bone=None, shape=None, sink=0.006, puff=0.0, uvbox=None):
    """A padded piece: skirt from the cloth up to thickness t, a bevel and a slightly puffed face. shape(p) may bend the outline."""
    o = outline(w, h, r); o = shape(o) if shape else o; c = o.mean(0); rings = []; lv = [(1.0, -sink, 0.45), (1.0, t - bevel, 0.85), (None, t, 1.0), (0.72, t + puff * 0.7, 1.0), (0.40, t + puff, 1.0)]; bb = uvbox or (o[:, 0].min(), o[:, 1].min(), o[:, 0].max(), o[:, 1].max())
    for k, hh, ao in lv:
        if k is None: d = norm(o - c); p = o - d * bevel * 1.2
        else: p = c + (o - c) * (k if k == 1.0 else k * (1 - bevel * 1.2 / max(w, h)))
        rings.append((p, hh, ao))
    n = len(o); V, U, A, T = [], [], [], []
    for p, hh, ao in rings: V.append(f(p[:, 0], p[:, 1], np.full(n, lift + hh))); U.append((p - [bb[0], bb[1]]) / [bb[2] - bb[0], bb[3] - bb[1]]); A.append(np.full(n, ao))
    V.append(f(c[:1], c[1:2], np.array([lift + t + puff]))); U.append((c[None] - [bb[0], bb[1]]) / [bb[2] - bb[0], bb[3] - bb[1]]); A.append(np.ones(1))
    for k in range(len(rings) - 1):
        for i in range(n): j = (i + 1) % n; a, b, c_, d = k * n + i, k * n + j, (k + 1) * n + i, (k + 1) * n + j; T += [(a, b, c_), (b, d, c_)]
    e = (len(rings) - 1) * n
    for i in range(n): T.append((e + i, e + (i + 1) % n, len(rings) * n))
    M.add(np.concatenate(V), T, cell_uv(cell, np.concatenate(U)), np.concatenate(A), bone)
def ribbon(M, path, nrm, w, t, cell, bone=None, tile=0.10):
    """A strap: path [n,3], outward normals [n,3]."""
    path = np.asarray(path, float); nrm = norm(np.asarray(nrm, float)); tan = norm(np.gradient(path, axis=0)); side = norm(np.cross(tan, nrm)); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]); n = len(path); V, U, A, T = [], [], [], []
    for x, hh, ao in ((-0.5, -0.004, 0.5), (-0.5, t * 0.8, 0.9), (-0.42, t, 1), (0.42, t, 1), (0.5, t * 0.8, 0.9), (0.5, -0.004, 0.5)): V.append(path + side * x * w + nrm * hh); U.append(np.stack([np.full(n, x + 0.5), np.abs((L / tile) % 2 - 1)], -1)); A.append(np.full(n, ao))
    for k in range(5):
        for i in range(n - 1): a, b, c, d = k * n + i, k * n + i + 1, (k + 1) * n + i, (k + 1) * n + i + 1; T += [(a, c, b), (b, c, d)]
    M.add(np.concatenate(V), T, cell_uv(cell, np.concatenate(U)), np.concatenate(A), bone)
def tube(M, path, r, cell, bone=None, k=7):
    path = np.asarray(path, float); tan = norm(np.gradient(path, axis=0)); a = np.cross(tan, [0.3, 0.2, 0.93]); a = norm(a); b = np.cross(tan, a); r = np.broadcast_to(r, len(path)); V, U, T = [], [], []
    for i in range(k + 1): q = 2 * np.pi * i / k; V.append(path + (a * np.cos(q) + b * np.sin(q)) * r[:, None]); U.append(np.stack([np.full(len(path), i / k), np.linspace(0, 1, len(path))], -1))
    n = len(path)
    for i in range(k):
        for j in range(n - 1): p, q, s, t = i * n + j, i * n + j + 1, (i + 1) * n + j, (i + 1) * n + j + 1; T += [(p, s, q), (q, s, t)]
    M.add(np.concatenate(V), T, cell_uv(cell, np.concatenate(U)), np.ones(n * (k + 1)), bone)
def finish(M, d, name, allowed, k=16):
    v = np.concatenate(M.v); t = np.concatenate(M.t); uv = np.concatenate(M.uv); ao = np.concatenate(M.ao); fix = np.concatenate(M.w)
    # winding: outward normals must point away from the wearer
    n = meshio.vertex_normals(v, t); W = d['W']; ok = np.isin(np.argmax(W, 1), [IX[a] for a in allowed]); tree = cKDTree(d['v'][ok]); dist, i = tree.query(v, k=k); q = 1 / (dist + 0.02) ** 2; w = (W[ok][i] * q[..., None]).sum(1); mask = np.zeros(len(NAMES)); mask[[IX[a] for a in allowed]] = 1; w *= mask; w = rig.limit(w)
    f = fix >= 0; w[f] = 0; w[f, fix[f]] = 1; col = np.stack([np.zeros(len(v)), ao, np.zeros(len(v)), np.ones(len(v))], -1); s = meshio.split(v, t, uv[t], n[t], w, col[t]); meshio.save(f'{av.B}/{name}.bin', [('gear', s)], dict(joints=d['J'].tolist(), bones=NAMES)); print(name, 'tris', len(t), 'verts', len(s['v']), flush=True)
TORSO = ['hips', 'spine1', 'spine2', 'spine3']
def torso(d):
    dom = np.argmax(d['W'], 1); ok = np.isin(dom, [IX[a] for a in TORSO + ['clav_l', 'clav_r', 'neck']]); t = d['t'][ok[d['t']].all(1)]; J = d['J']; return Wrap(d['v'][t].astype(float), 0.0, 0.035, 0.90, J[IX['neck']][1] - 0.005), d['v'][t].astype(float)
def shoulder_path(tri, x, z0, z1, wrap, y_front, y_back):
    """Over the shoulder at a fixed distance from the middle: front end, crest, back end."""
    z = np.linspace(z0, z1, 15); xs = x * (1 - 0.10 * np.cos(np.linspace(-1, 1, 15) * np.pi / 2)); o = np.stack([xs, np.full(15, 1.9), z], -1); y = 1.9 - cast(o, np.tile([0, -1.0, 0], (15, 1)), tri); ok = np.isfinite(y); y = np.interp(z, z[ok], y[ok]); y = nd.gaussian_filter1d(np.maximum(y, nd.maximum_filter1d(y, 3)), 1.2, mode='nearest')
    P = np.stack([xs, y, z], -1); sx = np.sign(x); f = np.array([wrap.surf(np.array([np.arctan2(x * k, 0.16)]), np.array([yy]))[0] for yy, k in ((y_front, 1.0), (y_front + 0.05, 1.03))]); b = np.array([wrap.surf(np.array([np.pi - sx * abs(np.arctan2(x * k, 0.16))]), np.array([yy]))[0] for yy, k in ((y_back + 0.05, 1.0), (y_back, 1.0))])
    keep = (z > f[1, 2] + 0.025) & (z < b[0, 2] - 0.025); P = np.concatenate([f, P[keep], b]); g = np.linspace(0, len(P) - 1, 22); P = np.stack([np.interp(g, np.arange(len(P)), nd.gaussian_filter1d(P[:, k], 0.7, mode='nearest')) for k in range(3)], -1); T = norm(np.gradient(P, axis=0)); n = np.cross(T, [1.0, 0, 0]); n = norm(n) * np.where(n[:, 1:2] < 0, -1, 1); c = np.array([0, 1.25, 0.03]); flip = ((P - c) * n).sum(1) < 0; n[flip] *= -1; return P, n
def carrier(d, name, pouches='rifle', extras=True):
    W, tri = torso(d); M = Mesh(); y = d['J'][IX['spine3']][1]; cut = lambda o: np.stack([o[:, 0] * np.where(o[:, 1] > 0.06, 1 - np.clip((o[:, 1] - 0.06) / 0.10, 0, 1) * 0.30, 1), o[:, 1]], -1)
    F = W.frame(0.0, y - 0.015); K = W.frame(np.pi, y - 0.01); slab(M, F, 0.275, 0.325, 0.030, 'front', 0.03, 0.009, shape=cut, puff=0.004); slab(M, K, 0.285, 0.345, 0.030, 'back', 0.03, 0.009, shape=cut, puff=0.003)
    for s in (-1, 1): slab(M, W.frame(s * np.pi / 2, y - 0.105), 0.235, 0.125, 0.011, 'cummer', 0.01, 0.004, sink=0.004)
    for s in (-1, 1): P, n = shoulder_path(tri, s * 0.098, -0.16, 0.17, W, y + 0.10, y + 0.125); ribbon(M, P, n, 0.056, 0.015, 'strap')
    front = lambda u, v, h: F(u, v, h + 0.030)
    if pouches == 'rifle':
        for u in (-0.088, 0.0, 0.088): slab(M, lambda a, b, h, u=u: front(a + u, b - 0.092, h), 0.080, 0.150, 0.030, 'mag', 0.010, 0.006, puff=0.003)
    else:
        slab(M, lambda a, b, h: front(a - 0.075, b - 0.10, h), 0.105, 0.125, 0.036, 'util', 0.016, 0.008, puff=0.006)
        for u in (0.022, 0.066, 0.110): slab(M, lambda a, b, h, u=u: front(a + u, b - 0.095, h), 0.038, 0.115, 0.026, 'pistolmag', 0.007, 0.005)
    if extras:
        slab(M, lambda a, b, h: front(a + 0.045, b + 0.055, h), 0.105, 0.075, 0.016, 'util', 0.012, 0.005); R = rigid(W, -0.98, y - 0.075, 0.020); slab(M, R, 0.060, 0.120, 0.030, 'radio', 0.010, 0.006, bone='spine2', sink=0.030); p = R(np.array([0.018]), np.array([0.058]), np.array([0.020]))[0]
        tube(M, np.stack([p, p + [0.004, 0.05, 0.004], p + [0.012, 0.13, 0.012], p + [0.022, 0.20, 0.022]]), np.array([0.0055, 0.005, 0.004, 0.003]), 'rubber', 'spine2'); slab(M, lambda a, b, h: K(a, b - 0.02, h + 0.030), 0.19, 0.20, 0.026, 'util', 0.03, 0.012, puff=0.008)
    finish(M, d, name, TORSO)
def chest_rig(d, name):
    W, tri = torso(d); M = Mesh(); y = d['J'][IX['spine3']][1]; F = W.frame(0.0, y - 0.075); slab(M, F, 0.35, 0.125, 0.009, 'cummer', 0.02, 0.004)
    for u in (-0.128, -0.043, 0.043, 0.128): slab(M, lambda a, b, h, u=u: F(a + u, b - 0.012, h + 0.009), 0.078, 0.145, 0.028, 'mag', 0.010, 0.006, puff=0.003)
    slab(M, lambda a, b, h: F(a - 0.03, b + 0.082, h + 0.006), 0.12, 0.05, 0.012, 'util', 0.01, 0.005)
    for s in (-1, 1): P, n = shoulder_path(tri, s * 0.098, -0.16, 0.17, W, y - 0.02, y + 0.04); ribbon(M, P, n, 0.042, 0.010, 'strap')
    a = np.linspace(0.95, 2 * np.pi - 0.95, 46); yy = np.full(46, y - 0.085); P = W.point(a, yy, np.full(46, 0.003)); ribbon(M, P, norm(P - np.stack([np.zeros(46), yy, np.full(46, 0.035)], -1)), 0.036, 0.005, 'strap'); K = W.frame(np.pi, y + 0.02); slab(M, K, 0.10, 0.09, 0.008, 'plain', 0.02, 0.003); finish(M, d, name, TORSO)
def belt(d, name, high=0.985, side_holster=True):
    W, tri = torso(d); M = Mesh(); n = 72; a = np.linspace(0, 2 * np.pi, n); yy = high + 0.012 * np.cos(a) * -1; P = W.point(a, yy, np.full(n, 0.004)); o = norm(P - np.stack([np.zeros(n), yy, np.full(n, 0.035)], -1)); ribbon(M, P, o, 0.046, 0.009, 'belt', tile=0.2)
    slab(M, W.frame(0.0, high - 0.010), 0.062, 0.050, 0.016, 'kydex', 0.008, 0.004); at = lambda ang, dy=0.0: W.frame(ang, high + dy)
    if side_holster: H = rigid(W, 1.45, high - 0.065, 0.004); slab(M, lambda u, v, h: H(u, v, h + 0.012), 0.070, 0.185, 0.038, 'kydex', 0.022, 0.012, bone='hips'); slab(M, lambda u, v, h: H(u + 0.006, v + 0.095, h + 0.020), 0.034, 0.075, 0.024, 'rubber', 0.010, 0.006, bone='hips')
    for ang in (-0.95, -1.22): slab(M, rigid(W, ang, high - 0.012, 0.006), 0.036, 0.095, 0.034, 'pistolmag', 0.007, 0.005, bone='hips')
    slab(M, rigid(W, -1.95, high - 0.02, 0.004), 0.115, 0.13, 0.045, 'util', 0.02, 0.012, puff=0.008, bone='hips'); finish(M, d, name, ['hips', 'spine1'])
def head_wrap(d, y0, y1, grow=5, blur=2.2):
    ok = np.isin(d['part'], ['head', 'hat', 'opacity', 'helmet']) ; t = d['t'][ok]; h = d['J'][IX['head']]; return Wrap(d['v'][t].astype(float), 0.0, h[2] - 0.012, y0, y1, 96, 48, grow, blur), d['v'][t].astype(float)
def headset(d, name):
    W, tri = head_wrap(d, 1.58, 1.80); M = Mesh(); v = d['v'][d['part'][0] == ''] if False else tri.reshape(-1, 3); ear = v[(np.abs(v[:, 1] - 1.655) < 0.03)]; x = np.abs(ear[:, 0]).max(); z = ear[np.abs(ear[:, 0]) > x - 0.008, 2].mean() + 0.004; h = 'head'; top = v[np.abs(v[:, 0]) < 0.02][:, 1].max()
    for s in (-1, 1):
        f = lambda u, vv, hh, s=s: np.stack([s * (x - 0.012 + hh), 1.655 + vv, z - s * u * 1.0 * s], -1) if s > 0 else np.stack([-(x - 0.012 + hh), 1.655 + vv, z + u], -1)
        slab(M, f, 0.068, 0.086, 0.022, 'rubber', 0.030, 0.006, sink=0.0, bone=h); slab(M, lambda u, vv, hh, f=f: f(u, vv, hh + 0.022), 0.058, 0.076, 0.016, 'cup', 0.026, 0.008, sink=0.0, bone=h)
    a = np.linspace(-1, 1, 25); r = x + 0.012; hy = top + 0.010 - 1.69; P = np.stack([np.sin(a * np.pi / 2) * r, 1.69 + np.cos(a * np.pi / 2) ** 0.8 * hy, np.full(25, z)], -1); ribbon(M, P, norm(P - [0, 1.66, z]), 0.026, 0.006, 'rubber', h)
    p = np.array([-(x + 0.012), 1.635, z - 0.02]); mouth = np.array([-0.040, 1.603, d['v'][:, 2][(np.abs(d['v'][:, 1] - 1.61) < 0.01) & (np.abs(d['v'][:, 0]) < 0.02)].min() + 0.004]); q = np.linspace(0, 1, 9)[:, None]; c = p * (1 - q) + mouth * q + np.array([-0.022, -0.012, 0]) * np.sin(np.pi * q); tube(M, c, 0.0022, 'rubber', h, 5); tube(M, np.stack([mouth, mouth + [0.010, 0, -0.004], mouth + [0.022, 0.001, -0.007]]), np.array([0.004, 0.0065, 0.004]), 'rubber', h); finish(M, d, name, ['head'])
# ---------------------------------------------------------------- atlas
def atlas(S=2048):
    C = S // N4; y, x = np.mgrid[0:C, 0:C] / C; y = 1 - y; rng = np.random.default_rng(8); H = np.zeros((S, S), np.float32); K = np.full((S, S), 0.62, np.float32); R = np.full((S, S), 0.88, np.float32); T = np.ones((S, S), np.float32)
    ns = lambda s, seed: (lambda a: (a - a.mean()) / a.std())(nd.gaussian_filter(np.random.default_rng(seed).normal(size=(C, C)), s, mode='wrap')); ss = rig.smooth
    def put(name, h, k, r, t=1.0): i = CELLS[name]; a = (slice((i // N4) * C, (i // N4 + 1) * C), slice((i % N4) * C, (i % N4 + 1) * C)); H[a] = h; K[a] = k; R[a] = r; T[a] = t
    def weave(sx, sy, amp=0.10): u, v = x * sx, y * sy; return amp * (np.sin(np.pi * (u % 1)) * ((np.floor(u) + np.floor(v)) % 2) + np.sin(np.pi * (v % 1)) * ((np.floor(u) + np.floor(v) + 1) % 2))
    cloth = lambda seed: weave(150, 150, 0.07) + ns(18, seed) * 0.10; fade = lambda seed: 0.62 + ns(26, seed) * 0.022 + ns(2, seed + 50) * 0.010
    def edge(m): return np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)) - m
    def stitch(d, per=46, along=None): a = x if along is None else along; return np.exp(-(d / 0.0045) ** 2) * (0.5 + 0.5 * np.sign(np.sin(a * per * 2 * np.pi))) * 0.55 - np.exp(-(d / 0.010) ** 2) * 0.35
    border = lambda m, per=46: stitch(np.abs(np.minimum(x, 1 - x) - m), per, y) * (np.minimum(y, 1 - y) > m) + stitch(np.abs(np.minimum(y, 1 - y) - m), per, x) * (np.minimum(x, 1 - x) > m)
    def molle(rows, cols, y0, y1, h, k, seed):
        for i in range(rows):
            c = y0 + (y1 - y0) * (i + 0.5) / rows; hh = (y1 - y0) / rows * 0.33; b = ss(hh + 0.004, hh - 0.004, np.abs(y - c)) * ((x > 0.05) & (x < 0.95)); u = (x - 0.05) / 0.9 * cols; bar = np.exp(-((u - np.round(u)) / 0.045) ** 2); h = h * (1 - b) + b * (h * 0.2 + 1.0 + weave(20, 210, 0.16) - bar * 0.75 + 0.18 * np.sin(np.pi * (u % 1))); k = k * (1 - b * 0.16) - b * bar * 0.05; k = k - 0.10 * np.exp(-((np.abs(y - c) - hh) / 0.008) ** 2) * ((x > 0.05) & (x < 0.95))
        return h, k
    h, k = cloth(1) + border(0.022), fade(1); h, k = molle(5, 7, 0.05, 0.60, h, k, 1); v = ss(0.0, 0.01, np.minimum(np.minimum(x - 0.14, 0.86 - x), np.minimum(y - 0.70, 0.88 - y))); h = h + v * (0.6 + ns(1.0, 4) * 0.22); put('front', h, k - v * 0.10, 0.90 + v * 0.06)
    h, k = cloth(2) + border(0.022), fade(2); h, k = molle(7, 7, 0.06, 0.82, h, k, 2); put('back', h, k, 0.90); h, k = cloth(3) + border(0.03), fade(3); h, k = molle(2, 6, 0.10, 0.90, h, k, 3); put('cummer', h, k, 0.90)
    h, k = cloth(5) + border(0.035, 30), fade(5); f = ss(0.52, 0.535, y); h = h + f * 1.3 + stitch(np.abs(y - 0.565), 30) * (np.abs(x - 0.5) < 0.45); s = ss(0.115, 0.105, np.abs(x - 0.5)); h = h * (1 - s) + s * (h * 0.3 + 1.7 + weave(18, 120, 0.2)); tab = ss(0.0, 0.01, np.minimum(0.10 - np.abs(x - 0.5), np.minimum(y - 0.40, 0.52 - y))); h = h + tab * 0.8; k = k - 0.13 * np.exp(-((y - 0.527) / 0.012) ** 2) - s * 0.05; put('mag', h, k, 0.89)
    h, k = cloth(6) + border(0.045, 34), fade(6); z = np.abs(y - 0.80); h = h + np.exp(-(z / 0.022) ** 2) * (0.9 + 0.5 * np.sign(np.sin(x * 120 * np.pi))) - np.exp(-((z - 0.035) / 0.008) ** 2) * 0.8; k = k - 0.22 * np.exp(-(z / 0.020) ** 2); put('util', h, k, 0.88)
    h, k = cloth(7) + border(0.05, 20), fade(7); f = ss(0.60, 0.615, y); h = h + f * 1.2; bt = np.hypot(x - 0.5, (y - 0.70) * 3.0); h = h + ss(0.13, 0.11, bt) * 1.0 - ss(0.07, 0.05, bt) * 0.6; put('pistolmag', h, k - 0.12 * np.exp(-((y - 0.607) / 0.012) ** 2) - ss(0.13, 0.11, bt) * 0.25, 0.86)
    put('strap', weave(22, 150, 0.30) + stitch(np.abs(np.minimum(x, 1 - x) - 0.10), 40, y) + ns(14, 8) * 0.1, fade(8) - 0.03, 0.92); put('plain', cloth(9) + border(0.06, 26), fade(9), 0.90); put('velcro', ns(1.0, 14) * 0.3, fade(14) - 0.1, 0.96)
    b = weave(20, 60, 0.3) * 0.7 + ss(0.36, 0.34, np.abs(y - 0.5)) * 0.3; put('belt', b + stitch(np.abs(np.abs(y - 0.5) - 0.40), 40), fade(10) - 0.05, 0.86); sc = sum(ss(0.032, 0.028, np.hypot(x - a, y - c)) - 1.4 * ss(0.018, 0.012, np.hypot(x - a, y - c)) for a, c in ((0.2, 0.86), (0.8, 0.86), (0.5, 0.14)))
    put('kydex', ns(1.2, 11) * 0.05 + sc + ss(0.0, 0.02, edge(0.09)) * 0.7, 0.085 + ns(30, 11) * 0.004, 0.52, 0.0); g = ((np.sin(x * 70 * np.pi / 1.4) > 0.1) & (np.sin(y * 70 * np.pi / 1.4) > 0.1) & (np.abs(x - 0.5) < 0.32) & (np.abs(y - 0.30) < 0.16)); sc2 = (np.abs(x - 0.5) < 0.30) & (np.abs(y - 0.66) < 0.10); put('radio', nd.gaussian_filter(g.astype(float), 1) * -1.2 + ns(1.0, 12) * 0.05 + nd.gaussian_filter(sc2.astype(float), 2) * -0.8, np.where(sc2, 0.045, 0.075), np.where(sc2, 0.16, 0.58), 0.0)
    put('rubber', ns(1.0, 13) * 0.07, 0.060, 0.68, 0.0); d = np.hypot(x - 0.5, y - 0.5); put('cup', ns(1.0, 15) * 0.05 + ss(0.40, 0.37, d) * 1.2 - ss(0.24, 0.22, d) * 0.7, 0.16 + 0 * x, 0.55, 1.0)
    sm = np.minimum(x, 1 - x); h = weave(120, 90, 0.05) + ns(20, 16) * 0.12 - np.exp(-(sm / 0.010) ** 2) * 1.1 + stitch(np.abs(sm - 0.035), 36, y); e = np.hypot((x - 0.5) * 1.0, (y - 0.70) * 0.6); h = h + ss(0.034, 0.028, e) * 0.8 - ss(0.016, 0.010, e) * 1.5; h = h + stitch(np.abs(y - 0.06), 60, x); put('cap', h, fade(16) - 0.10 * np.exp(-(sm / 0.012) ** 2) - 0.3 * ss(0.016, 0.010, e), 0.93)
    h = weave(130, 60, 0.05) + ns(20, 17) * 0.08
    for q in np.linspace(0.15, 0.92, 7): h = h + stitch(np.abs(y - q), 70, x) * 0.7
    put('brim', h, fade(17), 0.93)
    gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) * 0.75; gy = (np.roll(H, 1, 0) - np.roll(H, -1, 0)) * 0.75; n = np.stack([-gx, -gy, np.ones_like(H)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); cav = np.clip(1 + (H - nd.gaussian_filter(H, 5)) * 0.16, 0.6, 1.15); k = np.clip(K * cav, 0.02, 1); rgb = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8))
    av.save(rgb(np.stack([k * 1.02, k, k * 0.97], -1)), 'kit_gear_c', True); av.save(rgb(n * 0.5 + 0.5), 'kit_gear_n'); q = np.stack([np.clip(R + ns_full(S) * 0.02, 0, 1), 0 * R, T, 0 * R], -1); q = q[::2, ::2]; av.save(Image.fromarray((q * 255 + 0.5).astype(np.uint8), 'RGBA'), 'kit_gear_m')
def ns_full(S): a = nd.gaussian_filter(np.random.default_rng(3).normal(size=(S, S)), 6, mode='wrap'); return (a - a.mean()) / a.std()
if __name__ == '__main__':
    atlas(); D = {k: av.load(k) for k in av.AV}
    carrier(D['denim'], 'gear_carrier_denim'); carrier(D['jacket'], 'gear_carrier_jacket', 'mixed'); carrier(D['hoodie'], 'gear_carrier_hoodie', 'rifle'); carrier(D['sweat'], 'gear_carrier_sweat', 'mixed')
    chest_rig(D['flannel'], 'gear_rig_flannel'); chest_rig(D['biker'], 'gear_rig_biker'); chest_rig(D['trucker'], 'gear_rig_trucker'); belt(D['vest'], 'gear_belt_vest'); belt(D['denim'], 'gear_belt_denim')
    headset(D['sweat'], 'gear_headset_sweat'); headset(D['trucker'], 'gear_headset_trucker'); headset(D['vest'], 'gear_headset_vest')
