"""Weapon handling: magazines, bolts, slides, pump, shells, clicks, and complete reloads as heard from an opponent."""
import sys, numpy as np
import dsp as d
from store import Store
S = d.SR; st = Store("handling")
def lead(x, b):
    """Starts the slice 2 ms before its first event so that the sound lands exactly on the animation frame."""
    e, w = d.env_db(x, 0.001); i = int(np.argmax(e > e.max() - 24)); return d.fade(x[max(0, int((i * w - 0.002) * S)):], 0.001, b)
def s(f, t, dur, p=1.0, low=0.0, b=None):
    """Slice of a gun file: hum and rumble below 150 Hz removed, optional weight added around 260 Hz."""
    x = d.load("guns/" + f, max(0, t - 0.06), dur + 0.12); x = d.hp(d.hp(x, 130, 2), 90, 2); x = lead(x[int(min(t, 0.06) * S):int((min(t, 0.06) + dur) * S)], b if b else min(0.05, dur * 0.35)); x = d.pitch(x, p); return d.biquad(x, "peak", 260, 0.8, low) if low else x
AR_IN = [("D_4", 1.235, .20), ("D_2", 1.93, .20), ("D_2", 7.80, .24), ("G_8", 0.505, .16)]
T = {
 "ar": dict(mag_release=[s("D_3", t, .10) for t in (1.42, 3.79, 5.71)] + [s("D_5", 1.20, .10)],
    mag_out=[s("D_3", t, .36, low=3) for t in (1.40, 3.77, 5.70)] + [s("D_5", 1.21, .32, low=3)],
    mag_guide=[s("D_4", .935, .12, low=3), s("D_2", 1.84, .10, low=3), s("D_2", 7.68, .12, low=3), s("D_4", .935, .12, .93, 3)],
    mag_in=[d.mix((s(f, t, u, .97, 4), 0), (d.thump(170, 95, .06, i), -16)) for i, (f, t, u) in enumerate(AR_IN)],
    bolt_back=[s("D_8", .45, .22, low=2), s("D_14", .42, .19, low=2), s("D_9", .325, .24, low=2), s("D_8", .45, .22, .95, 2)],
    bolt_release=[s("D_13", .28, .22, low=3), s("D_13", 1.17, .22, low=3), s("D_11", .36, .26, low=3), s("D_14", .66, .24, low=3), s("D_8", .72, .22, low=3)],
    dry=[s("D_16", .355, .17), s("D_16", .355, .17, .965), s("D_21", .335, .10), s("D_16", .355, .17, 1.03)],
    selector=[s("D_19", t, .10) for t in (.315, 1.09, 1.975)] + [s("D_20", .355, .12)]),
 "smg": dict(mag_release=[s("G_9", .455, .08), s("G_9", 1.215, .08), s("X_5", 1.345, .08), s("X_3", .80, .08)],
    mag_out=[s("G_9", .40, .24, 1.03), s("X_5", 1.345, .27, .92, 2), s("X_5", 3.62, .27, .92, 2), s("X_3", .80, .30, .92, 2)],
    mag_guide=[s("G_8", .34, .11, low=2), s("G_8", 1.70, .13, low=2), s("X_4", .82, .07, .95, 2), s("G_8", .34, .11, .94, 2)],
    mag_in=[s("G_8", .505, .16, 1.0, 4), s("G_8", 1.885, .16, 1.0, 4), s("X_2", .72, .15, .90, 4), s("X_4", 3.00, .16, .90, 4)],
    bolt_back=[s("G_2", .90, .20, 1.10), s("G_2", 4.90, .22, 1.10), s("X_6", .80, .16, .86, 2), s("X_12", .64, .20, .88, 2)],
    bolt_release=[s("D_11", .37, .20, 1.13, 2), s("D_13", .29, .18, 1.13, 2), s("D_13", 1.18, .18, 1.13, 2), s("X_17", 1.15, .16, .84, 2)],
    dry=[s("G_3", .71, .12, 1.06), s("G_3", 2.40, .12, 1.06), s("G_3", .71, .12, 1.10), s("G_3", 2.40, .12, 1.02)],
    selector=[s("D_19", t, .09, 1.10) for t in (.315, 1.09, 1.975)] + [s("D_20", .355, .11, 1.10)]),
 "pst": dict(mag_release=[s("X_3", .80, .07), s("X_5", 1.345, .07), s("X_5", 3.62, .07), s("X_3", .80, .07, 1.05)],
    mag_out=[s("X_3", .80, .28), s("X_5", 1.345, .26), s("X_5", 3.62, .26), s("X_3", .80, .28, 1.05)],
    mag_guide=[s("X_4", .82, .07), s("X_4", 2.94, .06), s("X_2", .66, .06), s("X_4", .82, .07, 1.06)],
    mag_in=[s("X_4", .865, .13, low=3), s("X_4", 2.985, .15, low=3), s("X_2", .72, .15, low=3), s("X_4", .865, .13, .95, 3)],
    bolt_back=[s("X_6", .80, .16), s("X_6", 2.87, .18), s("X_12", .64, .22), s("X_12", 2.88, .24)],
    bolt_release=[s("X_15", .66, .17, low=3), s("X_17", 1.145, .17, low=3), s("X_11", .75, .18, low=3), s("X_9", 2.99, .14, low=3)],
    dry=[s("X_18", .575, .12), s("X_18", .575, .12, 1.04), s("X_18", .575, .12, .96), s("X_28", 1.37, .10)],
    selector=[s("O_12", 1.71, .10, 1.08), s("O_11", .89, .09, 1.08), s("O_11", 3.49, .09, 1.08), s("X_24", .82, .11)]),
 "sg": dict(pump_back=[s("O_0", 1.27, .22, low=3), s("O_0", 3.68, .22, low=3), s("O_4", .92, .24, low=3), s("O_2", .82, .22, low=3)],
    pump_forward=[s("O_1", 1.40, .24, low=3), s("O_5", 1.08, .24, low=3), s("O_6", 1.12, .24, low=3), s("O_5", 1.08, .24, .95, 3)],
    shell_touch=[s("O_3", t, .10) for t in (1.27, 6.86, 11.66, 14.84)],
    shell_in=[s("O_3", t, u, 1, 3) for t, u in ((1.71, .16), (7.02, .24), (11.90, .24), (15.05, .25))],
    dry=[s("O_8", .235, .16), s("O_8", .235, .16, 1.04), s("O_8", .235, .16, .95), s("D_16", .355, .14, .9)],
    selector=[s("O_11", .89, .09), s("O_11", 3.49, .09), s("O_12", 1.71, .10), s("O_12", 1.71, .10, .95)],
    mag_in=[s("O_7", .13, .5, low=2), s("O_7", 1.56, .32, low=2), s("O_7", .13, .5, .94, 2), s("O_7", 1.56, .32, .94, 2)]),
}
SRC = {"ar": "D_2 D_3 D_4 D_5 D_8 D_9 D_11 D_13 D_14 D_16 D_19 D_20 D_21 G_8", "smg": "G_2 G_3 G_8 G_9 D_11 D_13 D_19 D_20 X_2 X_3 X_4 X_5 X_6 X_12 X_17", "pst": "X_2 X_3 X_4 X_5 X_6 X_9 X_11 X_12 X_15 X_17 X_18 X_24 X_28 O_11 O_12", "sg": "O_0 O_1 O_2 O_3 O_4 O_5 O_6 O_7 O_8 O_11 O_12 D_16"}
for fam, ev in T.items():
    for k, takes in ev.items(): st.put(f"handling/{k}_{fam}", [d.fade(t, .001, .02) for t in takes], SRC[fam].split(), ceil=-1.5, drive=2)
