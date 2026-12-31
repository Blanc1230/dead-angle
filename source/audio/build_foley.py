"""Cloth, straps, pouches, weapon draw and holster, dressing, vaulting. CC0 cloth and climbing-gear takes plus gun handling."""
import sys, numpy as np
import dsp as d
from store import Store
S = d.SR; st = Store("foley"); r = d.rng(21); J = lambda a, b: r.uniform(a, b)
def f(i, t, dur, p=1.0, lo=90, a=.02, b=None): x = d.load(f"fsd/{i}", max(0, t - .02), dur * p + .04, 1); return d.norm_peak(d.pitch(d.fade(d.hp(x, lo, 2), a, b or dur * .45), p), 0)
CL = [("13849", .02, .30), ("13849", .45, .36), ("13849", 1.62, .40), ("13849", 2.2, .32), ("14186", 3.35, .35), ("97167", 1.05, .30), ("97167", 2.25, .34), ("416286", .38, .28)]
def cloth(i, dur, p=1.0, lo=140): q = CL[i % len(CL)]; x = f(q[0], q[1], dur, p * J(.92, 1.08), lo, dur * .25, dur * .6); return d.norm_peak(d.expander(x, d.floor_db(x) + 4, 1.6), 0)
GEAR = [1.22, 1.77, 3.94, 4.46, 5.14, 7.76, 8.89, 9.82, 10.10, 11.39, 12.12, 13.01]
def gear(i, dur=.18, p=1.0): return f("405043", GEAR[i % len(GEAR)], dur, p * J(.9, 1.1), 500, .002)
def g(n, t, dur, p=1.0): x = d.hp(d.load("guns/" + n, max(0, t - .02), dur + .04, 1), 160); return d.norm_peak(d.pitch(d.fade(x[int(.016 * S):], .001, dur * .4), p), 0)
def put(name, fn, n, src, **k): st.put(name, [d.fade(d.hp(fn(i), 60), .001, .05) for i in range(n)], src.split(), **{"ceil": -1.5, "drive": 2, **k})
C = "13849 14186 97167 416286"
put("foley/cloth_light", lambda i: d.lp(cloth(i, .26), 7000, 1), 8, C, win=.2)
put("foley/cloth_heavy", lambda i: d.mix((d.lp(cloth(i, .42, .85, 90), 5500, 1), 0), (f("127555", [.55, .88, 1.2, 1.76, 2.12, 3.22][i % 6], .22, .85, 90), -11, .08)), 6, C + " 127555", win=.2)
put("foley/cloth_far", lambda i: d.lp(cloth(i + 3, .30, .9), 5000, 1), 6, C, win=.2)
put("foley/gear_far", lambda i: d.mix((gear(i, .16, .95), -2), (gear(i + 5, .12, 1.05), -7, J(.05, .1)), (cloth(i, .22), -8)), 6, "405043 " + C)
put("foley/rattle", lambda i: d.mix((g(["D_3", "D_20", "G_8", "X_24", "D_19"][i], [1.62, .36, .36, .84, 1.09][i], .12, .95), -2), (gear(i), -8, .05), (cloth(i, .3), -9)), 5, "D_3 D_20 G_8 X_24 D_19 405043 " + C)
put("foley/draw", lambda i: d.mix((cloth(i + 1, .40, .95), -3), (gear(i, .14), -9, .10), (g(["D_19", "D_20", "O_12", "D_19"][i], [.315, .36, 1.71, 1.975][i], .1, .8), -6, .26), (d.thump(150, 95, .05, i), -12, .27)), 4, C + " 405043 D_19 D_20 O_12")
put("foley/holster", lambda i: d.mix((g(["D_20", "D_19", "O_11", "D_19"][i], [.36, 1.09, .89, .315][i], .1, .72), -7, .03), (cloth(i + 4, .42, .85), -2, .02), (f("127555", [1.2, 2.12, 3.22, .88][i], .2, .8, 90), -9, .18)), 4, C + " 127555 D_19 D_20 O_11")
put("foley/pouch", lambda i: d.mix((f("240478", .02, .42, J(.85, 1.0), 400, .004), -7), (cloth(i + 2, .3), -3, .12), (g(["G_8", "X_4", "D_4", "D_2"][i], [.36, .83, .94, 1.85][i], .1, .85), -8, .30)), 4, C + " 240478 G_8 X_4 D_4 D_2")
put("foley/pin", lambda i: d.mix((g(["X_24", "D_21", "D_20"][i], [.83, .34, .36][i], .1, 1.3), 0), (d.modal([J(3300, 3700), J(5200, 5900), J(7900, 8600)], [.12, .09, .05], [1, .7, .4], .16, i), -9, .05), (cloth(i, .2), -12)), 3, "X_24 D_21 D_20 " + C)
put("foley/throw", lambda i: d.mix((cloth(i + 2, .34, 1.05), 0), (d.bp(d.noise(int(.26 * S), .8, i), 250, 2200) * (np.sin(np.linspace(0, np.pi, int(.26 * S))) ** 2)[:, None] * .3, 0, .05), (gear(i), -11, .06)), 3, C + " 405043", win=.2)
put("foley/wrap", lambda i: d.mix((cloth(i, .5, .9), 0), (cloth(i + 3, .5, 1.0), -2, .42), (cloth(i + 5, .45, .95), -1, .85), (f("416286", [.38, 1.05, 1.42][i], .3, 1.0, 300), -11, .5)), 3, C, win=.4)
put("foley/tear", lambda i: d.mix((f("391503", [1.1, 2.66, 4.36][i], .45, J(1.0, 1.12), 250, .004), 0), (cloth(i, .3), -7, .3)), 3, "391503 " + C)
put("foley/pickup", lambda i: d.mix((cloth(i, .26), -4), (g(["D_5", "G_9", "X_5", "D_4"][i], [1.585, 1.215, 3.62, .94][i], .12, .9), -3, .12), (gear(i + 3), -10, .16)), 4, C + " D_5 G_9 X_5 D_4 405043")
put("foley/vault", lambda i: d.mix((f("389665", .45, .3, J(.9, 1.1), 50, .002), -2), (cloth(i, .5, .8), -4, .05), (f("127555", [.88, 2.12, 3.22][i], .24, .8, 90), -6, .22), (gear(i, .2), -10, .30), (d.thump(110, 60, .1, i), -8)), 3, "389665 127555 405043 " + C)
st.close(sys.argv[1] if len(sys.argv) > 1 else None)
