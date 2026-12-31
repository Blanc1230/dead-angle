"""Doors: handle, unlatch and move, latch shut, slam, hinge, locked. Five constructions with their own weight and resonance."""
import sys, numpy as np
import dsp as d
from store import Store
S = d.SR; st = Store("doors"); r = d.rng(31); J = lambda a, b: r.uniform(a, b)
def f(i, t, dur, p=1.0, lo=45, pre=.004, b=None, lead=True):
    x = d.load(i if "/" in i else "fsd/" + i, max(0, t - .04), dur * p + .08, 1); x = d.hp(x, lo); k = int(.04 * S) if t > .04 else 0
    if lead: e, w = d.env_db(x, .001); k = max(0, int((np.argmax(e > e.max() - 20) * w - pre) * S))
    return d.pitch(d.fade(d.norm_peak(x[k:k + int(dur * p * S)], 0), .001 if lead else .03, b or dur * .4), p)
def air(dur, lo, hi, seed, peak=.35): n = int(dur * S); t = np.linspace(0, 1, n); e = np.where(t < peak, np.sin(t / peak * np.pi / 2) ** 2, np.cos((t - peak) / (1 - peak) * np.pi / 2) ** 1.6); return d.norm_peak(d.bp(d.noise(n, 1.0, seed), lo, hi) * e[:, None], 0)
def modes(fr, t60, dur, seed): return d.modal([q * r.uniform(.96, 1.04) for q in fr], [t60 * .8 ** k for k in range(len(fr))], [.85 ** k for k in range(len(fr))], dur, seed, .0015)
def many(name, fn, src, n=4, **k): st.put("door/" + name, [d.fade(d.hp(fn(i), 38), .001, .06) for i in range(n)], [q for q in src.split()], **{"ceil": -1.5, "drive": 2, "ogg": False, **k})
LATCH = [("324509", .30, .14), ("324509", .80, .14), ("324508", .33, .2), ("153558", .38, .25)]
CLOSE = [("324503", .38, .55), ("324504", 1.55, .55), ("330276", 1.0, .45), ("153558", 2.24, .5), ("216881", .12, .35)]
SLAM = [("324509", 2.21, .7), ("324508", 2.67, .7), ("402465", 3.02, .5), ("406628", 1.49, .55), ("406625", 1.15, .5)]
CREAK = [("104096", .1, 1.5), ("104103", 2.0, 1.0), ("104094", .66, .6), ("216881", 1.0, 1.7), ("398919", 1.35, 1.35)]
HANDLE = [("324509", .30, .14), ("164524", 1.95, .3), ("commons/Door_handle_creaking.ogg", .08, .28), ("232763", .05, .4)]
C0 = "324509 324508 324503 324504 330276 153558 216881"
# ---- walnut and office wood
many("wood_handle", lambda i: d.mix((f(*HANDLE[i], J(.92, 1.0)), 0), (f(*LATCH[i], .9), -5, .09)), "324509 164524 Door_handle_creaking 232763 324508 153558")
many("wood_open", lambda i: d.mix((f(*LATCH[i], J(.85, .95)), -3), (air(.7, 90, 900, i, .25), -12, .02), (f("324503", .37, .1, .8), -6, .01), (modes([95, 160, 260], .16, .3, i), -14, .01)), C0)
many("wood_close", lambda i: d.mix((f(*CLOSE[i], J(.92, 1.02)), 0), (modes([88, 142, 233, 390], .2, .35, i), -11, .03)), C0, n=5)
many("wood_slam", lambda i: d.mix((f(*SLAM[i], J(.85, .97)), 0), (d.thump(110, 52, .22, i), -5), (modes([72, 128, 210, 330], .3, .5, i), -8)), "324509 324508 402465 406628 406625", n=5, drive=4)
many("wood_creak", lambda i: d.lp(d.pitch(f(*CREAK[i], lead=False, lo=180), J(.8, .95)), 4500, 1), "104096 104103 104094 216881 398919", n=5, drive=0, win=.4)
many("wood_locked", lambda i: d.mix((f(*HANDLE[i % 4]), -2), (f("164649", .10, .3, J(.8, .95)), -4, .07), (f("164567", .20, .25, 1.0), -7, .10), (f(*LATCH[i]), -6, .2)), "164649 164567 324509 164524", n=4)
# ---- steel fire doors: lever, heavy leaf, closer
many("metal_handle", lambda i: d.mix((f("commons/Metal_rotary_knob.ogg", [1.58, 2.82, 4.40, 6.04][i], .16, .82), 0), (f(*LATCH[i], .72), -2, .10), (modes([310, 720, 1430], .12, .2, i), -16, .10)), "Metal_rotary_knob 324509 324508 153558")
many("metal_open", lambda i: d.mix((f(*LATCH[i], .65), 0), (f("48980", .02, .2, J(.8, .95)), -7, .01), (modes([118, 236, 415, 760, 1290], .5, .7, i), -13, .01), (air(.9, 80, 700, i + 10, .3), -13)), "324509 324508 153558 48980")
many("metal_close", lambda i: d.mix((f("48980", .02, .8, J(.88, 1.02)), 0), (f(*CLOSE[i], .7), -4, .02), (modes([104, 211, 380, 690, 1170, 1900], .8, 1.0, i), -11, .02)), "48980 " + C0, drive=3)
many("metal_slam", lambda i: d.mix((f(["406197", "334683", "406197", "48980"][i], [.30, .79, .30, .02][i], 1.3, J(.85, 1.0)), 0), (d.thump(90, 40, .35, i), -4), (modes([92, 187, 350, 620, 1080, 1750], 1.1, 1.4, i), -8)), "406197 334683 48980", drive=5)
many("metal_creak", lambda i: d.mix((d.lp(f("commons/Open_metallic_door.ogg", [1.9, .15, 3.55, 2.3][i], [1.2, 1.4, 1.3, .8][i], J(.6, .75), lead=False, lo=250), 3600, 2), 0), (d.hp(f(*CREAK[(i + 3) % 5], J(.55, .65), lead=False), 150), -10, .1)), "Open_metallic_door 216881 398919 104096 104103", drive=0, win=.4)
many("metal_locked", lambda i: d.mix((f("commons/Metal_rotary_knob.ogg", [1.58, 2.82, 4.40, 6.04][i], .16, .8), -3), (f("164649", .10, .3, J(.62, .75)), -2, .08), (f("164561", .22, .4, J(.7, .85)), -6, .1), (f("164649", .10, .3, .7), -7, .27)), "Metal_rotary_knob 164649 164561")
# ---- ward doors: laminate leaf, rubber seal, lever that springs back
many("hospital_handle", lambda i: d.mix((f("commons/Metal_rotary_knob.ogg", [2.82, 7.63, 9.26, 4.40][i], .14, 1.08), 0), (f(*LATCH[i], 1.05), -4, .08), (f(*LATCH[(i + 1) % 4], 1.15), -10, .26)), "Metal_rotary_knob 324509 324508 153558")
many("hospital_open", lambda i: d.mix((f(*LATCH[i], 1.0), -2), (d.lp(air(.10, 300, 3500, i + 20, .2), 3000), -8, .02), (air(.8, 120, 1100, i + 24, .3), -12, .03)), "324509 324508 153558")
many("hospital_close", lambda i: d.mix((d.lp(f(*CLOSE[(i + 1) % 5], J(.95, 1.05)), 5000, 1), 0), (d.lp(air(.12, 200, 2500, i + 30, .3), 2200), -9), (modes([128, 208, 330], .12, .25, i), -9, .02)), C0)
many("hospital_slam", lambda i: d.mix((f(*SLAM[(i + 2) % 5], J(.95, 1.05)), 0), (d.thump(120, 60, .16, i), -6), (modes([118, 196, 340, 560], .2, .35, i), -8)), "324509 324508 402465 406628 406625", drive=4)
many("hospital_creak", lambda i: d.mix((d.hp(f(*CREAK[(i + 1) % 5], J(1.05, 1.25), lead=False), 350), 0), (d.lp(f("commons/Open_metallic_door.ogg", [.15, 3.6, 1.95, 2.4][i], .9, .95, lead=False), 5000), -9)), "104103 104094 216881 398919 104096 Open_metallic_door", drive=0, win=.4)
many("hospital_locked", lambda i: d.mix((f("commons/Metal_rotary_knob.ogg", [2.82, 7.63, 9.26, 4.40][i], .14, 1.0), -2), (f("164649", .10, .3, J(.9, 1.05)), -3, .06), (f("164567", .20, .2, 1.2), -9, .09), (f("164649", .10, .3, 1.0), -9, .22)), "Metal_rotary_knob 164649 164567")
# ---- double swing doors: push plate, no latch, they flap and settle
many("swing_push", lambda i: d.mix((d.lp(f("389665", .45, .25, J(1.0, 1.3)), 1500), 0), (f("164561", .22, .2, J(1.1, 1.3)), -12), (air(.35, 200, 1500, i + 40, .3), -10)), "389665 164561")
many("swing_open", lambda i: d.mix((d.lp(f("164567", .20, .3, J(.8, .95)), 1800), -3), (air(.9, 90, 1200, i + 44, .25), -7), (d.hp(f(*CREAK[(i + 2) % 5], 1.1, lead=False), 400), -22, .1)), "164567 104094 216881 398919 104096")
def flap(i):
    p = []; t = 0.0
    for k in range(4): p.append((d.lp(f("164567", .20, .25, J(.9, 1.1)), 1600 - 250 * k), -5 * k, t)); p.append((air(.22, 150, 1400, i * 5 + k + 50, .5), -13 - 4 * k, t + .05)); t += J(.26, .34) * .92 ** k
    return d.mix(*p)
