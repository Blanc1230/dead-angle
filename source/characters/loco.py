"""Finds clean gait cycles in the 100STYLE takes, averages the most consistent ones and returns loops in place."""
import os, csv, numpy as np
import rig, motion as mo
from motion import Rot, gaussian_filter1d
from rig import IX, NAMES
CUTS = None
def cuts(style, k):
    global CUTS
    if CUTS is None:
        import json; CUTS = json.load(open(os.path.join(mo.H, 'style100_cuts.json')))
    return CUTS[f'{style}_{k}']
_cache = {}
def load(name, J):
    if name in _cache: return _cache[name]
    a, b = cuts(*name.split('_')); c = mo.retarget(mo.read_bvh(f'{mo.RAW}/style100/{name}.bvh', a, b), mo.B100, J)
    P = c.joints(); low = np.minimum(P[:, [IX['foot_l'], IX['foot_r']], 1].min(1) - J[IX['foot_l'], 1], P[:, [IX['toe_l'], IX['toe_r']], 1].min(1) - J[IX['toe_l'], 1]); c.p[:, 1] -= np.percentile(low, 20)
    _cache[name] = c; return c
def contacts(P, fps, thr):
    out = []
    for s in 'lr':
        sp = [np.linalg.norm(np.gradient(gaussian_filter1d(P[:, IX[f'{b}_{s}']], 1.5, axis=0), axis=0) * fps, axis=1) for b in ('foot', 'toe')]; h = P[:, IX[f'toe_{s}'], 1]
        c = (np.minimum(*sp) < thr) & (h < 0.05)
        for i in range(1, len(c) - 1):   # close one-frame gaps
            if c[i - 1] and c[i + 1]: c[i] = True
        out.append(c)
    return np.stack(out, 1)
def heading(c):
    f = c.r[:, 0, :, 2] * [1, 0, 1] + c.r[:, IX['spine3'], :, 2] * [1, 0, 1]; f = mo.unit(gaussian_filter1d(f, 12, axis=0)); return np.unwrap(np.arctan2(f[:, 0], f[:, 2]))   # yaw; 0 = facing -Z
def cycles(name, J, thr=0.35):
    c = load(name, J); P = c.joints(); con = contacts(P, c.fps, thr); yaw = heading(c); l = np.flatnonzero(con[1:, 0] & ~con[:-1, 0]) + 1; l = [x for i, x in enumerate(l) if i == 0 or x - l[i - 1] > 0.35 * c.fps]; out = []
    for a, b in zip(l[:-1], l[1:]):
        T = (b - a) / c.fps
        if not 0.4 < T < 2.6: continue
        m = yaw[a:b].mean(); d = c.p[b] - c.p[a]; R = Rot.from_euler('y', -m).as_matrix(); v = R @ d / T; seg = c.p[a:b + 1] - c.p[a]; line = np.linspace(0, 1, b - a + 1)[:, None] * d; dev = np.linalg.norm((seg - line)[:, [0, 2]], axis=1).max()
        out.append(dict(a=a, b=b, T=T, v=v, stride=np.hypot(d[0], d[2]), turn=np.degrees(np.abs(yaw[a:b] - m).max()), dyaw=np.degrees(yaw[b] - yaw[a]), dev=dev, yaw=m, duty=con[a:b].mean(0)))
    return c, out
