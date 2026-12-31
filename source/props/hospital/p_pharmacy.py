"""Medicine cabinet, pharmacy racks, refrigerator, specimen bottles."""
from p_common import *
CS = {i: ((.110, .045, .055), (.065, .040, .100), (.080, .060, .075), (.140, .035, .042), (.095, .030, .065))[i % 5] for i in range(30)}
def bottle(p, at, k, r=.026, h=.085, amber=True, cap="plastic_white", rot=0, lying=False):
	"""Pill or syrup bottle with wrap label k."""
	with p.push(at, (0, 90 if lying else 0, rot)):
		with p.push((0, 0, -h / 2 if lying else 0)):
			m = "glass_amber" if amber else "plastic_white"; p.lathe([(r * .86, 0), (r, .004), (r, h * .70), (r * .92, h * .78), (r * .55, h * .84), (r * .55, h * .86)], m, seg=14, cap0=True, cap1=True, wear=0); p.lathe([(r * .66, h * .86), (r * .68, h * .87), (r * .68, h * .99), (r * .60, h)], cap, seg=14, cap1=True); c = cell("wrap%d" % (k % 12))["uv"]; n = 14; vs, uv = [], []; h0, h1 = h * .12, h * .64; rr = r + .0004
			for j in (0, 1):
				for i in range(n + 1): a = math.radians(90) + 2 * math.pi * (i / n - .5); vs.append((rr * math.cos(a), rr * math.sin(a), h0 + (h1 - h0) * j)); uv.append((c[0] + (c[2] - c[0]) * i / n, c[3] + (c[1] - c[3]) * j))
			p.raw(vs, [[i, i + 1, n + 2 + i, n + 1 + i] for i in range(n)], "pharma", uv, wear=0)
def fill_shelf(p, w, d, z, clear, kind="mix", density=.86, y0=0.0, k0=0):
	"""Rows of cartons and bottles on a shelf whose top is z."""
	r = p.rng; x = -w / 2 + .012; k = k0
	while x < w / 2 - .06:
		if r.random() > density: x += r.uniform(.03, .13); continue
		if kind == "bottles" or (kind == "mix" and r.random() < .22):
			rad_ = r.choice((.022, .026, .032, .038)); h = rad_ * r.uniform(3.0, 3.6); n = r.randint(2, 6); lab = r.randint(0, 11); am = r.random() < .7; cap = r.choice(("plastic_white", "plastic_dark", "plastic_blue"))
			for i in range(n):
				if x + rad_ > w / 2 - .02 or h > clear - .02: break
				for row in range(r.choice((1, 2))): bottle(p, (x + rad_, y0 + d / 2 - .03 - rad_ - row * rad_ * 2.15 + r.uniform(-.006, .006), z), lab, rad_, h, am, cap, r.uniform(-35, 35))
				x += rad_ * 2.08 + r.uniform(0, .006)
			x += r.uniform(.004, .03); continue
		k = (k + r.randint(1, 9)) % 30; bw, bd, bh = CS[k]; f = r.randint(1, 4); up = max(1, min(int((clear - .02) / bh), r.randint(1, 5))); name = "carton%d" % k
		for i in range(f):
			if x + bw > w / 2 - .008: break
			top = max(1, up - (r.randint(0, 2) if i == f - 1 else 0))
			for t in range(top): p.carton(name, (bw, bd, bh), (x + bw / 2 + r.uniform(-.003, .003), y0 + d / 2 - .02 - bd / 2 - r.uniform(0, .012), z + t * bh), (0, 0, r.uniform(-2.5, 2.5)))
			if bd * 2 < d - .05 and r.random() < .75: p.box((bw * .96, bd, bh * top * .98), (x + bw / 2, y0 + d / 2 - .035 - bd * 1.6, z + bh * top * .49), "paper", 0, wear=0, sub=9)
			x += bw + r.uniform(.001, .005)
		x += r.uniform(.002, .03)
def rack(p, w=.95, d=.38, h=2.05, levels=(.12, .50, .84, 1.14, 1.44, 1.74, 2.02), post="enamel_grey", shelf="enamel_grey"):
	for sx in (-1, 1):
		for sy in (-1, 1): x, y = sx * w / 2, sy * d / 2; p.prism([(0, 0), (-sx * .034, 0), (-sx * .034, .002), (-sx * .002, .002), (-sx * .002, .034), (0, .034)] if 0 else [(-.001, 0), (.001, 0), (.001, h), (-.001, h)], .032, (x, y - sy * .016, 0), (0, 0, 0), post, 0); p.prism([(-.016, 0), (.016, 0), (.016, h), (-.016, h)], .002, (x - sx * .016, y, 0), (0, 0, 0), post, 0); p.box((.045, .045, .006), (x - sx * .012, y - sy * .012, .003), "plastic_dark", .001, 1)
	for z in levels: p.box((w - .006, d - .006, .003), (0, 0, z), shelf, 0, sub=.3, wear=0); [p.box((w - .006, .0025, .032), (0, s * (d / 2 - .003), z - .015), shelf, .001, 1, sub=.3) for s in (-1, 1)]; [p.box((.0025, d - .006, .032), (s * (w / 2 - .003), 0, z - .015), shelf, .001, 1) for s in (-1, 1)]
	for s in (-1, 1): p.tube([(s * (w / 2 - .004), -d / 2 + .02, .2), (s * (w / 2 - .004), d / 2 - .02, 1.0)], .003, post, seg=5); h > 1.95 and p.tube([(s * (w / 2 - .004), d / 2 - .02, 1.05), (s * (w / 2 - .004), -d / 2 + .02, 1.9)], .003, post, seg=5)
	[p.cyl(.004, .003, (sx * (w / 2 - .016), sy * (d / 2 + .001), z - .015), "steel_dull", "Y", 6, 0) for z in levels for sx in (-1, 1) for sy in (-1, 1)]
