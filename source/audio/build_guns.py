"""Weapon reports. Each shot = recorded near report + body from a second perspective + synthesised low thump + action noise.
Tails are the same report convolved with the impulse responses of five kinds of room and an open yard, and are played separately."""
import sys, numpy as np
import dsp as d
from store import Store
S = d.SR; L = d.load
def shot(path, t, dur, pre=0.003, b=None): return d.cut(L(path, max(0, t - 0.05), dur + 0.1), 0.05 if t > 0.05 else t, dur, pre, 0.0008, b)
def shape(x, hold, rel):
    """Keeps the first `hold` seconds, then lets the recording fade so that the room tails can take over."""
    t = np.arange(len(x)) / S; return d.col(x) * np.where(t < hold, 1, np.exp(-(t - hold) / rel))[:, None]
SRC = {
    "tern9": dict(near=[("guns/X_43", 1.77), ("guns/X_43", 5.80), ("guns/X_43", 10.37), ("guns/X_45", 0.82), ("guns/X_45", 4.60), ("guns/X_47", 0.98)],
                  body=[("guns/X_29", t) for t in (7.60, 26.89, 38.75, 43.73, 49.35, 53.55)], mech=[("guns/Q_0", t) for t in (0.32, 1.57, 3.05, 4.10, 5.29, 6.31)]),
    "halden6": dict(near=[("guns/D_32P", 0.70), ("guns/D_32P", 5.64), ("guns/D_31", 0.50), ("guns/D_31", 7.17), ("guns/D_31", 12.55), ("guns/D_32P", 0.70)],
                    body=[("guns/D_27", t) for t in (0.50, 4.78, 10.16, 0.50, 4.78, 10.16)], mech=[("guns/D_13", 0.33), ("guns/D_13", 1.23), ("guns/D_11", 0.42), ("guns/D_8", 0.78), ("guns/D_14", 0.73), ("guns/D_13", 1.23)]),
    "kitec": dict(near=[("guns/T_27P", 0.95), ("guns/T_27P", 4.97), ("guns/D_32P", 0.70), ("guns/T_27P", 0.95), ("guns/T_27P", 4.97), ("guns/D_32P", 5.64)],
                  body=[("guns/G_31P", t) for t in (0.31, 3.50, 6.72, 0.31, 3.50, 6.72)], mech=[("guns/D_11", 0.42), ("guns/D_13", 0.33), ("guns/D_8", 0.78), ("guns/D_13", 1.23), ("guns/D_14", 0.73), ("guns/D_11", 0.42)]),
    "orsk12": dict(near=[("guns/O_21P", 0.43), ("guns/O_21P", 3.46), ("guns/H_21P", 0.46), ("guns/H_21P", 3.07), ("guns/O_21P", 0.43), ("guns/H_21P", 3.07)],
                   body=[("guns/O_18", t) for t in (1.48, 21.6, 1.48, 21.6, 1.48, 21.6)], mech=None),
    "lode9": dict(near=[("guns/X_39P", 1.40), ("guns/X_39P", 6.44), ("guns/X_39P", 10.66), ("guns/X_41", 1.00), ("guns/X_41", 4.91), ("guns/X_41", 9.00)],
                  body=[("guns/X_30", t) for t in (1.38, 5.54, 1.38, 5.54, 1.38, 5.54)], mech=[("guns/X_15", 0.68), ("guns/X_17", 1.16), ("guns/X_11", 0.77), ("guns/X_15", 0.68), ("guns/X_9", 3.00), ("guns/X_17", 1.16)]),
}
FAR = {"tern9": [("guns/T_20", 1.03), ("guns/T_20", 4.48), ("guns/X_42", 4.96), ("guns/X_42", 0.93)], "halden6": [("guns/D_24P", 0.55), ("guns/D_24P", 3.91), ("guns/D_25", 0.74), ("guns/D_25", 4.22)],
       "kitec": [("guns/T_17P", 0.86), ("guns/T_17P", 4.25), ("guns/G_20P", 2.26), ("guns/D_25", 4.22)], "orsk12": [("guns/O_17P", 0.69), ("guns/O_17P", 3.71), ("guns/H_16P", 0.60), ("guns/H_16P", 4.12)], "lode9": [("guns/X_31P", 1.08), ("guns/X_31P", 5.24), ("guns/X_30", 1.38), ("guns/G_20P", 5.26)]}
