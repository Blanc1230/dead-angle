"""WARD 17 and LEVEL 38: open air, city far below, wind on glazing, machines, and the rare noises of a building at rest.
City, wind, printers and lifts from CC0 takes; ballast, pumps, server whine, creaks and knocks are built from physical models."""
import sys, numpy as np
import dsp as d
from store import Store
S = d.SR; st = Store("amb_site"); r = d.rng(55); J = lambda a, b: r.uniform(a, b)
def src(i, a=0.0, u=None, lo=40, notch=()):
    x = d.hp(d.load(i if "/" in i else "fsd/" + i, a, u, 1), lo)
    for f in notch: x = d.biquad(x, "peak", f, 9, -20)
    return x
def bed(i, dur, seed, a=0.0, u=None, lo=40, grain=1.8, ch=2, even=.8): return d.texture(d.flatten(src(i, a, u, lo), .8, even), dur, seed, grain, ch)
def N(x, g=0.0): return x / np.sqrt((x ** 2).mean()) * d.lin(g - 20)
def swell(n, seed, depth, period=9.0): q = d.rng(seed); t = np.arange(n) / n; y = sum(np.sin(2 * np.pi * (k * t + q.uniform())) / k ** .6 for k in range(1, max(2, int(n / S / period)) + 2)); return d.lin(y / np.abs(y).max() * depth)[:, None]
def loop(name, x, xf=3.0, sources=(), swing=0.0, **k): y = d.loop(x, xf); y = y * swell(len(y), len(name) + 7, swing) if swing else y; st.put(name, [y], sources, ceil=-3, loop=True, ogg=True, quality=.55, **k)
def many(name, fn, n, sources=(), **k): st.put(name, [d.fade(d.hp(fn(i), 35), .002, .12) for i in range(n)], sources, **{"ceil": -2, "drive": 1, "win": .2, **k})
def modes(fr, t60, dur, seed, a=.85): return d.modal([q * r.uniform(.97, 1.03) for q in fr], [t60 * .82 ** k for k in range(len(fr))], [a ** k for k in range(len(fr))], dur, seed, .001)
def lines(n, f, amps, seed=0, wander=0.0): q = d.rng(seed); t = np.arange(n) / S; L = n / S; return d.col(sum(a * np.sin(2 * np.pi * round(f * (k + 1) * L) / L * t + wander * np.sin(2 * np.pi * (1 + k % 3) * t / L + k) + q.uniform(0, 6)) for k, a in enumerate(amps)))
CORR = d.room_ir((2.2, 32, 2.7), (2.1, 1.9, 1.3, .5), 5, absorb=.09, late=2.0, length=2.4, bright=.6); HALL = d.room_ir((9, 14, 4), (1.6, 1.4, 1.0, .4), 6, absorb=.12, late=2.0, length=1.8, bright=.6)
def distant(x, cut, ir=CORR, dry=-9): w = d.mono(d.convolve(x, ir)); w = w / np.abs(w).max() * np.abs(x).max(); return d.lp(d.mix((x, dry), (w, 0, .01)), cut, 2)
T = 45.0; n = int(T * S)
# ---- outside
wind = N(bed("256862", T, 1, 1, 23, 60, 2.6)); calm = N(bed("350578", T, 2, .3, 9.5, 50, 2.0)); road = N(bed("337635", T, 3, 1, 21, 60, 2.4)); town = N(bed("212146", T, 4, 1, 25, 45, 2.6)); night = N(bed("344573", T, 5, 1, 20, 60, 2.6)); fall = N(d.lp(d.noise(n, 1.7, 6, 2), 170))
C = ["256862", "350578", "337635", "212146", "344573"]
over = d.lp(calm, 1500) * d.lin(-4) + d.lp(town, 900) * d.lin(-5) + d.lp(road, 600) * d.lin(-8) + fall * d.lin(-10); loop("ambience/overcast_open", over, sources=C, swing=2.0, rate=16000); loop("ambience/overcast_closed", d.lp(over, 300, 2), sources=C, swing=1.5, rate=12000)
high = d.lp(town, 1300, 1) * d.lin(-3) + d.lp(night, 1000) * d.lin(-5) + d.lp(road, 800) * d.lin(-6) + d.lp(wind, 1100) * d.lin(-6) + fall * d.lin(-6); loop("ambience/city_open", high, sources=C, swing=2.2, rate=24000)
panes = N(sum(bed(i, T, 20 + k, .5, None, 45, 2.4) for k, i in enumerate(["182910", "182908", "182912"]))); loop("ambience/city_closed", d.lp(high, 380, 2) * d.lin(-1) + d.lp(panes, 520) * d.lin(-5), sources=C + ["182910", "182908", "182912"], swing=2.4, rate=16000)
loop("ambience/city_deep", d.lp(high, 150, 2), sources=C, swing=1.5, rate=8000); loop("ambience/loop_city_opening", d.mono(d.hp(high, 180) + d.lp(wind, 2200) * d.lin(-5))[:int(20 * S)], 2.5, C, 1.5, rate=24000)
# ---- office air and machines
off = N(bed("329546", 34, 31, 1, 16, 80, 1.6)); duct = N(bed("362431", 34, 32, .3, 11, 70, 1.6)); pc = N(bed("269744", 34, 33, .2, 4.8, 80, 1.2)); L = 34.0
loop("ambience/tone_office", d.lp(d.biquad(duct, "peak", 420, .8, 2), 2100, 1) + d.lp(off, 1500) * d.lin(-13) + N(d.lp(d.noise(int(L * S), 1.5, 34, 2), 500)) * d.lin(-4), sources=["362431", "329546"], swing=.5, rate=16000)
srv = N(bed("332438", 34, 35, 1, 11, 90, 1.3)); m = int(31 * S)
def whine(m, seed): return N(sum(lines(m, f, [1, .3, .12], seed + k, .6) * a for k, (f, a) in enumerate([(233, 1), (467, .8), (1168, .5), (2336, .28), (4672, .1)])))
room = d.loop(d.hp(off, 150) * d.lin(-1) + pc * d.lin(-5) + srv * d.lin(-8) + N(d.bp(d.noise(int(34 * S), .8, 36, 2), 180, 7000, 1)) * d.lin(-2), 3.0)[:m]; room = room + np.hstack([whine(m, 1), whine(m, 9)]) * d.lin(-15); st.put("ambience/tone_server", [room * swell(m, 5, .4)], ["329546", "269744", "332438"], ceil=-3, loop=True, ogg=True, quality=.55)
g = int(13 * S); rack = d.loop(d.mono(off[:int(15 * S)] + d.hp(pc[:int(15 * S)], 200) * d.lin(-3)), 2.0)[:g]; st.put("ambience/loop_server", [d.hp(rack, 160) + whine(len(rack), 4) * d.lin(-12)], ["329546", "269744"], ceil=-3, loop=True, ogg=True)
loop("ambience/loop_computer", d.lp(N(bed("329546", 14, 41, 1, 16, 90, 1.5, 1)), 3500), 2.0, ["329546"], rate=16000)
k = int(12 * S); st.put("ambience/loop_printer", [N(lines(k, 120, [1, .5, .3, .35, .1, .2], 2)) * d.lin(-7) + N(d.loop(d.bp(d.noise(k + 2 * S, .6, 43), 300, 3200, 1), 2.0)) * d.lin(-6)], (), ceil=-3, loop=True, rate=16000)
# ---- fluorescent tubes: twice the mains with a sharp edge, plus the ticks of a failing starter
t = np.arange(k) / S; edge = np.abs(np.sin(2 * np.pi * 60 * t)) ** 7; buzz = d.bp(d.col(d.noise(k, 0, 44)[:, 0] * edge), 1400, 7500); st.put("ambience/loop_ballast", [N(lines(k, 120, [1, .7, .55, .5, .3, .35, .2, .25, .1, .16, .08, .1], 3)) + N(buzz) * d.lin(-14)], (), ceil=-3, loop=True, rate=24000)
def btick(i):
    h = int(J(.05, .16) * S); q = np.arange(h) / S; z = np.sign(np.sin(2 * np.pi * 120 * q)) * np.exp(-q / .05); return d.mix((d.modal([J(2100, 2700), J(4100, 5200), J(7200, 8800)], [.03, .02, .012], [1, .7, .5], .05, i, .0003), 0), (d.burst(.004, 1500, 9000, i, .0002), -4), (d.bp(d.col(z), 240, 3800), -17, .004), (d.modal([J(2500, 3000)], [.02], [1], .03, i + 5), -7, J(.02, .06)))
