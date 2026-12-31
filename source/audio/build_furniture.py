"""Furniture: somebody gets up from a chair, and a telephone that vibrates on a desk. The chair is made of finished sounds (a slide, a knock,
cloth), the telephone is synthesised, so this module needs no raw recording. It runs after the others."""
import json, os, sys, numpy as np
import dsp as d
from store import REC, Store
S = d.SR; st = Store("furniture"); r = d.rng(91); J = lambda a, b: r.uniform(a, b); made = {}
for m in ("objects", "impacts", "foley"): made.update(json.load(open(os.path.join(REC, m + ".json"))))
def part(name, k, a=0.0, u=None, p=1.0): return d.norm_peak(d.pitch(d.load(os.path.join(d.OUT, f"{name}_{k:02d}.wav"), a, u, 1), p), 0)
# ---- legs pushed back over the floor: a jerk, a slide that slows down, one leg that comes to rest, clothes
SLIDE = [("object/drawer_open", 1, .42, .40, .74), ("object/drawer_open", 4, .22, .46, .80), ("object/drawer_close", 2, .16, .42, .70), ("object/drawer_open", 2, .04, .44, .68)]
def chair(i):
    n, k, a, u, p = SLIDE[i]; x = d.hp(part(n, k, a, u, p), 70); q = np.arange(len(x)) / len(x); grip = .55 + .45 * np.sin(2 * np.pi * np.cumsum(J(26, 34) * (1.15 - q)) / S) ** 2      # the legs catch and let go
    x = d.norm_peak(d.fade(x * (np.exp(-2.2 * q) * grip)[:, None], .02, .10), 0); end = .10 + len(x) / S
    return d.fade(d.hp(d.mix((x, 0, .10), (part("object/knock_wood", 1 + i, p=J(.62, .75)), -5, end - J(.02, .08)), (part("foley/cloth_heavy", 1 + i, p=.92), -7)), 50), .002, .05)
st.put("foley/chair", [chair(i) for i in range(4)], sorted({s for n in ("object/drawer_open", "object/drawer_close", "object/knock_wood", "foley/cloth_heavy") for s in made[n]["src"]}), ceil=-1.5, drive=1, win=.2, ogg=False)
# ---- a motor under glass, and the case that rattles on the wood
T = 1.05; n = int(S * T); t = np.arange(n) / S
def pulse(i):
    q = d.rng(4 + i); f = 168 + 4 * np.sin(2 * np.pi * 3.1 * t); ph = 2 * np.pi * np.cumsum(f) / S; c = np.zeros(n)
    x = .55 * np.sin(ph) + .32 * np.sin(2 * ph + .5) + .11 * np.sign(np.sin(ph)) + .12 * np.sin(5 * ph) + .08 * np.sin(9 * ph + 1)
    for k in np.where((np.sin(ph[1:]) > 0) & (np.sin(ph[:-1]) <= 0))[0]: m = min(260, n - k); h = np.arange(m); c[k:k + m] += q.uniform(.2, 1) * np.exp(-h / 38.) * np.sin(2 * np.pi * q.uniform(1500, 2600) * h / S)
    return (x * .5 + c * .35) * np.clip(np.minimum(t / .035, (T - t) / .05), 0, 1)
st.put("object/phone_buzz", [pulse(i) for i in range(3)], ceil=-1.5); st.close(sys.argv[1] if len(sys.argv) > 1 else None)
