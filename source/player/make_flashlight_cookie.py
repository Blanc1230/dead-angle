"""Light cookie of the hand torch: hotspot, corona, spill and the faint rings of an orange-peel reflector.
1. tools/venv/bin/python source/player/make_flashlight_cookie.py   ->  source/player/flashlight_cookie.png
2. tools/gd tool res://qa/tools/player_make_cookie.gd              ->  game/player/flashlight_cookie.res"""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
N = 512
rng = np.random.default_rng(7)
y, x = (np.mgrid[0:N, 0:N] + 0.5) / N * 2 - 1
x, y = x * 1.012, y * 0.996                                   # no reflector is perfectly round
r = np.hypot(x, y); a = np.arctan2(y, x)
hot = np.exp(-(r / 0.165) ** 2.4)                             # focused image of the emitter
corona = 0.34 * np.exp(-(r / 0.30) ** 1.5)
spill = 0.135 * (1 - 0.55 * r) / (1 + np.exp((r - 0.84) / 0.038))   # direct light, cut by the bezel
ring = 0.008 * np.exp(-((r - 0.43) / 0.045) ** 2) - 0.005 * np.exp(-((r - 0.35) / 0.04) ** 2) + 0.007 * np.exp(-((r - 0.80) / 0.035) ** 2)
peel = gaussian_filter(rng.normal(size=(N, N)), 7); peel /= peel.std()
v = (hot + corona + spill + ring) * (1 + 0.011 * peel) * (1 + 0.02 * np.cos(4 * a + 0.4) * np.exp(-((r - 0.22) / 0.12) ** 2))
v *= 1 / (1 + np.exp((r - 0.955) / 0.008))
v = np.clip(v / v.max(), 0, 1)
warm = np.clip(r / 0.9, 0, 1)[..., None]                      # spill is a touch warmer than the hotspot
rgb = v[..., None] * (np.array([0.975, 0.99, 1.0]) * (1 - warm) + np.array([1.0, 0.975, 0.93]) * warm)
srgb = np.where(rgb <= 0.0031308, rgb * 12.92, 1.055 * np.power(np.maximum(rgb, 1e-9), 1 / 2.4) - 0.055)
srgb += (rng.random(srgb.shape) - 0.5) / 255                  # dither, the spill is a very slow gradient
out = os.path.join(os.path.dirname(__file__), "flashlight_cookie.png")
Image.fromarray((np.clip(srgb, 0, 1) * 255 + 0.5).astype(np.uint8)).save(out, optimize=True); print(out, os.path.getsize(out) // 1024, "KB")
