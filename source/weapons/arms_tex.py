"""Composes the glove and sleeve textures from the bakes of arms.py.  tools/venv/bin/python source/weapons/arms_tex.py <rawdir> <outdir>
All cloth structure (weave, seams, stitches, creases) is computed from rest-pose coordinates in millimetres."""
import sys, os, math, time, json, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from compose import Noise, S, srgb, lin, nd, Image
AM = ["fabric", "tpr", "cuff", "strap", "sleeve", "scuff", "tab"]
G = lambda x, w: np.exp(-(x / w) ** 2)
def unit(v): return v / np.linalg.norm(v)
class Finger:
    def __init__(s, J, axes): s.J, s.L = J, np.linalg.norm(np.diff(J, axis=1), axis=2); s.d = np.diff(J, axis=1) / s.L[..., None]; s.up = np.array([[unit(np.cross(axes[i, k], s.d[i, k])) for k in range(3)] for i in range(5)]); s.up = -s.up if s.up[1, 0][1] < 0 else s.up
    def __call__(s, p, i):
        """t (mm), phi (rad), radius of points on finger i."""
        n = len(p); best = np.full(n, 1e9, np.float32); T = np.zeros(n, np.float32); R = np.zeros((n, 3), np.float32)
        for k in range(3): a = (p - s.J[i, k]) @ s.d[i, k]; a2 = np.clip(a, -60 if k == 0 else 0, s.L[i, k] + (40 if k == 2 else 0)); v = p - s.J[i, k] - a2[:, None] * s.d[i, k]; e = np.linalg.norm(v, axis=1) + np.abs(a - a2) * .001; m = e < best; best[m] = e[m]; T[m] = (s.L[i, :k].sum() + a2)[m]; R[m] = v[m]
        kn = np.concatenate([[-30], np.cumsum(s.L[i]) - s.L[i] / 2, [s.L[i].sum() + 20]]); fr = np.vstack([s.up[i, :1], s.up[i], s.up[i, -1:]]); dr = np.vstack([s.d[i, :1], s.d[i], s.d[i, -1:]]); U = np.stack([np.interp(T, kn, fr[:, z]) for z in range(3)], 1); D = np.stack([np.interp(T, kn, dr[:, z]) for z in range(3)], 1); D /= np.linalg.norm(D, axis=1, keepdims=True); U -= D * np.sum(U * D, 1, keepdims=True); U /= np.linalg.norm(U, axis=1, keepdims=True); W = np.cross(D, U); a, b = np.sum(R * U, 1), np.sum(R * W, 1); return T, np.arctan2(b, a), np.hypot(a, b)
def twill(u, v, pitch):
    """Woven surface: thread relief 0..1 and a warp/weft mask."""
    a, b = u / pitch, v / pitch; i, j = np.floor(a), np.floor(b); over = ((i + j) % 4) < 2; ca, cb = np.cos((a % 1 - .5) * math.pi), np.cos((b % 1 - .5) * math.pi); return np.where(over, ca ** .8 * (.72 + .28 * cb), cb ** .8 * (.72 + .28 * ca)), over
def knit(u, v, p):
    """Fine rib knit of stretch panels."""
    a = u / p; b = v / p * 1.25 + .5 * np.abs((a % 1) - .5) * 2; return (np.cos((a % 1 - .5) * math.pi) ** .7) * (.65 + .35 * np.cos((b % 1 - .5) * 2 * math.pi) * .5 + .175)
def stitches(s, d, off, pitch=2.7, ln=.62, w=.30):
    """Thread segments along s at distance off from a seam."""
    q = (s / pitch) % 1; return G(d - off, w) * S(0, .10, q) * (1 - S(ln, ln + .10, q)), q
