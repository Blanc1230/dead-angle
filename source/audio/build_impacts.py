"""Bullet strikes on every surface, near misses, ricochets, casings, glass, falling bodies, knocks and thrown devices.
No free recording of real strikes exists, so each is layered: a supersonic slap, a foley hit of the material, and debris."""
import sys, numpy as np
import dsp as d
from store import Store
S = d.SR; st = Store("impacts"); N = 6
def f(i, t=0.0, dur=.5, p=1.0, ch=1, a=.0005, b=None):
    x = d.load(f"fsd/{i}", max(0, t - .02), dur * p + .06, ch); x = d.hp(x, 40); e, w = d.env_db(x, .001); k = int(np.argmax(e > e.max() - 16)); return d.pitch(d.fade(d.norm_peak(x[max(0, int((k * w - .001) * S)):][:int(dur * p * S)], 0), a, b or dur * .5), p)
def grains(dur, n, lo, hi, seed, late=.35, size=(.0008, .005)):
    """Crumbs and dust falling after a strike: many tiny band-limited ticks that thin out."""
    r = d.rng(seed); y = np.zeros((int((dur + .05) * S), 1))
    for _ in range(n):
        t = min(dur, r.exponential(late * dur)); m = int(r.uniform(*size) * S) + 8; c = np.exp(r.uniform(np.log(lo), np.log(hi))); g = np.sin(2 * np.pi * c * np.arange(m) / S + r.uniform(0, 6)) * np.exp(-np.arange(m) / (m * .25)) * r.uniform(.1, 1) ** 2 * np.exp(-t / dur * 1.6); o = int(t * S); y[o:o + m, 0] += g[:len(y) - o]
    return d.norm_peak(y, 0)
def slap(i, lo, hi, dur=.018): return d.burst(dur, lo, hi, 300 + i, .0002, 9)
def punch(dur, p):
    """The boxing-glove hit without the hum under its recording."""
    x = d.hp(f("348243", 0, dur, p), 85, 3); return d.norm_peak(x * np.exp(-np.arange(len(x)) / S / .045)[:, None], 0)
