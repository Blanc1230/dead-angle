#!/usr/bin/env python3
"""Builds the shared texture sets of the material library from downloads/textures (fetch.py) plus synthesised ones.
   python pack.py [set ...]        no names = everything
Every set is two images: <set>_c = albedo rgb (sRGB, calibrated to a measured linear mean) + mask or height in alpha,
<set>_n = normal x, normal y (OpenGL), roughness, ambient occlusion. Two samples therefore carry a full PBR surface."""
import multiprocessing as mp, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE)); RAW = os.path.join(ROOT, "downloads/textures"); OUT = os.path.join(ROOT, "game/assets/textures/surf")
lin = lambda a: np.where(a <= .04045, a / 12.92, ((np.maximum(a, 0) + .055) / 1.055) ** 2.4)
srgb = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.maximum(a, 1e-9) ** (1 / 2.4) - .055)
LUM = np.array([.2126, .7152, .0722])
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def blur(a, s): return nd.gaussian_filter(a, [s, s] + [0] * (a.ndim - 2), mode="wrap")
def rs(a, size):
	w, h = size
	if a.shape[1] == w and a.shape[0] == h: return a
	f = lambda c: np.asarray(Image.fromarray(c.astype(np.float32), "F").resize((w, h), Image.LANCZOS), dtype=np.float32)
	return f(a) if a.ndim == 2 else np.stack([f(a[..., i]) for i in range(a.shape[2])], -1)
def load(src, m, size=None, gray=True):
	p = os.path.join(RAW, src, m + ".jpg")
	if not os.path.exists(p): return None
	im = Image.open(p); a = np.asarray(im)
	a = a.astype(np.float32) / (65535. if a.dtype == np.uint16 or a.max() > 255 else 255.)
	if a.ndim == 3 and gray: a = a[..., :3].mean(-1)
	if a.ndim == 2 and not gray: a = np.stack([a] * 3, -1)
	return rs(a, size) if size else a
def spectral(n, beta, lo=1, hi=1e9, seed=0, aniso=(1, 1)):
	"""tileable noise with a power spectrum f^-beta between lo and hi cycles per tile, normalised to 0..1"""
	r = np.random.default_rng(seed); f = np.fft.fft2(r.standard_normal((n, n))); fy = np.fft.fftfreq(n) * n * aniso[1]; fx = np.fft.fftfreq(n) * n * aniso[0]
	q = np.hypot(*np.meshgrid(fx, fy)); w = np.where((q >= lo) & (q <= hi), np.maximum(q, 1e-6) ** (-beta / 2), 0); a = np.fft.ifft2(f * w).real
	lo_, hi_ = np.percentile(a, [.5, 99.5]); return np.clip((a - lo_) / (hi_ - lo_), 0, 1).astype(np.float32)
def normal_of(h, k):
	"""h in texels of height; returns x,y of an OpenGL normal"""
	gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * .5 * k; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * .5 * k
	z = 1 / np.sqrt(1 + gx * gx + gy * gy); return np.stack([-gx * z, gy * z], -1)
def norm01(a, lo=1, hi=99): l, h = np.percentile(a, [lo, hi]); return np.clip((a - l) / max(h - l, 1e-6), 0, 1)
def tone(c, target, sat=1., contrast=1., flat=0., flat_s=None):
	"""c linear rgb -> mean equals target. flat removes blotches larger than flat_s texels, which would betray the tiling."""
	c = np.maximum(c, 1e-5)
	if flat: b = blur(c @ LUM, flat_s or c.shape[0] / 12)[..., None]; c = c * (b.mean() / b) ** flat
	l = (c @ LUM)[..., None]; c = np.maximum(l + (c - l) * sat, 1e-5); m = c.mean((0, 1)); c = m * (c / m) ** contrast
	return np.clip(c * (np.array(target) / c.mean((0, 1))), 0, .92)
