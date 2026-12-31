"""Bullet holes, blood and scorch marks for Decal nodes: <name>_<v>_a (albedo+mask), _n (normal), _o (ORM)."""
import sys, numpy as np
from PIL import Image, ImageDraw
from fx_common import *
N = 512
yy, xx = np.mgrid[0:N, 0:N]; X = (xx + .5) / N * 2 - 1; Y = 1 - (yy + .5) / N * 2; R = np.hypot(X, Y); T = np.arctan2(Y, X)
def ragged(seed, base, amp, warp=0.12, lobes=9, sx=1.0, sy=1.0):
    """Normalised distance to an irregular closed outline (1 on the outline)."""
    r = np.random.default_rng(seed); s = np.zeros_like(T)
    for k in range(1, lobes): s += r.normal() / k ** 0.7 * np.cos(k * T + r.uniform(0, 6.28))
    s /= 1.6; rr = np.hypot(X / sx, Y / sy)
    return rr / (base * np.maximum(1 + amp * s, 0.35)) + warp * noise(N, 2.6, seed + 1, lo=4) * 0.6 * smooth(0.1, 0.8, rr / base)
def facets(seed, count, slope):
    i, d1, d2, p = cells(N, count, seed); r = np.random.default_rng(seed + 9); g = r.normal(0, slope, (count, 2)); c = r.normal(0, slope * 14, count)
    return (yy - p[i, 0]) * g[i, 0] + (xx - p[i, 1]) * g[i, 1] + c[i], smooth(0, 2.0, d2 - d1), i
def cracks(seed, count, r0, r1, width=1.6, wander=0.13, branch=0.35, ring=0):
    """Anti-aliased crack mask drawn as random walks at 3x."""
    S = 3; im = Image.new("L", (N * S, N * S)); d = ImageDraw.Draw(im); r = np.random.default_rng(seed); q = lambda p: ((p[0] + 1) * N * S / 2, (1 - p[1]) * N * S / 2)
    def walk(p, a, length, w):
        n = max(int(length / 0.03), 2)
        for i in range(n):
            a2 = a + r.normal(0, wander); b = p + 0.03 * np.array([np.cos(a2), np.sin(a2)]); f = 1 - i / n
            d.line([q(p), q(b)], fill=int(60 + 195 * f), width=max(1, int(w * S * (0.35 + 0.65 * f)))); a += r.normal(0, wander * 0.6); p = b
            if r.random() < branch * 0.12: walk(p, a + r.choice([-1, 1]) * r.uniform(0.4, 1.0), length * f * 0.45, w * 0.6)
    for k in range(count):
        a = 6.283 * (k + r.uniform(-0.35, 0.35)) / count; walk(r0 * np.array([np.cos(a), np.sin(a)]), a, (r1 - r0) * r.uniform(0.45, 1.0), width)
    for k in range(ring):
        rad = r0 + (r1 - r0) * (0.18 + 0.5 * (k + r.random()) / max(ring, 1)); a0 = r.uniform(0, 6.28); span = r.uniform(1.2, 4.0); pts = [q((rad * (1 + 0.04 * np.sin(5 * t + k)) * np.cos(t), rad * (1 + 0.04 * np.sin(5 * t + k)) * np.sin(t))) for t in np.linspace(a0, a0 + span, 40)]
        d.line(pts, fill=150, width=max(1, int(width * 0.6 * S)))
    return np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255
def base(): return np.zeros((N, N, 3)), np.zeros((N, N)), np.zeros((N, N)), np.full((N, N), 0.9), np.zeros((N, N)), np.ones((N, N))
def dust_halo(seed, r_in, r_out, strength):
    ray = np.interp(T, np.linspace(-np.pi, np.pi, 181), ndi.gaussian_filter1d(np.random.default_rng(seed).random(181), 1.5, mode="wrap")); ray = 0.5 + 0.5 * (ray - ray.min()) / np.ptp(ray)
    return strength * smooth(r_out, r_in, R / (0.65 + 0.5 * ray)) * (0.75 + 0.25 * noise(N, 1.6, seed + 3, lo=6))
