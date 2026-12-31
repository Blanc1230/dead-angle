"""Reads the raw frames written by qa/tools/audio_validate.gd and audio_mixes.gd, prints levels and spectra, checks clipping and loop
seams, and writes WAV files and contact sheets. Usage: analyse.py DIR bank|mixes [sheet.png]"""
import glob, json, os, sys, numpy as np, soundfile as sf
import dsp as d
D, mode = sys.argv[1], sys.argv[2]; R = 44100
def read(p): x = np.fromfile(p, "<f4").reshape(-1, 2).astype(float); return d.resample(x, R, d.SR)
if mode == "mixes":
    rows = []
    for p in sorted(glob.glob(D + "/*.f32")):
        n = os.path.basename(p)[:-4]; x = read(p); w = os.path.join(D, n + ".wav"); sf.write(w, np.clip(x, -1, 1), d.SR, subtype="PCM_16"); rows.append((n, x)); lr = 10 * np.log10(((x[:, 0] ** 2).mean() + 1e-12) / ((x[:, 1] ** 2).mean() + 1e-12))
        print(f"{n:36s} {len(x) / d.SR:5.1f}s  integrated {d.lufs(x):6.1f}  momentary {d.loud(x, .4):6.1f}  100ms {d.loud(x):6.1f} LUFS  peak {d.peak(x):6.1f}  L-R {lr:5.1f} dB  centroid {d.centroid(x):5.0f}  bands {[float(b) for b in d.bands(x)]}")
    if len(sys.argv) > 3: d.spectrogram(rows, sys.argv[3], cols=5)
else:
    man = json.load(open(D + "/manifest.json")); bad = 0; seams = []; worst = (0, "")
    for n, m in man.items():
        x = np.fromfile(f"{D}/{n}.f32", "<f4").reshape(-1, 2).astype(float); pk = d.peak(x); L = int(round(m["length"] * R)); run = 0
        flat = np.max(np.abs(x), 1) >= .9995; run = max((len(s) for s in "".join("1" if f else "0" for f in flat).split("0")), default=0) if flat.any() else 0
        if run > 3: bad += 1; print("CLIPPED", n, "run", run)
        if pk < -30: bad += 1; print("QUIET", n, round(pk, 1))
        if abs(x.mean()) > .004 and len(x) > R: bad += 1; print("DC", n, x.mean())
        if m["loop"]:                      # one second before to one second after the end, as the engine plays it
            x = np.fromfile(f"{D}/seam__{n}.f32", "<f4").reshape(-1, 2).astype(float); L = R; j = np.abs(np.diff(x[:, 0], 2)); at = j[L - 60:L + 60].max(); usual = np.percentile(np.concatenate([j[:L - 200], j[L + 200:]]), 99.9); a = x[L - 6000:L - 60]; b = x[L + 60:L + 6000]; step = 10 * np.log10((b ** 2).mean() / max((a ** 2).mean(), 1e-14)); sparse = np.std([d.db(np.sqrt((x[q:q + 4410] ** 2).mean())) for q in range(0, len(x) - 4410, 4410)]) > 2.0; step = 0.0 if sparse else step; seams.append((n, at / usual, step))
            if at > usual * 2.5 or abs(step) > 4: bad += 1; print("SEAM", n, "jump x", round(at / usual, 2), "level step", round(step, 1))
    print(len(man), "decoded files,", len(seams), "loop seams checked, worst jump", max(seams, key=lambda s: s[1])[:2] if seams else "-", "largest level step", max(seams, key=lambda s: abs(s[2]))[::2] if seams else "-", "| problems", bad)