def cavity(h, s): return np.clip(.5 + (h - blur(h, s)) * 1.5, 0, 1)
def save(name, c, a, nxy, r, ao, q=93):
	os.makedirs(OUT, exist_ok=True); u8 = lambda x: (np.clip(x, 0, 1) * 255 + .5).astype(np.uint8)
	Image.fromarray(np.dstack([u8(srgb(c)), u8(a)]), "RGBA").save(f"{OUT}/{name}_c.webp", quality=q, alpha_quality=92, exact=True, method=4)
	Image.fromarray(u8(np.dstack([nxy[..., 0] * .5 + .5, nxy[..., 1] * .5 + .5, r, ao])), "RGBA").save(f"{OUT}/{name}_n.webp", lossless=True, exact=True, quality=60, method=3)
	for s, srgb_ in (("c", 1), ("n", 0)): importfile(f"{OUT}/{name}_{s}.webp", True)
	print(f"{name}: {c.shape[1]}x{c.shape[0]} mean lin {c.mean((0, 1)).round(3)} rough {r.mean():.2f}+-{r.std():.2f}", flush=True)
def importfile(path, hq=False, mip=True, mode=2, normal=0):
	res = "res://" + os.path.relpath(path, os.path.join(ROOT, "game")); p = path + ".import"
	if os.path.exists(p): return
	open(p, "w").write(f'''[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="{res}"

[params]

compress/mode={mode}
compress/high_quality={str(hq).lower()}
compress/lossy_quality=0.8
compress/hdr_compression=1
compress/normal_map={normal or 2}
compress/channel_pack=0
mipmaps/generate={str(mip).lower()}
mipmaps/limit=-1
roughness/mode=1
process/fix_alpha_border=false
process/premult_alpha=false
process/normal_map_invert_y=false
process/size_limit=0
detect_3d/compress_to=0
''')
def basic(name, src, size, target, sat=1., contrast=1., flat=.6, flat_s=None, nk=1., rough=None, rk=1., aoK=1., rot=False, alpha="height"):
	ph = src.startswith("ph_"); s = size if isinstance(size, tuple) else (size, size)
	c = lin(load(src, "Color", s, False)); n = load(src, "NormalGL", s, False)[..., :2] * 2 - 1; h = load(src, "Displacement", s); arm = load(src, "ARM", s, False) if ph else None
	r = arm[..., 1] if ph else load(src, "Roughness", s); ao = arm[..., 0] if ph else load(src, "AmbientOcclusion", s)
	h = np.full(c.shape[:2], .5) if h is None else norm01(h); r = np.full(c.shape[:2], .5) if r is None else r
	if ao is None: ao = 1 - np.clip(blur(h, 6) - h, 0, 1) * aoK
	if rough is not None: r = np.clip(rough + (r - r.mean()) * rk, .03, 1)
	c = tone(c, target, sat, contrast, flat, flat_s); n = np.clip(n * nk, -.97, .97)
	if rot: c, h, r, ao = (np.rot90(x) for x in (c, h, r, ao)); n = np.rot90(n); n = np.stack([-n[..., 1], n[..., 0]], -1)
	return dict(c=c, a=h, nxy=n, r=r, ao=ao)
