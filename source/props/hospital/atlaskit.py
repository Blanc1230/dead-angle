"""Atlas packing, fonts and pictograms for printed props. Fonts: Inter as shipped with Blender, Noto Sans TC and JetBrains Mono from game/assets/fonts (all SIL OFL 1.1); only rasterised text is stored."""
import json, math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))); OUT = os.path.join(ROOT, "game/assets/models/ward_common"); FD = "/Applications/Blender.app/Contents/Resources/5.1/datafiles/fonts/"
INK = (34, 36, 36); PAPER = (222, 218, 205); WHITE = (232, 230, 222); GREEN = (22, 104, 74); RED = (160, 38, 30); BLUE = (34, 78, 116); AMBER = (206, 146, 34); GREY = (120, 122, 118); TEAL = (54, 116, 112)
_c = {}
def F(size, w=400, cjk=False, mono=False):
	k = (int(size), w, cjk, mono)
	if k not in _c:
		if cjk: f = ImageFont.truetype(os.path.join(ROOT, "game/assets/fonts/NotoSansTC-VF.ttf"), int(size)); f.set_variation_by_axes([w])
		elif mono: f = ImageFont.truetype(os.path.join(ROOT, "game/assets/fonts/JetBrainsMono-VF.ttf"), int(size)); f.set_variation_by_axes([w])
		else:
			f = ImageFont.truetype(FD + "Inter.woff2", int(size))
			try: f.set_variation_by_axes([14, w] if len(f.get_variation_axes()) > 1 else [w])
			except Exception: pass
		_c[k] = f
	return _c[k]
def is_cjk(c): return ord(c) > 0x2E7F
class Cv:
	"""Drawing surface at twice the final resolution."""
	S = 2
	def __init__(s, w, h, bg=PAPER): s.w, s.h = w, h; s.im = Image.new("RGB", (w * s.S, h * s.S), bg); s.d = ImageDraw.Draw(s.im)
	def rect(s, x, y, w, h, fill=None, line=None, lw=1, r=0): S = s.S; s.d.rounded_rectangle([x * S, y * S, (x + w) * S - 1, (y + h) * S - 1], r * S, fill, line, max(1, int(lw * S)))
	def line(s, pts, fill=INK, w=1, joint="curve"): S = s.S; s.d.line([(x * S, y * S) for x, y in pts], fill, max(1, int(w * S)), joint)
	def poly(s, pts, fill=INK): S = s.S; s.d.polygon([(x * S, y * S) for x, y in pts], fill)
	def disc(s, x, y, r, fill=None, line=None, lw=1): S = s.S; s.d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill, line, max(1, int(lw * S)))
	def limb(s, pts, fill, w):
		s.line(pts, fill, w)
		for x, y in pts: s.disc(x, y, w / 2, fill)
	def width(s, t, size, w=400, mono=False): return sum(F(size * s.S, w, is_cjk(c), mono).getlength(c) for c in t) / s.S
	def text(s, x, y, t, size, fill=INK, w=400, anchor="l", mono=False, track=0):
		"""y is the baseline-independent top of the line box; mixes Latin and Chinese runs."""
		tot = s.width(t, size, w, mono) + track * max(0, len(t) - 1); x = x - (tot if anchor == "r" else tot / 2 if anchor == "m" else 0); S = s.S
		for c in t:
			f = F(size * S, w, is_cjk(c), mono); s.d.text((x * S, (y + size * .86) * S), c, fill, f, anchor="ls"); x += f.getlength(c) / S + track
		return x
	def lines(s, x, y, w, n, gap, fill=(120, 120, 116), rng=random, h=1.2):
		for i in range(n): s.rect(x, y + i * gap, w * (rng.uniform(.55, 1) if i % 4 == 3 else rng.uniform(.9, 1)), h, fill)
	def done(s): return s.im.resize((s.w, s.h), Image.LANCZOS)
