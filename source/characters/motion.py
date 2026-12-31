"""Motion sources -> model-space rotations of our skeleton (rig.py). Everything is numpy; rotations are [F, bone, 3, 3] deltas from the A-pose."""
import os, re, numpy as np
from scipy.spatial.transform import Rotation as Rot
from scipy.ndimage import gaussian_filter1d
import rig
from rig import IX, NAMES, PARENT
H = os.path.dirname(os.path.abspath(__file__)); RAW = os.path.normpath(os.path.join(H, '../../downloads/characters/motion'))
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)
Y180 = np.diag([-1.0, 1.0, -1.0])
class Clip:
    """r: [F,B,3,3] model rotations, p: [F,3] hips position, fps"""
    def __init__(s, r, p, fps, J): s.r, s.p, s.fps, s.J = r, p, fps, J
    def joints(s): return fk(s.r, s.p, s.J)
    def slice(s, a, b): return Clip(s.r[a:b].copy(), s.p[a:b].copy(), s.fps, s.J)
def fk(r, p, J):
    out = np.zeros(r.shape[:2] + (3,)); out[:, 0] = p
    for i in range(1, len(NAMES)): q = PARENT[i]; out[:, i] = out[:, q] + np.einsum('fij,j->fi', r[:, q], J[i] - J[q])
    return out
def rot_between(a, b):
    """Smallest rotation taking direction a to b (broadcast)."""
    a, b = np.broadcast_arrays(unit(a), unit(b)); c = np.cross(a, b); d = (a * b).sum(-1); s = np.linalg.norm(c, axis=-1); ang = np.arctan2(s, d); ax = np.where(s[..., None] > 1e-9, c / np.maximum(s, 1e-12)[..., None], [1.0, 0, 0])
    return Rot.from_rotvec((ax * ang[..., None]).reshape(-1, 3)).as_matrix().reshape(a.shape + (3,))
def frame(d, s):
    x = unit(d); z = unit(np.cross(x, s)); return np.stack([x, np.cross(z, x), z], -1)
def mean_rot(R, w=None):
    """Weighted chordal mean over the first axis."""
    M = np.tensordot(np.ones(len(R)) / len(R) if w is None else np.asarray(w) / np.sum(w), R, 1); u, _, v = np.linalg.svd(M); d = np.sign(np.linalg.det(u @ v)); u = u.copy(); u[..., :, 2] *= d[..., None]; return u @ v
def slerp(a, b, t):
    d = Rot.from_matrix((np.swapaxes(a, -1, -2) @ b).reshape(-1, 3, 3)).as_rotvec().reshape(a.shape[:-1]); t = np.broadcast_to(np.asarray(t, float).reshape(np.shape(t) + (1,) * (d.ndim - np.ndim(t))), d.shape); return a @ Rot.from_rotvec((d * t).reshape(-1, 3)).as_matrix().reshape(a.shape)
# ---------------------------------------------------------------- sources
def read_bvh(path, f0=0, f1=None):
    t = open(path).read(); h, m = t.split('MOTION'); names, par, off, st = [], [], [], []
    for l in h.splitlines():
        q = l.split()
        if not q: continue
        if q[0] in ('ROOT', 'JOINT'): names.append(q[1]); par.append(st[-1] if st else -1); st.append(len(names) - 1)
        elif q[0] == 'End': names.append(names[-1] + '_end'); par.append(st[-1]); st.append(len(names) - 1)
        elif q[0] == '}': st.pop()
        elif q[0] == 'OFFSET': off.append([float(x) for x in q[1:]])
    fps = 1 / float(re.search(r'Frame Time:\s*([\d.]+)', m).group(1)); lines = m.strip().splitlines()[2:]; lines = lines[f0:f1]; D = np.array([np.fromstring(l, sep=' ') for l in lines]); off = np.array(off)
    F = len(D); G = np.zeros((F, len(names), 3, 3)); P = np.zeros((F, len(names), 3)); c = 3
    for i, n in enumerate(names):
        if n.endswith('_end'): G[:, i] = G[:, par[i]]; P[:, i] = P[:, par[i]] + np.einsum('fij,j->fi', G[:, par[i]], off[i]); continue
        R = Rot.from_euler('YXZ', D[:, c:c + 3], degrees=True).as_matrix(); c += 3
        if par[i] < 0: G[:, i] = R; P[:, i] = D[:, :3]
        else: G[:, i] = G[:, par[i]] @ R; P[:, i] = P[:, par[i]] + np.einsum('fij,j->fi', G[:, par[i]], off[i])
    rest = np.zeros((len(names), 3))
    for i in range(len(names)): rest[i] = off[i] + (rest[par[i]] if par[i] >= 0 else 0)
    k = 0.01; return dict(names=names, r=Y180 @ G @ Y180, p=(P * k) @ Y180, rest=(rest * k) @ Y180, fps=fps)