B = lambda *a, **k: (lambda name: save(name, **basic(name, *a, **k)))
SETS = {}
def synth(f): SETS[f.__name__] = lambda name: save(name, **f()); return f
# --- photographed sets -------------------------------------------------------------------------------------------
SETS["concrete_cast"] = B("Concrete031", 2048, (.33, .322, .305), sat=.7, contrast=.62, flat=.35, flat_s=300, rough=.68, rk=1.3)
SETS["concrete_fine"] = B("Concrete034", (2048, 1024), (.40, .395, .38), contrast=1.3, flat=.5, nk=.8, rough=.6, rk=2.)
SETS["concrete_ground"] = B("ph_garage_floor", 2048, (.27, .262, .245), sat=.28, contrast=.72, flat=.7, flat_s=220, nk=.9, rough=.42, rk=4.)
SETS["oak"] = B("ph_walnut_veneer", 2048, (.36, .262, .170), sat=.85, contrast=.8, flat=.5, flat_s=300, nk=.35, rough=.45, rk=1.4)
SETS["walnut"] = B("ph_walnut_veneer", 2048, (.104, .067, .043), sat=.9, contrast=1.25, flat=.35, flat_s=300, nk=.7, rough=.42, rk=1.6)
SETS["espresso"] = B("Wood051", 2048, (.052, .036, .028), contrast=.8, flat=.3, nk=.8, rough=.45, rk=1.6)
SETS["marble_black"] = B("Marble016", 2048, (.022, .0225, .0225), sat=.5, contrast=1.15, flat=.2, rough=.12, rk=1.5)
SETS["marble_pale"] = B("Marble012", 2048, (.56, .55, .53), sat=.25, contrast=.9, flat=.35, rough=.13, rk=1.2)
SETS["terrazzo"] = B("Terrazzo001", 2048, (.44, .43, .41), sat=.35, contrast=1., flat=.9, flat_s=90, rough=.3, rk=1.)
SETS["granite"] = B("Granite002A", 1024, (.13, .13, .128), sat=.6, contrast=1., flat=.8, rough=.16, rk=3.)
SETS["linoleum"] = B("ph_linoleum_brown", 2048, (.30, .315, .285), sat=.14, contrast=1.0, flat=.9, flat_s=60, nk=.45, rough=.40, rk=3.)
SETS["plaster_old"] = B("PaintedPlaster017", (2048, 1024), (.62, .615, .59), sat=.6, contrast=1.6, flat=.2, nk=.7, rough=.62, rk=2.)
SETS["carpet_pile"] = B("Carpet012", 2048, (.036, .036, .037), sat=.12, contrast=1.1, flat=.8, rough=.95, rk=1.)
SETS["wool_rug"] = B("Carpet016", 1024, (.42, .39, .335), sat=.55, contrast=1.2, flat=.6, rough=.92, rk=1.)
SETS["linen"] = B("ph_rough_linen", (1024, 1024), (.46, .435, .39), sat=.10, contrast=1.3, flat=.7, rough=.88, rk=1.)
SETS["wool_weave"] = B("Fabric030", 1024, (.115, .114, .112), sat=.4, contrast=1.1, flat=.6, rough=.92, rk=1., nk=.8)
SETS["curtain_weave"] = B("Fabric066", 1024, (.36, .37, .32), sat=.7, contrast=1.2, flat=.6, rough=.9, rk=1.)
SETS["leather"] = B("Leather026", 1024, (.30, .30, .30), sat=0., contrast=.6, flat=.4, rough=.42, rk=2.5, nk=1.6)
SETS["rubber"] = B("Rubber004", 1024, (.022, .022, .0225), sat=.15, contrast=.9, flat=.5, rough=.72, rk=1.5)
SETS["rubber_fleck"] = B("Rubber001", 1024, (.03, .031, .032), sat=.6, contrast=1., flat=.5, rough=.66, rk=1.5)
SETS["plastic_worn"] = B("Plastic012B", 1024, (.5, .5, .5), sat=0., contrast=.7, flat=.3, rough=.46, rk=1.6)
SETS["powder_black"] = B("Metal027", 1024, (.020, .020, .021), sat=.2, contrast=1., flat=.5, rough=.5, rk=3.)
SETS["enamel_rust"] = B("PaintedMetal010", 1024, (.50, .49, .45), sat=.8, contrast=1., flat=0., rough=.4, rk=1.)
SETS["asphalt"] = B("Asphalt025C", 2048, (.040, .040, .0405), sat=.25, contrast=1.3, flat=.7, flat_s=160, rough=.82, rk=2., nk=1.2)
SETS["slabs_dark"] = B("PavingStones127", 2048, (.085, .084, .082), sat=.35, contrast=.8, flat=0., rough=.6, rk=1.5)
SETS["mulch"] = B("Ground048", 1024, (.042, .030, .022), sat=.6, contrast=1., flat=.4, rough=.86, rk=1.5)
SETS["gravel"] = B("Gravel024", 1024, (.125, .123, .118), sat=.6, contrast=1., flat=.5, rough=.75, rk=1.5)
SETS["moss"] = B("Moss002", 1024, (.045, .066, .017), sat=.65, contrast=1., flat=.4, rough=.9, rk=1.)
# --- composed and synthesised sets -------------------------------------------------------------------------------
@synth
def concrete_board():
	"""cement skin of board formwork: colour of a cast wall, relief of sawn timber, air bubbles. Grain runs along V."""
	b = basic("", "Concrete044A", 2048, (.315, .305, .287), sat=.55, contrast=.6, flat=.3, flat_s=260, rough=.7, rk=1.2)
	g = np.rot90(norm01(load("Wood051", "Displacement", (2048, 2048)))); r = np.random.default_rng(4)
	pits = np.zeros((2048, 2048), np.float32); crowd = spectral(2048, 2.2, 2, 30, 77)
	for i in range(5200):   # trapped air: mostly pinheads, a few pea-sized, in clusters
		y0, x0, rad = r.integers(0, 2048), r.integers(0, 2048), min(.8 + r.pareto(2.6) * 1.1, 8)
		if crowd[y0, x0] < r.uniform(.25, .95): continue
		q = int(rad * 1.6) + 2; yy, xx = np.mgrid[-q:q + 1, -q:q + 1]; k = 1 - smooth(rad * .55, rad * 1.15, np.hypot(xx * r.uniform(.8, 1.1), yy * r.uniform(.7, 1.1)) + r.normal(0, .15, xx.shape)); iy, ix = (y0 + yy) % 2048, (x0 + xx) % 2048; pits[iy, ix] = np.maximum(pits[iy, ix], k)
	pits = blur(pits, .6)
	fine = spectral(2048, 1.2, 40, 700, 9); h = g * 2.6 + fine * 1.5 - pits * 9; b["nxy"] = np.clip(b["nxy"] * .8 + normal_of(h, .42), -.95, .95)
	b["c"] = b["c"] * (1 + (g - .5) * .08)[..., None] * (1 - pits * .55)[..., None]; b["r"] = np.clip(b["r"] + (.5 - g) * .12, 0, 1); b["ao"] = np.clip(1 - pits * .7, 0, 1); b["a"] = np.clip(g * .75 + .2 - pits, 0, 1); return b