def concrete(v):
    s = 100 + v * 17; rgb, h, a, ro, me, ao = base(); rho = ragged(s, 0.40, 0.34, 0.16); f, fe, ci = facets(s, 90, 0.16)
    d = sat(1 - rho); prof = d ** 0.75; inside = smooth(1.04, 0.95, rho)
    h = -prof * 34 + f * 0.9 * inside * smooth(0, 0.2, d) + noise(N, 1.4, s, lo=12) * 1.1 * inside
    grain = noise(N, 1.0, s + 2, lo=20); stone = np.random.default_rng(s).random(90)[ci]
    rgb = np.ones((N, N, 3)) * [0.60, 0.585, 0.55]; rgb = lay(rgb, [0.44, 0.42, 0.395], smooth(0.62, 0.7, stone) * 0.8); rgb = lay(rgb, [0.72, 0.70, 0.665], smooth(0.35, 0.3, stone) * 0.6)
    rgb *= (1 + 0.055 * grain + 0.05 * noise(N, 2, s + 4, lo=3))[..., None]
    rgb = lay(rgb, [0.80, 0.79, 0.76], smooth(0.42, 0.12, rho) * 0.75); rgb = lay(rgb, [0.10, 0.10, 0.105], smooth(0.10, 0.045, R + 0.012 * noise(N, 2, s + 5, lo=8)))
    rgb = lay(rgb, [0.24, 0.24, 0.25], smooth(0.2, 0.08, R) * 0.45)
    halo = dust_halo(s, 0.3, 0.85, 0.20); c = cracks(s, 5 + v, 0.3, 0.9, 1.1) * smooth(0.85, 1.0, rho)
    a = np.maximum(inside, halo); rgb = lay(rgb, [0.70, 0.69, 0.66], smooth(0.97, 1.05, rho)); rgb = lay(rgb, [0.17, 0.165, 0.16], c * 0.9); a = np.maximum(a, c * 0.75)
    h -= c * 3; ao = 1 - 0.55 * prof * inside - 0.25 * (1 - fe) * inside
    return rgb, h, a, ro, me, ao
def plaster(v):
    s = 200 + v * 13; rgb, h, a, ro, me, ao = base(); rho = ragged(s, 0.34, 0.42, 0.13, 8); hole = ragged(s + 5, 0.125, 0.2, 0.05); f, fe, _ = facets(s, 60, 0.07)
    # torn paint and paper: a second, larger outline with a thin raised lip
    skin = ragged(s + 40, 0.42, 0.40, 0.10, 7); ins = smooth(1.02, 0.97, rho); sk = smooth(1.02, 0.98, skin)
    h = -smooth(1.0, 0.72, rho) * 7 * ins - smooth(1.15, 0.8, hole) * 40 + f * ins * 0.7 + noise(N, 1.3, s, lo=16) * 0.8 * ins
    lip = np.exp(-((rho - 1.05) / 0.045) ** 2); h += lip * 4.5 * (0.5 + 0.5 * np.sin(3 * T + s)) - sk * 1.4
    rgb = np.ones((N, N, 3)) * [0.86, 0.85, 0.82]; rgb *= (1 + 0.03 * noise(N, 1.2, s + 1, lo=14))[..., None]
    paper = sk * (1 - ins); rgb = lay(rgb, [0.66, 0.60, 0.51], paper * 0.85); rgb = lay(rgb, [0.50, 0.49, 0.47], smooth(0.55, 0.30, rho) * 0.45); rgb = lay(rgb, [0.022, 0.021, 0.02], smooth(1.08, 0.92, hole))
    c = cracks(s, 6, 0.32, 0.85, 1.2, 0.2) * smooth(0.95, 1.1, skin); halo = dust_halo(s, 0.33, 0.8, 0.13) * smooth(0.95, 1.05, skin)
    rgb = lay(rgb, [0.84, 0.83, 0.80], smooth(0.99, 1.05, skin)); rgb = lay(rgb, [0.2, 0.19, 0.18], c * 0.85); a = np.maximum.reduce([ins, sk * 0.97, halo, c * 0.6]); h -= c * 2
    ao = 1 - 0.35 * smooth(1.0, 0.5, rho) * ins - 0.5 * smooth(1.5, 1.0, hole); return rgb, h, a, ro, me, ao
