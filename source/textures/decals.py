#!/usr/bin/env python3
"""Decal textures: game/assets/textures/decals/<name>_c.webp (rgb + alpha), _n.webp (normal), _orm.webp (roughness), index.json with real sizes.
All shapes are synthesised here except leak_*, damp_base, mould_*, chipped_* which use CC0 ambientCG sources."""
import json, multiprocessing as mp, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
sys.dont_write_bytecode = True; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from pack import srgb, lin, spectral, norm01, smooth, load, normal_of, importfile, ROOT, RAW
OUT = os.path.join(ROOT, "game/assets/textures/decals"); os.makedirs(OUT, exist_ok=True); D = {}
R = np.random.default_rng
def dec(w, h, note, res=512):
	def f(fn): D[fn.__name__] = (fn, w, h, note, res); return fn
	return f
def grid(H, W): y, x = np.mgrid[0:H, 0:W].astype(np.float32); return x / W, y / H
def noise(H, W, b, lo, hi, s):
	n = 1024 if max(H, W) > 512 else 512; a = spectral(n, b, lo, hi, s); return np.tile(a, (H // n + 1, W // n + 1))[:H, :W]
def soft(a, s): return nd.gaussian_filter(a, s)
def fade(H, W, e=.08):
	x, y = grid(H, W); return smooth(0, e, x) * smooth(0, e, 1 - x) * smooth(0, e, y) * smooth(0, e, 1 - y)
def col(rgb, H, W, var=None): c = np.ones((H, W, 3)) * np.array(rgb); return c if var is None else c * var[..., None]
def draw(H, W, fn, ss=2, blur=0):
	im = Image.new("L", (W * ss, H * ss)); fn(ImageDraw.Draw(im), W * ss, H * ss)
	if blur: im = im.filter(ImageFilter.GaussianBlur(blur * ss))
	return np.asarray(im.resize((W, H), Image.LANCZOS), np.float32) / 255
def out(name, c, a, h=None, k=1., r=.8, ao=1.):
	H, W = a.shape; c = np.clip(c, 0, 1); a = np.clip(a, 0, 1); u = lambda x: (np.clip(x, 0, 1) * 255 + .5).astype(np.uint8)
	Image.fromarray(np.dstack([u(srgb(c)), u(a)]), "RGBA").save(f"{OUT}/{name}_c.webp", quality=92, alpha_quality=95, exact=True, method=4); importfile(f"{OUT}/{name}_c.webp", True)
	if h is not None: n = normal_of(np.pad(h, 1, mode="edge"), k)[1:-1, 1:-1]; Image.fromarray(np.dstack([u(n[..., 0] * .5 + .5), u(n[..., 1] * .5 + .5), u(np.sqrt(np.clip(1 - (n ** 2).sum(-1), 0, 1)) * .5 + .5)]), "RGB").save(f"{OUT}/{name}_n.webp", quality=94, method=4); importfile(f"{OUT}/{name}_n.webp", normal=1)
	r = np.broadcast_to(r, (H, W)); Image.fromarray(np.dstack([u(np.broadcast_to(ao, (H, W))), u(r), u(np.zeros((H, W)))]), "RGB").save(f"{OUT}/{name}_orm.webp", quality=88, method=4); importfile(f"{OUT}/{name}_orm.webp")
# --- water ----------------------------------------------------------------------------------------------------
def runs(H, W, seed, n, reach=(.3, .95), width=(1.2, 5)):
	"""runs of dirty water: start wet and wide, thin out, wander a little, leave darker edges"""
	r = R(seed); a = np.zeros((H, W), np.float32); y = np.arange(H, dtype=np.float32)
	for i in range(n):
		x0 = W * np.clip(r.normal(.5, .17), .08, .92); L = H * r.uniform(*reach); w = r.uniform(*width) * W / 256; wob = np.cumsum(nd.gaussian_filter1d(r.standard_normal(H), 14)) * .55; x = x0 + wob - wob[0]; t = np.clip(y / L, 0, 1); wi = w * (1 - .55 * t) * (1 + .25 * nd.gaussian_filter1d(r.standard_normal(H), 9) * 4); st = (1 - smooth(.55, 1, t)) * r.uniform(.35, 1) * (y < L)
		d = np.abs(np.arange(W)[None, :] - x[:, None]) / np.maximum(wi[:, None], .6); a = np.maximum(a, ((1 - smooth(.6, 1.15, d)) * .55 + np.exp(-((d - .92) / .16) ** 2) * .5) * st[:, None])
	return a
def leak(name, seed, rgb, n, top=.10):
	H, W = 1024, 512; x, y = grid(H, W); a = runs(H, W, seed, n); m = noise(H, W, 1.8, 3, 200, seed); halo = np.exp(-((x - .5) / .22) ** 2) * np.exp(-y / .28) * (.35 + .9 * m); t = np.exp(-((x - .5) / .30) ** 2) * (1 - smooth(top * .3, top * 1.6, y + (m - .5) * .08)); al = np.clip(a * .75 + halo * .45 + t * .55, 0, 1) * smooth(0, .03, y) * smooth(0, .06, x) * smooth(0, .06, 1 - x) * (.65 + .5 * m); out(name, col(rgb, H, W, .7 + .6 * m), al * .85, soft(a, 1.) * 1.2, .6, .55)
@dec(.7, 1.4, "dirty water run from a pipe or joint")
def leak_a(): leak("leak_a", 11, (.10, .085, .062), 26)
@dec(.7, 1.4, "thin grey run")
def leak_b(): leak("leak_b", 12, (.13, .125, .11), 12)
@dec(.7, 1.4, "rust run below metal")
def leak_rust(): leak("leak_rust", 13, (.20, .075, .022), 18, .05)
@dec(1.6, 1.6, "fine drips over a wide area, wet concrete, windows")
def drips_wide():
	s = (1024, 1024); a = np.clip((1 - load("Leaking012C", "Color", s)) * 2.6, 0, 1) * fade(*s, .1); out("drips_wide", col((.10, .095, .085), *s), a * .8, a, .5, .5)
@dec(2.4, .6, "rising damp and algae at the foot of a wall, tiles along x")
def damp_base():
	s = (1024, 256); a = load("Leaking007", "Opacity", s); m = noise(256, 1024, 1.6, 4, 200, 21); a = a * smooth(0, .25, grid(256, 1024)[1]); out("damp_base", col((.085, .083, .058), 256, 1024, .7 + .6 * m), a * .85, None, 1, .6)
def ring(name, seed, w=1024):
	x, y = grid(w, w); m = noise(w, w, 3.4, 1, 26, seed); f = noise(w, w, 1.2, 20, 400, seed + 1); al = np.zeros((w, w)); r = R(seed); c = col((.24, .165, .085), w, w)
	for i in range(4):
		cx, cy, q = .5 + r.normal(0, .07), .5 + r.normal(0, .07), r.uniform(.16, .38); d = np.hypot(x - cx, y - cy) + (m - .5) * .26; e = np.exp(-((d - q) / .007) ** 2) * .8 + np.exp(-np.clip(q - d, 0, 1) / .05) * (d < q) * .35 + (d < q) * .16; al = np.maximum(al, e * r.uniform(.55, 1))
	out(name, c * (.75 + .5 * f)[..., None], al * (.6 + .6 * f) * fade(w, w, .05), None, 1, .85)
@dec(1.1, 1.1, "old water ring on a ceiling")
def stain_ceiling_a(): ring("stain_ceiling_a", 31)
@dec(1.1, 1.1, "old water ring on a ceiling")
def stain_ceiling_b(): ring("stain_ceiling_b", 35)
@dec(.9, .9, "thin puddle on a floor")
def puddle():
	w = 1024; x, y = grid(w, w); d = np.hypot(x - .5, y - .5) + (noise(w, w, 2.6, 1, 24, 41) - .5) * .42; a = 1 - smooth(.27, .285, d); e = a - (1 - smooth(.25, .285, d)); out("puddle", col((.012, .012, .012), w, w), a * .55 + e * .15, soft(a, 3) * 9, .5, .03)
# --- damage -----------------------------------------------------------------------------------------------------
def crack(name, seed, H, W, start, ang, n=3, wide=2.2):
	r = R(seed); segs = []
	def walk(x, y, a, L, w, dep):
		p = [(x, y)]; base = a; k = 0
		while k < L:
			s = r.uniform(4, 16); a = base + r.normal(0, .5); base += r.normal(0, .06) + (ang - base) * .04 * (dep == 2); x += np.cos(a) * s; y += np.sin(a) * s; p.append((x, y)); k += s
			if dep and r.random() < .045: walk(x, y, a + r.choice([-1, 1]) * r.uniform(.5, 1.1), (L - k) * r.uniform(.2, .6), w * .6, dep - 1)
		segs.append((p, w))
	for i in range(n): walk(start[0] * W + r.normal(0, 6), start[1] * H + r.normal(0, 6), ang + r.normal(0, .5) * (i > 0), max(H, W) * r.uniform(1.15, 1.45) * (1 if i == 0 else .45), wide * (1 if i == 0 else .55), 2)
	def fn(d, w, h):
		for p, t in segs:
			for i in range(len(p) - 1): d.line([(p[i][0] * w / W, p[i][1] * h / H), (p[i + 1][0] * w / W, p[i + 1][1] * h / H)], fill=255, width=max(1, int(round(t * w / W * (1 - .75 * i / len(p)) * r.uniform(.6, 1.3)))))
	a = draw(H, W, fn, 3); dirt = soft(a, 7) * .5; f = fade(H, W, .02); out(name, col((.045, .042, .038), H, W), np.clip(a * .95 + dirt * .35, 0, 1) * f, -soft(a, .8) * 5, .8, .9, 1 - a * .6)
@dec(1.2, 1.2, "branching wall crack")
def crack_a(): crack("crack_a", 51, 1024, 1024, (.05, .1), .75)
@dec(.6, 1.8, "long vertical crack from a corner of an opening")
def crack_b(): crack("crack_b", 52, 1024, 384, (.5, .01), 1.5, 2)
@dec(1.6, .8, "stepped crack")
def crack_c(): crack("crack_c", 57, 512, 1024, (.02, .75), -.35, 2)
def chipped(name, seed, thr, inner, res=1024):
	w = res; x, y = grid(w, w); d = np.hypot(x - .5, (y - .5)) + (noise(w, w, 2.2, 1, 40, seed) - .5) * .55; n = noise(w, w, 1.2, 12, 400, seed + 1); m = d + (n - .5) * .06; core = 1 - smooth(thr, thr + .004, m); step = 1 - smooth(thr + .03, thr + .034, m + (n - .5) * .03); c = col(inner, w, w, .7 + .7 * n) * core[..., None] + col((.56, .54, .49), w, w) * (1 - core[..., None]); rim = np.clip(soft(step, 4) - step, 0, 1)
	al = np.clip(step + rim * .5, 0, 1); c = c * step[..., None] + (1 - step[..., None]) * .03; out(name, c, al, core * -7 - step * 3 + n * 2.2 * core, .7, .93, 1 - np.clip(soft(1 - core, 6) * core, 0, 1) * .7)
@dec(.7, .7, "paint and finish coat fallen off, grey render below")
def chipped_plaster_a(): chipped("chipped_plaster_a", 61, .16, (.30, .28, .25))
@dec(.45, .45, "smaller loss")
def chipped_plaster_b(): chipped("chipped_plaster_b", 66, .10, (.34, .30, .25), 512)
@dec(1.0, 1.0, "peeling paint flakes over an older coat")
def peeling_paint():
	w = 1024; m = noise(w, w, 2.4, 2, 120, 71); n = noise(w, w, 1.2, 20, 500, 72); x, y = grid(w, w); q = soft(m + (n - .5) * .05, 1.2) - np.hypot(x - .5, y - .5) * .75; a = smooth(.30, .304, q); curl = soft(1 - a, 3) * a; out("peeling_paint", col((.36, .40, .33), w, w, .8 + .4 * n) * (1 - curl * .8)[..., None], np.clip(a + np.clip(soft(a, 3) - a, 0, 1) * .8, 0, 1), soft(-a, 1.0) * 3, .6, .82)
@dec(1.2, 1.2, "black mould spots")
def mould_a():
	w = 1024; n = norm01(1 - load("Wallpaper002C", "Color", (w, w))); s = noise(w, w, .8, 60, 500, 75); a = smooth(.52, .95, n * .8 + s * .35) * (1 - smooth(.28, .5, np.hypot(*(g - .5 for g in grid(w, w))) + (noise(w, w, 2.4, 1, 20, 76) - .5) * .3)); out("mould_a", col((.035, .040, .030), w, w), a * .8, None, 1, .95)
# --- traces of use --------------------------------------------------------------------------------------------------
def strokes(H, W, seed, n, ln, wd, curve=.6, ang=(0, 6.28)):
	r = R(seed)
	def fn(d, w, h):
		for i in range(n):
			x, y, a, L = r.uniform(.12, .88) * w, r.uniform(.12, .88) * h, r.uniform(*ang), r.uniform(*ln) * w; k = r.normal(0, curve) / max(L, 1); t = max(1, int(r.uniform(*wd) * w / 512)); p = [(x, y)]; g = r.uniform(.3, 1)
			for s in range(24): a += k * L / 24; x += np.cos(a) * L / 24; y += np.sin(a) * L / 24; p.append((x, y))
			for j in range(24): d.line([p[j], p[j + 1]], fill=int(255 * np.sin(np.pi * (j + .5) / 24) ** .5 * g), width=t)
	return draw(H, W, fn, 2, .7)
@dec(1.0, 1.0, "black heel marks on vinyl")
def scuff_heels():
	w = 1024; a = strokes(w, w, 81, 34, (.03, .16), (3, 13), 1.4) * (.35 + .9 * noise(w, w, .6, 60, 500, 82)) * fade(w, w, .05); out("scuff_heels", col((.015, .015, .015), w, w), a * .8, None, 1, .55)
@dec(1.6, .5, "scrapes from beds and trolleys at bumper height, wall")
def scuff_trolley():
	H, W = 320, 1024; a = strokes(H, W, 83, 60, (.08, .5), (1, 7), .06, (-.05, .05)) * (.3 + noise(H, W, .8, 30, 500, 84)); out("scuff_trolley", col((.05, .048, .045), H, W), a * fade(H, W, .1) * .85, -a * 2, .5, .6)
@dec(2.4, .35, "wheel tracks of trolleys on vinyl")
def tracks_trolley():
	H, W = 160, 1024; x, y = grid(H, W); n = noise(H, W, 1.2, 4, 400, 86); wob = (noise(1, W, 2.6, 1, 6, 87)[0] - .5) * .12; a = sum(np.exp(-((y - q - wob[None]) / .035) ** 4) for q in (.18, .80)); out("tracks_trolley", col((.03, .03, .03), H, W), a * (.12 + .55 * n) * smooth(0, .12, x) * smooth(0, .12, 1 - x), None, 1, .45)
@dec(3.0, .5, "tyre marks, one wheel path")
def tyre_marks():
	H, W = 192, 1152; x, y = grid(H, W); n = noise(H, W, 1.0, 10, 500, 91); rib = smooth(.28, .42, np.abs(((y * 6.0) % 1) - .5) * 2); lug = smooth(.2, .35, np.abs(((x * 72 + np.abs(y - .5) * 5) % 1) - .5) * 2); body = 1 - smooth(.36, .47, np.abs(y - .5)); a = body * rib * (.45 + .55 * lug) * (.25 + .8 * n) * smooth(0, .2, x) * smooth(0, .25, 1 - x); out("tyre_marks", col((.02, .02, .021), H, W), a * .75, None, 1, .8)
def sole(d, w, h, cx, cy, L, side, ang):
	p = []
	for t in np.linspace(0, 2 * np.pi, 72): 
		v = -np.cos(t); u = np.sin(t); wd = .165 + .055 * v - .075 * np.exp(-((v + .12) / .34) ** 2); p.append((u * wd * L + side * .035 * L * (v > 0) * v, -v * .5 * L))
	c, s = np.cos(ang), np.sin(ang); return [(cx + a * c - b * s, cy + a * s + b * c) for a, b in p]
def prints(name, seed, rgb, wet, H=1024, W=320, n=4):
	r = R(seed)
	def fn(d, w, h):
		for i in range(n): sd = 1 if i % 2 else -1; d.polygon(sole(d, w, h, w * (.5 + sd * .17), h * (.88 - i * .25), h * .185, sd, sd * .09 + r.normal(0, .04)), fill=int(255 * (1 - .17 * i)))
	a = draw(H, W, fn, 2, .8); x, y = grid(H, W); m = noise(H, W, 1.3, 10, 400, seed + 1); tread = smooth(.1, .35, np.abs(((y * 74 + np.sin(x * 40) * .5) % 1) - .5) * 2)
	arch = a * (1 - .0 * m); al = arch * (.4 + .6 * tread) * (.35 + .9 * m) if not wet else np.clip(soft(a, 2.5) * 1.6 - (1 - m) * .45, 0, 1); out(name, col(rgb, H, W), np.clip(al, 0, 1) * (.42 if wet else .6), None if not wet else soft(al, 2) * 3, .4, .06 if wet else .9)
@dec(.55, 1.76, "wet footprints, walking towards the top edge")
def footprints_wet(): prints("footprints_wet", 95, (.012, .012, .012), True)
@dec(.55, 1.76, "dusty boot prints, walking towards the top edge")
def footprints_dusty(): prints("footprints_dusty", 97, (.40, .37, .32), False)
@dec(.55, 1.76, "muddy boot prints")
def footprints_mud(): prints("footprints_mud", 99, (.070, .050, .032), False)
@dec(.5, .5, "adhesive left by tape and torn posters, wall")
def tape_marks():
	w = 512; r = R(101)
	def fn(d, W, H):
		for (x, y, a) in ((.2, .2, .6), (.8, .22, -.7), (.22, .8, -.5), (.79, .78, .65)):
			c, s = np.cos(a + r.normal(0, .1)), np.sin(a); L, t = .11 * W, .036 * W; d.polygon([(x * W + u * L * c - v * t * s, y * H + u * L * s + v * t * c) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=235)
	a = draw(w, w, fn); n = noise(w, w, 1.2, 8, 250, 102); a = a * smooth(.12, .4, n + .15); x, y = grid(w, w); pale = (1 - smooth(.30, .305, np.maximum(np.abs(x - .5), np.abs(y - .5)))) * .12; out("tape_marks", col((.42, .34, .20), w, w, .7 + .6 * n) * (a[..., None] > .02) + col((.75, .74, .70), w, w) * (a[..., None] <= .02), np.clip(a * .75 + pale, 0, 1), a * 2, .5, .5)
@dec(.4, .4, "silver tape cross on glass or crates")
def tape_cross():
	w = 512; r = R(104)
	def fn(d, W, H):
		for a in (.79, -.77): c, s = np.cos(a), np.sin(a); L, t = .46 * W, .062 * W; d.polygon([(.5 * W + u * L * c - v * t * s, .5 * H + u * L * s + v * t * c) for u, v in [(-1, -1), (1, -1)] + [(1 + (.02 if i % 2 else 0), 1 - i / 6) for i in range(1, 12)][::-1] + [(1, 1), (-1, 1)] + [(-1 - (.02 if i % 2 else 0), 1 - i / 6) for i in range(1, 12)]], fill=255)
	a = draw(w, w, fn); n = noise(w, w, 1.6, 2, 120, 105); thread = noise(w, w, .3, 90, 256, 106); out("tape_cross", col((.33, .335, .34), w, w, .8 + .3 * n + .1 * thread), a, a * 1.6 + n * 5 * a + thread * .15, .35, .38)
@dec(1.4, .5, "dirt gathered along a skirting, x along the wall, dense at the lower edge")
def grime_edge():
	H, W = 384, 1024; x, y = grid(H, W); n = noise(H, W, 1.8, 2, 250, 111); a = np.exp(-(1 - y) / (.10 + .22 * noise(1, W, 2.2, 1, 12, 112)[0][None])) * (.4 + .8 * n) * smooth(0, .1, x) * smooth(0, .1, 1 - x) * smooth(0, .2, y); out("grime_edge", col((.055, .049, .040), H, W), np.clip(a, 0, 1) * .8, None, 1, .92)
@dec(.9, .9, "dust and lint drifted into a corner; corner = top left")
def dust_corner():
	w = 768; x, y = grid(w, w); n = noise(w, w, 1.4, 3, 300, 114); fib = strokes(w, w, 115, 260, (.01, .05), (1, 1.5), 2.5); d = np.minimum(x, y) * 1.6 + np.hypot(x, y) * .55; a = np.exp(-d / .16) * (.4 + .9 * n) + fib * np.exp(-d / .22) * .8; out("dust_corner", col((.36, .34, .31), w, w), np.clip(a, 0, 1) * .85 * (1 - smooth(.75, .98, np.maximum(x, y))), n * 1.5, .5, 1.)
@dec(1.6, 1.6, "thin even dust film with wiped patches, floors and tables")
def dust_film():
	w = 1024; n = norm01(load("SurfaceImperfections014", "Opacity", (w, w))); m = noise(w, w, 2.4, 1, 30, 116); out("dust_film", col((.42, .40, .36), w, w), n * smooth(.3, .7, m) * fade(w, w, .2) * .45, None, 1, 1.)
@dec(.35, .35, "greasy hand smears round a switch or handle")
def hand_smear():
	w = 512; h = np.clip(load("Fingerprints002", "Opacity", (w, w)) * 1.3, 0, 1); x, y = grid(w, w); a = h * np.exp(-(np.hypot(x - .5, y - .5) / .26) ** 3) * (.4 + .8 * noise(w, w, 2., 2, 40, 118)); out("hand_smear", col((.10, .085, .065), w, w), a * .55, None, 1, .35)
@dec(.12, .12, "coffee ring")
def coffee_ring():
	w = 512; x, y = grid(w, w); n = noise(w, w, 1.8, 2, 60, 121); d = np.hypot(x - .5, y - .5); th = np.arctan2(y - .5, x - .5); a = np.exp(-((d - .345 - (n - .5) * .012) / .011) ** 2) * (.45 + .55 * smooth(-.8, .6, np.sin(th + 1.)) * (.5 + n)) + (d < .34) * .07; out("coffee_ring", col((.13, .06, .022), w, w), a * .85, None, 1, .5)
# --- marks and paper ----------------------------------------------------------------------------------------------
def worn(a, seed, H, W, k=.5): return a * smooth(k - .25, k + .05, noise(H, W, 1.4, 4, 400, seed) + .28)
@dec(2.0, .1, "painted guide line for floors, repeats along x; white, tint with modulate")
def line_floor(): H, W = 64, 1024; x, y = grid(H, W); a = smooth(.08, .12, y) * smooth(.08, .12, 1 - y); out("line_floor", col((.72, .72, .70), H, W), worn(a, 131, H, W, .30), a, .6, .55)
@dec(1.0, 2.0, "worn floor arrow, white, tint with modulate")
def arrow_floor():
	H, W = 1024, 512; a = draw(H, W, lambda d, w, h: (d.polygon([(w * .5, h * .06), (w * .88, h * .36), (w * .62, h * .36), (w * .62, h * .94), (w * .38, h * .94), (w * .38, h * .36), (w * .12, h * .36)], fill=255))); out("arrow_floor", col((.72, .72, .70), H, W), worn(a, 133, H, W, .34), None, 1, .6)
@dec(2.0, .12, "yellow and black hazard strip, repeats along x")
def hazard_strip(): H, W = 64, 1024; x, y = grid(H, W); s = smooth(.48, .52, np.abs(((x * 10 + y * .62) % 1) - .5) * 2)[..., None]; out("hazard_strip", s * np.array([.62, .42, .03]) + (1 - s) * .02, worn(np.ones((H, W)), 135, H, W, .28), None, 1, .5)
def sheet(d, w, h, x, y, a, s, r, lines=True):
	c, q = np.cos(a), np.sin(a); f = lambda u, v: (x + u * c * s - v * q * s, y + u * q * s + v * c * s); return [f(-.105, -.1485), f(.105, -.1485), f(.105, .1485), f(-.105, .1485)], f
@dec(1.2, 1.2, "scattered documents lying flat")
def papers_scattered():
	n = 1024; ss = 2; W = n * ss; r = R(141); im = Image.new("RGBA", (W, W)); sh = Image.new("L", (W, W)); px = W / 1.2
	for i in range(11):
		x, y, a = r.uniform(.2, .8) * W, r.uniform(.2, .8) * W, r.uniform(0, 6.28); p, f = sheet(None, W, W, x, y, a, px, r); d = ImageDraw.Draw(sh); d.polygon([(q[0] + 7, q[1] + 9) for q in p], fill=170); d = ImageDraw.Draw(im); v = int(r.uniform(196, 226)); d.polygon(p, fill=(v, v - 2, v - 9, 255)); yy = -.125
		d.line([f(-.085, yy), f(r.uniform(-.02, .03), yy)], fill=(70, 70, 72, 255), width=int(.0042 * px)); yy += .016
		while yy < .125:
			if r.random() < .12: yy += .012; continue
			e = r.uniform(.02, .085) if r.random() < .2 else .085; x0 = -.085
			while x0 < e - .008: q = x0 + r.uniform(.006, .02); d.line([f(x0, yy), f(min(q, e), yy)], fill=(120, 120, 122, 255), width=max(1, int(.0016 * px))); x0 = q + .003
			yy += .0062
	a = np.asarray(im.resize((n, n), Image.LANCZOS), np.float32) / 255; s = np.asarray(sh.filter(ImageFilter.GaussianBlur(9)).resize((n, n)), np.float32) / 255; c = lin(a[..., :3]) * a[..., 3:]; al = np.maximum(a[..., 3], s * .55); out("papers_scattered", c / np.maximum(al, .01)[..., None] * (a[..., 3:] > .01), al, a[..., 3] * 1.5, .5, .85)
def job(n):
	try: D[n][0](); print(n, flush=True)
	except Exception as e: import traceback; traceback.print_exc(); print("FAILED", n, repr(e), flush=True)
if __name__ == "__main__":
	names = sys.argv[1:] or list(D)
	with mp.Pool(6) as p: p.map(job, names, chunksize=1)
	json.dump({k: dict(size=[v[1], v[2]], note=v[3]) for k, v in D.items()}, open(f"{OUT}/index.json", "w"), indent=1)