@synth
def plaster_fine():
	"""roller-applied matt emulsion: fine stipple with a slow hand-made unevenness"""
	n = 1024; st = spectral(n, .4, 110, 330, 2); lo = spectral(n, 2.6, 1, 10, 3); h = st * 1.1 + lo * 5
	c = np.ones((n, n, 3)) * .62 * (1 + (st - .5) * .035 + (lo - .5) * .03)[..., None]
	return dict(c=c, a=np.clip(st * .6 + lo * .4, 0, 1), nxy=normal_of(h, .32), r=np.clip(.66 + (st - .5) * .14 + (lo - .5) * .08, 0, 1), ao=np.clip(.94 + st * .06, 0, 1))
@synth
def paint_aged():
	"""old gloss wall paint over plaster. Alpha = paint still there, so the tint never colours the chips."""
	n = 2048; st = spectral(n, .6, 260, 800, 12); lo = spectral(n, 2.6, 2, 30, 13)
	big = spectral(n, 1.9, 3, 200, 14); det = spectral(n, 1.3, 20, 500, 15); m = big + (det - .5) * .22; keep = 1 - smooth(.935, .947, m)
	ed = np.clip(blur(keep, 5) - blur(keep, 1.2), 0, 1); rim = np.clip(blur(1 - keep, 3) * keep, 0, 1); p = np.ones((n, n, 3)) * .60 * (1 + (st - .5) * .05 + (lo - .5) * .10)[..., None]
	base = np.array([.40, .375, .33]) * (.75 + det * .5)[..., None]; c = p * keep[..., None] + base * (1 - keep)[..., None]; c = c * (1 - rim * .35)[..., None]
	h = keep * 3.2 + st * .8 * keep + lo * 8 + det * 2.5 * (1 - keep)
	return dict(c=np.clip(c, 0, .9), a=keep, nxy=np.clip(normal_of(h, .40), -.95, .95), r=np.clip(np.where(keep > .5, .42 + (st - .5) * .16 + (lo - .5) * .2, .88), 0, 1), ao=np.clip(1 - ed * 1.2, 0, 1))
