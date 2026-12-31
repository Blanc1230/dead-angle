"""Breath, effort, pain and the non-verbal calls of the opponents. All from CC0 recordings; words are left to the subtitles.
One man (Halgrimm) is the base voice of the opponents, a second (trettfilms) gives the pain; the engine varies the pitch per person."""
import sys, numpy as np
import dsp as d
from store import Store
S = d.SR; st = Store("voices"); r = d.rng(8); J = lambda a, b: r.uniform(a, b)
def seg(i, t, dur, p=1.0, lo=90, hi=11000, a=.006, b=None): x = d.load(f"fsd/{i}", max(0, t - .02), dur * p + .04, 1); return d.pitch(d.fade(d.lp(d.hp(x, lo), hi), a, b or min(.12, dur * .4)), p)
def events(i, thresh=-24, gap=.3, pad=.05, lo=90):
    """(start, length) of every utterance in a take with silence between them."""
    x = d.hp(d.load(f"fsd/{i}", ch=1), lo); e, w = d.env_db(x, .01); on = e > e.max() + thresh; out = []; k = 0
    while k < len(on):
        if on[k]:
            j = k; last = k
            while j < len(on) and (j - last) * w < gap: last = j if on[j] else last; j += 1
            out.append((max(0, k * w - .02), (last - k) * w + pad)); k = j
        else: k += 1
    return [q for q in out if q[1] > .1]
def warm(x): return d.biquad(d.biquad(x, "peak", 260, .9, 2), "high", 6000, .7, -4)
A, B, P = events("218894"), events("218895"), events("128227"); print(len(A), len(B), len(P), "utterances"); base = [("218894", *q) for q in A] + [("218895", *q) for q in B]
meas = sorted([(d.centroid(seg(i, t, u)), u, i, t) for i, t, u in base]); H = ["218894", "218895"]
low = [m for m in meas if m[1] < .75][:7]; high = [m for m in meas[::-1] if m[1] < .8][:6]; mid = [m for m in meas if m not in low and m not in high][:7]
st.put("voice/effort", [warm(seg(i, t, u, J(.94, 1.0))) for _, u, i, t in mid[:6]], H, drive=2)
st.put("voice/alert", [warm(seg(i, t, min(u, .5), J(1.0, 1.06))) for _, u, i, t in high[:6]], H, drive=4)
st.put("voice/quiet", [d.lp(warm(seg(i, t, min(u, .6), J(.86, .94))), 2600, 1) for _, u, i, t in low[:4]] + [d.lp(seg("125403", t, u, .96), 5000, 1) for t, u in events("125403")[:2]], H + ["125403"])
st.put("voice/pain", [warm(seg("128227", t, u, J(.95, 1.02))) for t, u in P[:6]] + [warm(seg("256603", 3.62, .55, .95)), warm(seg("399626", .55, .5, .98))], ["128227", "256603", "399626"], drive=4)
st.put("voice/death", [d.lp(warm(seg("345450", .05, 1.6, .92, b=.7)), 5000, 1), d.lp(warm(seg("396799", 0, .95, .88, b=.5)), 4500, 1), d.mix((warm(seg("128227", P[6][0], P[6][1], .85)), 0), (seg("146769", 2.2, 1.1, .85, hi=4000, b=.7), -7, P[6][1] * .9)), d.mix((warm(seg("256603", .25, .6, .85)), 0), (seg("154453", 0, 1.0, .82, hi=3500, b=.6), -8, .55)), d.mix((warm(seg("128227", P[7][0], P[7][1], .82)), 0), (seg("154456", 0, 1.1, .8, hi=3000, b=.6), -9, .35))], ["345450", "396799", "128227", "146769", "256603", "154453", "154456"], drive=3)
cyc = [("251225", .17 + k * .525, .52) for k in range(9)]
st.put("voice/breath", [d.lp(seg("430675", t, .75, J(.86, .94), 140, 6000, .04, .4), 5000, 1) for t in (.05, 3.85, 5.95)] + [d.lp(d.mix((seg("409815", .02, .6, .92, 160, 6000, .04, .2), 0), (seg("409815", .78, .5, .92, 160, 6000, .05, .3), -4, .62)), 5000, 1)] + [d.lp(d.mix((seg(*cyc[k], .84, 160, 5000, .03, .2), 0), (seg(*cyc[k + 1], .80, 160, 4000, .06, .25), -6, .55)), 4200, 1) for k in (1, 5)], ["430675", "409815", "251225"], equal=True, win=.4)
# ---- the player, heard from inside: duller, close, no room
inn = lambda x: d.biquad(d.lp(x, 3800, 1), "peak", 420, .8, 2)
st.put("voice/own_calm", [inn(d.mix((seg("146769", .85, .62, J(.95, 1.08), 150, 5000, .15, .2), -1), (seg("146769", 2.22, 1.5, J(1.0, 1.15), 150, 4500, .05, .9), -7, .85))) for _ in range(4)], ["146769"], win=.4)
st.put("voice/own_strained", [inn(d.mix((seg(*cyc[k], J(.86, .94), 140, 6000, .03, .15), 0), (seg(*cyc[k + 1], J(.82, .9), 140, 5000, .05, .2), -3, .56))) for k in (0, 2, 4, 6, 7)], ["251225"], win=.4)
def shaky(x, i): t = np.arange(len(x)) / S; return x * (1 - .28 * (.5 + .5 * np.sin(2 * np.pi * J(6, 9) * t + i)))[:, None]
st.put("voice/own_hurt", [inn(d.mix((shaky(seg("409730" if i % 2 else "409815", .02 if not i % 2 else .3, .45, J(1.0, 1.1), 170, 6000, .05, .15), i), -2), (shaky(seg("430675", [2.02, 3.85, 5.95, .05, 2.02][i], .8, J(.88, .98), 130, 5500, .03, .45), i), 0, .5))) for i in range(5)], ["409730", "409815", "430675"], win=.4)
st.put("voice/own_hit", [d.lp(warm(seg("128227", P[k][0], min(P[k][1], .42), J(.9, .97))), 3200, 1) for k in (0, 2, 3, 5, 8 if len(P) > 8 else 1)], ["128227"], drive=4)
st.put("voice/own_death", [d.lp(d.mix((warm(seg("256603", 6.95, .55, .88)), 0), (seg("146769", 2.2, 2.0, .8, 120, 2600, .05, 1.4), -5, .6)), 3000, 1), d.lp(d.mix((warm(seg("128227", P[6][0], P[6][1], .88)), 0), (seg("146769", 2.2, 2.0, .76, 120, 2600, .05, 1.4), -5, .55)), 3000, 1), d.lp(d.mix((warm(seg("399626", .55, .5, .86)), 0), (seg("146769", 2.2, 2.0, .84, 120, 2600, .05, 1.4), -5, .5)), 3000, 1)], ["256603", "128227", "399626", "146769"], drive=3)
# ---- calls without words
key = d.hp(d.load("commons/Dipswitch_on_off.ogg", .12, .12, 1), 700)
def radio(i):
    m = low[i % len(low)]; talk = d.bp(seg(m[2], m[3], min(m[1], .55), J(1.0, 1.12)), 450, 2700, 3); talk = np.tanh(d.norm_peak(talk, 0) * 3) * .5; n = int(J(.05, .09) * S); sq = d.bp(d.noise(n, 0, i + 5), 600, 3400) * .12; bed = d.bp(d.noise(len(talk) + int(.12 * S), 0, i + 9), 500, 3000) * .012
    k = d.norm_peak(d.lp(key, 6000), 0); return d.mix((k, -9), (bed, 0, .05), (sq, 0, .05), (talk, -5, .13), (d.fade(sq, .001, .03), 1, .15 + len(talk) / S), (k, -12, .21 + len(talk) / S))
