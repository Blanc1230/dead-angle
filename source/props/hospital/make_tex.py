#!/usr/bin/env python3
"""Detail textures of the ward surface shader, all synthesised here (no third-party input).
   tools/venv/bin/python source/props/hospital/make_tex.py
   grunge.png  RGBA, tiling, histogram-equalised so a threshold is a coverage fraction: R blotches, G chip field, B scratches, A vertical streaks
   n_<x>.png   tiling OpenGL normal maps;  m_<x>.png  R brightness, G roughness, both neutral at 0.5"""
import os, numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as ndi
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))); OUT = os.path.join(ROOT, "game/assets/models/ward_common")
R = np.random.default_rng(17)
def spec(n, beta, ax=1.0, ay=1.0, lo=0, hi=1e9):
	"""Tiling noise with a 1/f^beta spectrum; ax, ay stretch it; lo..hi limits the band (cycles per tile)."""
	fx = np.fft.fftfreq(n, 1 / n) * ax; fy = (np.fft.fftfreq(n, 1 / n) * ay)[:, None]; f = np.hypot(fx, fy); f[0, 0] = 1
	a = f ** (-beta / 2); a[(f < lo) | (f > hi)] = 0; a[0, 0] = 0
	return np.real(np.fft.ifft2(np.fft.fft2(R.standard_normal((n, n))) * a))
