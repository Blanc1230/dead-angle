"""THE RESIDENCE: rain in the open, behind glazing and deep in the house, gutters, leaves, thunder, room tones, fridge, vent."""
import sys, numpy as np
import dsp as d
from store import Store
S = d.SR; st = Store("amb_storm"); r = d.rng(41); J = lambda a, b: r.uniform(a, b)
HUM = {"398741": (120.1,), "431603": (120.1, 58.6), "219489": (99.6, 199.2), "201911": (48.3, 99.6, 199.2)}   # mains of the place where it was recorded
def src(i, a=0.0, u=None, lo=40):
    x = d.hp(d.load(i if "/" in i else "fsd/" + i, a, u, 1), lo)
    for f in HUM.get(i, ()): x = d.biquad(x, "peak", f, 9, -20)
    return x
def bed(i, dur, seed, a=0.0, u=None, lo=40, grain=1.4, ch=2): return d.texture(d.flatten(src(i, a, u, lo), .8, .8), dur, seed, grain, ch)
def N(x, g=0.0): return x / np.sqrt((x ** 2).mean()) * d.lin(g - 20)
def swell(n, seed, depth, period=11.0):
    """Slow, loopable weather: a sum of sines whose periods divide the loop."""
    q = d.rng(seed); t = np.arange(n) / n; y = sum(np.sin(2 * np.pi * (k * t + q.uniform())) / k ** .7 for k in range(1, max(2, int(n / S / period)) + 2)); return d.lin(y / np.abs(y).max() * depth)[:, None]
def loop(name, x, xf=3.0, sources=(), swing=0.0, **k): y = d.loop(x, xf); y = y * swell(len(y), len(name), swing) if swing else y; st.put(name, [y], sources, ceil=-3, loop=True, ogg=True, quality=.55, **k)
T = 43.0
wide = N(bed("398741", T, 1, .6, 22, 120)); hiss = N(bed("431603", T, 2, 1.0, 14, 300)); body = N(bed("433614", T, 3, .5, 22, 90)); sill = N(bed("427549", T, 4, 3, 13, 160)); drops = N(bed("394934", T, 5, .5, 12.8, 500, .7)); tarp = N(bed("141440", T, 6, 1, 19, 200, .9))
rumble = N(d.lp(d.noise(int(T * S), 1.7, 7, 2), 160)); outside = wide * d.lin(-3) + d.lp(body, 6000) * d.lin(-5) + d.hp(hiss, 900) * d.lin(-4) + sill * d.lin(-7) + tarp * d.lin(-15) + rumble * d.lin(-12)
loop("ambience/rain_open", outside, sources="398741 431603 433614 427549 141440".split(), swing=1.2)
pane = N(d.texture(d.flatten(src("commons/Rain_against_the_window.ogg", 3, 74, 300), 1.0, .6), T, 8, 1.6)); taps = N(d.hp(pane, 1400))
closed = d.lp(d.biquad(outside, "high", 700, .6, -16), 1500, 2) + d.lp(pane, 5000, 1) * d.lin(-4) + taps * d.lin(-10); loop("ambience/rain_closed", closed, sources="398741 431603 433614 427549 Rain_against_the_window".split(), swing=1.6)
loop("ambience/rain_deep", d.lp(outside, 210, 3) + rumble * d.lin(-9), sources=["398741", "433614"], swing=1.5, rate=8000)
loop("ambience/loop_rain_opening", d.mono(d.hp(outside, 260))[:int(19 * S)], 2.5, "398741 431603 433614 427549".split())
gut = N(bed("398742", 22, 9, 1.5, 22, 60, 1.1, 1)); loop("ambience/loop_gutter", d.biquad(gut, "peak", 190, 1.2, 3) + N(d.texture(src("398742", 6, 12, 900), 22, 10, .5, 1)) * d.lin(-8), 2.5, ["398742"])
leaf = d.hp(N(bed("394934", 22, 11, .5, 12.8, 700, .45, 1)), 1100) + N(d.texture(src("141440", 1, 19, 1200), 22, 12, .35, 1)) * d.lin(-3); loop("ambience/loop_foliage", d.lp(leaf, 7000, 1), 2.5, ["394934", "141440"])
loop("ambience/loop_glass_rain", d.hp(N(d.texture(src("commons/Rain_against_the_window.ogg", 5, 70, 500), 22, 13, 1.2, 1)), 700), 2.5, ["Rain_against_the_window"])
# ---- thunder: single rolls cut from CC0 takes; near = first hit kept, far = dulled, long
def roll(i, a, u, p, cut, atk, rel, dn=None):
    x = src(i, a, u, 24)
    if dn: x = d.denoise(x, src(i, *dn, 24), 1.0, -18, 4096)
    return d.fade(d.lp(d.pitch(x, p), cut, 2), atk, rel)
