"""Shared signal tools for the DEAD ANGLE sound build. Everything works on float arrays (n, channels) at 48 kHz."""
import os, numpy as np, soundfile as sf
from scipy import signal
SR = 48000
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
RAW = os.path.join(ROOT, "downloads/audio"); OUT = os.path.join(ROOT, "game/assets/audio")
def db(x): return 20 * np.log10(np.maximum(np.abs(x), 1e-9))
def lin(d): return 10 ** (d / 20)
def rng(seed): return np.random.default_rng(seed)
def col(x): return x[:, None] if x.ndim == 1 else x
def mono(x): return col(x).mean(1, keepdims=True)
def stereo(x): x = col(x); return x if x.shape[1] == 2 else np.repeat(x, 2, 1)
def resample(x, a, b):
    if a == b: return x
    g = np.gcd(int(a), int(b)); return signal.resample_poly(x, int(b) // g, int(a) // g, axis=0, window=("kaiser", 9.0))
def load(path, start=0.0, dur=None, ch=None):
    """Any file under downloads/audio by short name: 'guns/X_4', 'fsd/405112', 'commons/Breathing_man.ogg'."""
    p = path if os.path.isabs(path) else os.path.join(RAW, path + ("" if "." in os.path.basename(path) else ".wav"))
    if p.endswith(".ogg"):                        # Commons adds a Skeleton stream that libsndfile rejects
        w = p[:-4] + ".wav"
        if not os.path.exists(w): import imageio_ffmpeg, subprocess; subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-v", "error", "-y", "-i", p, "-c:a", "pcm_s16le", w], check=True)
        p = w
    info = sf.info(p); a = int(start * info.samplerate); n = -1 if dur is None else int(dur * info.samplerate)
    x, sr = sf.read(p, start=a, frames=n, dtype="float64", always_2d=True); x = resample(x, sr, SR); x -= x.mean(0)
    return x if ch is None else (mono(x) if ch == 1 else stereo(x))
# ---------------------------------------------------------------- filters
def _sos(x, sos): return signal.sosfilt(sos, x, axis=0)
def hp(x, f, o=2): return _sos(x, signal.butter(o, f, "high", fs=SR, output="sos"))
def lp(x, f, o=2): return _sos(x, signal.butter(o, min(f, SR * 0.49), "low", fs=SR, output="sos"))
def bp(x, a, b, o=2): return _sos(x, signal.butter(o, [a, min(b, SR * 0.49)], "band", fs=SR, output="sos"))
def zero_lp(x, f, o=2): return signal.sosfiltfilt(signal.butter(o, f, "low", fs=SR, output="sos"), x, axis=0)
def biquad(x, kind, f, q=0.707, g=0.0):
    A = 10 ** (g / 40); w = 2 * np.pi * f / SR; c, s = np.cos(w), np.sin(w); al = s / (2 * q); r = 2 * np.sqrt(A) * al
    if kind == "peak": b = [1 + al * A, -2 * c, 1 - al * A]; a = [1 + al / A, -2 * c, 1 - al / A]
    elif kind == "low": b = [A * ((A + 1) - (A - 1) * c + r), 2 * A * ((A - 1) - (A + 1) * c), A * ((A + 1) - (A - 1) * c - r)]; a = [(A + 1) + (A - 1) * c + r, -2 * ((A - 1) + (A + 1) * c), (A + 1) + (A - 1) * c - r]
    elif kind == "high": b = [A * ((A + 1) + (A - 1) * c + r), -2 * A * ((A - 1) + (A + 1) * c), A * ((A + 1) + (A - 1) * c - r)]; a = [(A + 1) - (A - 1) * c + r, 2 * ((A - 1) - (A + 1) * c), (A + 1) - (A - 1) * c - r]
    elif kind == "band": b = [al, 0, -al]; a = [1 + al, -2 * c, 1 - al]
    return signal.lfilter(np.array(b) / a[0], np.array(a) / a[0], x, axis=0)
# ---------------------------------------------------------------- level
_K = None
def kweight(x):
    global _K
    if _K is None: _K = np.array([[1.53512485958697, -2.69169618940638, 1.19839281085285, 1, -1.69065929318241, 0.73248077421585], [1, -2, 1, 1, -1.99004745483398, 0.99007225036621]])
    return signal.sosfilt(_K, x, axis=0)
def loud(x, win=0.1):
    """Loudest window of K-weighted level in LUFS terms. win 0.4 = momentary; 0.1 follows short transients the way they are mixed here."""
    x = col(x); k = kweight(np.vstack([x, np.zeros((int(SR * win), x.shape[1]))])) ** 2; n = int(SR * win); e = k.sum(1) * (2.0 if x.shape[1] == 1 else 1.0)
    c = np.cumsum(np.concatenate([[0], e])); hop = max(1, n // 8); i = np.arange(0, len(e) - n + 1, hop); m = (c[i + n] - c[i]) / n
    return -0.691 + 10 * np.log10(max(m.max(), 1e-12))
def lufs(x):
    x = col(x); k = kweight(x) ** 2; e = k.sum(1) * (2.0 if x.shape[1] == 1 else 1.0); n = int(SR * 0.4); c = np.cumsum(np.concatenate([[0], e])); i = np.arange(0, max(1, len(e) - n + 1), n // 4)
    m = (c[np.minimum(i + n, len(e))] - c[i]) / n; l = -0.691 + 10 * np.log10(np.maximum(m, 1e-12)); g = m[l > -70]
    if len(g) == 0: return -70.0
    r = -0.691 + 10 * np.log10(g.mean()) - 10; g = m[(l > -70) & (l > r)]; return -0.691 + 10 * np.log10(g.mean())
def peak(x): return float(db(np.max(np.abs(x)))) if len(x) else -180.0
def norm_peak(x, d=-1.0): return x * lin(d - peak(x))
def norm_loud(x, d, win=0.1): return x * lin(d - loud(x, win))
def softclip(x, c=0.8):
    a = np.abs(x); return np.where(a <= c, x, np.sign(x) * (c + (1 - c) * np.tanh((a - c) / (1 - c))))
def limit(x, ceil=-1.0, look=0.0015, rel=0.05):
    """Look-ahead peak limiter that keeps transients punchy."""
    c = lin(ceil); a = np.max(np.abs(col(x)), 1); need = np.minimum(1.0, c / np.maximum(a, 1e-9)); n = int(look * SR)
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    g = minimum_filter1d(need, 2 * n + 1); k = np.exp(-1 / (rel * SR)); out = signal.lfilter([1 - k], [1, -k], 1 - g[::1], zi=[0])[0]; g = np.minimum(g, 1 - out); return np.clip(col(x) * uniform_filter1d(g, n)[:, None], -c, c)
# ---------------------------------------------------------------- time
def fade(x, a=0.002, b=0.01, curve=2.0):
    x = col(x).copy(); na, nb = min(int(a * SR), len(x)), min(int(b * SR), len(x))
    if na: x[:na] *= (np.sin(np.linspace(0, np.pi / 2, na)) ** 2)[:, None]
    if nb: x[-nb:] *= (np.linspace(1, 0, nb) ** curve)[:, None]
    return x
def pad(x, n): x = col(x); return x[:n] if len(x) >= n else np.vstack([x, np.zeros((n - len(x), x.shape[1]))])
def mix(*parts):
    """mix((x, gain_db, delay_s), ...) of any lengths and channel counts."""
    ch = max(col(p[0]).shape[1] for p in parts); n = max(int((p[2] if len(p) > 2 else 0) * SR) + len(p[0]) for p in parts); y = np.zeros((n, ch))
    for p in parts:
        x = stereo(p[0]) if ch == 2 else col(p[0]); o = int((p[2] if len(p) > 2 else 0) * SR); y[o:o + len(x)] += x * lin(p[1] if len(p) > 1 else 0)
    return y
def pitch(x, r):
    """Resample: r > 1 is higher and shorter."""
    x = col(x); n = max(2, int(len(x) / r)); return np.stack([np.interp(np.arange(n) * r, np.arange(len(x)), c) for c in x.T], 1)
def env_db(x, win=0.005):
    m = np.max(np.abs(col(x)), 1); n = int(win * SR); k = len(m) // n; return db(m[:k * n].reshape(k, n).max(1)), win
def onsets(x, thresh=-18.0, gap=0.25, win=0.004, rise=8.0):
    """Start times of events that exceed `thresh` dB below the file peak, at least `gap` seconds apart."""
    e, w = env_db(x, win); t = e.max() + thresh; out = []; last = -1e9
    for i in range(len(e)):
        if e[i] > t and i * w - last > gap and e[i] - (e[max(0, i - 6):max(1, i - 1)].mean() if i > 1 else -90) > rise: out.append(i * w)
        if e[i] > t: last = i * w
    return out
def cut(x, t, dur, pre=0.004, a=0.002, b=None): i = max(0, int((t - pre) * SR)); return fade(x[i:i + int((dur + pre) * SR)], a, min(dur * 0.4, 0.08) if b is None else b)
def trim(x, thresh=-55.0, tail=0.02, pre=0.002):
    """Removes silence before the first and after the last part that is louder than `thresh` below the peak."""
    e, w = env_db(x, 0.002); on = np.where(e > e.max() + thresh)[0]; a = max(0, int((on[0] * w - pre) * SR)); b = min(len(x), int((on[-1] * w + w + tail) * SR)); return fade(x[a:b], min(pre, 0.001), min(tail, 0.02))
def expander(x, floor, ratio=2.0, win=0.01, hold=0.06):
    """Downward expander: pushes the noise floor of old recordings under the threshold `floor` dBFS."""
    from scipy.ndimage import maximum_filter1d, uniform_filter1d
    a = np.max(np.abs(col(x)), 1); e = db(np.sqrt(uniform_filter1d(maximum_filter1d(a, int(hold * SR)) ** 2, int(win * SR)))); g = np.minimum(0, (e - floor) * (ratio - 1)); return col(x) * lin(uniform_filter1d(np.maximum(g, -60), int(win * SR)))[:, None]
def denoise(x, noise, amount=1.0, floor=-24.0, n=2048):
    """Spectral subtraction with a noise print taken from a quiet passage of the same recording."""
    out = []
    for c in range(col(x).shape[1]):
        f, t, X = signal.stft(col(x)[:, c], SR, nperseg=n); _, _, N = signal.stft(col(noise)[:, min(c, col(noise).shape[1] - 1)], SR, nperseg=n)
        p = np.sqrt((np.abs(N) ** 2).mean(1))[:, None] * 1.6 * amount; g = np.maximum(1 - (p / np.maximum(np.abs(X), 1e-9)) ** 1.5, lin(floor)); g = signal.convolve2d(g, np.ones((3, 3)) / 9, "same", "symm")
        out.append(pad(signal.istft(X * g, SR, nperseg=n)[1][:, None], len(x))[:, 0])
    return np.stack(out, 1)
def loop(x, xf=2.0):
    """Seamless loop: the tail is cross-faded (equal power) into the head, so the last sample continues into the first."""
    x = col(x); n = int(xf * SR); L = len(x) - n; t = np.linspace(0, np.pi / 2, n)[:, None]; y = x[:L].copy(); y[:n] = x[:n] * np.sin(t) + x[L:L + n] * np.cos(t); return y
def noise(n, color=0.0, seed=0, ch=1):
    """Spectrally shaped noise: power falls with f^-color (1 pink, 2 brown)."""
    r = rng(seed); X = np.fft.rfft(r.standard_normal((n, ch)), axis=0); f = np.fft.rfftfreq(n, 1 / SR); f[0] = f[1]; X *= (np.maximum(f, 12.0) ** (-color / 2))[:, None]; y = np.fft.irfft(X, n, axis=0); return y / y.std()
def flatten(x, win=0.6, amount=1.0):
    """Evens out slow level changes so a short recording can loop without breathing."""
    from scipy.ndimage import uniform_filter1d
    e = np.sqrt(uniform_filter1d((col(x) ** 2).mean(1), int(win * SR), mode="reflect")) + 1e-9; return col(x) * ((np.median(e) / e) ** amount)[:, None]
def texture(x, dur, seed=0, grain=1.2, ch=2):
    """Long, non-repeating bed from a short recording: overlapping windowed grains from random places, decorrelated per channel."""
    r = rng(seed); x = mono(x)[:, 0]; g = int(grain * SR); hop = g // 2; n = int(dur * SR); w = np.sin(np.linspace(0, np.pi, g)); y = np.zeros((n + 2 * g, ch)); last = [0] * ch
    for c in range(ch):
        for o in range(0, n + g, hop):
            while True:
                s = r.integers(0, max(1, len(x) - g))
                if abs(s - last[c]) > g // 2 or len(x) < 3 * g: break
            last[c] = s; y[o:o + g, c] += (x[s:s + g] * w)[:len(y) - o]
    return y[g // 2:g // 2 + n]
# ---------------------------------------------------------------- rooms
def room_ir(dim, rt, seed=1, absorb=0.3, order=5, late=1.0, pre=0.0, length=None, src=(0.35, 0.4, 0.45), ear=(0.6, 0.55, 0.6), ears=0.17, bright=1.0, direct=False):
    """Stereo impulse response of a box: image sources for the early part, band-wise decaying noise for the diffuse part.
    rt = decay time at (125, 500, 2000, 8000) Hz."""
    dim = np.array(dim, float); s = dim * np.array(src); e = dim * np.array(ear); n = int((length or max(rt) * 1.25) * SR); y = np.zeros((n + 4096, 2)); c = 343.0; r = rng(seed); a = np.sqrt(1 - absorb)
    for i in range(-order, order + 1):
        for j in range(-order, order + 1):
            for k in range(-3, 4):
                h = abs(i) + abs(j) + abs(k)
                if h == 0 and not direct or h > order + 1: continue
                p = np.array([(2 * np.ceil(i / 2) * dim[0] + (1 if i % 2 == 0 else -1) * s[0]), (2 * np.ceil(j / 2) * dim[1] + (1 if j % 2 == 0 else -1) * s[1]), (2 * np.ceil(k / 2) * dim[2] + (1 if k % 2 == 0 else -1) * s[2])]) + r.normal(0, 0.03, 3) * (h > 0)
                for q in (0, 1):
                    d = np.linalg.norm(p - e - np.array([(q * 2 - 1) * ears / 2, 0, 0])); t = d / c * SR; o = int(t)
                    if o < n: f = t - o; side = 1 + 0.35 * np.clip((p[0] - e[0]) / max(d, 0.1), -1, 1) * (q * 2 - 1); g = a ** h / max(d, 0.5) * side; y[o, q] += g * (1 - f); y[o + 1, q] += g * f
    y = y[:n]; early = lp(y, 9000 * bright + 2000, 1); t = np.arange(n) / SR; mfp = 4 * dim.prod() / (2 * (dim[0] * dim[1] + dim[0] * dim[2] + dim[1] * dim[2])) / c; tail = np.zeros((n, 2))
    for (lo, hi), T in zip([(40, 250), (250, 1000), (1000, 4000), (4000, 14000)], rt): tail += bp(r.standard_normal((n, 2)), lo, hi, 2) * np.exp(-6.91 * t / T)[:, None] * np.sqrt((hi - lo) / 3000) ** 0.35
    tail *= (np.clip((t - mfp * 1.2) / (mfp * 2.5), 0, 1) ** 1.5)[:, None]; ee = np.sqrt((early ** 2).sum()); te = np.sqrt((tail ** 2).sum()); tail *= late * ee / max(te, 1e-9)
    y = early + tail
    if pre: y = np.vstack([np.zeros((int(pre * SR), 2)), y])
    return fade(y / np.sqrt((y ** 2).sum() / 2), 0, 0.1)
def convolve(x, ir): x = stereo(x) if col(ir).shape[1] == 2 else col(x); return np.stack([signal.fftconvolve(x[:, c], col(ir)[:, c]) for c in range(x.shape[1])], 1)
# ---------------------------------------------------------------- synthesis
def modal(freqs, t60, amps, dur, seed=0, strike=0.0008):
    """Struck body: decaying partials with random phase, softened by the contact time of the strike."""
    n = int(dur * SR); t = np.arange(n) / SR; r = rng(seed); y = np.zeros(n)
    for f, d, a in zip(freqs, t60, amps):
        if f < SR * 0.45: y += a * np.sin(2 * np.pi * f * t + r.uniform(0, 6.28)) * np.exp(-6.91 * t / d)
    a = int(strike * SR); y[:a] *= np.linspace(0, 1, a); return col(y)
def thump(f0, f1, dur, seed=0, drop=0.03):
    n = int(dur * SR); t = np.arange(n) / SR; f = f1 + (f0 - f1) * np.exp(-t / drop); y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-6.91 * t / dur); a = int(0.0015 * SR); y[:a] *= np.linspace(0, 1, a); return col(y)
def burst(dur, lo, hi, seed=0, attack=0.0005, curve=6.91):
    n = int(dur * SR); t = np.arange(n) / SR; y = bp(noise(n, 0, seed), lo, hi) * np.exp(-curve * t / dur)[:, None]; a = max(1, int(attack * SR)); y[:a] *= np.linspace(0, 1, a)[:, None]; return y / max(np.abs(y).max(), 1e-9)
# ---------------------------------------------------------------- analysis
def bands(x):
    """Share of energy in dB below the total for low (<200), body (200-1k), presence (1k-5k), air (>5k)."""
    X = np.abs(np.fft.rfft(mono(x)[:, 0])) ** 2; f = np.fft.rfftfreq(len(x), 1 / SR); t = X.sum() + 1e-20; return [round(10 * np.log10(X[(f >= a) & (f < b)].sum() / t + 1e-9), 1) for a, b in [(0, 200), (200, 1000), (1000, 5000), (5000, 24000)]]
def centroid(x): X = np.abs(np.fft.rfft(mono(x)[:, 0])) ** 2; f = np.fft.rfftfreq(len(x), 1 / SR); return float((X * f).sum() / (X.sum() + 1e-20))
def floor_db(x): e, _ = env_db(x, 0.01); return float(np.percentile(e, 10))
def describe(x): return dict(dur=round(len(x) / SR, 3), ch=col(x).shape[1], peak=round(peak(x), 1), loud=round(loud(x), 1), lufs=round(lufs(x), 1), crest=round(peak(x) - float(db(np.sqrt((x ** 2).mean()))), 1), centroid=round(centroid(x)), bands=bands(x), floor=round(floor_db(x), 1), dc=round(float(np.abs(x.mean(0)).max()), 6))
def spectrogram(items, path, width=460, height=190, cols=4, fmax=20000, span=80):
    """Contact sheet of waveform + log-frequency spectrogram. items = [(label, array)]."""
    from PIL import Image, ImageDraw
    rows = (len(items) + cols - 1) // cols; im = Image.new("RGB", (cols * width, rows * height), (12, 12, 12)); d = ImageDraw.Draw(im)
    for q, (lab, x) in enumerate(items):
        ox, oy = (q % cols) * width, (q // cols) * height; m = mono(x)[:, 0]; W = width - 8; H = height - 58
        if len(m) < 1024: m = np.pad(m, (0, 1024 - len(m)))
        nf = 1024 if len(m) < SR * 6 else 4096; hop = max(1, len(m) // W); f, t, S = signal.spectrogram(m, SR, nperseg=nf, noverlap=max(0, nf - hop) if hop < nf else 0, mode="magnitude"); S = db(S); S -= S.max()
        fy = np.geomspace(40, fmax, H)[::-1]; ty = np.linspace(0, len(t) - 1, W).astype(int); fi = np.clip(np.searchsorted(f, fy), 0, len(f) - 1); v = np.clip(1 + S[fi][:, ty] / span, 0, 1)
        rgb = np.stack([np.clip(v * 2.2 - 0.5, 0, 1), np.clip(v * 1.7 - 0.55, 0, 1) ** 1.1, np.clip(np.where(v < 0.5, v * 1.3, 1.3 - v * 1.1), 0, 1) ** 1.2 + np.clip(v * 4 - 3, 0, 1)], 2); im.paste(Image.fromarray((np.clip(rgb, 0, 1) * 255).astype("uint8")), (ox + 4, oy + 16))
        for hz in (100, 1000, 10000): yy = oy + 16 + int(np.argmin(np.abs(fy - hz))); d.line([(ox + 4, yy), (ox + 8, yy)], fill=(255, 255, 255))
        k = max(1, len(m) // W); w = m[:k * (len(m) // k)].reshape(-1, k); hi, lo = w.max(1)[:W], w.min(1)[:W]; pk = max(np.abs(m).max(), 1e-9); cy = oy + height - 21
        for i in range(len(hi)): d.line([(ox + 4 + i, cy - int(hi[i] / pk * 18)), (ox + 4 + i, cy - int(lo[i] / pk * 18))], fill=(150, 170, 130))
        d.text((ox + 4, oy + 3), f"{lab}  {len(x) / SR:.2f}s pk {peak(x):.0f} L {loud(x):.0f}", fill=(235, 230, 215))
    im.save(path)