many("ambience/ballast_tick", btick, 9, ceil=-1.5)
# ---- pumps and lifts
def pump(sec, seed): m = int(sec * S); q = np.arange(m) / S; beat = .55 + .45 * np.sin(2 * np.pi * round(1.15 * sec) / sec * q); hum = lines(m, 49.5, [1, .8, .3, .45, .12, .2], seed, .4) * beat[:, None]; return N(d.lp(np.vstack([hum[-S:], hum]), 420)[S:]) + N(d.loop(d.bp(d.noise(m + 2 * S, 1.2, seed), 60, 700, 1), 2.0) * beat[:, None]) * d.lin(-7)
st.put("ambience/loop_pump", [pump(13.0, 6)], (), ceil=-3, loop=True, rate=12000); ride = d.load("commons/Hydraulic_elevator_ride.ogg", 14, 20, 1); loop("ambience/loop_lift", d.lp(N(d.texture(d.flatten(d.hp(ride, 40)), 15, 45, 2.0, 1)), 900), 2.0, ["Hydraulic_elevator_ride"], rate=12000)
def liftmotor(i):
    a, u = [(12.0, 9.0), (18.0, 10.0), (52.0, 9.5)][i]; x = d.fade(d.hp(d.load("commons/Hydraulic_elevator_ride.ogg", a, u, 1), 40), 2.2, 2.6); clunk = d.mix((d.thump(95, 52, .2, i), 0), (modes([140, 310, 520], .3, .4, i), -8)); return distant(d.mix((d.norm_peak(x, 0), -4, .4), (clunk, -4), (clunk, -6, .4 + len(x) / S - .3)), 480, HALL)
