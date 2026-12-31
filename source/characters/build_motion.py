"""Builds every clip the game uses and writes build/clips.bin for game/qa/tools/characters_build.gd.
Gaits are one second long, start at the left foot strike, stay in place and carry their contact and stride data on two helper bones."""
import os, sys, numpy as np
import rig, motion as mo, loco, meshio; np.seterr(all="ignore")
from motion import Rot, Clip, fk, slerp, mean_rot, gaussian_filter1d, unit
from rig import IX, NAMES, PARENT
B = os.path.join(mo.H, '../../downloads/characters/build'); os.makedirs(B, exist_ok=True); N = 32
D = np.load(f'{B}/npz/Male_Adult_07.npz'); J = rig.joints(D['bones'], D['heads']); rr = np.load(f'{B}/rest_male.npz'); HR = {str(n): r for n, r in zip(rr['names'], rr['r'])}
TORSO = ['hips', 'spine1', 'spine2', 'spine3', 'neck', 'head']; LEGS = [f'{b}_{s}' for s in 'lr' for b in ('thigh', 'calf', 'foot', 'toe')]; ARMS = [f'{b}_{s}' for s in 'lr' for b in ('clav', 'arm', 'fore', 'hand')]
ANK = J[IX['foot_l'], 1]; HEEL = np.array([0, 0.012 - ANK, 0.055]); TOE_Y = J[IX['toe_l'], 1]
rb = lambda n: mo.rocketbox(mo.read_npz(f'{B}/mot_rb/{n}.npz'), J, None, HR)
m2 = lambda n: mo.retarget(mo.read_npz(f'{B}/mot_m2m/{n}.npz'), mo.M2M, J)
def yaw_m(a): return Rot.from_euler('y', a).as_matrix()
# ---------------------------------------------------------------- leg solver
def solve_leg(r, P, s, ankle):
    """Moves one ankle to a new position, keeping the knee plane. r: [F,B,3,3] is changed in place."""
    a, b, c = IX[f'thigh_{s}'], IX[f'calf_{s}'], IX[f'foot_{s}']; h, k, f = P[:, a], P[:, b], P[:, c]; l1 = np.linalg.norm(J[b] - J[a]); l2 = np.linalg.norm(J[c] - J[b])
    d = ankle - h; L = np.clip(np.linalg.norm(d, axis=1), 0.25, (l1 + l2) * 0.9985); u = unit(d); pole = k - 0.5 * (h + f); pole = pole + np.einsum('fij,j->fi', r[:, a], [0, 0, -0.04]); pole = unit(pole - (pole * u).sum(1, keepdims=True) * u)
    ca = np.clip((l1 * l1 + L * L - l2 * l2) / (2 * l1 * L), -1, 1); kn = h + u * (l1 * ca)[:, None] + pole * (l1 * np.sqrt(1 - ca * ca))[:, None]; an = h + u * L[:, None]
    r1 = mo.rot_between(k - h, kn - h) @ r[:, a]; r2 = mo.rot_between(f - k, an - kn) @ r[:, b]; r[:, a] = r1; r[:, b] = r2; return an
