"""tools/venv/bin/python source/props/level38/make_buzz.py   one pulse of a telephone vibrating on a wooden desk"""
import os
import numpy as np, soundfile as sf
sr = 48000; T = 1.05; n = int(sr * T); t = np.arange(n) / sr; r = np.random.default_rng(4)
f = 168 + 4 * np.sin(2 * np.pi * 3.1 * t); ph = 2 * np.pi * np.cumsum(f) / sr
x = .55 * np.sin(ph) + .32 * np.sin(2 * ph + .5) + .11 * np.sign(np.sin(ph)) + .12 * np.sin(5 * ph) + .08 * np.sin(9 * ph + 1)
c = np.zeros(n)                                     # the case rattles on the wood in step with the motor
for i in np.where((np.sin(ph[1:]) > 0) & (np.sin(ph[:-1]) <= 0))[0]:
    m = min(260, n - i); c[i:i + m] += r.uniform(.2, 1) * np.exp(-np.arange(m) / 38.) * np.sin(2 * np.pi * r.uniform(1500, 2600) * np.arange(m) / sr)
x = (x * .5 + c * .35) * np.clip(np.minimum(t / .035, (T - t) / .05), 0, 1); x /= abs(x).max() * 1.6
sf.write(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../game/maps/level38/phone_buzz.wav"), x.astype(np.float32), sr, subtype="PCM_16")
