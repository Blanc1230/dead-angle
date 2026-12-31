#!/usr/bin/env python3
"""Radiance .hdr reader, stats and previews of the sky sources; copies the chosen ones into game/assets/hdri with VRAM (BC6H) import."""
import os, shutil, sys
import numpy as np
from PIL import Image
sys.dont_write_bytecode = True; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pack import ROOT, importfile, LUM
def read(p):
	b = open(p, "rb").read(); i = b.index(b"\n\n") + 2; j = b.index(b"\n", i); t = b[i:j].split(); H, W = int(t[1]), int(t[3]); d = np.frombuffer(b, np.uint8, offset=j + 1); o = 0; out = np.empty((H, W, 4), np.uint8)
	for y in range(H):
		assert d[o] == 2 and d[o + 1] == 2; o += 4
		for c in range(4):
			x = 0
			while x < W:
				n = int(d[o]); o += 1
				if n > 128: out[y, x:x + n - 128, c] = d[o]; o += 1; x += n - 128
				else: out[y, x:x + n, c] = d[o:o + n]; o += n; x += n
	return out[..., :3].astype(np.float32) * np.exp2(out[..., 3:].astype(np.float32) - 136)
if __name__ == "__main__":
	G = os.path.join(ROOT, "game/assets/hdri"); os.makedirs(G, exist_ok=True); prev = []
	for f in sorted(os.listdir(os.path.join(ROOT, "downloads/hdri"))):
		p = os.path.join(ROOT, "downloads/hdri", f); a = read(p); H, W = a.shape[:2]; l = a @ LUM; y, x = np.unravel_index(l.argmax(), l.shape); hor = a[int(H * .46):int(H * .5)].mean((0, 1)); up = a[:H // 4].mean((0, 1))
		print(f, a.shape, "mean %.4f max %.1f at u=%.3f v=%.3f" % (l.mean(), l.max(), x / W, y / H), "horizon", hor.round(4), "zenith", up.round(4), flush=True)
		e = .18 / max(np.median(l[:H // 2]), 1e-4); t = np.clip(a * e, 0, None); t = t * (1 + t / 9) / (1 + t); im = Image.fromarray((np.clip(t, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)).resize((1000, 500)); prev.append(im)
		if f in ("belfast_sunset_puresky.hdr", "kloppenheim_07_puresky.hdr"): shutil.copyfile(p, f"{G}/{f}"); importfile(f"{G}/{f}", True, normal=2)
	s = Image.new("RGB", (2000, 500 * ((len(prev) + 1) // 2)))
	for i, im in enumerate(prev): s.paste(im, (i % 2 * 1000, i // 2 * 500))
	s.save(os.path.join(ROOT, "docs/qa/tmp/materials/hdri.jpg"), quality=88)