near = [roll("427551", .5, 9.5, .95, 2600, .15, 4.5, (15.5, 2.5)), roll("341947", 5.7, 9.0, .92, 2200, .08, 4, (0, 4)), roll("434352", 5.0, 8.0, .9, 3000, .04, 4, (0, 4)), d.mix((roll("434352", 17.0, 8.5, .88, 3000, .03, 4, (0, 4)), 0), (d.fade(d.lp(d.noise(int(7 * S), 1.9, 4)[:, :1], 90), 1.2, 4) * .02, 0))]
st.put("ambience/thunder_near", near, "427551 341947 434352".split(), ceil=-1.5, drive=2, win=.4, ogg=True)
far = [roll("414064", .3, 15, .82, 650, .5, 6), roll("399326", 7.5, 12, .85, 600, .8, 6, (.8, 4)), roll("399327", 2.0, 16, .86, 600, .8, 7, (22, 2.5)), roll("427551", 9.0, 8, .8, 500, 1.0, 4, (15.5, 2.5)), roll("341947", 5.5, 16, .72, 420, .9, 8, (0, 4)), roll("414064", 4.5, 11, .74, 480, .8, 6)]
st.put("ambience/thunder_far", far, "414064 399326 399327 427551 341947".split(), ceil=-2, drive=1, win=.4, ogg=True)
# ---- room tones: what is left when nothing moves. Air, mains, structure.
def mains(n, f, amps, ch=2, seed=0): q = d.rng(seed); t = np.arange(n) / S; return np.stack([sum(a * np.sin(2 * np.pi * round(f * (k + 1) * n / S) / (n / S) * t + q.uniform(0, 6)) for k, a in enumerate(amps)) for _ in range(ch)], 1)
def tone(name, air, color, lo, hi, hum=None, hum_db=-20, extra=None, src_ids=(), L=31.0, xf=3.0, swing=.6, rate=None):
    n = int(L * S); y = d.loop(d.bp(d.noise(int((L + xf) * S), color, len(name) * 3 + 1, 2), lo, hi, 1), xf)[:n]; y = N(y) * d.lin(air)
    if extra is not None: y = y + d.loop(extra, xf)[:n]
    if hum: y = y + N(mains(n, 60, hum, 2, 3)) * d.lin(hum_db)
    st.put(name, [y * swell(n, len(name) + 3, swing)], src_ids, ceil=-3, loop=True, ogg=True, quality=.5, rate=rate)
vent = N(bed("362431", 34, 21, .3, 11, 60)); tone("ambience/tone_home", 0, 1.6, 40, 900, [.2, 1, .1, .35], -27, d.lp(vent, 700) * d.lin(-6), ["362431"], rate=16000)
tone("ambience/tone_soft", 0, 1.9, 35, 420, [.2, 1], -30, rate=12000); tone("ambience/tone_empty", 0, 2.1, 30, 260, rate=12000)
fan = N(bed("219489", 34, 22, 3, 15, 40)); tone("ambience/tone_plant", -5, 1.5, 40, 1400, [.3, 1, .2, .6, .1, .3], -13, d.lp(fan, 1100) * d.lin(-8) + d.lp(vent, 900) * d.lin(-7), ["219489", "362431"], swing=.4, rate=16000)
air = N(bed("273620", 34, 23, 1, 14.5, 60)); old = N(bed("201911", 34, 24, 0, 5.4, 50, 1.3)); tone("ambience/tone_ward", -2, 1.5, 45, 1300, [.15, 1, .15, .5, .1, .3], -20, d.lp(old, 800) * d.lin(-6) + d.lp(air, 1300) * d.lin(-14), ["201911", "273620"], rate=16000)
tone("ambience/tone_corridor", -2, 1.4, 60, 1700, [.1, 1, .2, .7, .2, .5, .1, .3], -13, d.biquad(d.lp(old, 1100), "peak", 170, 3, 5) * d.lin(-6), ["201911"], rate=16000)
# ---- positional loops of this house and the ward
loop("ambience/loop_vent", d.mono(d.lp(bed("362431", 14, 25, .3, 11, 90, 1.4, 1), 3200, 1)), 2.0, ["362431"], rate=24000); loop("ambience/loop_fridge", d.lp(bed("413566", 14, 26, .2, 15, 45, 2.0, 1), 1800, 1), 2.0, ["413566"], rate=16000)
st.close(sys.argv[1] if len(sys.argv) > 1 else None)