def shelf_cols(p, w, d, h, levels): p.col((w, d, h * .96), (0, 0, h * .48), "metal")
L7 = (.12, .50, .84, 1.14, 1.44, 1.74)
def stock(p, kinds, dens, w=.95, d=.38):
	rack(p, w, d); tags = "carton"
	for i, z in enumerate(L7): fill_shelf(p, w - .02, d, z + .0015, (L7 + (2.02,))[i + 1] - z - .05, kinds[i % len(kinds)], dens, k0=i * 4)
	shelf_cols(p, w, d, 2.05, L7)
@prop("pharmacy_shelf_full", desc="pharmacy rack, full: about 170 cartons and 40 bottles", surface="metal", rays=16)
def ps(p): stock(p, ("mix", "boxes", "mix", "boxes", "bottles", "mix"), .95)
@prop("pharmacy_shelf_half", desc="pharmacy rack, half emptied, gaps and a few cartons knocked over", surface="metal", rays=16)
def ps2(p):
	stock(p, ("boxes", "mix", "boxes", "bottles", "mix", "boxes"), .52); r = p.rng
	for i in range(9): k = r.randint(0, 29); s = CS[k]; z = L7[r.randint(0, 5)] + .002; p.carton("carton%d" % k, (s[0], s[2], s[1]) if 0 else s, (r.uniform(-.36, .36), .10, z + .0), (0, 0, r.uniform(20, 160)))
	[bottle(p, (r.uniform(-.3, .3), .12, L7[i] + .026), i, .024, .08, True, rot=r.uniform(0, 180), lying=True) for i in (1, 3, 4)]
@prop("pharmacy_shelf_empty", desc="empty steel rack, dusty, one carton left", surface="metal", rays=20)
def ps3(p): rack(p); p.carton("carton7", CS[7], (.20, .05, .8415), (0, 0, 28)); bottle(p, (-.22, .02, 1.168), 3, .026, .085, True, rot=40, lying=True); shelf_cols(p, .95, .38, 2.05, L7)
@prop("pharmacy_shelf_low", desc="low dispensing shelf, 1.1 m, cartons and bottles", surface="metal", rays=16)
def ps4(p):
	lv = (.12, .46, .78, 1.08); rack(p, .95, .34, 1.10, lv)
	for i, z in enumerate(lv): fill_shelf(p, .93, .34, z + .0015, .28 if i < 3 else .22, ("boxes", "mix", "mix", "bottles")[i], .85, k0=i * 7)
	p.col((.95, .34, 1.10), (0, 0, .55))
def spill(p, n, rad_, bott=3):
	r = p.rng
	for i in range(n):
		k = r.randint(0, 29); w, d, h = CS[k]; a = r.uniform(0, 6.28); q = rad_ * r.random() ** .6; at = (q * math.cos(a), q * math.sin(a), 0); m = i % 3
		if m == 0: p.carton("carton%d" % k, (w, d, h), at, (0, 0, r.uniform(0, 360)))
		elif m == 1:
			with p.push(at, (0, 0, r.uniform(0, 360))): p.carton("carton%d" % k, (w, d, h), (0, h / 2, d / 2), (90, 0, 0))
		else:
			with p.push(at, (0, 0, r.uniform(0, 360))): p.carton("carton%d" % k, (w, d, h), (-h / 2, 0, w / 2), (0, 90, 0))
	for i in range(bott): a = r.uniform(0, 6.28); q = rad_ * r.random(); bottle(p, (q * math.cos(a), q * math.sin(a), .026), i + 4, .026, .085, r.random() < .7, rot=r.uniform(0, 360), lying=True)
@prop("cartons_spilled", desc="medicine cartons and bottles scattered on the floor, 1.1 m patch", gi="dynamic", surface="paper", no_body=True)
def sp(p): spill(p, 16, .52, 4)
@prop("cartons_stack", desc="short stack of medicine cartons for counters", mount="table", gi="dynamic", surface="paper", mass=.6)
def sp2(p):
	z = 0
	for i, k in enumerate((2, 17, 17)): p.carton("carton%d" % k, CS[k], (p.rng.uniform(-.006, .006), 0, z), (0, 0, p.rng.uniform(-6, 6))); z += CS[k][2]
	p.carton("carton21", CS[21], (.12, .02, 0), (0, 0, -18)); bottle(p, (-.10, .03, 0), 5, .03, .10)
