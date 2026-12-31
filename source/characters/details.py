"""Tileable close-up detail: woven cloth, cordura webbing and skin pores. RG = normal, B = cavity / gloss variation."""
import os, numpy as np
from PIL import Image
from scipy import ndimage as nd
T = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/assets/characters/tex')); S = 512; y, x = np.mgrid[0:S, 0:S] / S; rng = np.random.default_rng(3)
def noise(sig, seed=0): return (lambda a: (a - a.mean()) / a.std())(nd.gaussian_filter(np.random.default_rng(seed).normal(size=(S, S)), sig, mode='wrap'))
def out(name, h, strength, b=None):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength; n = np.stack([-gx, gy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); c = np.clip((h - np.percentile(h, 2)) / (np.percentile(h, 98) - np.percentile(h, 2)), 0, 1) if b is None else b
    Image.fromarray((np.clip(np.stack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, c], -1), 0, 1) * 255 + .5).astype(np.uint8)).save(f'{T}/{name}.webp', lossless=True)
def weave(k, twill=1, irregular=0.12):
    u = x * k + noise(5, 1) * irregular; v = y * k + noise(5, 2) * irregular; iu, iv = np.floor(u).astype(int), np.floor(v).astype(int); fu, fv = u - iu, v - iv
    over = ((iu + iv * twill) % (2 if twill == 1 else 4)) < (1 if twill == 1 else 2); a = np.sin(np.pi * fv) ** 0.6 * (0.55 + 0.45 * np.sin(np.pi * fu)); b = np.sin(np.pi * fu) ** 0.6 * (0.55 + 0.45 * np.sin(np.pi * fv)); return np.where(over, a, b) + noise(0.8, 4) * 0.05 + noise(12, 5) * 0.06
out('detail_cloth', weave(48, 3), 1.6); out('detail_cordura', weave(28, 1, 0.05), 2.4)
from scipy.spatial import cKDTree
p = rng.random((2600, 2)); q = np.concatenate([p + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)]); d, _ = cKDTree(q).query(np.stack([x, y], -1).reshape(-1, 2), k=2); d1, d2 = d[:, 0].reshape(S, S) * 51, d[:, 1].reshape(S, S) * 51
h = np.clip((d2 - d1) * 1.6, 0, 1) ** 0.7 * 0.8 - np.exp(-(d1 / 0.22) ** 2) * 0.7 + noise(1.5, 9) * 0.06 + noise(20, 10) * 0.15; out('detail_skin', h, 1.1, np.clip(0.5 + noise(6, 11) * 0.10 + (h - h.mean()) * 0.35, 0, 1))
