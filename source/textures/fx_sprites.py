"""Animated smoke (a real 2D fluid simulation), muzzle flash, crack map, rain and water textures."""
import sys, numpy as np
from fx_common import *
from fx_decals import cracks, N as DN
PREV = ROOT + "/docs/qa/tmp/interact/tex_%s.png"
def simulate(kind, seed, frames=64, n=256):
    """Incompressible flow with FFT projection, vorticity confinement and buoyancy, returned as density frames."""
    r = np.random.default_rng(seed); yy, xx = np.mgrid[0:n, 0:n].astype(float); X = (xx + .5) / n * 2 - 1; Y = 1 - (yy + .5) / n * 2; R = np.hypot(X, Y); T = np.arctan2(Y, X)
    kx = np.fft.rfftfreq(n)[None] * 2 * np.pi; ky = np.fft.fftfreq(n)[:, None] * 2 * np.pi; k2 = kx * kx + ky * ky; k2[0, 0] = 1
    a, b = noise(n, 2.4, seed, lo=3, hi=40), noise(n, 1.8, seed + 1, lo=8, hi=70)
    if kind == "puff":      # impact dust: radial burst that rolls up into curls
        d = smooth(0.62, 0.22, R + 0.13 * a + 0.05 * b) * (0.75 + 0.35 * b * smooth(0.0, 0.5, R)); psi = 4.2 * noise(n, 3.4, seed + 5, lo=3, hi=30) + 1.3 * noise(n, 2.6, seed + 6, lo=10, hi=60)   # curl noise: already divergence free
        vx, vy = (np.roll(psi, -1, 0) - np.roll(psi, 1, 0)) * 0.5, -(np.roll(psi, -1, 1) - np.roll(psi, 1, 1)) * 0.5; env = smooth(0.95, 0.4, R); vx *= env; vy *= env; buoy, conf, damp, sub, fade = 0.004, 0.22, 0.985, 1, 1.0
    else:                   # muzzle smoke: a thin sheet folding into wisps
        d = smooth(0.10, 0.02, abs(Y + 0.12 + 0.07 * a) * (1 + abs(X))) * smooth(0.62, 0.2, abs(X)) * (0.7 + 0.4 * b); vx, vy = 1.6 * noise(n, 2.8, seed + 7, lo=2, hi=20), 1.6 * noise(n, 2.8, seed + 8, lo=2, hi=20); buoy, conf, damp, sub, fade = 0.035, 0.40, 0.996, 2, 1.0
    d = np.clip(d, 0, 1.4); out = []; adv = lambda f, sx, sy, o=1: ndi.map_coordinates(f, [sy, sx], order=o, mode="constant")
    for f in range(frames):
        out.append(d.copy())
        for _ in range(sub):
            w = (np.roll(vy, -1, 1) - np.roll(vy, 1, 1) - np.roll(vx, -1, 0) + np.roll(vx, 1, 0)) * 0.5; aw = abs(w); gx = (np.roll(aw, -1, 1) - np.roll(aw, 1, 1)) * .5; gy = (np.roll(aw, -1, 0) - np.roll(aw, 1, 0)) * .5; m = np.hypot(gx, gy) + 1e-5
            vx += conf * gy / m * w * 0.35; vy += -conf * gx / m * w * 0.35 - buoy * d
            fx, fy = np.fft.rfft2(vx), np.fft.rfft2(vy); div = (kx * fx + ky * fy) / k2; fx -= kx * div; fy -= ky * div; vx, vy = np.fft.irfft2(fx, s=(n, n)), np.fft.irfft2(fy, s=(n, n))
            hx, hy = xx - 0.5 * vx, yy - 0.5 * vy; mx, my = adv(vx, hx, hy), adv(vy, hx, hy); sx, sy = xx - mx, yy - my; d = np.clip(adv(d, sx, sy, 3), 0, 1.5); vx, vy = adv(vx, sx, sy) * damp, adv(vy, sx, sy) * damp; d = ndi.gaussian_filter(d, 0.42 if kind == "puff" else 0.22)
    return np.array(out), smooth(1.0, 0.72, np.maximum(abs(X), abs(Y)))
