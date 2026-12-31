"""Writes finished sounds and remembers their measurements. Every build module calls put(); finish.py turns the records into
game/audio/bank_levels.gd, docs/assets/audio.json and the loudness table."""
import json, os, sys, numpy as np, soundfile as sf
import dsp
REC = os.path.join(dsp.ROOT, "source/audio/records/built"); os.makedirs(REC, exist_ok=True)
def resample_loop(x, rate):
    """Exact periodic resampling: the spectrum is cut, so the seam stays seamless."""
    n = len(x); m = int(round(n * rate / dsp.SR)); X = np.fft.rfft(x, axis=0)[:m // 2 + 1]; return np.fft.irfft(X, m, axis=0) * m / n
LEAD, GUARD = 5120, 8       # see resample_loop; bank.gd knows LEAD
class Store:
    def __init__(s, module): s.module = module; s.items = {}; s.preview = []
    def put(s, name, takes, src=(), ceil=-1.0, drive=0.0, equal=True, ogg=None, loop=False, win=0.1, quality=0.55, target=None, rate=None):
        """takes: list of arrays. All get the same loudness, then the group is raised until the hottest peak meets `ceil`.
        rate: store as WAV at this sample rate; slow, dark loops need it because Vorbis leaves a small step at the seam.
        drive: extra dB pushed into the look-ahead limiter. ogg: force the container, default OGG for anything over 3 s."""
        takes = [dsp.col(t).astype(float) for t in takes]
        if equal: ref = np.median([dsp.loud(t, win) for t in takes]); takes = [dsp.norm_loud(t, ref, win) for t in takes]
        g = ceil - max(dsp.peak(t) for t in takes) + drive if target is None else target - np.median([dsp.lufs(t) for t in takes]); takes = [t * dsp.lin(g) for t in takes]
        if drive or max(dsp.peak(t) for t in takes) > ceil: takes = [dsp.limit(t, ceil) if not loop else np.clip(t, -dsp.lin(ceil), dsp.lin(ceil)) for t in takes]
        long = max(len(t) for t in takes) > 3 * dsp.SR if ogg is None else ogg; long = long and not rate; ext = "ogg" if long else "wav"; d = os.path.join(dsp.OUT, os.path.dirname(name)); os.makedirs(d, exist_ok=True)
        base = os.path.join(dsp.OUT, name)
        for e in ("wav", "ogg"):
            i = 1
            while os.path.exists(f"{base}_{i:02d}.{e}"):
                if e != ext or i > len(takes):
                    for z in ("", ".import"):
                        if os.path.exists(f"{base}_{i:02d}.{e}{z}"): os.remove(f"{base}_{i:02d}.{e}{z}")
                i += 1
        for i, t in enumerate(takes, 1):
            t = t - t.mean(0) * (0 if loop else 1) if len(t) > dsp.SR else t; p = f"{base}_{i:02d}.{ext}"
            if ext == "ogg":
                with sf.SoundFile(p, "w", dsp.SR, t.shape[1], format="OGG", subtype="VORBIS", compression_level=1.0 - quality) as f:
                    for o in range(0, len(t), 4096): f.write(t[o:o + 4096])
            else:
                t = resample_loop(t, rate) if rate else t
                if loop: t = np.vstack([t[-LEAD:], t, t[:GUARD]])      # QOA is noisy in its first samples, so the loop starts one frame later; the engine reads one sample past loop_end
                r = np.random.default_rng(i); q = np.round(t * 32767 + r.uniform(-0.5, 0.5, t.shape) + r.uniform(-0.5, 0.5, t.shape) * 0).clip(-32768, 32767).astype(np.int16); sf.write(p, q, rate or dsp.SR, subtype="PCM_16")
        m = [dsp.describe(t) for t in takes]; frames = int(round(len(takes[0]) * (rate or dsp.SR) / dsp.SR))
        s.items[name] = dict(frames=frames if loop and ext == "wav" else 0, n=len(takes), ext=ext, loop=loop, loud=round(float(np.median([x["loud"] for x in m])), 1), lufs=round(float(np.median([x["lufs"] for x in m])), 1), dur=round(float(np.mean([x["dur"] for x in m])), 3), ch=m[0]["ch"], peak=max(x["peak"] for x in m), centroid=int(np.mean([x["centroid"] for x in m])), bands=[round(float(np.mean([x["bands"][k] for x in m])), 1) for k in range(4)], src=sorted(set(map(str, src))))
        s.preview.append((name, takes[0])); return takes
    def close(s, sheet=None):
        json.dump(s.items, open(os.path.join(REC, s.module + ".json"), "w"), indent=0)
        for k, v in s.items.items(): print(f"{k:34s} n{v['n']} {v['dur']:6.2f}s {v['ch']}ch pk{v['peak']:6.1f} L{v['loud']:6.1f} cen{v['centroid']:6d} {v['bands']}")
        if sheet: dsp.spectrogram(s.preview, sheet, cols=5)