many("swing_close", flap, "164567"); many("swing_slam", lambda i: d.mix((f(["164566", "164569", "406625", "164566"][i], [.11, .14, 1.15, .11][i], .5, J(.85, 1.0)), 0), (d.thump(105, 50, .18, i), -5), (flap(i), -9, .12)), "164566 164569 406625 164567", drive=4)
# ---- frameless glass: tube pull, floor spring, a pane that hums
GL = [2350, 3820, 5900]; many("glass_handle", lambda i: d.mix((modes([540, 1310, 2720], .1, .16, i), -4), (d.lp(f("389665", .45, .15, 1.6), 2500), -3)), "389665")
many("glass_open", lambda i: d.mix((d.lp(f("324503", .37, .1, 1.1), 3500), -8), (d.lp(d.fade(f("378866", [.6, 2.9, .9, 3.2][i], .8, 1.0, lead=False), .1, .4), 2600), -8), (modes([165, 292, 470, 1010], .35, .5, i), -9)), "324503 378866")
many("glass_close", lambda i: d.mix((modes([148, 265, 430, 960, 2150], .4, .55, i), -3), (d.lp(f(*CLOSE[i % 3], 1.15), 3800), -4), (modes(GL, .10, .16, i + 9), -15)), "324503 324504 330276")
many("glass_slam", lambda i: d.mix((modes([132, 240, 402, 880, 1900, 3300], .55, .8, i), -1), (f(*SLAM[(i + 1) % 5], 1.1), -4), (modes(GL, .22, .3, i + 5), -10), (d.thump(130, 62, .14, i), -5)), "324508 402465 406628 406625", drive=4)
many("glass_creak", lambda i: d.lp(d.fade(f("378866", [.7, 3.1, 1.0, 3.4][i], 1.1, J(.55, .7), lead=False), .2, .5), 1500), "378866", drive=0, win=.4)
many("glass_locked", lambda i: d.mix((f("164649", .10, .3, J(1.0, 1.15)), 0), (modes([155, 280, 520, 1100], .3, .4, i), -5, .01), (f("164649", .10, .25, 1.1), -5, J(.16, .22))), "164649")
st.close(sys.argv[1] if len(sys.argv) > 1 else None)