def m(x, lo=5500): return d.lp(d.mono(x), lo, 1)
def N(x, g): return d.norm_loud(x, g)
for fam, dur in (("ar", 2.2), ("smg", 1.95), ("pst", 1.55)):
    e = T[fam]; r = d.rng(len(fam)); out = []
    for i in range(3):
        a = r.uniform(0, .05); out.append(d.mix((N(m(e["mag_out"][i]), -24), 0, a), (N(m(e["mag_guide"][i]), -29), 0, dur * .48 + r.uniform(0, .05)), (N(m(e["mag_in"][i + 1]), -21), 0, dur * .56 + r.uniform(0, .06)), (N(m(e["bolt_release"][i]), -20), 0, dur * .84 + r.uniform(0, .05))))
    st.put(f"handling/reload_{fam}", out, SRC[fam].split(), ceil=-1.5, drive=2, ogg=False)
e = T["sg"]; out = []
for i in range(3): out.append(d.mix(*[(N(m(e["shell_in"][(i + j) % 4]), -22 - j % 2), 0, .1 + j * .62) for j in range(4)], (N(m(e["pump_back"][i]), -19), 0, 2.75), (N(m(e["pump_forward"][i]), -19), 0, 2.98)))
st.put("handling/reload_sg", out, SRC["sg"].split(), ceil=-1.5, drive=2, ogg=False)
# the pump as an opponent works it between two shots
st.put("handling/pump_far", [m(d.mix((e["pump_back"][i], 0), (e["pump_forward"][i], 0, .17))) for i in range(4)], SRC["sg"].split(), ceil=-1.5, drive=2)
# a dropped magazine: hollow sheet-metal or polymer box, built from the seat click of a magazine and body modes per floor
FLOOR = {"hard": ([410, 930, 1720, 2980, 4400], 1.0, .10, 0), "wood": ([190, 420, 880, 1600, 2900], .8, .07, 3), "metal": ([520, 1130, 2210, 3890, 6100], 1.2, .38, 1), "soft": ([140, 260, 480], .35, .05, 6)}
for fl, (fr, br, t60, low) in FLOOR.items():
    out = []
    for i in range(5):
        r = d.rng(700 + i); parts = []; t = 0.0
        for j, g in enumerate([0, -7 - r.uniform(0, 3), -13 - r.uniform(0, 4), -20]):
            if fl == "soft" and j > 1: break
            f0 = r.uniform(.9, 1.12); hit = d.mix((d.modal([f * f0 * r.uniform(.98, 1.02) for f in fr], [t60 * r.uniform(.6, 1.1) for _ in fr], [1 / (k + 1) ** .6 for k in range(len(fr))], max(.12, t60), i * 9 + j), -6), (d.lp(s(["D_5", "X_4", "G_9", "D_4", "X_5"][i], [1.585, 3.0, 1.215, .935, 1.345][i], .10, br), 1800 if fl == "soft" else 9000), 0), (d.thump(150, 80, .06, i), -8 + low)); parts.append((d.mono(hit), g, t)); t += r.uniform(.07, .17) * (.72 ** j)
        out.append(d.fade(d.mix(*parts), .001, .05))
    st.put(f"handling/mag_drop_{fl}", out, "D_4 D_5 G_9 X_4 X_5".split(), ceil=-1.5, drive=3)
st.close(sys.argv[1] if len(sys.argv) > 1 else None)