def lock_feet(r, p, con, v):
    """Removes residual slip: while a foot is in contact its rolling point (heel, then ball) stays on one ground position that moves with -v. Cyclic input."""
    F = len(p); P = fk(r, p, J); t = np.arange(F) / F
    for q, s in enumerate('lr'):
        ank, toe = IX[f'foot_{s}'], IX[f'toe_{s}']; heel = P[:, ank] + np.einsum('fij,j->fi', r[:, ank], HEEL); ball = P[:, toe].copy(); rest = J[toe] - J[ank]; foot_len = np.linalg.norm((rest - HEEL)[[0, 2]])
        fwd = unit((ball - heel) * [1, 0, 1]); c = con[:, q] > 0.5; new = P[:, ank].copy()
        if c.any():
            i0 = next(i for i in range(F) if c[i] and not c[i - 1]) if not c.all() else 0; order = [(i0 + k) % F for k in range(F)]; run = []
            for i in order:
                if not c[i]: break
                run.append(i)
            tt = np.array([(i0 + k) / F for k in range(len(run))]); w0 = lambda X: X[run] + np.outer(tt, v)          # to the ground frame
            H_, B_ = w0(heel), w0(ball); hy, by = heel[run, 1] - 0.012, ball[run, 1] - TOE_Y; wh = mo.gaussian_filter1d((hy < by).astype(float), 1.5, mode='nearest') if len(run) > 4 else (hy < by).astype(float)
            flat = np.exp(-((hy ** 2 + by ** 2) / 0.02 ** 2)) + 1e-3; f = unit((fwd[run] * flat[:, None]).sum(0)); bp = ((B_ + H_ + f * foot_len) / 2 * flat[:, None]).sum(0) / flat.sum(); hp = bp - f * foot_len
            tgt = (H_ - H_ * [0, 1, 0] + 0) * 0 + wh[:, None] * hp + (1 - wh)[:, None] * bp; cur = wh[:, None] * H_ + (1 - wh)[:, None] * B_; e = (tgt - cur); low = np.minimum(hy, by); e[:, 1] = -low; delta = np.zeros((F, 3)); delta[run] = e
            if not c.all():   # swing: hand the correction over smoothly from toe-off to the next strike
                sw = [i for i in order if i not in run]; m = len(sw)
                for k, i in enumerate(sw): x = rig.smooth(0, 1, (k + 1) / (m + 1)); delta[i] = delta[run[-1]] * (1 - x) + delta[run[0]] * x; g = min(heel[i, 1] - 0.012, ball[i, 1] - TOE_Y) + delta[i, 1]; delta[i, 1] += max(0.006 * np.sin(np.pi * (k + 1) / (m + 1)) - g, 0)
            new = new + delta
        solve_leg(r, P, s, new)
    return r
def warp(r, p, v, k, drop=0.0):
    """Lengthens the stride by k along the direction of travel."""
    d = unit(v); P = fk(r, p, J); c = 0.5 * (P[:, IX['thigh_l']] + P[:, IX['thigh_r']]).mean(0); p = p + d * ((p - p.mean(0)) @ d)[:, None] * (k - 1); p[:, 1] -= drop; Q = fk(r, p, J)
    for s in 'lr': a = P[:, IX[f'foot_{s}']]; solve_leg(r, Q, s, a + d * (((a - c) @ d) * (k - 1))[:, None])
    return r, p, v * k
def extract(c, cy, n=N):
    """Averages the given cycles (each a..b from left strike to left strike) into one loop facing -Z."""
    R, Pp, C, T, V = [], [], [], [], []
    P = c.joints(); con = loco.contacts(P, c.fps, 0.35 if cy[0]['T'] > 0.7 else 0.6).astype(float)
    for x in cy:
        a, b = x['a'], x['b']; t = np.linspace(a, b, n + 1); i = np.clip(np.floor(t).astype(int), 0, len(c.r) - 2); f = t - i; M = yaw_m(-x['yaw']); r = slerp(c.r[i], c.r[i + 1], f); p = c.p[i] * (1 - f)[:, None] + c.p[i + 1] * f[:, None]
        r = M @ r; p = (p - c.p[a] * [1, 0, 1]) @ M.T; d = p[-1] - p[0]; d[1] = 0; p = p - np.linspace(0, 1, n + 1)[:, None] * d; p[:, [0, 2]] -= p[:-1, [0, 2]].mean(0)
        R.append(r); Pp.append(p); T.append(x['T']); V.append(d); C.append(con[np.clip(np.round(t).astype(int), 0, len(con) - 1)])
    r = mean_rot(np.array(R)) if len(R) > 1 else R[0]; p = np.mean(Pp, 0); cc = np.mean(C, 0); u = np.linspace(0, 1, n + 1); q = np.swapaxes(r[0], -1, -2) @ r[-1]; lg = Rot.from_matrix(q).as_rotvec()   # close the loop
    r = np.stack([r[k] @ Rot.from_rotvec(-lg * (u[k] - 0.5)).as_matrix() for k in range(n + 1)]); p = p - np.outer(u - 0.5, p[-1] - p[0]); return r[:-1], p[:-1], cc[:-1], float(np.mean(T)), np.mean(V, 0)