def wood(v):
    s = 300 + v * 19; rgb, h, a, ro, me, ao = base(); fib = noise(N, 1.7, s, (14.0, 1.0), lo=6); fine = noise(N, 1.1, s + 1, (22.0, 1.0), lo=14)
    rho = ragged(s, 1.0, 0.3, 0.0, 7, 0.19, 0.44) + 0.30 * fib * smooth(0.1, 0.9, R / 0.35); hole = ragged(s + 3, 0.115, 0.16, 0.05, 7, 0.95, 1.12)
    ins = smooth(1.05, 0.93, rho); h = -smooth(1.05, 0.3, rho) * 9 + fib * 3.2 * ins + fine * 1.6 * ins - smooth(1.2, 0.8, hole) * 40
    r = np.random.default_rng(s)   # lifted splinters along the grain
    for k in range(9):
        x0, y0 = r.normal(0, 0.12), r.choice([-1, 1]) * r.uniform(0.08, 0.3); L = r.uniform(0.10, 0.26); w = r.uniform(0.010, 0.022); q = np.abs(X - x0 - 0.10 * r.normal() * (Y - y0)) / w; t = np.abs(Y - y0) / L; m = smooth(1, 0.4, q) * smooth(1, 0.7, t)
        h += m * 7; fine = np.where(m > 0.3, fine + 1.0, fine); ins = np.maximum(ins, m)
    rgb = np.ones((N, N, 3)) * [0.60, 0.43, 0.265]; rgb *= (1 + 0.13 * fib + 0.10 * fine)[..., None]; rgb = lay(rgb, [0.74, 0.59, 0.40], smooth(0.6, 1.6, fine) * 0.55); rgb = lay(rgb, [0.30, 0.19, 0.11], smooth(0.55, 0.2, rho) * 0.55)
    rgb = lay(rgb, [0.02, 0.014, 0.01], smooth(1.1, 0.9, hole)); crack = smooth(0.012, 0.003, np.abs(X - 0.02 * np.sin(Y * 7 + s) - (0.03 if v % 2 else -0.04))) * smooth(0.82, 0.45, np.abs(Y + 0.1 * (v - 1))) * smooth(0.05, 0.25, np.abs(Y))
    rgb = lay(rgb, [0.05, 0.033, 0.02], crack * 0.9); a = np.maximum(ins, crack * 0.85); h -= crack * 8; ao = 1 - 0.45 * smooth(1, 0.3, rho) - 0.4 * smooth(1.6, 1, hole); return rgb, h, a, np.full((N, N), 0.82), me, ao
def metal(v):
    s = 400 + v * 11; rgb, h, a, ro, me, ao = base(); hole = ragged(s, 0.14, 0.16, 0.05, 8); bare = ragged(s + 2, 0.33, 0.30, 0.16, 11); ins = smooth(1.03, 0.97, bare); prim = smooth(1.03, 0.98, ragged(s + 2, 0.37, 0.30, 0.17, 11))
    dent = -np.exp(-(R / 0.42) ** 2) * 13; lip = np.exp(-((hole - 1.18) / 0.16) ** 2) * 9 * (0.75 + 0.35 * np.cos(5 * T + s)); scr = noise(N, 1.2, s, lo=10); radial = np.interp(T, np.linspace(-np.pi, np.pi, 721), ndi.gaussian_filter1d(np.random.default_rng(s).standard_normal(721), 1.2, mode="wrap") * 1.5)
    h = dent + lip - smooth(1.1, 0.85, hole) * 40 - prim * 1.2 + radial * 0.7 * ins + scr * 0.35 * ins
    rgb = np.ones((N, N, 3)) * [0.62, 0.61, 0.59]; rgb *= (1 + 0.05 * radial + 0.04 * scr)[..., None]; rgb = lay(rgb, [0.36, 0.34, 0.33], smooth(0.62, 0.3, bare) * 0.55); rgb = lay(rgb, [0.33, 0.30, 0.27], prim * (1 - ins)); rgb = lay(rgb, [0.012, 0.012, 0.012], smooth(1.08, 0.92, hole))
    dentmask = 0.0 * R; a = np.maximum.reduce([ins, prim, dentmask]); a = np.maximum(a, 0.22 * smooth(0.62, 0.35, R)); rgb = lay(rgb, [0.13, 0.125, 0.12], (1 - prim) * 0.9)
    me = ins * smooth(0.95, 1.15, hole); ro = mix(0.75, 0.34 + 0.05 * radial, me); ao = 1 - 0.5 * smooth(1.7, 1.0, hole); return rgb, h, a, ro, me, ao
def glass(v):
    s = 500 + v * 7; rgb, h, a, ro, me, ao = base(); hole = ragged(s, 0.075, 0.2, 0.05); rho = ragged(s + 1, 0.24, 0.32, 0.18, 12); f, fe, _ = facets(s, 260, 0.35); c = cracks(s, 13 + v * 2, 0.10, 0.98, 1.5, 0.07, 0.5, 7)
    crush = smooth(1.05, 0.55, rho); frost = crush * (0.55 + 0.25 * noise(N, 1.2, s, lo=20)); h = f * 1.4 * crush - smooth(1.2, 0.8, hole) * 14 + noise(N, 1, s + 2, lo=30) * crush - c * 5
    rgb = np.ones((N, N, 3)) * [0.80, 0.86, 0.85]; rgb = lay(rgb, [0.95, 0.98, 0.98], (1 - fe) * crush); rgb = lay(rgb, [0.03, 0.035, 0.035], smooth(1.1, 0.9, hole)); a = np.maximum.reduce([sat(frost), c * 0.62, smooth(1.1, 0.95, hole)])
    ro = np.where(c > crush, 0.25, 0.55); return rgb, h, a, ro, me, 1 - 0.3 * crush
