"""Footsteps. Long takes are cut into single contacts; a walking step is a heel from one contact and a softer toe from another,
a crouched step is the same foot put down slowly. `own` is the player (soft soles, heard from above), the others wear boots."""
import sys, numpy as np
import dsp as d
from store import Store
S = d.SR; st = Store("steps")
def contacts(f, n=26, dur=.20, floor=None, gap=.2, thresh=-20):
    """The cleanest single contacts of a take: similar level, quiet surroundings."""
    x = d.load("fsd/" + f, ch=1); x = d.hp(x, 55, 2); on = [t for t in d.onsets(x, thresh, gap, rise=6) if .1 < t < len(x) / S - dur - .05]; c = []
    for t in on:
        y = x[int((t - .012) * S):int((t + dur) * S)]; e, w = d.env_db(y, .002); i = int(np.argmax(e > e.max() - 20)); y = y[max(0, int((i * w - .002) * S)):]; c.append((d.peak(y), y))
    if not c: return []
    m = np.median([p for p, _ in c]); c = sorted(c, key=lambda q: abs(q[0] - m))[:n]; fl = d.floor_db(x) if floor is None else floor
    return [d.fade(d.expander(y, fl + 14, 2.2, .008, .03), .001, .08) for _, y in c]
SET = {  # surface: (own takes, boots takes)
    "concrete": (["273117", "431902"], ["273116"]), "wood": (["273409", "405114"], ["273399", "405112"]), "vinyl": (["272547", "272557"], ["272556"]), "soil": (["278931"], ["278930"]),
    "tile": (["170501"], ["50725", "273116"]), "carpet": (["271925", "390583"], ["271925", "390583"])}
TONE = {  # own: (low-pass Hz, weight dB at 95 Hz), boots: (presence dB at 2.6 kHz, weight)
    "concrete": ((5200, 2), (2, 2)), "wood": ((4200, 3), (2, 4)), "vinyl": ((4200, 1), (1, 2)), "soil": ((3000, 2), (0, 3)), "tile": ((6500, 0), (2, 0)), "carpet": ((2200, 1), (-2, 2)), "metal": ((5000, 2), (2, 3)), "wet": ((6500, 0), (1, 1)), "glass": ((9000, 0), (1, 0))}
r = d.rng(5)
def scuff(dur, lo, hi, seed, g): n = int(dur * S); x = d.bp(d.noise(n, .6, seed), lo, hi) * (np.sin(np.linspace(0, np.pi, n)) ** 1.5)[:, None]; return d.norm_peak(x, g)
def extra(s, i, gait):
    """What a bare contact does not contain: ring of a grating, splash, shards."""
    k = {"soft": -9, "walk": 0, "run": 3}[gait]
    if s == "metal":
        f = [148, 233, 371, 548, 820, 1290, 1910, 2870]; f = [q * r.uniform(.96, 1.05) for q in f]; return d.modal(f, [.32, .30, .26, .22, .18, .13, .1, .07], [1, .9, .8, .55, .45, .3, .2, .12], .42, i * 7 + 1, .002) * d.lin(-15 + k)
    if s == "wet":
        y = scuff(.16, 900, 7500, i + 30, -17 + k); drops = np.zeros((int(.4 * S), 1))
        for _ in range(r.integers(4, 9)):
            t = r.uniform(.02, .3); f0 = r.uniform(900, 3200); n = int(.03 * S); q = np.arange(n) / S; b = np.sin(2 * np.pi * (f0 * q + f0 * 9 * q * q)) * np.exp(-q / .006); o = int(t * S); drops[o:o + n, 0] += b * r.uniform(.02, .09) * d.lin(k)
        return d.mix((y, 0, .004), (drops, 0), (d.bp(scuff(.22, 300, 2500, i + 60, -22 + k), 300, 2500), 0, .05))
    if s == "glass":
        y = np.zeros((int(.34 * S), 1))
        for _ in range(r.integers(14, 26)):
            t = r.beta(1.4, 3.0) * .28; f0 = r.uniform(2800, 9500); g = d.modal([f0, f0 * 1.47, f0 * 2.1], [.05, .035, .02], [1, .6, .4], .06, int(r.integers(1e6)), .0002) * r.uniform(.02, .14); o = int(t * S); y[o:o + len(g)] += g[:len(y) - o]
        return d.mix((y, k + 2), (scuff(.12, 2500, 9000, i + 90, -24 + k), 0, .01))
    return None
def foot(c, i, gait, s, own):
    a = d.norm_peak(c[i % len(c)], 0); b = d.norm_peak(c[(i * 5 + 3) % len(c)], 0); lpf, w = TONE[s][0] if own else (15000, TONE[s][1][1]); a = d.pitch(a, r.uniform(.94, 1.05)); b = d.pitch(b, r.uniform(1.0, 1.12))
    if gait == "run":
        b = d.fade(b[:int(.12 * S)], 0, .05); y = d.mix((a, 0), (d.lp(b, 3000), -9, r.uniform(.055, .085)), (d.thump(120, 62, .09, i), -11 if s != "carpet" else -8)); lpf *= 1.25
    elif gait == "walk":
        b = d.fade(b[:int(.14 * S)], 0, .06); y = d.mix((d.lp(a, 7000), 0), (d.lp(b, 2600), -7 - r.uniform(0, 3), r.uniform(.10, .15)), (d.thump(100, 58, .08, i), -14))
    else:
        a = d.fade(d.lp(a, 2400), .012, .1); y = d.mix((a, 0), (d.lp(b, 1700), -4, r.uniform(.12, .18)), (scuff(.2, 250, 2400 if s != "carpet" else 1500, i + 200, -20), 0, .03))
    x = extra(s, i + (0 if own else 40), gait)
    if x is not None: y = d.mix((d.mono(y), 0), (x, 0))
    y = d.lp(d.biquad(y, "low", 95, .8, w), lpf, 1)
    if not own: y = d.biquad(y, "peak", 2600, .8, TONE[s][1][0])
    return d.fade(d.hp(y, 42), .0008, .09)
cache = {}
def takes(ids):
    k = tuple(ids)
    if k not in cache: cache[k] = [c for f in ids for c in contacts(f)]
    return cache[k]
SET["metal"] = (["273117"], ["273116"]); SET["wet"] = (["273117"], ["273116"]); SET["glass"] = (["170501"], ["50725"]); metal = [d.trim(d.hp(d.load("fsd/" + f, ch=1), 60), -40, .08) for f in ("421134", "421147")]
for s, (own, boots) in SET.items():
    for who, ids in ((True, own), (False, boots)):
        c = takes(ids)
        if s == "metal": c = [d.pad(d.mix((d.norm_peak(x, 0), -5), (d.pitch(d.norm_peak(metal[i % 2], 0), 1 + .05 * ((i * 7) % 5 - 2)), -2)), int(.34 * S)) for i, x in enumerate(c[:14])]
        src = ids + (["421134", "421147"] if s == "metal" else [])
        for g in ("soft", "walk", "run"): st.put(f"steps/{s}_{g}" + ("_own" if who else ""), [foot(c, i, g, s, who) for i in range(8)], src, ceil=-2, drive=3)
st.close(sys.argv[1] if len(sys.argv) > 1 else None)