@synth
def glaze():
	"""ceramic glaze: nearly flat, slightly wavy so that reflections bend"""
	n = 1024; lo = spectral(n, 2.6, 2, 18, 21); mid = spectral(n, 1.6, 20, 160, 22); sp = spectral(n, 0, 200, 512, 23); pin = smooth(.985, 1., sp)
	h = lo * 16 + mid * .8 - pin * 1.2
	return dict(c=np.ones((n, n, 3)) * np.array([.70, .70, .685]) * (1 + (mid - .5) * .03 + (lo - .5) * .05 - pin * .2)[..., None], a=lo, nxy=normal_of(h, .13), r=np.clip(.12 + mid * .09 + pin * .3, 0, 1), ao=1 - pin * .3)
@synth
def stoneware():
	"""dark unglazed porcelain slab with cloudy pigment and a soft structured surface"""
	n = 2048; a = spectral(n, 2.0, 2, 300, 31); b = spectral(n, 1.2, 60, 900, 32); s = spectral(n, 1.8, 4, 200, 33, (1, 3.2)); v = .55 * a + .3 * s + .15 * b
	c = np.array([.060, .060, .061]) * (.55 + v * .9)[..., None]; h = b * 1.6 + s * 6
	return dict(c=c, a=v, nxy=normal_of(h, .4), r=np.clip(.42 + (b - .5) * .3 + (a - .5) * .12, 0, 1), ao=np.clip(.9 + b * .1, 0, 1))
@synth
def carpet_loop():
	"""loop-pile carpet tile, 0.5 m: rows of tufts along V, yarn blended in four greys with long directional runs"""
	n = 1024; k = 128; y, x = np.mgrid[0:n, 0:n] / n * k; r = np.random.default_rng(5); row = np.floor(x).astype(int) % k; yo = y + r.random(k)[row]; col = np.floor(yo).astype(int) % k
	fx = x - np.floor(x) - .5; fy = yo - np.floor(yo) - .5; t = r.random((k, k)); jx = (r.random((k, k)) - .5) * .25; d = np.hypot((fx + jx[row, col]) * 1.05, fy * .86); bump = np.sqrt(np.clip(1 - (d / .56) ** 2, 0, 1))
	run = nd.gaussian_filter(r.standard_normal((k, k)), [.6, 7], mode="wrap"); run = norm01(run, 2, 98); band = nd.gaussian_filter1d(r.standard_normal(k), .8, mode="wrap"); band = norm01(band)[:, None]
	tn = .55 * run + .25 * band + .2 * t; sh = np.array([.018, .034, .058, .10])[np.clip((tn * 4.2 - .1).astype(int), 0, 3)] * (.85 + .3 * t); fib = spectral(n, .3, 150, 512, 6)
	c = sh[row, col][..., None] * np.array([1., .985, .955]) * (.35 + .65 * bump)[..., None] * (.75 + .5 * fib)[..., None]; h = bump * 4.2 * (.75 + .5 * t[row, col]) + fib * 1.4
	return dict(c=c, a=bump, nxy=np.clip(normal_of(h, .75), -.95, .95), r=np.full((n, n), .96), ao=.35 + .65 * bump)
@synth
def mineral_fibre():
	"""suspended ceiling board, 0.6 m: needled pinholes and short random fissures"""
	n = 1024; r = np.random.default_rng(8); h = np.zeros((n, n), np.float32); py, px = r.integers(0, n, 5200), r.integers(0, n, 5200); h[py, px] = r.uniform(.5, 1.6, 5200)
	h = blur(h, 1.0) * 6; f = np.zeros((n, n), np.float32)
	for i in range(1500):
		x, y, a, l = r.uniform(0, n), r.uniform(0, n), r.normal(0, .5) + (np.pi / 2 if r.random() < .25 else 0), r.uniform(4, 26)
		for s in np.linspace(0, l, int(l * 2) + 2): a += r.normal(0, .16); x += .5 * np.cos(a); y += .5 * np.sin(a); w = np.sin(np.pi * min(s / l, 1)); f[int(y) % n, int(x) % n] = max(f[int(y) % n, int(x) % n], w)
	f = np.clip(blur(f, 1.1) * 3.2, 0, 1); pit = np.clip(np.clip(h, 0, 1) * .8 + f, 0, 1); g = spectral(n, .8, 40, 500, 7); lo = spectral(n, 2, 2, 20, 17)
	c = np.ones((n, n, 3)) * np.array([.70, .695, .67]) * (1 + (g - .5) * .06 + (lo - .5) * .04)[..., None] * (1 - pit * .78)[..., None]
	return dict(c=c, a=1 - pit, nxy=np.clip(normal_of(-pit * 6 + g * 1.2, .5), -.95, .95), r=np.clip(.92 + g * .06, 0, 1), ao=1 - pit * .75)