r = d.rng(77); J = lambda a, b: r.uniform(a, b)
def many(name, fn, src, n=N, **k): st.put(name, [d.fade(d.hp(fn(i), 45), .0004, .06) for i in range(n)], src, **{"ceil": -1.0, "drive": 4, **k})
C = ["386226", "369122", "369136"]
many("impact/concrete", lambda i: d.mix((slap(i, 900, 11000), 0), (f("386226", 0, .22, J(.62, .85)), -2), (d.burst(.07, 350, 3200, i, .0005), -5), (d.thump(190, 80, .07, i), -8), (f("369122", .05, .25, J(1.3, 1.7)), -11), (grains(.55, 90, 1800, 9000, i), -13, .02)), C[:2])
many("impact/stone", lambda i: d.mix((slap(i, 1500, 14000), 0), (f("386226", 0, .16, J(1.0, 1.3)), -3), (d.modal([J(1700, 2100), J(3300, 3900), J(5600, 6400)], [.05, .035, .02], [1, .6, .4], .08, i), -8), (d.burst(.05, 700, 6000, i + 9, .0004), -5), (d.thump(170, 90, .05, i), -11), (grains(.5, 70, 2600, 11000, i + 20), -12, .02)), C[:1])
many("impact/plaster", lambda i: d.mix((slap(i, 700, 7000, .012), -2), (f(["369122", "369136"][i % 2], [.05, .10][i % 2], .3, J(1.05, 1.45)), -1), (d.lp(d.burst(.22, 300, 5000, i + 40, .002, 5), 4200), -13), (grains(.7, 110, 1200, 6500, i + 40, .45), -16, .03)), C[1:])
many("impact/wood", lambda i: d.mix((slap(i, 700, 6500, .012), -3), (f(["386224", "386223", "406274", "386224", "183453", "386223"][i], [0, 0, 0, .62, .06, .39][i], .3, J(.78, 1.0)), 0), (f(["183451", "164472", "183453"][i % 3], [.07, .15, 1.0][i % 3], .22, J(.95, 1.25)), -9, .006), (d.thump(170, 85, .07, i), -8), (grains(.35, 26, 900, 4500, i + 60), -20, .03)), "386223 386224 406274 183453 183451 164472".split())
many("impact/metal", lambda i: d.mix((slap(i, 1200, 13000), -2), (f(["386113", "386109", "386196", "386113", "386100", "386109"][i], [0, 0, .17, 0, 0, 0][i], .55, J(.72, 1.05)), -3), (f(["164561", "164562", "369111"][i % 3], [.23, .25, .19][i % 3], .4, J(1.1, 1.6)), -4), (d.modal([J(500, 700), J(1150, 1500), J(2300, 2900), J(3800, 4700), J(6500, 7700)], [.35, .3, .22, .15, .08], [.8, 1, .8, .5, .3], .5, i + 3), -8), (d.burst(.03, 500, 5000, i, .0003), -6)), "386113 386109 386196 386100 164561 164562 369111".split())
many("impact/tile", lambda i: d.mix((slap(i, 1800, 14000), 0), (f(["203379", "203378", "203380"][i % 3], [0, .09, .02][i % 3], .4, J(.55, .75)), -6), (d.modal([J(1300, 1600), J(2700, 3200), J(4600, 5300), J(7200, 8200)], [.07, .05, .035, .02], [1, .8, .5, .3], .12, i + 11), -5), (d.burst(.05, 500, 4200, i + 3, .0004), -6), (d.thump(180, 95, .05, i), -11), (grains(.6, 60, 2800, 10000, i + 80), -11, .03)), "203379 203378 203380".split())
many("impact/vinyl", lambda i: d.mix((slap(i, 500, 4200, .01), -4), (f("386226", 0, .16, J(.55, .7)), -2), (d.thump(150, 70, .08, i), -4), (d.lp(d.burst(.05, 200, 2500, i + 13, .001), 2500), -5), (grains(.3, 24, 1400, 5200, i + 100), -20, .03)), C[:1])
many("impact/carpet", lambda i: d.mix((d.lp(slap(i, 300, 2600, .012), 2500), -6), (d.thump(130, 58, .09, i), -1), (d.lp(d.burst(.07, 120, 1500, i + 17, .002), 1500), -4), (d.lp(d.burst(.13, 700, 3600, i + 23, .006, 5), 3500), -18)), [])
many("impact/fabric", lambda i: d.mix((d.lp(slap(i, 400, 3500, .010), 3300), -6), (punch(.22, J(1.2, 1.6)), -3), (d.burst(.09, 1400, 6000, i + 29, .003, 5), -16), (d.thump(150, 75, .06, i), -6)), ["348243"])
many("impact/plastic", lambda i: d.mix((slap(i, 900, 7500, .010), -3), (f("386224", 0, .14, J(1.2, 1.6)), -4), (d.modal([J(420, 560), J(900, 1150), J(1700, 2150), J(3100, 3700)], [.06, .05, .035, .02], [1, .9, .6, .3], .11, i + 31), -2), (grains(.3, 18, 1500, 6000, i + 120), -18, .02)), ["386224"])
many("impact/soil", lambda i: d.mix((d.thump(120, 55, .10, i), -1), (d.lp(d.burst(.12, 150, 1900, i + 37, .002, 5), 2000), -2), (grains(.8, 120, 500, 3800, i + 140, .4, (.002, .008)), -11, .04)), [])
many("impact/wet", lambda i: d.mix((slap(i, 700, 6000, .012), -4), (f("386226", 0, .18, J(.6, .8)), -3), (d.burst(.2, 900, 8500, i + 41, .004, 4.5), -8, .003), (grains(.6, 60, 1100, 4200, i + 160, .4, (.004, .012)), -13, .05), (d.thump(150, 75, .06, i), -8)), C[:1])
many("impact/flesh", lambda i: d.mix((f(["411743", "360942", "361030", "411743", "423106", "360942"][i] if i != 4 else "361030", [.27, 0, 0, 1.69, 0, 0][i], .22, J(.85, 1.1)), -2), (punch(.22, J(.9, 1.2)), -2), (d.lp(d.burst(.03, 250, 2600, i + 43, .0008), 2600), -4), (d.thump(120, 60, .08, i), -5)), "411743 360942 361030 348243".split())
many("impact/paper", lambda i: d.mix((slap(i, 1200, 9000, .007), -3), (d.burst(.16, 1800, 9000, i + 47, .002, 5), -9), (d.lp(d.burst(.04, 250, 1800, i + 53, .001), 1800), -6), (grains(.45, 26, 1500, 7000, i + 180, .5, (.002, .009)), -14, .05)), [])
many("impact/glass", lambda i: d.mix((slap(i, 2200, 16000, .008), 0), (f(["203374", "203373", "203375"][i % 3], 0, .3, J(.95, 1.2)), -4), (d.modal([J(2100, 2600), J(3900, 4700), J(6900, 8200)], [.14, .1, .05], [1, .7, .4], .2, i + 61), -9), (d.burst(.03, 500, 4000, i + 5, .0003), -7), (grains(.5, 26, 3500, 12000, i + 200), -14, .04)), "203373 203374 203375".split())
many("impact/own_hit", lambda i: d.lp(d.mix((punch(.22, J(.7, .85)), 0), (d.thump(95, 42, .2, i), -1), (d.burst(.02, 300, 3000, i + 71, .0006), -7), (f("360942", 0, .15, .9), -13)), 4200), ["348243", "360942"], n=5)
# ---- near misses
def whizz(i):
    n = int(J(.13, .24) * S); t = np.linspace(-1, 1, n); c0 = J(4200, 6800); k = J(3.0, 6.0); sp = c0 * (1 - .52 * (np.tanh(t * k) + 1) / 2); x = d.noise(n, .3, 400 + i)[:, 0]; y = np.zeros(n); z1 = z2 = 0.0; Q = J(2.5, 5)
    for q in range(n):                      # state-variable band-pass that follows the Doppler shift
        g = 2 * np.sin(np.pi * min(sp[q], 9000) / S); z1 += g * z2; hi = x[q] - z1 - z2 / Q; z2 += g * hi; y[q] = z2
    e = 1 / (1 + (t * J(4, 7)) ** 2) ; e *= np.where(t < 0, 1, np.exp(-t * 1.2)); y = d.col(y / np.abs(y).max() * e); return d.fade(d.mix((y, 0), (d.lp(y, 1200), -4)), .008, .05)