def pick(name, want, k=4, maxdev=9):
    """Cycles of a take whose velocity is close to `want` (x right, z back)."""
    c, cy = loco.cycles(name, J); q = [x for x in cy if x['turn'] < 12 and abs(x['dyaw']) < 10]; w = np.array(want, float)
    q.sort(key=lambda x: np.hypot(x['v'][0] - w[0], x['v'][2] - w[1]) * 2 + x['dev'] * 3 + x['turn'] * 0.02 + abs(x['dyaw']) * 0.02); q = q[:k]; return extract(c, q)
def align(v, axis):
    """Yaw that turns the stride exactly onto an axis."""
    a = np.arctan2(v[0], v[2]); b = np.arctan2(axis[0], axis[1]); return (b - a + np.pi) % (2 * np.pi) - np.pi
def gait(src, axis, stretch=1.0, drop=0.0, lean=0.0, turn_feet=1.0):
    r, p, con, T, v = src; y = align(v, axis); M = yaw_m(y); r = M @ r; p = p @ M.T; v = v @ M.T; v = np.array(axis + (0,))[[0, 2, 1]] * np.linalg.norm(v) * 1.0
    if lean: r, p = pitch(r, p, lean)
    if drop or stretch != 1.0: r, p, v = warp(r, p, v, stretch, drop)
    r = lock_feet(r, p, con, v); return dict(r=r, p=p, con=con, stride=v, T=T)
def pitch(r, p, deg):
    """Leans the torso forward, keeps the legs."""
    r = r.copy()
    for b, k in (('spine1', 0.4), ('spine2', 0.75), ('spine3', 1.0), ('neck', 0.7), ('head', 0.35)): r[:, IX[b]] = Rot.from_euler('x', -deg * k, degrees=True).as_matrix() @ r[:, IX[b]]
    return r, p
def rb_gait(name, stretch=1.0, drop=0.0, lean=0.0, thr=None):
    c = rb(name); c.r = c.r[:-1]; p = c.p[:-1]; F = len(p); T = F / c.fps; d = c.p[-1] - c.p[0]; d[1] = 0; q = p - np.outer(np.arange(F) / F, d); q[:, [0, 2]] -= q[:, [0, 2]].mean(0); three = Clip(np.concatenate([c.r] * 3), np.concatenate([p + d * k for k in range(3)]), c.fps, J)
    con = loco.contacts(three.joints(), c.fps, thr or 0.5)[F:2 * F].astype(float); l = next(i for i in range(F) if con[i, 0] and not con[i - 1, 0]); idx = (np.arange(N) / N * F + l) % F; i = np.floor(idx).astype(int); f = idx - i; j = (i + 1) % F
    r = slerp(c.r[i], c.r[j], f); q = q[i] * (1 - f)[:, None] + q[j] * f[:, None]; return gait((r, q, con[np.round(idx).astype(int) % F], T, d), (0, -1), stretch, drop, lean)