@synth
def paint_metal():
	"""sprayed enamel on sheet steel: orange peel, a few runs and dings"""
	n = 1024; op = spectral(n, .8, 30, 130, 41); lo = spectral(n, 2.4, 2, 14, 42); mic = spectral(n, .2, 200, 512, 43)
	return dict(c=np.ones((n, n, 3)) * .5 * (1 + (lo - .5) * .06 + (mic - .5) * .03)[..., None], a=op, nxy=normal_of(op * 1.3 + lo * 3, .3), r=np.clip(.36 + (op - .5) * .10 + (mic - .5) * .10 + (lo - .5) * .10, 0, 1), ao=np.ones((n, n)))
@synth
def steel_brush():
	"""satin stainless: fine grinding lines along U, no spots"""
	n = 1024; a = spectral(n, .5, 6, 512, 44, (26, 1)); b = spectral(n, 1., 4, 300, 45, (60, 1)); lo = spectral(n, 2.4, 1, 8, 46); v = .6 * a + .4 * b
	return dict(c=np.ones((n, n, 3)) * np.array([.56, .555, .545]) * (1 + (v - .5) * .14)[..., None], a=v, nxy=normal_of(v * 1.7, .5), r=np.clip(.30 + (v - .5) * .20 + (lo - .5) * .05, .05, 1), ao=np.ones((n, n)))
@synth
def steel_scratch():
	"""used stainless: soft rolled sheen under hairline scratches in every direction"""
	n = 1024; S = (n, n); sc = np.clip(load("Scratches003", "Opacity", S) * 1.5 + np.rot90(load("Scratches005", "Opacity", S)) * 1.1 + np.rot90(load("Scratches003", "Opacity", S), 2) * .8, 0, 1); a = spectral(n, .4, 40, 512, 47); lo = spectral(n, 2.2, 2, 24, 48)
	return dict(c=np.ones((n, n, 3)) * np.array([.53, .525, .515]) * (1 + (a - .5) * .06 + (lo - .5) * .08 + sc * .12)[..., None], a=np.clip(.5 + sc * .5, 0, 1), nxy=normal_of(a * .7 - sc * 1.6, .4), r=np.clip(.33 + (a - .5) * .08 + (lo - .5) * .12 + sc * .16, .05, 1), ao=np.ones((n, n)))
@synth
def zinc():
	"""hot-dip galvanised sheet: crystal spangles of 5 to 15 mm, each with its own tone"""
	n = 1024; r = np.random.default_rng(49); k = 900; p = r.random((k, 2)) * n; q = np.concatenate([p + [dx * n, dy * n] for dx in (-1, 0, 1) for dy in (-1, 0, 1)]); from scipy.spatial import cKDTree
	y, x = np.mgrid[0:n, 0:n]; wob = spectral(n, 1.6, 6, 120, 50) - .5; wob2 = spectral(n, 1.6, 6, 120, 53) - .5; pts = np.stack([y + wob * 26, x + wob2 * 26], -1).reshape(-1, 2); d, i = cKDTree(q).query(pts, k=2); idn = (i[:, 0] % k).reshape(n, n); edge = np.clip((d[:, 1] - d[:, 0]).reshape(n, n) / 3, 0, 1); t = r.random(k)[idn]; tl = (r.random((k, 2)) - .5)[idn]; a = spectral(n, .5, 60, 512, 54)
	feather = np.sin((x * np.cos(t * 40) + y * np.sin(t * 40)) * .55) * .5 + .5
	return dict(c=np.ones((n, n, 3)) * np.array([.42, .43, .435]) * (.80 + .36 * t + .05 * feather + (a - .5) * .06 - (1 - edge) * .06)[..., None], a=t, nxy=np.clip(tl * .05 + normal_of(a * .5, .3), -.5, .5), r=np.clip(.40 + (t - .5) * .22 + (feather - .5) * .05, .1, 1), ao=np.ones((n, n)))