def eq(a): r = np.empty(a.size, np.float32); r[np.argsort(a, axis=None)] = np.linspace(0, 1, a.size); return r.reshape(a.shape)
def unit(a): a = a - a.mean(); return a / (a.std() + 1e-9)
def save(name, *ch): Image.fromarray((np.clip(np.stack(ch, -1), 0, 1) * 255 + .5).astype(np.uint8)).save(os.path.join(OUT, name), optimize=True)
def normal(h, k):
	dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
	n = np.stack([-dx, dy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); return n * .5 + .5
def nsave(name, h, k): Image.fromarray((normal(h, k) * 255 + .5).astype(np.uint8)).save(os.path.join(OUT, "n_%s.png" % name), optimize=True)
def lines(n, count, lmin, lmax, spread, width=1, curve=.15):
	s = 2; im = np.zeros((n, n), np.float32)
	for lay in range(4):
		c = Image.new("L", (n * s * 3 // 2, n * s * 3 // 2)); d = ImageDraw.Draw(c); m = n * s
		for _ in range(count // 4):
			x, y = R.uniform(0, m, 2); a = R.choice([0, np.pi / 2, R.uniform(0, np.pi)], p=[.45, .2, .35]) + R.normal(0, spread); L = R.uniform(lmin, lmax) * m * R.uniform(.2, 1); pts = []; da = R.normal(0, curve)
			for k in range(9): pts.append((x, y)); x += np.cos(a) * L / 8; y += np.sin(a) * L / 8; a += da / 8
			d.line(pts, fill=int(R.uniform(40, 255) * R.uniform(.5, 1)), width=max(1, int(R.choice([1, 1, 2, 3], p=[.4, .3, .2, .1]) * width)))
		a = np.asarray(c, np.float32) / 255; w = np.zeros((m, m), np.float32); q = a.shape[0] - m
		w = a[:m, :m].copy(); w[:q, :] = np.maximum(w[:q, :], a[m:, :m]); w[:, :q] = np.maximum(w[:, :q], a[:m, m:]); w[:q, :q] = np.maximum(w[:q, :q], a[m:, m:])
		im = np.maximum(im, w.reshape(n, s, n, s).mean((1, 3)))
	return im
def grunge(n=1024):
	blot = eq(unit(spec(n, 2.6, lo=1.5)) + .35 * unit(spec(n, 1.2, lo=20)))
	cells = np.zeros((n, n), np.float32); P = R.uniform(0, n, (1500, 2)); g = np.ones((n, n), bool); g[P[:, 0].astype(int), P[:, 1].astype(int)] = False
	d = ndi.distance_transform_edt(np.tile(g, (3, 3)))[n:2 * n, n:2 * n]
	chip = eq(unit(spec(n, 1.9, lo=5)) * .9 + unit(-d) * .55 + .3 * unit(spec(n, .8, lo=60, hi=260)))
	scr = np.clip(lines(n, 520, .03, .5, .35) ** 1.3 * (.35 + .65 * eq(spec(n, 2.4, lo=2))), 0, 1)
	streak = eq(unit(spec(n, 2.0, ax=1.0, ay=9.0, lo=2)) + .5 * unit(spec(n, 1.8, lo=3)))
	save("grunge.png", blot, chip, scr, streak)
def mods(name, lum, rough): save("m_%s.png" % name, .5 + lum, .5 + rough, np.full_like(lum, .5))
def details(n=512):
	# powder coat and moulded plastic: fine orange peel with a few inclusions
	h = unit(spec(n, .4, lo=14, hi=70)) + .5 * unit(spec(n, .2, lo=60, hi=160)); nsave("peel", h, .10); mods("peel", .02 * unit(spec(n, 2, lo=3)), .05 * unit(spec(n, 1, lo=8)))
	# brushed steel: long horizontal hairlines
	b = unit(spec(n, 1.0, ax=28, ay=1, lo=8)); b2 = unit(spec(n, .5, ax=80, ay=1, lo=30)); h = b * .6 + b2 * .6; nsave("brush", h, .075); mods("brush", .045 * h, .07 * b)
	# plain weave cotton, 64 threads per tile
	y, x = np.mgrid[0:n, 0:n] / n; k = 64; jx = unit(spec(n, 1.6, ax=14, ay=1, lo=4)) * .10; jy = unit(spec(n, 1.6, ax=1, ay=14, lo=4)) * .10
	wa = np.abs(np.sin(np.pi * k * (y + jx / k))); we = np.abs(np.sin(np.pi * k * (x + jy / k))); par = (np.floor(x * k + jy) + np.floor(y * k + jx)) % 2
	h = np.where(par > .5, wa * (.62 + .38 * np.cos(np.pi * (x * k % 1 - .5))), we * (.62 + .38 * np.cos(np.pi * (y * k % 1 - .5)))) + .12 * unit(spec(n, .3, lo=60)); slub = unit(spec(n, 1.2, ax=20, ay=1, lo=5)) + unit(spec(n, 1.2, ax=1, ay=20, lo=5))
	nsave("weave", ndi.gaussian_filter(h, .8, mode="wrap"), 1.1); mods("weave", .16 * (h - h.mean()) + .018 * slub, .04 * slub)
	# knitted or brushed blanket: soft pile with a waffle
	k = 24; waf = np.maximum(np.abs(np.sin(np.pi * k * x)), np.abs(np.sin(np.pi * k * y))); pile = unit(spec(n, .9, lo=18, hi=200)); h = waf * 2.4 + pile * .5; nsave("blanket", ndi.gaussian_filter(h, 1.2, mode="wrap"), .9); mods("blanket", .10 * (waf - waf.mean()) + .05 * pile, .03 * pile)
	# leatherette: rounded pebbles from two Worley layers
	def worley(c, seed):
		r = np.random.default_rng(seed); m = np.ones((n, n), bool); p = r.integers(0, n, (c, 2)); m[p[:, 0], p[:, 1]] = False; return ndi.distance_transform_edt(np.tile(m, (3, 3)))[n:2 * n, n:2 * n]
	w = worley(2600, 5); h = -np.clip(w, 0, 9) ** 1.4 / 9 + .15 * unit(spec(n, 1.5, lo=4, hi=60)); nsave("vinyl", ndi.gaussian_filter(h, 1.0, mode="wrap"), .8); mods("vinyl", .015 * unit(h), .05 * unit(spec(n, 1.6, lo=3)))
	# rubber: matt with pits
	h = unit(spec(n, .2, lo=30, hi=200)); nsave("rubber", h, .13); mods("rubber", .02 * unit(spec(n, 1.5, lo=3)), .05 * h)
	# corrugated board: flutes barely telegraphing through the liner, long fibres
	fl = np.sin(2 * np.pi * 72 * x) * .5; fib = unit(spec(n, 1.0, ax=5, ay=1, lo=10)); h = fl * .35 + fib * .35; nsave("board", h, .16); mods("board", .025 * fl + .04 * fib + .03 * unit(spec(n, 2.2, lo=2)), .03 * fib)
	# softwood ply and pallet boards: grain along U
	warp = unit(spec(n, 3.2, ax=5, ay=1, lo=1)); ring = np.sin(2 * np.pi * (9 * y + .55 * warp + .9 * np.sin(2 * np.pi * y) * .3)); fine = unit(spec(n, 1.1, ax=30, ay=1, lo=12))
	h = -np.clip(ring, -.2, 1) * .5 + fine * .5; nsave("wood", h, .16); mods("wood", -.10 * np.clip(ring, -.3, 1) ** 2 + .055 * fine + .04 * warp * .5, .05 * fine)
	# cast iron and rough concrete-like castings
	h = unit(spec(n, 1.4, lo=8)) ; nsave("cast", h, .28); mods("cast", .05 * h, .06 * h)
	# tarpaulin: woven polyethylene tape under a film
	k = 40; h = np.abs(np.sin(np.pi * k * x)) * ((np.floor(x * k) + np.floor(y * k)) % 2) + np.abs(np.sin(np.pi * k * y)) * ((np.floor(x * k) + np.floor(y * k) + 1) % 2); nsave("tarp", ndi.gaussian_filter(h, 1.5, mode="wrap") + .12 * unit(spec(n, 2, lo=3)), .5); mods("tarp", .06 * (h - h.mean()), .04 * unit(spec(n, 2, lo=2)))
if __name__ == "__main__": grunge(); details(); print("ok", sorted(os.listdir(OUT)))