class Atlas:
	def __init__(s, name, size, mat): s.name, s.size, s.mat = name, size, mat; s.items = []; s.alias = {}
	def add(s, name, im, mat=None): s.items.append((name, im.done() if isinstance(im, Cv) else im.convert("RGB"), mat or s.mat))
	def sub(s, name, parent, x0, y0, x1, y1, mat=None): s.alias[name] = (parent, x0, y0, x1, y1, mat)
	def save(s, pad=4):
		W, H = s.size; A = Image.new("RGB", (W, H), (150, 148, 140)); J = {}; x = y = pad; row = 0
		for name, im, mat in sorted(s.items, key=lambda t: (-t[1].size[1], t[0])):
			w, h = im.size
			if x + w + pad > W: x = pad; y += row + 2 * pad; row = 0
			if y + h + pad > H: raise SystemExit("%s is full at %s" % (s.name, name))
			for dx, dy in ((-pad, 0), (pad, 0), (0, -pad), (0, pad)): A.paste(im, (x + dx, y + dy))
			A.paste(im, (x, y)); J[name] = dict(uv=[(x + .5) / W, (y + .5) / H, (x + w - .5) / W, (y + h - .5) / H], mat=mat, px=[w, h]); x += w + 2 * pad; row = max(row, h)
		for n, (p, a, b, c, d, m) in s.alias.items(): u = J[p]["uv"]; J[n] = dict(uv=[u[0] + (u[2] - u[0]) * a, u[1] + (u[3] - u[1]) * b, u[0] + (u[2] - u[0]) * c, u[1] + (u[3] - u[1]) * d], mat=m or J[p]["mat"], px=[0, 0])
		A.save(os.path.join(OUT, s.name + ".png"), optimize=True); json.dump(J, open(os.path.join(OUT, s.name + ".json"), "w"), indent=0); print(s.name, len(J), "cells, filled to", round((y + row) / H, 2))
# --- original pictograms, drawn in a 100 x 100 box at (x, y) scaled by k
def runner(c, x, y, k, col):
	p = lambda a, b: (x + a * k, y + b * k); c.disc(*p(61, 13), 8.5 * k, col); c.limb([p(54, 27), p(46, 54)], col, 13 * k); c.limb([p(55, 27), p(70, 40), p(83, 35)], col, 6.5 * k); c.limb([p(50, 28), p(33, 34), p(28, 49)], col, 6.5 * k); c.limb([p(47, 55), p(64, 66), p(60, 88)], col, 8.5 * k); c.limb([p(44, 55), p(36, 74), p(15, 78)], col, 8.5 * k)
def door_man(c, x, y, k, col, bg):
	c.rect(x + 50 * k, y, 50 * k, 100 * k, col); c.rect(x + 56 * k, y + 6 * k, 38 * k, 94 * k, bg); runner(c, x + 2 * k, y + 5 * k, .92 * k, col)
def arrow(c, x, y, k, col, ang=0, w=11):
	a = math.radians(ang); r = lambda u, v: (x + 50 * k + (u * math.cos(a) - v * math.sin(a)) * k, y + 50 * k + (u * math.sin(a) + v * math.cos(a)) * k); c.line([r(-34, 0), r(28, 0)], col, w * k); c.line([r(6, -27), r(34, 0), r(6, 27)], col, w * k, joint=None)
def person(c, x, y, k, col, dress=False):
	p = lambda a, b: (x + a * k, y + b * k); c.disc(*p(50, 12), 9 * k, col)
	if dress: c.poly([p(42, 25), p(58, 25), p(72, 66), p(28, 66)], col); c.limb([p(43, 66), p(43, 95)], col, 8 * k); c.limb([p(57, 66), p(57, 95)], col, 8 * k); c.limb([p(41, 28), p(28, 55)], col, 6 * k); c.limb([p(59, 28), p(72, 55)], col, 6 * k)
	else: c.rect(x + 37 * k, y + 24 * k, 26 * k, 38 * k, col, r=5 * k); c.limb([p(43, 60), p(43, 95)], col, 10 * k); c.limb([p(57, 60), p(57, 95)], col, 10 * k); c.limb([p(34, 29), p(30, 56)], col, 6.5 * k); c.limb([p(66, 29), p(70, 56)], col, 6.5 * k)
def wheel(c, x, y, k, col):
	p = lambda a, b: (x + a * k, y + b * k); c.disc(*p(46, 14), 8 * k, col); c.disc(*p(46, 66), 25 * k, None, col, 7 * k); c.limb([p(46, 27), p(48, 55), p(70, 55), p(80, 84), p(90, 82)], col, 8 * k)