def tile(v):
    s = 600 + v * 23; rgb, h, a, ro, me, ao = base(); rho = ragged(s, 0.27, 0.50, 0.10, 8); f, fe, _ = facets(s, 34, 0.22); hole = ragged(s + 3, 0.09, 0.3, 0.05); ins = smooth(1.02, 0.98, rho); c = cracks(s, 6 + v, 0.2, 1.0, 1.7, 0.05, 0.6, 2) * smooth(0.95, 1.05, rho)
    h = -smooth(1.0, 0.8, rho) * 9 * ins + f * ins + noise(N, 1.3, s, lo=14) * 0.7 * ins - smooth(1.2, 0.7, hole) * 16 - c * 6
    rgb = np.ones((N, N, 3)) * [0.74, 0.69, 0.62]; rgb *= (1 + 0.05 * noise(N, 1.0, s + 1, lo=20))[..., None]; rgb = lay(rgb, [0.90, 0.89, 0.86], np.exp(-((rho - 0.96) / 0.05) ** 2) * 0.8); rgb = lay(rgb, [0.13, 0.12, 0.115], smooth(1.1, 0.7, hole)); rgb = lay(rgb, [0.10, 0.095, 0.09], c * smooth(0.98, 1.02, rho))
    a = np.maximum(ins, c * 0.9); return rgb, h, a, ro, me, 1 - 0.4 * smooth(1, 0.4, rho) * ins
def polymer(v):
    s = 700 + v * 5; rgb, h, a, ro, me, ao = base(); hole = ragged(s, 0.15, 0.13, 0.05, 6); ring = ragged(s + 1, 0.30, 0.2, 0.12, 8); h = np.exp(-((hole - 1.25) / 0.2) ** 2) * 8 - smooth(1.12, 0.85, hole) * 34 - np.exp(-(R / 0.4) ** 2) * 5
    white = smooth(1.1, 0.4, ring) * (0.62 + 0.14 * noise(N, 1.4, s, lo=8)); rgb = np.ones((N, N, 3)) * [0.70, 0.69, 0.66]; rgb = lay(rgb, [0.34, 0.325, 0.31], np.exp(-((hole - 1.1) / 0.12) ** 2) * 0.7); rgb = lay(rgb, [0.018, 0.017, 0.016], smooth(1.08, 0.92, hole)); c = cracks(s, 4, 0.14, 0.5, 1.2, 0.1)
    rgb = lay(rgb, [0.1, 0.1, 0.1], c * 0.6); a = np.maximum.reduce([sat(white), smooth(1.35, 1.15, hole), c * 0.7]); return rgb, h, a, np.full((N, N), 0.6), me, 1 - 0.45 * smooth(1.8, 1, hole)
def fabric(v):
    s = 800 + v * 3; rgb, h, a, ro, me, ao = base(); hole = ragged(s, 0.15, 0.3, 0.22, 10); im = Image.new("L", (N * 2, N * 2)); d = ImageDraw.Draw(im); r = np.random.default_rng(s)
    for k in range(150):
        t = r.uniform(0, 6.28); r0 = r.uniform(0.12, 0.2); L = r.uniform(0.03, 0.14); t2 = t + r.normal(0, 0.5); p = np.array([np.cos(t), np.sin(t)]) * r0; b = p + L * np.array([np.cos(t2), np.sin(t2)]) * r.choice([1, 1, -0.7]); q = lambda z: ((z[0] + 1) * N, (1 - z[1]) * N); m = (p + b) / 2 + r.normal(0, 0.012, 2); d.line([q(p), q(m), q(b)], fill=int(r.uniform(90, 255)), width=int(r.choice([2, 2, 3])))
    fib = np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255; core = smooth(1.12, 0.85, hole); rgb = np.ones((N, N, 3)) * [0.05, 0.047, 0.044]; rgb = lay(rgb, [0.40, 0.385, 0.36], fib * 0.85); a = np.maximum.reduce([core, fib * 0.85, 0.35 * smooth(0.42, 0.16, R)]); h = -core * 20 + fib * 6; return rgb, h, a, np.full((N, N), 0.98), me, 1 - 0.5 * core