@prop("medicine_cabinet", desc="steel medicine cabinet, glazed upper doors, stocked, solid lower doors", surface="metal", rays=20)
def mc(p):
	w, d, h = .90, .42, 1.80; b = "enamel_cream"
	for s in (-1, 1): p.box((.018, d, h - .08), (s * (w / 2 - .009), 0, .08 + (h - .08) / 2), b, .003)
	p.box((w, d, .022), (0, 0, h - .011), b, .004); p.box((w, d, .022), (0, 0, .091), b, .004); p.box((w - .03, .010, h - .10), (0, -d / 2 + .006, .09 + (h - .1) / 2), b, .001, 1, sub=.3); p.box((w - .04, d - .02, .020), (0, 0, .72), b, .003); [p.cyl(.022, .08, (sx * (w / 2 - .05), sy * (d / 2 - .05), .04), "steel_dull", seg=10) for sx in (-1, 1) for sy in (-1, 1)]
	for z in (1.02, 1.30, 1.55): p.box((w - .04, d - .07, .005), (0, -.02, z), b, .001, 1)
	for i, z in enumerate((.731, 1.0235, 1.3035, 1.5535)): fill_shelf(p, w - .06, d - .08, z, .24 if i else .27, ("mix", "bottles", "boxes", "mix")[i], .85, -.02, k0=i * 5)
	for s in (-1, 1):
		x = s * w / 4; dw = w / 2 - .006; y = d / 2 + .008; zc = 1.255; dh = 1.04
		for q in (-1, 1): p.box((.05, .018, dh), (x + q * (dw / 2 - .025), y, zc), b, .003); p.box((dw - .10, .018, .055), (x, y, zc + q * (dh / 2 - .0275)), b, .003)
		p.box((dw - .10, .003, dh - .11), (x, y, zc), "glass", 0, wear=0); p.box((dw, .018, .62), (x, y, .408), b, .003, sub=.3); p.box((.012, .022, .10), (-s * .030, y + .018, 1.12), "chrome", .004); p.box((.012, .022, .08), (-s * .030, y + .018, .60), "chrome", .004); [p.cyl(.005, .05, (s * (w / 2 - .003), y + .008, zz), "chrome", seg=8) for zz in (.2, .62, .80, 1.7)]
	p.label("sticky", .07, .07, (-.26, d / 2 + .0178, .60), (0, 5, 0)); p.col((w, d + .02, h), (0, 0, h / 2))
@prop("medicine_fridge", desc="pharmacy refrigerator with glazed door, warm display at 11.4 C", surface="metal", rays=20)
def mf(p):
	w, d, h = .62, .62, 1.72; b = "enamel_white"; t = .045
	for s in (-1, 1): p.box((t, d - .05, h - .10), (s * (w - t) / 2, -.025, .10 + (h - .10) / 2), b, .006, 3, sub=.35)
	p.box((w - .02, t, h - .12), (0, -d / 2 + t / 2, .1 + (h - .1) / 2), b, .003, sub=.4); p.box((w, d - .05, .20), (0, -.025, h - .10), b, .008, 3); p.box((w - .01, d - .05, .22), (0, -.025, .21), b, .006, 3); [p.cyl(.02, .10, (sx * .25, sy * .25, .05), "rubber", seg=10) for sx in (-1, 1) for sy in (-1, 1)]
	p.box((w - 2 * t, .004, 1.18), (0, -d / 2 + t + .004, .92), "plastic_white", 0, wear=0); [p.box((w - 2 * t - .01, .42, .005), (0, -.03, z), "plastic_white", .001, 1) for z in (.33, .62, .90, 1.18)]; [p.tube([(-w / 2 + t + .01, .175, z + .012), (w / 2 - t - .01, .175, z + .012)], .003, "chrome", seg=6) for z in (.62, .90, 1.18)]
	for i, z in enumerate((.333, .623, .903, 1.183)): fill_shelf(p, w - 2 * t - .04, .36, z, .22, ("boxes", "bottles", "mix", "boxes")[i], .7, -.02, k0=i * 6)
	y = d / 2 - .03; [p.box((.055, .045, 1.26), (q * (w / 2 - .0275), y, .92), b, .008, 3) for q in (-1, 1)]; [p.box((w - .10, .045, .055), (0, y, .92 + q * .6025), b, .008, 3) for q in (-1, 1)]; p.box((w - .10, .006, 1.16), (0, y, .92), "glass", 0, wear=0); p.tube([(w / 2 - .03, y + .02, .78), (w / 2 - .03, y + .06, .78), (w / 2 - .03, y + .06, 1.10), (w / 2 - .03, y + .02, 1.10)], .008, "chrome", .02, 8)
	p.label("lcd_fridge", .11, .031, (-.16, d / 2 - .0494, h - .085)); p.label("doc_count", .15, .21, (.10, y + .0235, .55 + .84), (0, -3, 0)); p.box((w - .12, .006, .09), (0, d / 2 - .048, .17), "plastic_dark", .002, 1); p.col((w, d, h), (0, 0, h / 2))