def hazard(c, x, y, k, col, bg, sym="!"):
	c.poly([(x + 50 * k, y + 4 * k), (x + 98 * k, y + 90 * k), (x + 2 * k, y + 90 * k)], col); c.poly([(x + 50 * k, y + 17 * k), (x + 87 * k, y + 83 * k), (x + 13 * k, y + 83 * k)], bg)
	if sym == "bolt": c.poly([(x + 55 * k, y + 30 * k), (x + 40 * k, y + 60 * k), (x + 50 * k, y + 58 * k), (x + 44 * k, y + 80 * k), (x + 63 * k, y + 50 * k), (x + 52 * k, y + 52 * k)], col)
	elif sym == "bio": bio(c, x + 50 * k, y + 60 * k, .19 * k, col, bg)
	elif sym == "slip": c.disc(x + 58 * k, y + 36 * k, 4.5 * k, col); c.limb([(x + 54 * k, y + 44 * k), (x + 46 * k, y + 60 * k)], col, 5 * k); c.limb([(x + 46 * k, y + 60 * k), (x + 60 * k, y + 64 * k), (x + 68 * k, y + 74 * k)], col, 4 * k); c.limb([(x + 46 * k, y + 60 * k), (x + 40 * k, y + 74 * k)], col, 4 * k); c.limb([(x + 53 * k, y + 46 * k), (x + 64 * k, y + 50 * k)], col, 3.2 * k); c.limb([(x + 53 * k, y + 46 * k), (x + 42 * k, y + 48 * k)], col, 3.2 * k); c.line([(x + 26 * k, y + 78 * k), (x + 74 * k, y + 78 * k)], col, 2 * k)
	else: c.poly([(x + 45 * k, y + 34 * k), (x + 55 * k, y + 34 * k), (x + 52.5 * k, y + 62 * k), (x + 47.5 * k, y + 62 * k)], col); c.disc(x + 50 * k, y + 71 * k, 4.5 * k, col)
def bio(c, x, y, k, col, bg):
	for i in range(3): a = math.radians(-90 + 120 * i); X, Y = x + 32 * k * math.cos(a), y + 32 * k * math.sin(a); c.disc(X, Y, 34 * k, col)
	for i in range(3): a = math.radians(-90 + 120 * i); X, Y = x + 44 * k * math.cos(a), y + 44 * k * math.sin(a); c.disc(X, Y, 28 * k, bg)
	c.disc(x, y, 34 * k, None, col, 7 * k); c.disc(x, y, 9 * k, bg)
def cross(c, x, y, k, col): c.rect(x + 36 * k, y + 8 * k, 28 * k, 84 * k, col); c.rect(x + 8 * k, y + 36 * k, 84 * k, 28 * k, col)
def flame(c, x, y, k, col): c.poly([(x + a * k, y + b * k) for a, b in ((50, 4), (62, 26), (74, 40), (80, 62), (70, 84), (50, 94), (30, 84), (20, 62), (28, 42), (36, 52), (42, 30))], col)
def extinguisher(c, x, y, k, col): c.rect(x + 34 * k, y + 32 * k, 32 * k, 62 * k, col, r=9 * k); c.rect(x + 44 * k, y + 20 * k, 12 * k, 14 * k, col); c.limb([(x + 34 * k, y + 16 * k), (x + 64 * k, y + 16 * k)], col, 6 * k); c.limb([(x + 46 * k, y + 22 * k), (x + 24 * k, y + 30 * k), (x + 18 * k, y + 62 * k)], col, 5 * k)
def elevator(c, x, y, k, col, bg): c.rect(x + 8 * k, y + 26 * k, 84 * k, 70 * k, col); [person(c, x + dx * k, y + 32 * k, .58 * k, bg) for dx in (0, 21, 42)]; c.poly([(x + 28 * k, y + 20 * k), (x + 38 * k, y + 4 * k), (x + 48 * k, y + 20 * k)], col); c.poly([(x + 52 * k, y + 4 * k), (x + 72 * k, y + 4 * k), (x + 62 * k, y + 20 * k)], col)
def stairs(c, x, y, k, col): c.poly([(x + a * k, y + b * k) for a, b in ((6, 94), (6, 78), (28, 78), (28, 62), (50, 62), (50, 46), (72, 46), (72, 30), (94, 30), (94, 94))], col); c.limb([(x + 10 * k, y + 52 * k), (x + 66 * k, y + 10 * k)], col, 5 * k)