many("impact/whizz", whizz, [], n=7, drive=2)
def crack(i):
    n = int(.0007 * S); w = np.concatenate([np.linspace(1, -1, n), np.zeros(int(.12 * S))]); y = d.mix((d.col(w), 0), (d.burst(.012, 2500, 15000, 500 + i, .0001, 9), -4), (d.burst(.05, 800, 6000, 520 + i, .0005), -13, J(.006, .014)), (d.burst(.09, 400, 3500, 540 + i, .002), -20, J(.02, .04))); return d.hp(y, 350)
many("impact/crack", crack, [], n=6)
def ricochet(i):
    T = J(.45, .95); n = int(T * S); t = np.arange(n) / S; f0 = J(2300, 4300); f1 = f0 * J(.38, .6); fr = f1 + (f0 - f1) * np.exp(-t / (T * J(.3, .6))); wob = 1 + .012 * np.sin(2 * np.pi * J(35, 75) * t * np.exp(-t * .6)); ph = 2 * np.pi * np.cumsum(fr * wob) / S; tone = np.sin(ph) + .35 * np.sin(2.01 * ph + 1) + .12 * np.sin(3.02 * ph)
    am = (.62 + .38 * np.sin(2 * np.pi * np.cumsum(J(55, 90) * np.exp(-t * 1.1)) / S)) * np.exp(-t / (T * .38)) * np.clip(t / .012, 0, 1); hiss = d.bp(d.noise(n, 0, 600 + i), f1 * .8, f0 * 1.5)[:, 0]; tail = d.col((tone * .5 + hiss * .35) * am)
    return d.mix((slap(i, 1500, 12000, .010), 0), (f(["386113", "386109", "386196"][i % 3], [0, 0, .17][i % 3], .3, J(1.0, 1.4)), -6), (d.fade(d.norm_peak(tail, 0), .004, .12), -9, .004))