def report(w, i, wide=True):
    """One complete dry shot, about 0.4 s."""
    s = SRC[w]; r = d.rng(hash_(w) + i); n = d.norm_peak(shot(*s["near"][i], 0.45), 0); b = d.norm_peak(shot(*s["body"][i], 0.45), 0); p = 1 + r.uniform(-0.018, 0.018); n, b = d.pitch(n, p), d.pitch(b, 1 + r.uniform(-0.03, 0.03))
    m = d.norm_peak(d.hp(shot(*s["mech"][i], 0.16, 0.004, 0.06), 180), 0) if s["mech"] else np.zeros((10, 2))
    if w == "tern9":
        n = shape(d.lp(d.biquad(n, "high", 7000, 0.7, -7), 11000, 1), 0.012, 0.022); b = shape(d.lp(b, 7000), 0.03, 0.05); gas = d.stereo(d.burst(0.055, 700, 5200, 40 + i, 0.001)); gas = np.stack([gas[:, 0], np.roll(d.burst(0.055, 700, 5200, 90 + i, 0.001)[:, 0], 9)], 1)
        y = d.mix((n, -5), (b, -5, 0.0005), (gas, -9, 0.0015), (d.thump(150, 62, 0.075, i), -10), (d.pitch(m, 0.92), -6, 0.004), (d.pitch(d.lp(m, 7000), 0.80), -13, 0.045 + r.uniform(0, 0.004))); y = d.biquad(d.biquad(y, "peak", 320, 0.9, 3), "high", 9000, 0.7, -3); drive = 2.5
    elif w == "halden6":
        n = shape(n, 0.035, 0.05); b = shape(d.pitch(b, 0.97), 0.05, 0.075)
        y = d.mix((n, -1), (b, -2, 0.0008), (d.thump(140, 46, 0.17, i), -9, 0.001), (d.burst(0.09, 160, 1100, 60 + i, 0.0008), -5), (m, -17, 0.028)); y = d.biquad(d.biquad(y, "low", 100, 0.8, 1), "peak", 2600, 1.0, 3); y = d.biquad(y, "high", 4500, 0.7, 5); drive = 5.5
    elif w == "kitec":
        k = 1.10 if s["near"][i][0].endswith("D_32P") else 1.03; n = shape(d.pitch(n, k), 0.028, 0.04); b = shape(d.pitch(b, 1.05), 0.035, 0.05)
        y = d.mix((n, -1), (b, -5, 0.0005), (d.thump(190, 72, 0.10, i), -8, 0.0008), (d.burst(0.06, 500, 3800, 70 + i, 0.0006), -8), (m, -15, 0.022)); y = d.biquad(d.biquad(d.biquad(y, "peak", 780, 1.1, 4), "peak", 3600, 1.0, 3), "low", 90, 0.8, -2); drive = 5
    elif w == "orsk12":
        n = shape(n, 0.06, 0.08); b = shape(d.pitch(b, 0.92), 0.07, 0.10)
        y = d.mix((n, -1), (b, -3, 0.001), (d.thump(105, 34, 0.28, i, 0.04), -8, 0.001), (d.burst(0.16, 140, 900, 80 + i, 0.001), -4)); y = d.biquad(d.biquad(y, "low", 90, 0.8, 1), "peak", 1700, 0.8, 3); y = d.biquad(y, "high", 4500, 0.7, 4); drive = 6
    else:
        n = shape(n, 0.022, 0.035); b = shape(b, 0.02, 0.04)
        y = d.mix((n, 0), (b, -9, 0.0008), (d.thump(210, 88, 0.085, i), -9, 0.0008), (m, -14, 0.018)); y = d.biquad(d.biquad(y, "peak", 1500, 0.9, 3), "peak", 420, 1.0, 2); drive = 4
    y = d.fade(d.hp(d.softclip(d.norm_peak(y, 2.0), 0.7), 28), 0.0005, 0.08); return y, drive