def flipbook(name, kind, seed, n=256, grid=8):
    fr, edge = simulate(kind, seed, grid * grid, n); half = n // 2; tiles = []
    for i, d in enumerate(fr):
        d = ndi.gaussian_filter(d, 2.4 + i * 0.075 if kind == "puff" else 0.3) * edge; peak = np.percentile(d[d > 0.01], 97) if (d > 0.01).any() else 1.0; d = sat(d / max(peak, 0.12)); d = d ** 1.25 * smooth(0.98, 0.30, np.hypot(*(np.mgrid[0:n, 0:n] / n * 2 - 1))) if kind == "puff" else d; th = ndi.gaussian_filter(d, 3.0) * 0.65 + d * 0.35; nr = normal(th, 9.0); tiles.append(np.dstack([nr[..., 0], nr[..., 1], d]).reshape(half, 2, half, 2, 3).mean((1, 3)))
    sheet_ = np.vstack([np.hstack(tiles[r * grid:(r + 1) * grid]) for r in range(grid)]); save(f"{FX}/{name}.png", sheet_, fix=False)
    sheet([t[..., 2] for t in tiles[::4]] + [t[..., :3] * [1, 1, 0] for t in tiles[::16]], 8, PREV % name)
def flash():
    """4x4 atlas, linear HDR shape coded as intensity (R), heat (G): rows 0-1 seen along the barrel, rows 2-3 from the side."""
    n = 512; tiles = []; yy, xx = np.mgrid[0:n, 0:n]; X = (xx + .5) / n * 2 - 1; Y = 1 - (yy + .5) / n * 2
    for k in range(16):
        r = np.random.default_rng(70 + k); a, b, c = noise(n, 3.0, 70 + k, lo=2, hi=40), noise(n, 3.0, 170 + k, lo=2, hi=40), noise(n, 3.1, 270 + k, lo=4, hi=90)
        if k < 8:
            x, y = X + 0.17 * a * np.hypot(X, Y), Y + 0.17 * b * np.hypot(X, Y); R, T = np.hypot(x, y), np.arctan2(y, x); m = int(r.integers(3, 6)); ph = r.uniform(0, 6.28); amp = np.zeros_like(T)
            for j in range(m): dt = np.angle(np.exp(1j * (T - ph - 6.283 * j / m - r.normal(0, 0.22)))); amp = np.maximum(amp, r.uniform(0.45, 1.0) * np.exp(-(dt / r.uniform(0.13, 0.30)) ** 2))
            ext = 0.30 + 0.52 * amp; f = sat(1 - R / ext) ** 1.25 * (1 + 0.35 * c) + 0.9 * np.exp(-(R / 0.14) ** 2) + 0.10 * np.exp(-(R / 0.42) ** 2)
        else:
            u = (X + 0.92) / 1.7; y = Y + 0.06 * b * sat(u) + 0.03 * a * sat(u); w = 0.035 + 0.30 * sat(u) ** 0.75 * (1 - sat(u)) ** 0.6 * r.uniform(0.7, 1.15); u2 = u * (1 + 0.16 * a) / r.uniform(0.72, 1.0); f = sat(1 - (abs(y) / w) ** 1.5) * smooth(1.02, 0.35, u2) * smooth(-0.02, 0.03, u) * (1 + 0.45 * c)
            for s in (-1, 1):
                L = r.uniform(0.12, 0.34); v = X + 0.86; q = np.hypot((v - L * 0.35) / 0.09, (Y * s - L * 0.5) / (L * 0.55)); f += 0.7 * sat(1 - q * (1 + 0.18 * c)) ** 1.3
            f += 0.9 * np.exp(-(np.hypot(X + 0.84, Y * 1.4) / 0.09) ** 2)
        f = sat(ndi.gaussian_filter(f, 1.5)) * smooth(1.0, 0.86, np.maximum(abs(X), abs(Y))); heat = sat(f ** 0.8 * (0.85 + 0.18 * c)); t = np.dstack([f, heat, heat * 0]).reshape(n // 2, 2, n // 2, 2, 3).mean((1, 3)); tiles.append(t)
    save(f"{FX}/flash.png", np.vstack([np.hstack(tiles[i * 4:i * 4 + 4]) for i in range(4)]), fix=False)
    ramp = lambda t: np.dstack([smooth(0.02, 0.45, t), smooth(0.12, 0.9, t) * 0.86, smooth(0.45, 1.15, t) * 0.7]); sheet([ramp(t[..., 1]) for t in tiles], 8, PREV % "flash")
def crack():
    """Glass crack map around one bullet: R crack lines, G crushed zone, BA surface tilt."""
    c = np.maximum(cracks(11, 17, 0.045, 1.0, 1.3, 0.05, 0.45, 0), 0.75 * cracks(12, 9, 0.12, 0.75, 0.8, 0.08, 0.5, 9)); n = DN; yy, xx = np.mgrid[0:n, 0:n]; X = (xx + .5) / n * 2 - 1; Y = 1 - (yy + .5) / n * 2; R = np.hypot(X, Y)
    f = noise(n, 1.5, 5, lo=10); crush = sat(smooth(0.13, 0.02, R * (1 + 0.25 * noise(n, 2.4, 6, lo=3))) * (0.8 + 0.3 * f) + 0.25 * smooth(0.3, 0.05, R) * smooth(0.6, 1.8, f)); i, d1, d2, p = cells(n, 90, 4); g = np.random.default_rng(3).normal(0, 0.16, (90, 2)) ; fall = smooth(1.0, 0.1, R)
    edge = smooth(1.0, 0.8, R); save(f"{FX}/crack.png", np.dstack([c * edge, crush, 0.5 + g[i, 0] * fall, 0.5 + g[i, 1] * fall]), fix=False); sheet([c * edge, crush, 0.5 + g[i, 0] * fall], 3, PREV % "crack")
def ripple():
    """Tileable drop rings: R distance from the ring centre (1 centre .. 0 edge), GB outward direction, A start time."""
    n = 512; r = np.random.default_rng(8); out = np.zeros((n, n, 4)); out[..., 1:3] = 0.5; yy, xx = np.mgrid[0:n, 0:n]; pts = []; tries = 0
    while len(pts) < 90 and tries < 6000:
        tries += 1; q = np.array([*r.random(2) * n, r.uniform(20, 44)])
        if all(np.hypot((q[0] - p[0] + n / 2) % n - n / 2, (q[1] - p[1] + n / 2) % n - n / 2) > (q[2] + p[2]) * 0.92 for p in pts): pts.append(q)
    for p in pts:
        dy, dx = (yy - p[0] + n / 2) % n - n / 2, (xx - p[1] + n / 2) % n - n / 2; d = np.hypot(dx, dy); m = d < p[2]; out[m] = np.dstack([1 - d / p[2], 0.5 + 0.5 * dx / (d + 1e-6), 0.5 - 0.5 * dy / (d + 1e-6), np.full_like(d, r.random())])[m]
    save(f"{FX}/rain_ripple.png", out, vram=False, mip=True, fix=False); print("ripples", len(pts))
def drops():
    """Window droplets, 1 tile = 0.5 m: RG surface tilt, B cover, A per-drop random (drying and arrival time)."""
    n = 1024; r = np.random.default_rng(21); h = np.zeros((n, n)); idm = np.zeros((n, n)); occ = np.zeros((n, n), bool)
    sizes = np.sort(np.concatenate([r.uniform(2.0, 4.0, 5200), r.uniform(4, 8, 900), r.uniform(8, 15, 90)]))[::-1]
    for s in sizes:
        cy, cx = r.integers(0, n, 2); w = int(s * 1.9) + 2; iy, ix = np.arange(cy - w, cy + w + 1), np.arange(cx - w, cx + w + 1); gy, gx = np.meshgrid(iy - cy, ix - cx, indexing="ij"); t = np.arctan2(gy, gx); pr = r.uniform(0, 6.28, 3); big = s / 15
        rad = s * (1 + 0.10 * np.cos(2 * t + pr[0]) + 0.07 * np.cos(3 * t + pr[1])) * (1 + 0.35 * big * np.sin(t)); d = np.hypot(gy * mix(1.0, 0.82, big), gx) / rad; m = d < 1; I = np.ix_(iy % n, ix % n)
        if occ[I][d < 1.12].any(): continue
        z = np.sqrt(np.clip(1 - d * d, 0, 1)) * s * 0.55; b = h[I]; b[m] = z[m]; h[I] = b; q = idm[I]; q[m] = r.random(); idm[I] = q; o = occ[I]; o[m] = True; occ[I] = o
    nr = normal(ndi.gaussian_filter(h, 0.6, mode="wrap"), 1.1, True); cov = ndi.gaussian_filter(occ.astype(float), 0.7, mode="wrap"); save(f"{FX}/rain_drops.png", np.dstack([nr[..., 0], nr[..., 1], cov, idm]), fix=False); sheet([np.dstack([nr[..., 0], nr[..., 1], cov])[:512, :512]], 1, PREV % "drops"); print("cover", occ.mean())
def trails():
    """Running water, 1 tile = 0.5 x 1 m: R sideways tilt, G phase along the path, B profile height, A bead pattern."""
    h, w = 1024, 512; r = np.random.default_rng(33); out = np.zeros((h, w, 4)); out[..., 0] = 0.5; bead = noise(h, 1.6, 5, (0.5, 1.0), lo=40, m=w); y = np.arange(h) / h; xx = np.arange(w)
    for k in range(13):
        x = (k + 0.5 + r.uniform(-0.3, 0.3)) * w / 13; path = x + 9 * ndi.gaussian_filter1d(r.standard_normal(h) * 14, 28, mode="wrap") + 2.5 * np.sin(6.283 * (3 * y + r.random())); sp = np.exp(1.1 * ndi.gaussian_filter1d(r.standard_normal(h) * 9, 22, mode="wrap")); ph = np.cumsum(sp); ph = ph / ph[-1]; off = r.random(); wd = r.uniform(4.0, 7.5) * (1 + 0.22 * ndi.gaussian_filter1d(r.standard_normal(h) * 6, 9, mode="wrap"))
        d = ((xx[None] - path[:, None] + w / 2) % w - w / 2) / wd[:, None]; m = np.abs(d) < 1; prof = np.sqrt(np.clip(1 - d * d, 0, 1)); out[m] = np.dstack([0.5 + 0.5 * d, np.repeat(((ph + off) % 1)[:, None], w, 1), prof, sat(0.5 + 0.3 * bead)])[m]
    save(f"{FX}/rain_trails.png", out, vram=False, fix=False)
def rain_sheet():
    """Distant falling rain: tileable soft streaks in two densities (R near, G far)."""
    h, w = 1024, 512; r = np.random.default_rng(4); o = np.zeros((h, w, 3))
    for c, (cnt, L, wd) in enumerate([(420, 190, 0.8), (1500, 90, 0.55)]):
        for _ in range(cnt):
            x, y0, l, a = r.random() * w, r.integers(0, h), int(L * r.uniform(0.6, 1.3)), r.uniform(0.25, 1.0); ys = np.arange(l); prof = np.sin(np.pi * (ys + 0.5) / l) ** 0.8 * a
            for dx in (-1, 0, 1, 2): o[(y0 + ys) % h, (int(x) + dx) % w, c] += prof * np.exp(-((int(x) + dx - x) / wd) ** 2)
    save(f"{FX}/rain_sheet.png", sat(o), fix=False); sheet([sat(o)[:, :, 0], sat(o)[:, :, 1]], 2, PREV % "rain_sheet")
def splash():
    """4x4 frames of a drop hitting a wet floor, seen from the side: crown, droplets, collapse. R cover, G thickness."""
    n = 256; tiles = []; r = np.random.default_rng(12); jets = [(r.uniform(-1, 1), r.uniform(0.55, 1.0), r.uniform(0.012, 0.028)) for _ in range(22)]; yy, xx = np.mgrid[0:n, 0:n]; X = (xx + .5) / n * 2 - 1; Y = 1 - (yy + .5) / n
    for f in range(16):
        t = (f + 0.6) / 16; im = np.zeros((n, n)); rad = 0.55 * t ** 0.55
        wall = 0.34 * np.sin(np.pi * min(t * 1.5, 1)) ; rim = np.abs(X) < rad; im = np.maximum(im, 0.55 * rim * smooth(wall * (0.35 + 0.65 * (np.abs(X) / (rad + 1e-6)) ** 3), 0, Y) * smooth(0, 0.06, Y + 0.02) * (np.abs(X) / (rad + 1e-6)) ** 1.5 * (1 - t) ** 0.7)
        for a, v, s in jets:
            px, py = a * (0.12 + 0.95 * t) * v * 0.8, 1.75 * v * t * (1 - abs(a) * 0.35) - 1.95 * t * t
            if py > 0: im = np.maximum(im, smooth(1.3, 0.5, np.hypot((X - px) / 1.0, (Y - py) * 1.0) / (s * (1.25 - 0.5 * t))))
        im = np.maximum(im, 0.4 * smooth(0.05, 0.0, Y) * smooth(rad * 1.2, rad * 0.9, np.abs(X)) * (1 - t)); tiles.append(np.dstack([im, im, im]).reshape(128, 2, 128, 2, 3).mean((1, 3)))
    save(f"{FX}/rain_splash.png", np.vstack([np.hstack(tiles[i * 4:i * 4 + 4]) for i in range(4)]), fix=False); sheet([t[..., 0] for t in tiles], 8, PREV % "splash")
def grime():
    """Tileable helper noise: R soft clouds, G fine grain, B streaky smears."""
    n = 512; f = lambda x: sat(0.5 + 0.22 * x); save(f"{FX}/puff_noise.png", np.dstack([f(noise(n, 2.4, 51, lo=2)), f(noise(n, 1.2, 52, lo=24)), f(noise(n, 2.2, 53, (1, 3.5), lo=3) + 0.35 * noise(n, 1.4, 54, lo=20))]), fix=False)
JOBS = {"grime": grime, "puff": lambda: flipbook("puff", "puff", 3), "wisp": lambda: flipbook("wisp", "wisp", 9), "flash": flash, "crack": crack, "ripple": ripple, "drops": drops, "trails": trails, "sheet": rain_sheet, "splash": splash}
if __name__ == "__main__":
    for k in sys.argv[1:] or JOBS: JOBS[k](); print(k, flush=True)