many("impact/ricochet", ricochet, ["386113", "386109", "386196"], n=7, drive=2)
# ---- casings: single drops on concrete, the other floors are derived from them
x = d.hp(d.load("fsd/337233", ch=1), 700, 2); on = [0.0, 1.37, 3.24, 5.15, 7.50, 9.46, 11.24, 14.19, 16.67, 19.06, 21.40]; drops = [d.trim(x[int(max(0, t - .01) * S):int((t + .95) * S)], -46, .05) for t in on][:9]
drops = [q for q in drops if len(q) > .15 * S]; many("casing/brass_hard", lambda i: d.pitch(drops[i], J(.95, 1.05)), ["337233"], n=8, drive=2)
def contacts(q): return [t for t in d.onsets(q, -30, .03, .002, 5)][:5] or [.002]
def over(q, hit, g, n=4): return d.mix((q, 0), *[(hit(k), g - 5 * k, t) for k, t in enumerate(contacts(q)[:n])])
many("casing/brass_wood", lambda i: over(d.lp(drops[i], 6500, 1) * d.lin(-5), lambda k: d.modal([J(330, 420), J(760, 900), J(1500, 1800)], [.06, .04, .025], [1, .7, .4], .09, i * 5 + k), -21), ["337233"], n=8, drive=2)
many("casing/brass_metal", lambda i: over(drops[i], lambda k: d.modal([J(620, 760), J(1500, 1800), J(2900, 3500), J(5200, 6100)], [.28, .24, .18, .1], [1, .9, .7, .4], .34, i * 5 + k), -24), ["337233"], n=8, drive=2)
many("casing/brass_soft", lambda i: d.mix((d.lp(drops[i][:int(.09 * S)], 2600, 2), 0), (d.lp(d.burst(.03, 200, 1400, i + 81, .002), 1500), -4)), ["337233"], n=6, drive=2)
def hull(i, soft=False):
    t = 0.0; p = []
    for k in range(2 if soft else 4):
        h = d.mix((d.modal([J(560, 720), J(1250, 1600), J(2500, 3100)], [.05, .035, .02], [1, .7, .35], .08, i * 7 + k), 0), (d.burst(.006, 900, 6000, i * 7 + k, .0003), -8), (d.modal([J(4600, 6200)], [.06], [1], .08, i + k), -16)); p.append((h, -6.5 * k, t)); t += J(.09, .16) * .8 ** k
    y = d.mix(*p); return d.lp(y, 1800) if soft else y
many("casing/hull_hard", hull, [], n=8, drive=2); many("casing/hull_soft", lambda i: hull(i, True), [], n=5, drive=2)
# ---- panes
G = [("173601", 0, 2.2), ("173600", 0, 3.0), ("173608", 0, 2.7), ("173611", .05, 2.6), ("173610", 0, 2.5), ("173622", 0, 3.2), ("173585", 0, 2.4), ("173560", 0, 2.8)]
st.put("glass/shatter", [d.fade(d.mix((d.pitch(d.norm_peak(d.hp(d.load("fsd/" + a, t, u, 1), 60), 0), J(.92, 1.06)), 0), (d.burst(.05, 400, 5000, i + 90, .0004), -7), (d.pitch(d.norm_peak(d.load("fsd/" + G[(i + 3) % 8][0], 0, 1.6, 1), 0), 1.12), -11, J(.05, .12))), .0005, .5) for i, (a, t, u) in enumerate(G[:7])], [g[0] for g in G], ceil=-1, drive=3, ogg=False)
many("glass/crack", lambda i: d.mix((slap(i, 2500, 15000, .006), 0), (f(["173600", "173601", "203374", "203373", "389804"][i % 5], [0, 0, 0, 0, .3][i % 5], .16, J(1.0, 1.25), b=.12), -3), (grains(.5, 9, 3000, 9000, i + 220, .6, (.0006, .002)), -12, .05)), "173600 173601 203374 203373 389804".split(), n=5)
D = [("173601", 2.33, .5), ("173610", 2.86, .6), ("173585", 2.03, .4), ("203379", 0, .7), ("203378", .08, .5), ("203380", 0, .46), ("173559", 2.55, .6)]; many("glass/debris", lambda i: f(*D[i], J(.95, 1.1)), [q[0] for q in D], n=7, drive=2)
# ---- bodies, knocks
F = [("346692", .47), ("346693", .79), ("346694", .47), ("346695", .62)]
def fall(i, soft):
    a, t = F[i % 4]; y = d.mix((f(a, t, .7, J(.92, 1.08)), 0), (f("389665", .45, .4, J(.8, 1.0)), -5, J(.10, .2)), (punch(.22, J(.8, 1.0)), -9, J(.03, .07)), (d.lp(d.burst(.25, 400, 4000, i + 95, .03, 4), 4000), -22, .02)); return d.lp(y, 900) if soft else d.mix((y, 0), (f("386226", 0, .12, .6), -15, J(.12, .2)), (d.burst(.03, 300, 2600, i + 99, .001), -12))