st.put("voice/radio", [radio(i) for i in range(6)], H + ["Dipswitch_on_off"])
def click(i, k): return d.mix((d.modal([J(1150, 1500), J(2300, 2900)], [.03, .02], [1, .5], .05, i * 3 + k, .0004), 0), (d.burst(.008, 1500, 7000, i * 3 + k, .0003), -8))
def psst(i): n = int(J(.09, .13) * S); return d.mix((d.burst(.012, 900, 5000, i, .0005), -8), (d.norm_peak(d.bp(d.noise(n, 0, i + 70), 3800, 9500) * (np.sin(np.linspace(0, np.pi, n)) ** .7)[:, None], 0), -3, .012), (d.burst(.02, 2000, 6000, i + 4, .001), -12, .012 + n / S))
def snap(i): return d.mix((d.modal([J(1700, 2100), J(3100, 3800)], [.022, .014], [1, .6], .04, i + 30, .0003), 0), (d.burst(.02, 1200, 9000, i + 30, .0003), -5), (d.burst(.05, 500, 2500, i + 33, .001), -18, .006))
st.put("voice/signal", [d.mix((click(i, 0), 0), (click(i, 1), -2, J(.12, .17))) for i in range(2)] + [psst(0), psst(1)] + [d.mix((snap(i), 0), (snap(i + 5), -1, J(.17, .22))) for i in range(2)])
st.close(sys.argv[1] if len(sys.argv) > 1 else None)