many("ambience/lift_motor", liftmotor, 3, ["Hydraulic_elevator_ride"], ogg=True, win=.4)
# ---- water
tap = N(bed("108466", 14, 46, 2.9, 6.4, 150, .9, 1, 1.0)); loop("ambience/loop_tap", tap, 2.0, ["108466"])
def drop(i, k=0): x = d.hp(d.load("fsd/" + ["166315", "166316"][(i + k) % 2], ch=1), 150); return d.pitch(d.norm_peak(d.trim(x, -40, .06), 0), J(.78, 1.25))
many("ambience/drip", lambda i: distant(drop(i), 5200, d.room_ir((3, 4, 2.7), (1.2, 1.1, .9, .5), 60 + i, absorb=.08, late=1.5, length=1.2), -2), 6, ["166315", "166316"])
y = np.zeros((int(16 * S), 1)); at = .6
while at < 15.2: x = drop(int(at * 10)) * d.lin(-J(0, 7)); o = int(at * S); y[o:o + len(x)] += x[:len(y) - o]; at += J(1.1, 2.3)
yy = np.vstack([y, np.zeros((2 * S, 1))]); w = d.mono(d.convolve(yy, d.room_ir((3, 4, 2.7), (1.1, 1.0, .8, .4), 70, absorb=.08, late=1.5, length=1.2))); w = w[:len(yy)] / np.abs(w).max(); yy = yy + w * .45; yy[:2 * S] += yy[len(y):len(y) + 2 * S]; st.put("ambience/loop_drip", [yy[:len(y)]], ["166315", "166316"], ceil=-3, loop=True, ogg=True)
# ---- plastic sheeting
PL = [("345567", 1.0), ("345567", 5.2), ("152983", 1.2), ("389667", 3.0), ("344552", 4.0), ("345567", 9.5)]
def sheet(i, u=None): q, a = PL[i % len(PL)]; u = u or J(.8, 1.5); x = d.fade(d.hp(d.load("fsd/" + q, a, u, 1), 160), .25, u * .6); e = d.bp(d.noise(len(x), .9, i + 80), 120, 1600); return d.lp(d.norm_peak(x, 0) + d.fade(e / np.abs(e).max() * .3, .3, .5), 4200, 1)
many("ambience/plastic", lambda i: distant(sheet(i), 3600, HALL, -4), 6, ["345567", "152983", "389667", "344552"], win=.4); pz = np.zeros((int(18 * S), 1)); at = .2
for q in range(9): x = sheet(q, 1.6) * d.lin(-J(2, 12)); o = int(at * S); pz[o:o + len(x)] += x[:len(pz) - o]; at += J(1.2, 2.2)
loop("ambience/loop_plastic", pz + N(d.bp(d.noise(len(pz), 1.4, 90), 90, 900)) * d.lin(-26) * np.abs(pz).max() * 4, 2.0, ["345567", "152983", "389667", "344552"])
# ---- structure: knocks, creaks, ticks
PI = ["369081", "369082", "369094", "369086", "369088"]
def pipe(i):
    x = d.norm_peak(d.trim(d.hp(d.load("fsd/" + PI[i % 5], ch=1), 70), -40, .1), 0); p = [(d.pitch(x, J(.55, .8)), 0, 0)]
    for q in range(r.integers(0, 3)): p.append((d.pitch(x, J(.5, .85)), -4 - 3 * q, J(.25, .9) + .4 * q))
    return distant(d.mix(*p, (modes([88, 176, 301, 470], .8, .9, i), -9)), 1100)