many("foley/fall_hard", lambda i: fall(i, False), [q[0] for q in F] + ["389665", "348243", "386226"], n=6); many("foley/fall_soft", lambda i: fall(i, True), [q[0] for q in F] + ["389665", "348243"], n=6)
many("object/knock_wood", lambda i: d.mix((f(["406274", "386223", "386224", "349263", "406274"][i], [0, 0, 0, .27, 0][i], .28, J(.8, 1.0)), 0), (d.thump(170, 95, .05, i), -10)), "406274 386223 386224 349263".split(), n=5)
many("object/knock_metal", lambda i: d.mix((f(["164561", "164562", "369111", "386113", "164561"][i], [.23, .25, .19, 0, .23][i], .5, J(.85, 1.2)), 0), (d.modal([J(300, 380), J(730, 860), J(1500, 1900)], [.3, .22, .15], [1, .7, .5], .35, i), -10)), "164561 164562 369111 386113".split(), n=5)
many("object/knock_ceramic", lambda i: d.mix((d.modal([J(900, 1150), J(2100, 2500), J(3900, 4600)], [.09, .06, .04], [1, .7, .4], .14, i), 0), (f("386226", 0, .12, J(.9, 1.2)), -4)), ["386226"], n=5)
many("object/knock_glass", lambda i: d.mix((d.modal([J(1450, 1750), J(2600, 3100), J(4300, 5100), J(6600, 7800)], [.16, .12, .08, .05], [1, .7, .5, .25], .24, i + 17), 0), (d.modal([J(320, 430)], [.05], [1], .07, i), -5), (d.burst(.004, 1500, 8000, i, .0003), -8)), [], n=5)
many("object/knock_plastic", lambda i: d.mix((d.modal([J(380, 480), J(820, 1000), J(1650, 1950)], [.06, .045, .03], [1, .8, .5], .12, i + 9), 0), (d.burst(.01, 700, 5000, i, .0005), -9), (f("386224", 0, .1, 1.4), -9)), ["386224"], n=5)
many("object/knock_soft", lambda i: d.lp(f("389665", .45, .3, J(.95, 1.3)), 1600), ["389665"], n=5)
many("object/knock_paper", lambda i: d.mix((d.lp(d.burst(.05, 150, 1500, i, .002), 1600), 0), (d.burst(.12, 1200, 7000, i + 7, .008, 4), -14)), [], n=5)
# ---- thrown devices
def can(i, soft): y = d.mix((d.modal([J(780, 900), J(1900, 2200), J(3700, 4200), J(6200, 7000)], [.16, .12, .08, .05], [1, .8, .5, .3], .25, i), 0), (f("386113", 0, .1, J(1.1, 1.3)), -9), (d.thump(220, 130, .04, i), -7)); return d.lp(y[:int(.12 * S)], 1500) if soft else y
many("object/device_hard", lambda i: can(i, False), ["386113"], n=5); many("object/device_soft", lambda i: can(i, True), ["386113"], n=5)
def flash(i):
    a = d.norm_peak(d.cut(d.load("guns/O_21P"), [.43, 3.46, .43][i], .5), 0); b = d.norm_peak(d.cut(d.load("guns/D_32P"), [.70, 5.64, 5.64][i], .3), 0); ir = d.room_ir((6, 8, 3), (.9, .8, .6, .35), seed=70 + i, absorb=.18, late=1.4, length=1.4); y = d.mix((d.pitch(a, .8), 0), (b, -2, .001), (d.thump(90, 30, .45, i, .05), -3), (d.stereo(d.burst(.06, 700, 9000, i + 5, .0003)), -2), (d.stereo(d.burst(.35, 100, 900, i + 6, .001, 5)), -9))
    return d.mix((y, 0), (d.norm_peak(d.convolve(y, ir), 0), -8, .004))
st.put("object/flash", [d.fade(d.mono(flash(i)), .0003, .3) for i in range(3)], ["O_21P", "D_32P"], ceil=-.6, drive=6, ogg=False)
def decoy(i):
    """A clockwork striker in a tin: irregular taps, a dragging scrape and a spring."""
    t = 0.0; p = []
    for k in range([3, 2, 4, 3, 2][i]): p.append((d.mix((f("406274", 0, .12, J(1.1, 1.5)), 0), (d.modal([J(640, 720), J(1500, 1700), J(3000, 3400)], [.12, .1, .06], [1, .8, .5], .2, i * 9 + k), -4)), -3 * (k % 2) - J(0, 3), t)); t += J(.07, .19)
    n = int(.22 * S); scr = d.bp(d.noise(n, .5, i + 700), 500, 3800) * (np.sin(np.linspace(0, np.pi, n)) * (.6 + .4 * np.sin(np.arange(n) / S * 2 * np.pi * J(28, 44))))[:, None]; return d.mix(*p, (d.norm_peak(scr, 0), -13, t))
many("object/decoy", decoy, ["406274"], n=5)
st.close(sys.argv[1] if len(sys.argv) > 1 else None)