def read_npz(path): d = np.load(path); return dict(names=[str(x) for x in d['names']], r=np.einsum('fbij,bkj->fbik', d['r'].astype(np.float64), d['rest_r']), rr=d['r'].astype(np.float64), p=d['p'].astype(np.float64), rest=d['rest_p'], fps=float(d['fps']))
B100 = {'hips': 'Hips', 'spine1': 'Chest', 'spine2': 'Chest3', 'spine3': 'Chest4', 'neck': 'Neck', 'head': 'Head'}
M2M = {'hips': 'pelvis', 'spine1': 'spine_01', 'spine2': 'spine_02', 'spine3': 'spine_03', 'neck': 'neck_01', 'head': 'head'}
for s, S in (('l', 'Left'), ('r', 'Right')):
    B100.update({f'clav_{s}': S + 'Collar', f'arm_{s}': S + 'Shoulder', f'fore_{s}': S + 'Elbow', f'hand_{s}': S + 'Wrist', f'thigh_{s}': S + 'Hip', f'calf_{s}': S + 'Knee', f'foot_{s}': S + 'Ankle', f'toe_{s}': S + 'Toe'})
    M2M.update({f'clav_{s}': f'clavicle_{s}', f'arm_{s}': f'upperarm_{s}', f'fore_{s}': f'lowerarm_{s}', f'hand_{s}': f'hand_{s}', f'thigh_{s}': f'thigh_{s}', f'calf_{s}': f'calf_{s}', f'foot_{s}': f'foot_{s}', f'toe_{s}': f'ball_{s}'})
    for f in rig.FINGERS:
        for k in range(3): M2M[f'{f}{k + 1}_{s}'] = f'{f}_0{k + 1}_{s}'
CHAIN = {}
for s in 'lr': CHAIN.update({f'arm_{s}': f'fore_{s}', f'fore_{s}': f'hand_{s}', f'thigh_{s}': f'calf_{s}', f'calf_{s}': f'foot_{s}'})
for s in 'lr':
    for f in rig.FINGERS: CHAIN[f'{f}1_{s}'] = f'{f}2_{s}'; CHAIN[f'{f}2_{s}'] = f'{f}3_{s}'
def retarget(src, MAP, J, scale=None):
    """Rotation deltas from the source rest pose, re-expressed from our A-pose. Hips travel is scaled by leg length."""
    ix = {n: i for i, n in enumerate(src['names'])}; rest = {b: src['rest'][ix[n]] for b, n in MAP.items() if n in ix}; F = len(src['r']); R = np.zeros((F, len(NAMES), 3, 3)); al = {}
    for b in rest:
        s = b[-1]
        if b in CHAIN and CHAIN[b] in rest:
            ds = rest[CHAIN[b]] - rest[b]; dt = J[IX[CHAIN[b]]] - J[IX[b]]
            if b[:-1] in ('thumb1_', 'thumb2_') or b[0] in 'atcf' and not b[:3] in ('ind', 'mid', 'rin', 'pin'): al[b] = rot_between(dt, ds)
            else: al[b] = frame(ds, rest[f'pinky1_{s}'] - rest[f'index1_{s}']) @ frame(dt, J[IX[f'pinky1_{s}']] - J[IX[f'index1_{s}']]).T
        elif b.startswith('hand') and f'middle1_{s}' in rest: al[b] = frame(rest[f'middle1_{s}'] - rest[b], rest[f'pinky1_{s}'] - rest[f'index1_{s}']) @ frame(J[IX[f'middle1_{s}']] - J[IX[b]], J[IX[f'pinky1_{s}']] - J[IX[f'index1_{s}']]).T
        elif b.startswith('hand'): al[b] = al[f'fore_{s}']
        elif b[:-3] in rig.FINGERS and b[-3] == '3': al[b] = al[b.replace('3_', '2_')]
        else: al[b] = np.eye(3)
    for i, b in enumerate(NAMES):
        if b in rest: R[:, i] = src['r'][:, ix[MAP[b]]] @ al[b]
        else: R[:, i] = R[:, PARENT[i]]
    leg = lambda q, a: sum(np.linalg.norm(q(f'{a[k]}_l') - q(f'{a[k + 1]}_l')) for k in range(2)); a = ('thigh', 'calf', 'foot')
    k = scale or leg(lambda n: J[IX[n]], a) / leg(lambda n: rest[n], a)
    foot = 0.5 * (rest['foot_l'] + rest['foot_r'])[1] * 0; p = src['p'][:, ix[MAP['hips']]]; hip0 = J[0] - k * rest['hips']
    c = Clip(R, k * p + np.array([0, hip0[1], 0]), src['fps'], J); c.k = k; return c
def rocketbox(src, J, bones, heads_rest_r):
    """Same rig as the avatars: bone frames map directly. heads_rest_r = avatar rest rotations by Rocketbox name."""
    ix = {n.replace('Bip01 ', ''): i for i, n in enumerate(src['names'])}; F = len(src['rr']); R = np.zeros((F, len(NAMES), 3, 3))
    for i, (n, p, b) in enumerate(rig.BONES):
        if n[:4] in ('twis', 'delt', 'lid_'): R[:, i] = R[:, PARENT[i]]; continue
        R[:, i] = np.einsum('fij,kj->fik', src['rr'][:, ix[b]], heads_rest_r[b])
    c = Clip(R, src['p'][:, ix['Pelvis']], src['fps'], J); c.k = 1.0; return c