def soil(v):
    s = 900 + v * 3; rgb, h, a, ro, me, ao = base(); rho = ragged(s, 0.42, 0.25, 0.2); h = -smooth(1, 0, rho) * 26 + np.exp(-((rho - 1) / 0.2) ** 2) * 8 + noise(N, 1.4, s, lo=6) * 3; rgb = np.ones((N, N, 3)) * [0.12, 0.095, 0.07]; rgb *= (1 + 0.2 * noise(N, 1.2, s + 1, lo=10))[..., None]; return rgb, h, sat(smooth(1.5, 0.9, rho)) * 0.95, np.full((N, N), 1.0), me, 1 - 0.5 * smooth(1, 0, rho)
def blood(v):
    s = 1000 + v * 29; r = np.random.default_rng(s); f = np.zeros((N, N)); blob = ragged(s, 0.13 + 0.03 * v, 0.5, 0.14, 9); f = np.maximum(f, smooth(1.15, 0.75, blob))
    for k in range(70 + 25 * v):   # satellites thrown outward, longer when farther
        t = r.normal(-1.3 + v, 1.0) if r.random() < 0.7 else r.uniform(0, 6.28); d0 = 0.14 + r.exponential(0.2); size = 0.026 * r.random() ** 2 + 0.005; px, py = d0 * np.cos(t), d0 * np.sin(t)
        if max(abs(px), abs(py)) > 0.9: continue
        u = (X - px) * np.cos(t) + (Y - py) * np.sin(t); w = -(X - px) * np.sin(t) + (Y - py) * np.cos(t); f = np.maximum(f, smooth(1.2, 0.8, np.hypot(u / (size * (1 + 2.6 * d0)), w / size)))
    for k in range(1 + v % 2):     # one or two short runs
        x0 = r.normal(0, 0.05); L = r.uniform(0.2, 0.45); w = 0.013 * (1 + 0.25 * np.sin(Y * 23)); f = np.maximum(f, smooth(1.2, 0.7, np.abs(X - x0 - 0.008 * np.sin(Y * 9)) / w) * (Y < 0) * (Y > -L)); f = np.maximum(f, smooth(1.2, 0.8, np.hypot(X - x0 - 0.008 * np.sin(L * -9), (Y + L) * 0.8) / 0.02))
    thick = ndi.gaussian_filter(f, 7) * f; rgb = np.ones((N, N, 3)) * [0.20, 0.012, 0.010]; rgb = lay(rgb, [0.075, 0.004, 0.004], smooth(0.4, 1.0, thick)); return rgb, thick * 5, f * mix(0.72, 0.96, smooth(0.2, 0.8, thick)), np.full((N, N), 0.32), np.zeros((N, N)), np.ones((N, N))
def scorch(v):
    s = 1100 + v; ray = noise(N, 2.2, s, lo=2); f = smooth(1.0, 0.1, R * (1 + 0.16 * ray)); return np.ones((N, N, 3)) * [0.02, 0.018, 0.017], noise(N, 1, s, lo=30) * 0.3, f ** 1.6 * 0.82 * (0.85 + 0.15 * noise(N, 1.2, s + 1, lo=10)), np.full((N, N), 0.96), np.zeros((N, N)), np.ones((N, N))
KINDS = {"concrete": 3, "plaster": 3, "wood": 3, "metal": 3, "glass": 2, "tile": 3, "polymer": 2, "fabric": 2, "soil": 1, "blood": 3, "scorch": 1}
def main():
    only = sys.argv[1:]; prev = []
    for k, n in KINDS.items():
        if only and k not in only: continue
        for v in range(n):
            rgb, h, a, ro, me, ao = globals()[k](v); a = sat(a) * smooth(1.0, 0.93, np.maximum(abs(X), abs(Y))); half = lambda z: ndi.zoom(z, (0.5, 0.5) + (1,) * (z.ndim - 2), order=1) if False else z.reshape(N // 2, 2, N // 2, 2, -1).mean((1, 3)).squeeze()
            nr = normal(ndi.gaussian_filter(h, 0.7), 0.42); al = np.dstack([half(sat(rgb)), half(a)]); nm = half(nr); om = half(np.dstack([sat(ao), sat(ro), sat(me)])); p = f"{FX}/{k}_{v}"
            save(p + "_a.png", al, vram=False); save(p + "_n.png", nm, vram=False, fix=False); save(p + "_o.png", om, vram=False, fix=False); prev.append(shade(al, nm, om))
        print(k, flush=True)
    sheet(prev, 6, ROOT + "/docs/qa/tmp/interact/tex_decals.png")
if __name__ == "__main__": main()
