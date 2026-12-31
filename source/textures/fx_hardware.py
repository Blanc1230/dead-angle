"""Tileable materials for doors, switches and small props (1 tile = 1 m unless noted): <name>_a, _n, _r."""
import sys, numpy as np
from fx_common import *
N = 1024
def out(name, rgb, h, rough, strength, prev, alb=True):
    n = normal(h, strength, True); ro = sat(rough)
    if alb: save(f"{IX}/{name}_a.png", rgb)
    save(f"{IX}/{name}_n.png", n, normal_map=True); save(f"{IX}/{name}_r.png", np.dstack([ro] * 3)); prev.append(shade(np.dstack([sat(rgb), np.ones((N, N))]), n, np.dstack([np.ones((N, N)), ro, ro * 0]))[:512, :512])
def wood(name, seed, dark, mid, light, pore, ring, prev, figure=0.5):
    """Sliced veneer: slow colour drift, fine growth lines, a cathedral band per leaf and short dark pores along the grain."""
    y, x = np.mgrid[0:N, 0:N] / N; r = np.random.default_rng(seed); drift = noise(N, 3.0, seed, (9, 1), lo=2); wob = noise(N, 3.4, seed + 1, (5, 1), lo=1, hi=60)
    phase = ring * x + 1.5 * wob + 0.35 * noise(N, 2.6, seed + 2, (16, 1), lo=4); c = np.zeros((N, N))
    for k in range(3):   # nested arches
        cx = (k + 0.5) / 3 + r.normal(0, 0.05); cy = r.random(); dx = (x - cx + 0.5) % 1 - 0.5; dy = np.sin(np.pi * ((y - cy) % 1)); c += np.exp(-(dx / 0.10) ** 2) * np.sin(6.283 * (np.sqrt((dx * 46) ** 2 + (dy * 7.5) ** 2 + 0.3) + 0.9 * wob)) * figure
    line = np.sin(6.283 * phase) * 0.45 + c; fine = noise(N, 1.5, seed + 3, (40, 1), lo=30); med = noise(N, 2.0, seed + 4, (26, 1), lo=8)
    v = sat(0.5 + 0.17 * line + 0.13 * med + 0.09 * fine + 0.10 * drift); rgb = np.where(v[..., None] < 0.5, mix(np.array(dark), np.array(mid), smooth(0, 1, v * 2)[..., None]), mix(np.array(mid), np.array(light), smooth(0, 1, v * 2 - 1)[..., None]))
    p = noise(N, 0.6, seed + 5, (30, 1), lo=120); p = smooth(1.75, 2.7, p + 0.35 * line); rgb = lay(rgb, np.array(dark) * 0.35, p * pore); h = -p * 1.2 * pore + fine * 0.12; ro = 0.46 + 0.05 * fine * 0.6 - 0.05 * (v - 0.5) + 0.25 * p * pore + 0.03 * noise(N, 2.4, seed + 6, lo=2); out(name, rgb, h, ro, 0.55, prev)
def main():
    prev = []
    wood("walnut", 41, [0.135, 0.083, 0.055], [0.235, 0.150, 0.098], [0.335, 0.225, 0.150], 0.85, 26, prev, 0.55)
    wood("oak", 61, [0.40, 0.29, 0.19], [0.52, 0.395, 0.275], [0.61, 0.485, 0.355], 0.6, 34, prev, 0.8)
    # sprayed steel: orange peel, very slight tone drift. Albedo is neutral and tinted by the material colour
    peel = noise(N, 2.2, 5, lo=60, hi=260); big = noise(N, 2.6, 6, lo=1, hi=30); spk = noise(N, 0.8, 7, lo=200); g = 0.93 + 0.012 * big + 0.006 * spk; out("paint", np.dstack([g] * 3), peel * 0.55 + 0.3 * big, 0.44 + 0.03 * big + 0.03 * peel, 0.30, prev)
    # pressure laminate: fine leather-like grain and faint mottling
    lam = noise(N, 1.6, 8, lo=90, hi=420); mot = noise(N, 2.4, 9, lo=3); g = 0.94 + 0.010 * mot + 0.008 * lam; out("laminate", np.dstack([g, g, g * 0.995]), lam * 0.5, 0.40 + 0.03 * mot + 0.04 * lam, 0.35, prev)
    # brushed stainless: grain runs along Y
    br = noise(N, 1.2, 10, (60, 1), lo=30); br2 = noise(N, 1.0, 11, (18, 1), lo=80); g = 0.86 + 0.028 * br + 0.02 * br2; out("steel", np.dstack([g, g * 0.985, g * 0.96]), br * 0.35 + br2 * 0.25, 0.47 + 0.035 * br + 0.025 * br2 + 0.012 * noise(N, 2.4, 12, lo=2), 0.24, prev)
    # wear laid over a whole leaf: RGB grime tint, A amount. x 0..1 hinge to latch, y 0 top .. 1 bottom
    h, w = 1024, 512; y, x = np.mgrid[0:h, 0:w]; y, x = y / h, x / w; n1 = noise(h, 2.2, 13, lo=3, m=w); n2 = noise(h, 1.4, 14, lo=20, m=w); sc = noise(h, 1.3, 15, (1.0, 26.0), lo=8, m=w); kick = smooth(0.78, 1.0, y) * smooth(0.6, 2.2, sc + 0.5 * n1 + 1.0 * smooth(0.86, 1, y)) * 0.75
    hand = np.exp(-(((x - 0.90) / 0.10) ** 2 + ((y - 0.50) / 0.085) ** 2)) * (0.5 + 0.3 * n1) * 0.55; push = np.exp(-(((x - 0.78) / 0.16) ** 2 + ((y - 0.41) / 0.05) ** 2)) * sat(0.25 + 0.5 * n1) * 0.35
    edge = smooth(0.045, 0.0, np.minimum(x, 1 - x)) * sat(0.4 + 0.5 * n1) * 0.35; low = smooth(0.70, 1.0, y) * 0.22 * sat(0.7 + 0.35 * n1); drip = smooth(1.5, 3.0, noise(h, 1.6, 16, (24, 1), lo=10, m=w)) * 0.22 * smooth(0.05, 0.5, y); a = sat(np.maximum.reduce([kick, hand, push, edge]) + low + drip + 0.03 * sat(n2)); tint = np.ones((h, w, 3)) * [0.115, 0.10, 0.085]; tint = lay(tint, [0.03, 0.03, 0.03], sat(kick * 1.4))
    save(f"{IX}/wear.png", np.dstack([tint, a])); prev.append(mix(np.ones((512, 512, 3)) * [0.62, 0.66, 0.62], tint[::2][:, :256].repeat(2, 1), a[::2][:, :256].repeat(2, 1)[..., None])); sheet(prev, 3, ROOT + "/docs/qa/tmp/interact/tex_hardware.png")
main()