many("ambience/pipe_knock", pipe, 7, PI)
many("ambience/far_door", lambda i: distant(d.mix((d.load(d.os.path.join(d.OUT, "door", ["metal_close_01", "hospital_slam_02", "metal_close_03", "wood_slam_02", "hospital_close_03"][i] + ".wav"), ch=1), 0)), [620, 800, 560, 700, 900][i], CORR, -14), 5, ["48980", "324509", "324508", "406625"], ogg=False)
def creak(i, f0, dur, steps):
    """Stick-slip: a slowing train of tiny slips that excites the modes of a beam."""
    m = int(dur * S); x = np.zeros(m); t = .02; k = 0
    while t < dur * .8 and k < steps: x[int(t * S)] = J(.3, 1) * np.sin(np.pi * min(t / (dur * .8), 1)) ** .5; t += J(.8, 1.25) * (dur * .8 / steps) * (1 + 1.2 * t / dur); k += 1
    z = np.zeros((m, 1))
    for q, (f, a, b) in enumerate([(f0, 1, 9), (f0 * 1.62, .7, 11), (f0 * 2.41, .5, 13), (f0 * 3.9, .25, 14), (f0 * 6.2, .1, 14)]): z += d.biquad(d.col(x), "band", f * J(.95, 1.05), b) * a
    return d.norm_peak(z, 0)
many("ambience/timber", lambda i: d.mix((creak(i, J(260, 420), J(.35, .9), int(J(26, 64))), -5, .03), (d.modal([J(190, 260), J(430, 560), J(900, 1150)], [.09, .06, .04], [1, .7, .4], .14, i), 0 if i % 2 else -6), (d.thump(120, 80, .05, i), -8)), 7)
many("ambience/steel_creak", lambda i: distant(d.mix((creak(i + 20, J(95, 170), J(1.0, 2.2), int(J(55, 130))), 0), (d.lp(d.pitch(src("104096", .1, .75, 180), J(.24, .32)), 500), -13)), 750, HALL, -3), 6, ["104096"], win=.4, ogg=False)
many("ambience/glass_tick", lambda i: d.mix((d.modal([J(1700, 2300), J(3300, 4100), J(5600, 6800)], [.06, .05, .03], [1, .6, .35], .1, i + 3), 0), (d.modal([J(150, 210), J(290, 380)], [.2, .15], [1, .6], .25, i), -7)), 6)
def pane(i): m = int(J(2.2, 3.6) * S); e = (np.sin(np.linspace(0, np.pi, m)) ** 2)[:, None]; x = d.noise(m, .8, i + 110) * e; return d.fade(sum(d.biquad(x, "band", f * J(.96, 1.04), 38) * a for f, a in ((61, 1), (97, .9), (143, .6), (212, .4), (304, .2))) + d.bp(x, 60, 500) * .02, .3, .8)
many("ambience/glass_resonance", pane, 5, win=.4, ogg=False)
GU = [("182910", 1), ("182908", 1), ("182911", .5), ("182921", 1), ("204347", .5), ("182902", 1)]
def gust(i): q, a = GU[i]; x = src(q, a, None, 45); u = min(len(x) / S, J(4, 6.5)); x = x[:int(u * S)]; return d.lp(x * (np.sin(np.linspace(0, np.pi, len(x))) ** 1.6)[:, None], 1400, 1)
many("ambience/gust", gust, 6, [q for q, _ in GU], win=.4, ogg=True)
many("ambience/printer_wake", lambda i: d.lp(d.fade(src("145265", [0, .9, 6.6][i], [1.6, 1.8, 1.9][i], 90), .05, .7), 5000, 1), 3, ["145265"], win=.4, ogg=False)
many("ambience/fridge_click", lambda i: d.mix((d.modal([J(700, 900), J(1500, 1900), J(3100, 3700)], [.03, .02, .012], [1, .8, .5], .06, i), 0), (d.thump(74, 58, .28, i), -4, .02), (d.lp(d.burst(.3, 50, 300, i, .01, 4), 300), -10, .02)), 4)
many("ambience/vent_tick", lambda i: d.mix((modes([J(480, 640), J(1050, 1350), J(1900, 2500)], .12, .2, i), 0), (modes([J(520, 700), J(1200, 1500)], .1, .16, i + 9), -7, J(.09, .35))), 6)
fire = np.zeros((int(16 * S), 1))
for q in range(420): t0 = J(0, 15.6); h = int(J(.0015, .012) * S); o = int(t0 * S); fire[o:o + h, 0] += d.rng(q).standard_normal(h) * np.exp(-np.arange(h) / h * 5) * J(.05, 1) ** 3
loop("ambience/loop_fire", d.bp(fire, 500, 7000, 1) / np.abs(fire).max() + N(d.bp(d.noise(len(fire), 1.3, 120), 50, 700)) * d.lin(-13), 2.0, (), 1.5)
st.close(sys.argv[1] if len(sys.argv) > 1 else None)