def hash_(s): return sum(ord(c) * 31 ** i for i, c in enumerate(s)) % 100000
ROOMS = {  # size in metres, decay at 125/500/2k/8k Hz, absorption, diffuse share
    "small": dict(dim=(3.4, 3.9, 2.6), rt=(0.42, 0.36, 0.30, 0.18), absorb=0.22, late=1.1, length=0.55), "medium": dict(dim=(6.5, 8.0, 3.0), rt=(0.75, 0.65, 0.52, 0.30), absorb=0.20, late=1.2, length=0.95),
    "large": dict(dim=(13, 17, 6.2), rt=(1.75, 1.5, 1.15, 0.55), absorb=0.13, late=1.5, length=2.1), "corridor": dict(dim=(2.0, 27, 2.7), rt=(1.05, 1.0, 0.85, 0.45), absorb=0.12, late=0.8, length=1.4, src=(0.5, 0.45, 0.5), ear=(0.48, 0.47, 0.62))}
def yard(seed):
    """Open air between buildings: a few discrete facade echoes and a long, dull, quiet wash."""
    r = d.rng(seed); n = int(2.6 * S); y = np.zeros((n, 2))
    for k in range(9):
        t = r.uniform(0.06, 0.55) if k < 6 else r.uniform(0.5, 1.1); g = 0.9 / (1 + t * 9); q = r.uniform(0.25, 0.75); w = int(S * (0.004 + 0.02 * t)); z = d.lp(r.standard_normal((w, 2)) * np.hanning(w)[:, None], 5200 * np.exp(-t * 1.6)); z /= np.sqrt((z ** 2).sum() / 2); o = int(t * S); y[o:o + w] += z * g * np.array([np.sqrt(1 - q), np.sqrt(q)])
    t = np.arange(n) / S; wash = d.lp(d.hp(r.standard_normal((n, 2)), 120), 1900) * (np.clip(t / 0.12, 0, 1) * np.exp(-t / 0.42))[:, None]; wash *= 0.75 / np.sqrt((wash ** 2).sum() / 2); y += wash; return d.fade(y / np.sqrt((y ** 2).sum() / 2), 0, 0.4)
def main(w):
    st = Store("guns_" + w); own = []; drv = 0
    for i in range(6): y, drv = report(w, i); own.append(y)
    src = {a.split("/")[1] for k in ("near", "body", "mech") if SRC[w][k] for a, _ in SRC[w][k]}
    st.put(f"weapons/{w}/own", own, src, ceil=-0.6, drive=drv)
    near = [d.mono(y) for y in own]; st.put(f"weapons/{w}/near", [d.biquad(y, "high", 8000, 0.7, -2) for y in near], src, ceil=-0.6, drive=drv)
    # room tails: excited by the report without its sharpest edge, so the tail never doubles the click of the shot
    ex = [d.lp(shape(y, 0.05, 0.05), 6500 if w != "tern9" else 4200, 1) for y in own]
    for k, cfg in ROOMS.items():
        tails = [d.fade(d.hp(d.convolve(ex[j * 2], d.room_ir(seed=11 * j + hash_(k) % 97, **cfg)), 75), 0.002, 0.15) for j in range(3)]; st.put(f"weapons/{w}/tail_{k}", tails, src, ceil=-1.0, drive=3, ogg=True, quality=0.7)
    st.put(f"weapons/{w}/tail_outdoor", [d.fade(d.hp(d.convolve(ex[j * 2 + 1], yard(j + 3)), 45), 0.002, 0.4) for j in range(3)], src, ceil=-1.0, drive=3, ogg=True, quality=0.7)
    # heard from another part of the building: mid and far recordings, smeared and dulled by the way through rooms
    far = []; ir = [d.room_ir((4, 19, 3), (1.1, 0.95, 0.7, 0.3), seed=200 + j, absorb=0.16, late=2.2, length=1.3, bright=0.4) for j in range(4)]
    for j, (f, t) in enumerate(FAR[w]):
        x = d.mono(d.norm_peak(shot(f, t, 0.6), 0)); x = shape(x, 0.12, 0.12); wet = d.mono(d.convolve(x, ir[j])); lowp = 2600 if w != "tern9" else 1500; y = d.mix((d.lp(x, lowp, 2), -3), (d.lp(wet, lowp * 0.7, 2) / max(np.abs(wet).max(), 1e-9), -5), (d.thump(120, 45, 0.16, j), -7 if w != "tern9" else -12)); far.append(d.fade(d.hp(y, 40), 0.002, 0.3))
    st.put(f"weapons/{w}/far", far, [f.split("/")[1] for f, _ in FAR[w]], ceil=-1.0, drive=3)
    st.close(sys.argv[2] if len(sys.argv) > 2 else None)
main(sys.argv[1])