@synth
def paper():
	n = 512; a = spectral(n, .9, 20, 256, 51); b = spectral(n, 2.2, 2, 16, 52)
	return dict(c=np.ones((n, n, 3)) * np.array([.74, .73, .69]) * (1 + (a - .5) * .05 + (b - .5) * .05)[..., None], a=b, nxy=normal_of(a * 1.2 + b * 10, .3), r=np.clip(.85 + (a - .5) * .1, 0, 1), ao=np.ones((n, n)))
# --- shared masks: one sample each, used by every surface -------------------------------------------------------
def masks(name):
	os.makedirs(OUT, exist_ok=True); u8 = lambda x: (np.clip(x, 0, 1) * 255 + .5).astype(np.uint8)
	def put(n, chans, hq): Image.fromarray(np.dstack([u8(c) for c in chans]), "RGBA").save(f"{OUT}/{n}.webp", lossless=True, exact=True, quality=60); importfile(f"{OUT}/{n}.webp", hq); print(n, flush=True)
	n = 512; put("mask_macro", [spectral(n, 2.6, 1, 24, 61), spectral(n, 2., 5, 120, 62), spectral(n, 3., 2, 9, 63), spectral(n, 1.2, 12, 200, 64)], True)
	S = (1024, 1024); hand = np.clip(load("Fingerprints002", "Opacity", S) * .9, 0, 1); hand = np.clip(hand * smooth(.35, .75, spectral(1024, 2.4, 2, 12, 71)), 0, 1)
	leak = np.clip((1 - load("Leaking012B", "Color", S)) * 2.2, 0, 1); st = norm01(load("SurfaceImperfections003", "Opacity", S), 2, 99); streak = np.clip(st * .55 + leak * .9, 0, 1)
	sc = np.clip(load("Scratches003", "Opacity", S) * 1.6 + load("Scratches005", "Opacity", S) * 1., 0, 1); dust = norm01(load("SurfaceImperfections014", "Opacity", S), 2, 98)
	put("mask_wear", [hand, streak, sc, dust], True)
	g = spectral(1024, .7, 60, 512, 81); g2 = spectral(1024, 1.4, 8, 90, 82); nm = normal_of(g * 1.8 + g2 * 5, .5); put("mask_detail", [nm[..., 0] * .5 + .5, nm[..., 1] * .5 + .5, g, g2], True)
	fp = np.clip(load("Fingerprints009", "Opacity", S) * 1.5, 0, 1) * smooth(.45, .8, spectral(1024, 2.2, 2, 10, 91)); sm = norm01(load("SurfaceImperfections003", "Opacity", S)); y, x = np.mgrid[0:1024, 0:1024] / 1024.
	wf = lambda t: np.abs((t * 8 + .5) % 1 - .5) / 8 * .1; wx, wy = wf(x + .0009 * np.sin(y * 50.27)), wf(y + .0009 * np.sin(x * 50.27)); wire = 1 - smooth(.00034, .00055, np.minimum(wx, wy)); r = np.random.default_rng(92)
	dr = np.zeros(S, np.float32)
	for i in range(900):
		a, b, c = r.integers(0, 1024), r.integers(0, 1024), 2 + r.pareto(2.2) * 2.2; c = min(c, 13); q = int(c) + 2; yy, xx = np.mgrid[-q:q + 1, -q:q + 1]; k = np.clip(1 - (np.hypot(xx * 1.08, yy * .92) / c) ** 2, 0, 1); iy, ix = (a + yy) % 1024, (b + xx) % 1024; dr[iy, ix] = np.maximum(dr[iy, ix], k)
	put("mask_glass", [fp, sm, wire, dr], True)
SETS["masks"] = masks
def job(n):
	try: SETS[n](n)
	except Exception as e: print("FAILED", n, repr(e), flush=True)
if __name__ == "__main__":
	names = sys.argv[1:] or list(SETS)
	with mp.Pool(5) as p: p.map(job, names, chunksize=1)