def run(raw, out):
    t0 = time.time(); m = np.load(f"{raw}/arms_maps.npz"); mat = m["mat"]; ok = mat > 0; R = mat.shape[0]; P = m["pos"][ok].astype(np.float32); M = mat[ok] - 1; F = m["fid"][ok].astype(int) - 1; I = m["isl"][ok]; mk = m["masks"][ok].astype(np.float32) / 255; n = len(P); nz = Noise(); fg = Finger(m["J"], m["axes"]); alb = np.zeros((n, 3), np.float32); ro = np.zeros(n, np.float32); h = np.zeros(n, np.float32); ao = mk[:, 0] ** .8
    is_ = lambda k: M == AM.index(k); C = dict(knit=lin("55574D"), leather=lin("35312C"), patch=lin("2C2926"), tpr=lin("272726"), cuff=lin("2D2E2C"), strap=lin("33342F"), sleeve=lin("474A3E"), thread=lin("8A8570"))
    big, mid, fine = nz(P, 42, 0), nz(P, 9, 1), nz(P, 1.6, 2)
    # ---- glove body: s along the seam, d signed distance from it (positive on the palm side), (u, v) thread directions
    g = np.nonzero(is_("fabric"))[0]; p = P[g]; f = F[g]; d = np.zeros(len(g), np.float32); s = np.zeros(len(g), np.float32); u = np.zeros(len(g), np.float32); v = np.zeros(len(g), np.float32); cr = np.zeros(len(g), np.float32); pal = np.zeros(len(g), np.float32); wr = np.zeros(len(g), np.float32); tip = np.zeros(len(g), np.float32); crg = np.zeros(len(g), np.float32); rng = np.random.default_rng(12)
    nx = nz(p, 5, 0); ny = nz(p, 14, 1)
    TW = m["tw"].astype(np.float32); PP = m["pos"]; gr = np.zeros_like(TW)      # the thumb is a separate cut: its seam follows the half-way line of the thumb weight
    for ax in (0, 1): a, b = np.roll(TW, -2, ax), np.roll(TW, 2, ax); dp = np.linalg.norm(np.roll(PP, -2, ax) - np.roll(PP, 2, ax), axis=2); gr += np.where((dp > .05) & (dp < 2) & np.roll(ok, -2, ax) & np.roll(ok, 2, ax), ((a - b) / np.maximum(dp, .05)) ** 2, 0)
    gr = np.sqrt(nd.gaussian_filter(gr, 6)); tw = TW[ok][g]; ts = (tw - .5) / np.maximum(gr[ok][g], .012); f = np.where(f == 0, 5, f); f = np.where((tw > .5) & (f == 5), 0, f); ang = np.arctan2(p[:, 1] + 14, p[:, 0] - 30) * 24
    for i in range(5):
        q = np.nonzero(f == i)[0]; T, ph, r = fg(p[q], i); L = np.cumsum(fg.L[i]); a = np.abs(ph); d[q] = r * (a - math.radians(84)); s[q] = T + (37 * i if True else 0); u[q] = ph * 10.5; v[q] = T; pa = S(-1.0, 1.0, d[q]); tip[q] = S(L[2] - 15, L[2] - 8, T)
        w = T + .9 * nx[q] + 1.2 * np.cos(ph * 2 + i)
        for j in (0, 1):           # folds pressed into the leather inside each joint, stretch lines on the back
            for o, k, wd in ((-3.4, .55, .55), (-1.2, .8, .7), (1.3, .9, .75), (3.6, .6, .55), (5.6, .35, .5)): c = G(w - L[j] - o - .5 * np.sin(ph * 3 + o), wd) * k; cr[q] += c * pa; crg[q] += .5 * c * (1 - pa) * S(.25, 1.0, a)
        for _ in range(7): c0, am, wd, tw = rng.uniform(6, L[2] - 4), rng.uniform(.12, .32), rng.uniform(.4, .8), rng.uniform(-3, 3); wr[q] += am * G(T - c0 + tw * np.sin(ph + c0) + 1.2 * nx[q], wd) * S(.2, .9, a) * (1 - S(2.4, 3.1, a))
    q = np.nonzero(f == 5)[0]; x, y, z = p[q].T; ym = np.interp(z, [-110, -80, -50, -20, 0, 50], [0, -1.5, -4, -7, -8, -9]); d[q] = ym - y; s[q] = z; u[q] = x; v[q] = z
    # near the thumb seam both descriptions of the side seam are blended, so the lines meet
    q = np.nonzero((np.abs(ts) < 14) & ((f == 5) | (f == 0)))[0]; T, ph, r = fg(p[q], 0); da = r * (np.abs(ph) - math.radians(84)); db = np.interp(p[q, 2], [-110, -80, -50, -20, 0, 50], [0, -1.5, -4, -7, -8, -9]) - p[q, 1]; k = S(-14, 14, ts[q]); d[q] = da * k + db * (1 - k)
    q = np.nonzero(f == 5)[0]; x, y, z = p[q].T
    # palm: three flexion lines, a separate reinforced panel under the thumb and web
    lines = [(0, -88, 46, -66, 7), (-42, -78, 20, -62, -6), (12, -78, 24, -18, -9)]; pp = np.stack([x, z], 1)
    for a0, a1, b0, b1, bow in lines: A, B = np.array([a0, a1]), np.array([b0, b1]); D = B - A; tt = np.clip((pp - A) @ D / (D @ D), 0, 1); N = np.array([-D[1], D[0]]) / np.linalg.norm(D); dist = (pp - A - tt[:, None] * D) @ N - bow * np.sin(tt * math.pi) + .8 * nx[q]; cr[q] += .9 * G(dist, .8) * S(0, .1, tt) * (1 - S(.9, 1, tt)) * S(2, 6, d[q])
    pa = S(-.25, .25, d); leather = pa > .5; fold = nz(p, 7, 2, (.35, 1, 1.4)); gather = S(-1.0, 1.6, ny)
    hk = .055 * knit(u, v, .82); grain = nz(p, .9, 0) * .5 + nz(p, .45, 1) * .35; hl = .016 * grain + .02 * np.minimum(nz(p, 2.2, 2), .8); hh = np.where(leather, hl, hk); hh -= .26 * np.clip(cr, 0, 1.3) + .16 * np.clip(crg, 0, 1); hh -= .16 * wr; hh += np.where(leather, .05, .04) * fold * gather
    seam = G(d, .42); st, sq = stitches(s, d, 1.7); hh += .20 * G(d - .85, .65) + .16 * G(d + .85, .6) - .34 * seam; st2, _ = stitches(s, d, -1.7); st3, sq3 = stitches(ang, ts, -1.9); topst = np.maximum(st, st3 * (np.abs(d) > 2.5)); near = np.exp(-(ts / .42) ** 2); hh += (.16 * G(ts + .85, .65) + .14 * G(ts - .85, .6) - .32 * near) * S(.6, 2.0, np.abs(d)); sq = np.where(st3 > st, sq3, sq); hh += .13 * topst - .07 * G(d - 1.7, .55) * (1 - topst)
    c = np.where(leather[:, None], C["leather"], C["knit"]); c = c * (1 + np.where(leather, .10, .07) * mid[g] + np.where(leather, .05, .0) * grain + .05 * big[g])[:, None]
    kt = knit(u, v, .82); c = np.where(leather[:, None], c, c * (.70 + .42 * kt)[:, None]); rub = S(.3, 1.2, mk[g, 1] * 0 + tip * 1.1 + .25 * mid[g]) * leather; c = c * (1 - .18 * rub)[:, None]; c += (C["leather"] * 1.5 - c) * (np.clip(-cr, 0, 1) * 0)[:, None]
    dk = np.clip(.55 * np.maximum(seam, near) + .32 * np.clip(cr, 0, 1) + .20 * np.clip(wr, 0, 1) + .22 * np.clip(crg, 0, 1), 0, .75); c = c * (1 - dk)[:, None]; hi = np.clip(G(np.abs(cr - .45), .18) * .10, 0, 1) * leather; c = c * (1 + hi)[:, None]; tc = C["thread"] * (.75 + .25 * np.cos(sq * 40))[:, None]; c = c + (tc - c) * np.clip(topst * 1.1, 0, 1)[:, None]
    alb[g] = c; ro[g] = np.where(leather, .74 - .10 * rub + .04 * mid[g] + .06 * np.clip(cr, 0, 1), .92); h[g] = hh; ao[g] *= 1 - .45 * np.clip(seam * .8 + cr * .35, 0, 1)
    # ---- moulded rubber
    q = is_("tpr"); al = C["tpr"] * (1 + .05 * mid[q])[:, None]; ed = S(.25, .75, 1 - mk[q, 1] + .10 * mid[q]); al = al * (1 + .55 * ed)[:, None]; alb[q] = al; ro[q] = .60 - .10 * ed + .04 * mid[q]; h[q] = .010 * nz(P[q], .5, 1)
    # ---- cuff knit, webbing strap, hook tab
    q = np.nonzero(is_("cuff"))[0]; x, y, z = P[q].T; an = np.arctan2(x, y + 8) * 29; k = knit(an, z, 1.15); h[q] = .16 * k; alb[q] = C["cuff"] * (.62 + .5 * k)[:, None]; ro[q] = .93
    q = np.nonzero(is_("strap"))[0]; x, y, z = P[q].T; an = np.arctan2(x, y + 8) * 31; tw, ov = twill(an, z, 1.05); e = np.minimum(np.abs(z - 4), np.abs(z - 27)); st, sq = stitches(an, e, 2.6, 2.6); h[q] = .11 * tw + .10 * st; alb[q] = C["strap"] * ((.60 + .5 * tw) * (1 + .10 * ov))[:, None]; alb[q] += (C["thread"] * .8 - alb[q]) * np.clip(st, 0, 1)[:, None]; ro[q] = .80
    q = np.nonzero(is_("tab"))[0]; x, y, z = P[q].T; an = np.arctan2(x, y + 7) * 34; e = np.minimum(np.minimum(np.abs(z - 6.5), np.abs(z - 25)), np.minimum(np.abs(an - np.radians(-38) * 34), np.abs(an - np.radians(54) * 34))); st, sq = stitches(an + z, e, 2.4, 2.6); tw, ov = twill(an, z, .8); h[q] = .05 * tw + .12 * st - .12 * G(e - 2.4, .5) * (1 - st); alb[q] = C["tpr"] * (1.25 * (.75 + .3 * tw))[:, None]; alb[q] += (C["thread"] - alb[q]) * np.clip(st, 0, 1)[:, None]; ro[q] = .74
    # ---- sleeve: ripstop twill, flat felled seam, hem, elbow panel, hook tab at the cuff
    for name in ("sleeve", "scuff"):
        q = np.nonzero(is_(name))[0]; a, t, gi = P[q].T; w = (a / 1000 - .5) * gi; tw, ov = twill(w, t, .62); rx, ry = np.abs((w / 7.4 + .5) % 1 - .5) * 7.4, np.abs((t / 7.4 + .5) % 1 - .5) * 7.4; rip = np.maximum(G(rx, .34), G(ry, .34)); sm = np.stack([w, t, gi * 0], 1); m2, b2 = nz(sm, 11, 1), nz(sm, 60, 0); hh = .040 * tw + .050 * rip
        sd = np.minimum(np.abs(w), 1e9); hh += .30 * (S(-4.6, -4.0, w) - S(4.0, 4.6, w)) - .22 * G(w - 4.4, .35) - .22 * G(w + 4.4, .35); s1, _ = stitches(t, np.abs(w), 3.0, 2.9); hh += .10 * s1 - .08 * G(np.abs(w) - 3.0, .5) * (1 - s1)
        E = m["pos"][ok][is_("sleeve")][:, 1].max(); hem = E - t; s2, _ = stitches(w, hem, 27.0, 2.9); s3, _ = stitches(w, hem, 24.6, 2.9); hs = np.maximum(s2, s3); hh += .28 * (1 - S(28.6, 29.2, hem)) - .22 * G(hem - 29.0, .4) + .10 * hs
        ang = a / 1000; ew = np.abs(((ang - .5) + .5) % 1 - .5) * gi; ex, et = ew - 46, np.abs(t - 296) - 88; ed = np.maximum(ex, et) + 0; pan = 1 - S(-.3, .3, ed); s4, _ = stitches(np.where(ex > et, t, w), -ed, 2.2, 2.9); hh += .24 * pan - .20 * G(ed, .4) + .10 * s4 * 1
        small = nz(sm, 6.5, 2, (.55, 1.5, 1)); hh += .10 * small * S(-.6, 1.2, b2) + .035 * m2; c = C["sleeve"] * ((.66 + .42 * tw) * (1 + .06 * m2 + .07 * b2) * (1 + .12 * rip) * (1 + .03 * ov))[:, None]; sc = np.clip(np.maximum.reduce([s1, hs, s4]), 0, 1); dk = np.clip(.45 * (G(w - 4.4, .4) + G(w + 4.4, .4) + G(hem - 29, .45) + G(ed, .45)), 0, .6); c = c * (1 - dk)[:, None]; c += (C["thread"] * .62 - c) * (sc * .9)[:, None]; fade = S(.35, .9, 1 - mk[q, 1] + .06 * m2) * .5; c = c * (1 + .28 * fade)[:, None]; alb[q] = c; ro[q] = .88 - .05 * fade; h[q] = hh; ao[q] *= 1 - .5 * dk
    dust = S(.2, 1.8, big + .5 * mid) * .05; alb = alb * (1 - dust)[:, None] + lin("8A8270") * dust[:, None] * .6; alb *= (.78 + .22 * ao)[:, None]
    # ---- height to tangent normal; texel size measured from the coordinate map because islands are not perfectly even
    H = np.zeros((R, R), np.float32); H[ok] = h; Q = np.zeros((R, R, 3), np.float32); w = P.copy(); sl = is_("sleeve") | is_("scuff"); w[sl, 0] = (P[sl, 0] / 1000 - .5) * P[sl, 2]; w[sl, 2] = 0; Q[ok] = w; IS = np.zeros((R, R), np.int16); IS[ok] = I + 1; g2 = []
    for ax in (1, 0):
        acc = np.zeros((R, R), np.float32); cnt = np.zeros((R, R), np.float32)
        for sh in (-1, 1): same = (np.roll(IS, sh, ax) == IS) & ok; dp = np.linalg.norm(np.roll(Q, sh, ax) - Q, axis=2); same &= (dp > 1e-4) & (dp < 1.2); dh = (np.roll(H, sh, ax) - H) * (-sh); acc[same] += dh[same] / np.maximum(dp[same], .03); cnt[same] += 1
        g2.append((acc / np.maximum(cnt, 1))[ok])
    nx, ny = -np.clip(g2[0], -2.2, 2.2), -np.clip(g2[1], -2.2, 2.2); l = np.sqrt(nx * nx + ny * ny + 1); NT = np.stack([nx / l, ny / l, 1 / l], 1) * .5 + .5; idx = nd.distance_transform_edt(~ok, return_distances=False, return_indices=True); os.makedirs(out, exist_ok=True)
    def save(name, a): im = np.zeros((R, R, 3), np.uint8); im[ok] = np.clip(np.rint(a * 255), 0, 255).astype(np.uint8); Image.fromarray(im[idx[0], idx[1]][::-1]).save(f"{out}/arms_{name}.png", compress_level=6)
    save("albedo", srgb(np.clip(alb, 0, 1))); save("orm", np.stack([np.clip(ao, 0, 1), np.clip(ro, .05, 1), np.zeros(n)], 1)); save("normal", NT); print(f"ARMS TEX {R}px fill {ok.mean():.2f} {time.time() - t0:.0f}s")
if __name__ == "__main__": run(*sys.argv[1:3])