# ---------------------------------------------------------------- idles and postures
def loop(c, fade=1.0, fps=15, t0=0.0, t1=None):
    """Cuts [t0, t1], resamples and cross-fades the end into the start."""
    a, b = int(t0 * c.fps), int((t1 or 1e9) * c.fps); r, p = c.r[a:b], c.p[a:b]; F = len(r); m = min(int(fade * c.fps), F // 3); L = F - m; x = rig.smooth(0, 1, np.arange(m) / m); r, p = r.copy(), p.copy()
    r[:m] = slerp(r[L:L + m], r[:m], x); p[:m] = p[L:L + m] * (1 - x)[:, None] + p[:m] * x[:, None]; T = L / c.fps; n = int(round(T * fps)); idx = np.arange(n) / n * L; i = np.floor(idx).astype(int); f = idx - i; j = (i + 1) % L
    return slerp(r[i], r[j], f), p[i] * (1 - f)[:, None] + p[j] * f[:, None], T
def idle(r, p, T, centre=True, face=True):
    y = -np.arctan2(*mean_rot(r[:, 0])[[0, 2], 2]); M = yaw_m(y * (1 if face else 0)); r = M @ r; p = p @ M.T
    if centre: P = fk(r, p, J); o = 0.25 * (P[:, IX['foot_l']] + P[:, IX['foot_r']] + P[:, IX['toe_l']] + P[:, IX['toe_r']]).mean(0); p = p - o * [1, 0, 1]
    P = fk(r, p, J)
    low = min(np.percentile(P[:, IX['toe_l'], 1], 30), np.percentile(P[:, IX['toe_r'], 1], 30)) - TOE_Y; p = p - [0, low, 0]; P = fk(r, p, J); con = np.stack([(np.linalg.norm(np.gradient(P[:, IX[f'foot_{s}']], axis=0) * (len(p) / T), axis=1) < 0.12) & (P[:, IX[f'foot_{s}'], 1] < ANK + 0.05) for s in 'lr'], 1).astype(float)
    return dict(r=r, p=p, con=con, stride=np.zeros(3), T=T)
def hold(clip, frame, sway, T_from=None, drop=0.0, amount=1.0, lean=0.0):
    """A still pose brought to life with the hips and torso sway of a real recording."""
    r0, p0 = clip.r[frame].copy(), clip.p[frame].copy(); r, p, T = sway; F = len(p); R = np.repeat(r0[None], F, 0); dp = (p - p.mean(0)) * amount; m = mean_rot(r)
    for b in TORSO:
        d = r[:, IX[b]] @ m[IX[b]].T; rv = Rot.from_matrix(d).as_rotvec() * amount; R[:, IX[b]] = Rot.from_rotvec(rv).as_matrix() @ r0[IX[b]]
    P0 = fk(r0[None], p0[None], J); q = p0 + dp - [0, drop, 0]
    if lean: R, q = pitch(R, q, lean)
    P = fk(R, q, J)
    for s in 'lr': solve_leg(R, P, s, np.repeat(P0[:, IX[f'foot_{s}']], F, 0))
    return R, q, T
def one_shot(c, fps=24):
    P = c.joints(); o = 0.5 * (P[0, IX['foot_l']] + P[0, IX['foot_r']]); c.p = c.p - o * [1, 0, 1]; return dict(r=c.r, p=c.p, con=np.zeros((len(c.p), 2)), stride=np.zeros(3), T=(len(c.p) - 1) / c.fps, once=True)
def export(name, c, bones, step=1):
    r, p, con = c['r'], c['p'], c['con']; once = c.get('once', False); F = len(r); bones = [b for b in bones]; q = np.zeros((F, len(bones), 4), '<f4')
    for k, b in enumerate(bones):
        i = IX[b]; l = r[:, i] if PARENT[i] < 0 else np.swapaxes(r[:, PARENT[i]], -1, -2) @ r[:, i]; x = Rot.from_matrix(l).as_quat()
        for f in range(1, F):
            if (x[f] * x[f - 1]).sum() < 0: x[f] = -x[f]
        q[:, k] = x
    L = c.get('L', 1.0 if np.linalg.norm(c['stride']) > 0 else c['T']); meta[name] = dict(bones=bones, frames=F, length=float(L), loop=not once, T=float(c['T']), stride=[float(x) for x in c['stride']])
    st = c['stride']; aux = np.zeros((F, 6), '<f4'); aux[:, 0:2] = con; aux[:, 2] = 1.0 / c['T'] if np.linalg.norm(st) > 0 else 0; aux[:, 3] = st[0]; aux[:, 5] = st[2]
    out.append((name, dict(q=q, p=p.astype('<f4'), aux=aux)))
out, meta = [], {}
USED = dict(rocketbox=['m_walk_neutral_01', 'm_run_neutral_01', 'm_idle_neutral_01', 'm_idle_neutral_02', 'm_idle_neutral_06', 'm_idle_breathe_02', 'm_sit_chair_breathe_01', 'm_sit_chair_idle_neutral_01'], mesh2motion=['rifle-idle', 'kneel'], style100=['Neutral', 'BentKnees', 'Crouched'])
def main():
    LO = TORSO + LEGS; F_, B_, R_, L_ = (0, -1), (0, 1), (1, 0), (-1, 0); G = {}
    G['calm_f'] = gait(pick('Neutral_FW', (0, -0.82), 3), F_, 1.1); G['calm_f2'] = rb_gait('m_walk_neutral_01', 1.1); G['calm_b'] = gait(pick('Neutral_BW', (0, 0.6), 4), B_)
    G['calm_r'] = gait(pick('Neutral_SW', (0.48, 0), 4), R_); G['calm_l'] = gait(pick('Neutral_SW', (-0.42, 0), 4), L_)
    G['walk_f'] = gait(pick('BentKnees_FW', (0, -0.7), 4), F_, 1.12, 0.0, 4); G['walk_f2'] = gait(pick('BentKnees_FR', (0, -1.42), 3), F_, 1.15, 0.0, 3); G['walk_b'] = gait(pick('BentKnees_BW', (0, 0.54), 5), B_, 1.15); G['walk_b2'] = gait(pick('BentKnees_BR', (0, 0.93), 3), B_, 1.35)
    G['walk_r'] = gait(pick('BentKnees_SW', (0.39, 0), 3), R_, 1.15); G['walk_l'] = gait(pick('BentKnees_SW', (-0.36, 0), 3), L_, 1.15); G['walk_r2'] = gait(pick('BentKnees_SR', (1.3, 0), 3), R_, 1.15); G['walk_l2'] = gait(pick('BentKnees_SR', (-1.2, 0), 3), L_, 1.15)
    G['run_f'] = rb_gait('m_run_neutral_01', 1.0, 0.02, 5, 0.9);
    G['low_f'] = gait(pick('Crouched_FW', (0, -0.62), 4), F_, 1.1, 0.23, -7); G['low_f2'] = gait(pick('Crouched_FR', (0, -1.32), 2), F_, 1.0, 0.22, -7); G['low_b'] = gait(pick('Crouched_BW', (0, 0.48), 4), B_, 1.1, 0.23, -8)
    G['low_r'] = gait(pick('Crouched_SW', (0.54, 0), 4), R_, 1.1, 0.23, -8); G['low_l'] = gait(pick('Crouched_SW', (-0.52, 0), 4), L_, 1.1, 0.23, -8)
    G['low_r2'] = gait(pick('Crouched_SR', (1.25, 0), 3), R_, 1.1, 0.22, -8); G['low_l2'] = gait(pick('Crouched_SR', (-1.2, 0), 3), L_, 1.1, 0.22, -8); G['low_b2'] = gait(pick('Crouched_BR', (0, 0.95), 3), B_, 1.2, 0.22, -8)
    for n, g in G.items(): export(n, g, LO); check(n, g)
    sway = lambda n, **k: loop(rb(n), **k)
    export('idle_a', idle(*sway('m_idle_neutral_01')), LO); export('idle_b', idle(*sway('m_idle_neutral_02')), LO); export('idle_c', idle(*sway('m_idle_neutral_06', t1=26.0)), LO); export('idle_d', idle(*sway('m_idle_breathe_02')), LO)
    s1 = sway('m_idle_breathe_02'); s2 = sway('m_idle_neutral_01')
    export('ready', idle(*hold(m2('rifle-idle'), 0, s1, amount=0.8, drop=0.01), face=False), LO); export('low', idle(*hold(m2('kneel'), 70, s1, amount=0.6), face=False), LO)
    export('sit', idle(*sway('m_sit_chair_breathe_01'), centre=False), LO); export('sit_b', idle(*sway('m_sit_chair_idle_neutral_01', t1=24.0), centre=False), LO); export('lean', lean_pose(s2), LO)
    for n, k in (('still', idle(*loop(rb('m_idle_neutral_01')))), ('still_ready', idle(*hold(m2('rifle-idle'), 0, s1, amount=0.8, drop=0.01), face=False)), ('still_low', idle(*hold(m2('kneel'), 70, s1, amount=0.6), face=False))):
        still = dict(r=np.repeat(k['r'][:1], 2, 0), p=np.repeat(k['p'][:1], 2, 0), con=np.ones((2, 2)), stride=np.zeros(3), T=1.0) if n != 'still_low' else squat(); export(n, still, LO)
    meshio.save(f'{B}/clips.bin', out, dict(clips=meta, bones=[[n, p, J[i].tolist()] for i, (n, p, _) in enumerate(rig.BONES)])); print('clips', len(out), os.path.getsize(f'{B}/clips.bin') // 1024, 'KiB')
def squat():
    """Centre of the crouched gait space: both feet flat, knees bent, not the kneeling idle."""
    r = np.repeat(np.eye(3)[None], len(NAMES), 0)[None]; p = np.array([[0, 0.60, 0.05]]); r, p = pitch(r, p, 6); P = fk(r, p, J)
    for s, x, z in (('l', -0.13, -0.10), ('r', 0.13, 0.12)): solve_leg(r, P, s, np.array([[x, ANK, z]])); P = fk(r, p, J); r[:, IX[f'foot_{s}']] = np.eye(3); r[:, IX[f'toe_{s}']] = np.eye(3)
    return dict(r=np.repeat(r, 2, 0), p=np.repeat(p, 2, 0), con=np.ones((2, 2)), stride=np.zeros(3), T=1.0)
def lean_pose(sway):
    r0 = np.repeat(np.eye(3)[None], len(NAMES), 0); X = lambda a: Rot.from_euler('x', a, degrees=True).as_matrix(); c = rb('m_idle_neutral_01'); r0 = c.r[0].copy(); y = -np.arctan2(*r0[0][[0, 2], 2]); r0 = yaw_m(y) @ r0
    for b, a in (('hips', 5), ('spine1', 7), ('spine2', 9), ('spine3', 9), ('neck', 2), ('head', -2)): r0[IX[b]] = X(a) @ Rot.from_euler('y', 0).as_matrix()
    p0 = np.array([0.02, 0.845, 0.075]); ps = Clip(r0[None], p0[None], 30, J); P = fk(ps.r, ps.p, J)
    for s, x, z, yw in (('l', -0.10, -0.20, 9), ('r', 0.12, -0.10, -16)):
        f = Rot.from_euler('y', yw, degrees=True).as_matrix(); ps.r[:, IX[f'foot_{s}']] = f; ps.r[:, IX[f'toe_{s}']] = f; k = P[:, IX[f'calf_{s}']]; solve_leg(ps.r, P, s, np.array([[x, ANK, z]])); P = fk(ps.r, ps.p, J)
        for b in ('foot', 'toe'): ps.r[:, IX[f'{b}_{s}']] = f
    R, q, T = hold(ps, 0, sway, amount=0.5); return dict(r=R, p=q, con=np.ones((len(q), 2)), stride=np.zeros(3), T=T)
def check(n, g):
    """Slip of the rolling point during contact, in centimetres per step."""
    P = fk(g['r'], g['p'], J); F = len(P); slip = []
    for q, s in enumerate('lr'):
        a = P[:, IX[f'foot_{s}']]; hl = a + np.einsum('fij,j->fi', g['r'][:, IX[f'foot_{s}']], HEEL); b = P[:, IX[f'toe_{s}']]; d = 0
        for i in range(F):
            j = (i + 1) % F
            if g['con'][i, q] > 0.5 and g['con'][j, q] > 0.5: X = hl if hl[i, 1] - 0.012 < b[i, 1] - TOE_Y else b; d += np.linalg.norm((X[j] - X[i] + g['stride'] / F)[[0, 2]])
        slip.append(d * 100)
    print(f"{n:9s} T {g['T']:.2f}s stride {np.linalg.norm(g['stride']):.2f} m speed {np.linalg.norm(g['stride']) / g['T']:.2f} m/s duty {g['con'].mean(0).round(2)} slip cm {np.round(slip, 1)} hips {P[:, 0, 1].mean():.2f} low {min(P[:, IX['toe_l'], 1].min(), P[:, IX['toe_r'], 1].min()) - TOE_Y:.3f}", flush=True)
if __name__ == '__main__': main()
