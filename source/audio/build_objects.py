"""Switches, torch, curtains, drawers. CC0 takes; the clicks come from the public-domain PDSounds switches."""
import sys, numpy as np
import dsp as d
from store import Store
S = d.SR; st = Store("objects"); r = d.rng(61); J = lambda a, b: r.uniform(a, b)
def f(i, t, dur, p=1.0, lo=80, a=.001, b=None, lead=True):
    x = d.hp(d.load(i if "/" in i else "fsd/" + i, max(0, t - .03), dur * p + .06, 1), lo); k = int(min(t, .03) * S)
    if lead: e, w = d.env_db(x, .001); k = max(0, int((np.argmax(e > e.max() - 22) * w - .002) * S))
    return d.norm_peak(d.pitch(d.fade(x[k:k + int(dur * p * S)], a, b or dur * .4), p), 0)
def many(n, fn, c, src, **k): st.put("object/" + n, [d.fade(d.hp(fn(i), 50), .001, .04) for i in range(c)], src.split(), **{"ceil": -1.5, "drive": 1, "ogg": False, **k})
K = "commons/Clickick_switch.ogg"; D = "commons/Dipswitch_on_off.ogg"
many("torch_on", lambda i: d.mix((f(K, .05, .09, J(1.25, 1.4)), 0), (f(D, .15, .05, 1.0), -9, .004)), 3, "Clickick_switch Dipswitch_on_off")
many("torch_off", lambda i: d.mix((f(K, .19, .09, J(1.15, 1.3)), 0), (f(D, 2.33, .05, .95), -11, .004)), 3, "Clickick_switch Dipswitch_on_off")
many("switch", lambda i: d.mix((f(K, [.05, .19, .05, .19][i], .13, [.72, .70, .78, .75][i]), 0), (d.thump(210, 140, .035, i), -9), (f("386224", 0, .06, .8), -13)), 4, "Clickick_switch 386224")
many("curtain", lambda i: d.mix((d.lp(f("345102", [.62, .8, .55, .95][i], [1.2, 1.0, 1.35, .85][i], J(.88, 1.05), 200, .03, lead=False), 8000, 1), 0), (f("13849", [.45, 1.6, 2.1, .02][i], .6, .8, 120, .1, lead=False), -5, .1)), 4, "345102 13849", win=.2)
many("curtain_brush", lambda i: d.lp(f(["13849", "14186", "13849", "13849"][i], [.45, 3.3, 1.2, 1.7][i], [.5, .5, .6, .5][i], J(.75, .9), 110, .12, lead=False), 3600, 1), 4, "13849 14186", win=.2)
def slide(i, a, u, p): return f(i, a, u, p, 60, .03, .12, lead=False)
OPEN = [("151906", .37, 1.1), ("133829", .3, 1.15), ("168256", .15, 1.15), ("133829", 4.3, 1.25)]; CLOSE = [("151907", .28, .95), ("133829", 2.65, 1.2), ("168256", 2.5, 1.3), ("133829", 7.0, 1.12), ("165110", 2.2, 1.3)]
many("drawer_open", lambda i: slide(*OPEN[i], J(.95, 1.02)), 4, "151906 133829 168256", win=.2); many("drawer_close", lambda i: slide(*CLOSE[i], J(.95, 1.02)), 5, "151907 133829 168256 165110", win=.2)
st.close(sys.argv[1] if len(sys.argv) > 1 else None)
