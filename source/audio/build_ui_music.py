"""Interface clicks, the menu piece, mission-end tones, heartbeat and tinnitus. Everything here is synthesised."""
import sys, numpy as np
import dsp as d
from store import Store
S = d.SR; st = Store("ui_music"); r = d.rng(12); J = lambda a, b: r.uniform(a, b)
# ---- interface: small dry mechanical contacts, like a camera dial and a well-made switch. No pitch, no tail.
def tap(i, body, bright, dur=.028, second=None):
    y = d.mix((d.modal([body * J(.97, 1.03), body * 2.71, body * 4.9], [dur, dur * .6, dur * .35], [1, .5, .25], dur * 1.3, i, .0004), 0), (d.burst(.0035, bright, bright * 3.2, i + 50, .0001, 9), -5))
    if second: y = d.mix((y, 0), (tap(i + 7, body * 1.18, bright * 1.1, dur * .8), second[0], second[1]))
    return d.fade(d.hp(y, 180), .0002, .01)
st.put("ui/move", [tap(i, 1150, 2600, .012) for i in range(5)], ceil=-3); st.put("ui/tick", [tap(i + 10, 1750, 3400, .009) for i in range(5)], ceil=-3)
st.put("ui/select", [tap(i + 20, 620, 1900, .030, (-6, .034 + i * .002)) for i in range(4)], ceil=-3); st.put("ui/back", [tap(i + 30, 480, 1500, .026, (3, .028 + i * .002)) for i in range(4)], ceil=-3)
st.put("ui/error", [d.mix((d.lp(tap(i + 40, 260, 900, .05), 1800), 0), (d.lp(tap(i + 44, 240, 900, .05), 1600), -2, .085)) for i in range(3)], ceil=-3)
st.put("ui/start", [d.mix((tap(60, 330, 1300, .05, (0, .055)), 0), (d.thump(120, 62, .22, 3), -5, .055), (d.convolve(tap(61, 330, 1300, .05), d.room_ir((5, 7, 3), (.8, .7, .5, .3), 5, late=1.5, length=.9)), -14, .055))], ceil=-2)
# ---- tones for the menu and the end of a mission: a struck, felted string in a large concrete room
def string(f, dur, seed, soft=1.0):
    """Additive piano-like tone: slightly stretched partials, two detuned strings, hammer felt as a gentle low-pass."""
    q = d.rng(seed); n = int(dur * S); t = np.arange(n) / S; y = np.zeros((n, 2)); B = 0.00042
    for k in range(1, 15):
        fk = f * k * np.sqrt(1 + B * k * k)
        if fk > 7000: break
        a = np.exp(-k * .42 * soft) * (1 if k % 7 else .3); T = 7.5 / (1 + k * .55) * (220 / f) ** .4
        for s in (-1, 1):
            w = 2 * np.pi * fk * (1 + s * 0.00034 * q.uniform(.6, 1.4)); v = a * np.sin(w * t + q.uniform(0, 6.28)) * (.75 * np.exp(-t / (T * .35)) + .25 * np.exp(-t / T)); pan = .5 + s * .13 + (k % 3 - 1) * .06; y[:, 0] += v * np.sqrt(1 - pan); y[:, 1] += v * np.sqrt(pan)
    y *= np.clip(t / .006, 0, 1)[:, None]; felt = d.lp(d.noise(int(.05 * S), 1, seed)[:, :1], 500) * np.exp(-np.arange(int(.05 * S)) / S / .012)[:, None]; return d.mix((y, 0), (felt, -24))
HALL = d.room_ir((14, 22, 7), (4.6, 4.0, 2.7, 1.1), 9, absorb=.1, late=2.2, length=5.2, bright=.5)
def wet(y, dry=-4, w=-9): z = d.convolve(y, HALL); return d.mix((y, dry), (z / np.abs(z).max() * np.abs(y).max(), w, .02))
def note(m): return 440 * 2 ** ((m - 69) / 12)
def pad(freqs, dur, seed):
    """Bowed-metal drone: partials drift in level independently, so nothing ever repeats exactly."""
    q = d.rng(seed); n = int(dur * S); t = np.arange(n) / S; y = np.zeros((n, 2))
    for f in freqs:
        for k, a in ((1, 1), (2, .32), (3, .14), (5, .05)):
            for c in (0, 1):
                m = max(1, round(dur * q.uniform(.03, .07))); m2 = max(1, round(dur * q.uniform(.05, .11))); lfo = .5 + .32 * np.sin(2 * np.pi * m * t / dur + q.uniform(0, 6.28)) + .18 * np.sin(2 * np.pi * m2 * t / dur + q.uniform(0, 6.28)); cyc = round(f * k * (1 + q.uniform(-.0009, .0009)) * dur); y[:, c] += a * lfo * np.sin(2 * np.pi * cyc * t / dur + q.uniform(0, 6.28))
    return y / np.abs(y).max()
# menu: 96 s, D minor without a melody; single notes far apart over a drone. Loops without a seam because every part is periodic or wrapped.
T = 96.0; n = int(T * S); y = pad([note(26), note(38), note(45)], T, 3) * d.lin(-13); p2 = pad([note(57), note(60), note(64)], T, 4) * d.lin(-27); y += p2; air = d.noise(n, 1.4, 5, 2); air = d.bp(np.vstack([air[-S:], air]), 150, 1500)[S:]; y += air / np.abs(air).max() * d.lin(-33)
SCORE = [(2.0, 62, -8), (7.5, 57, -12), (14.0, 65, -10), (22.5, 64, -9), (23.1, 45, -12), (33.0, 69, -13), (39.0, 62, -9), (46.5, 60, -10), (47.0, 41, -12), (57.0, 64, -12), (63.5, 57, -9), (72.0, 65, -13), (72.4, 58, -11), (81.0, 62, -11), (88.0, 50, -10)]
notes = np.zeros((n + int(16 * S), 2))
for i, (t, m, g) in enumerate(SCORE): x = string(note(m), 9.0, 100 + i, 1.15); x = wet(x / np.abs(x).max()); o = int(t * S); notes[o:o + len(x)] += x[:len(notes) - o] * d.lin(g)
y += notes[:n]; y[:len(notes) - n] += notes[n:]; st.put("music/menu", [y], ceil=-3, loop=True, rate=24000)
def ending(ms, gap, seed):
    p = []
    for i, m in enumerate(ms): x = string(note(m), 4.0, seed + i, 1.25); p.append((x / np.abs(x).max(), -3 - 2 * i, i * gap))
    return d.fade(wet(d.mix(*p))[:int(6.5 * S)], .002, 3.5)
st.put("music/success", [ending([50, 57, 62], .55, 300)], ceil=-3, ogg=True); st.put("music/failure", [ending([38, 45, 46], .8, 330)], ceil=-3, ogg=True)
# ---- the body
def heart(i):
    a = d.lp(np.tanh(d.thump(82, 50, .16, i, .02) * 2.2), 420); b = d.lp(np.tanh(d.thump(104, 66, .11, i + 9, .015) * 2.2), 480); return d.fade(d.mix((a, 0), (d.lp(d.burst(.05, 60, 300, i, .006), 260), -12), (b, -5, .29 + J(-.012, .012)), (d.lp(d.burst(.04, 60, 300, i + 5, .006), 260), -16, .29)), .004, .05)
st.put("voice/heartbeat", [heart(i) for i in range(4)], ceil=-2)
n = 8 * S; t = np.arange(n) / S; ring = np.zeros((n, 2))
for f, a in ((5870, 1.0), (5883, .7), (7310, .35), (4420, .18)):
    for c in (0, 1): ring[:, c] += a * np.sin(2 * np.pi * round((f + c * 3) * 8) / 8 * t + c) * (.85 + .15 * np.sin(2 * np.pi * round(8 * (.25 + .125 * c)) / 8 * t))
st.put("voice/tinnitus", [ring], ceil=-9, loop=True, rate=24000)
st.close(sys.argv[1] if len(sys.argv) > 1 else None)
