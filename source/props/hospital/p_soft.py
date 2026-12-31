"""Curtains, linen, laundry and cleaning equipment."""
from p_common import *; from softkit import *
from mathutils import noise as mn
def curtain(p, w0, w1, z0, z1, x0=0.0, seed=0, amp=.055, folds=None, mesh_h=.42, bunch=1.0, y=0.0, path=None, full=2.4):
	"""Ward curtain: woven body, open mesh header, hanging between x0 and x0+w1 from cloth of width w0. path(x)->(x,y) bends the track."""
	r = random.Random(seed); folds = folds or max(4, int(w0 / .17)); ph = [r.uniform(-.5, .5) for _ in range(folds + 2)]; am = [r.uniform(.55, 1.25) for _ in range(folds + 2)]; W = [0.0]
	for i in range(folds): W.append(W[-1] + r.uniform(.6, 1.45))
	W = [a / W[-1] for a in W]; a0 = min(amp, w1 / folds * .9 + .012); H = z1 - z0
	def f(u, t):  # t 0 at the hem, 1 at the hooks
		k = u * folds; i = min(int(k), folds - 1); q = k - i; X = W[i] + (W[i + 1] - W[i]) * q; e = 1 - t; s = math.sin(2 * math.pi * (q + ph[i] * .25 * e * (1 - abs(2 * q - 1)))); g = am[i] + (am[i + 1] - am[i]) * (q * q * (3 - 2 * q)); s = math.copysign(abs(s) ** .78, s); a = a0 * g * (.55 + .55 * min(1, e * 2.2))
		x = X * w1 + (X - .5) * w1 * .05 * e * bunch + .022 * e * mn.noise(Vector((X * 5, t * 2, seed))) + a * .32 * math.sin(4 * math.pi * q) * min(1, e * 3); yy = a * s + .030 * e * mn.noise(Vector((X * 3 + 9, t * 1.6, seed))); b = path(x0 + x) if path else (x0 + x, y); z = z0 + H * t - (.014 * (1 - abs(2 * (q % 1) - 1)) * (t > .985)) + .006 * mn.noise(Vector((X * 14, 0, seed))) * (t < .01); return (b[0], b[1] + yy, z)
	n = folds * 10; m = 1 - mesh_h / H; full_w = w0; p.grid(n, 12, lambda u, v: f(u, v * m), "curtain", (full_w, H * m), wear=0); p.grid(n, 4, lambda u, v: f(u, m + v * (1 - m)), "curtain_mesh", (full_w, mesh_h), wear=0)
	p.grid(n, 1, lambda u, v: (lambda q: (q[0], q[1] + .0015, q[2]))(f(u, m - .010 + v * .022)), "curtain", (full_w, .05), wear=0); p.grid(n, 1, lambda u, v: (lambda q: (q[0], q[1] - .0015, q[2]))(f(u, .0 + v * .018)), "curtain", (full_w, .05), wear=0)
	for i in range(folds + 1): q = f(min(1, i / folds), 1.0); p.tube([(q[0], q[1], q[2] - .012), (q[0], q[1] * .3 + (path(q[0])[1] if path else y) * .7, q[2] + .012), (q[0], path(q[0])[1] if path else y, z1 + .030)], .0016, "plastic_white", seg=5)
def track(p, pts, z, ceiling=None, fil=.25):
	q = fillet([Vector((*a, z)) for a in pts], fil, 8) if len(pts) > 2 else [Vector((*a, z)) for a in pts]; p.tube(q, 0, "alu", prof=[(-.009, -.011), (-.003, -.011), (-.003, -.008), (-.007, -.008), (-.007, .011), (.007, .011), (.007, -.008), (.003, -.008), (.003, -.011), (.009, -.011), (.009, .013), (-.009, .013)][::-1], up=(0, 0, 1))
	if ceiling:
		L = [0]; [L.append(L[-1] + (b - a).length) for a, b in zip(q, q[1:])]; n = max(2, int(L[-1] / 1.1) + 1)
		for i in range(n):
			s = .06 + (L[-1] - .12) * i / (n - 1); k = max(j for j in range(len(L) - 1) if L[j] <= s); c = q[k].lerp(q[k + 1], (s - L[k]) / (L[k + 1] - L[k])); p.cyl(.006, ceiling - z - .02, (c.x, c.y, (ceiling + z) / 2), "alu", seg=8); p.cyl(.022, .006, (c.x, c.y, ceiling - .003), "alu", seg=12)
C = dict(mount="floor", gi="dynamic", surface="fabric", tags="ward17")
TZ = 2.10
def cu(p, w, spans, seed): 
	track(p, ((-w / 2, 0), (w / 2, 0)), TZ + .04, 2.75)
	for i, (a, b, cw) in enumerate(spans): curtain(p, cw, b - a, .32, TZ, a, seed + i, bunch=.4 if b - a > .8 else 1.6); p.col((b - a, .06, TZ - .32), ((a + b) / 2, 0, (TZ + .32) / 2), "fabric", layer="soft")
@prop("ward_curtain_closed_200", desc="2.0 m ceiling track (2.75 m ceiling), curtain drawn across; soft-layer collider", **C)
def c1(p): cu(p, 2.0, ((-.97, .97, 3.2),), 11)
@prop("ward_curtain_half_200", desc="2.0 m ceiling track, curtain half open", **C)
def c2(p): cu(p, 2.0, ((-.97, .12, 2.9),), 23)
@prop("ward_curtain_open_200", desc="2.0 m ceiling track, curtain pushed to one end", **C)
def c3(p): cu(p, 2.0, ((-.97, -.58, 2.4),), 31)
@prop("ward_curtain_gap_200", desc="2.0 m ceiling track, two curtains with a 25 cm gap", **C)
def c4(p): cu(p, 2.0, ((-.97, -.06, 1.7), (.19, .97, 1.7)), 47)
@prop("ward_curtain_closed_300", desc="3.0 m ceiling track, curtain drawn across", **C)
def c6(p): cu(p, 3.0, ((-1.47, 1.47, 4.8),), 71)
@prop("ward_curtain_corner", desc="L-shaped bed bay track 2.2 x 1.7 m, long side closed and half of the short side", **C)
def c5(p):
	r = .28; X, Y = 1.1, .85; L1 = 2 * X - r; arc = r * math.pi / 2; track(p, ((-X, Y), (X, Y), (X, -Y)), TZ + .04, 2.75, r)
	def path(s):
		if s < L1: return (-X + s, Y)
		if s < L1 + arc: a = (s - L1) / r; return (X - r + r * math.sin(a), Y - r + r * math.cos(a))
		return (X, Y - r - (s - L1 - arc))
	def side(q):  # folds must turn with the track, so displace along its normal
		return q
	r_ = p.rng; full = L1 + arc + .75; n = 210; rnd = random.Random(5); W = [0]; folds = 34; [W.append(W[-1] + rnd.uniform(.6, 1.45)) for _ in range(folds)]; W = [a / W[-1] for a in W]; am = [rnd.uniform(.5, 1.2) for _ in range(folds + 2)]
	def f(u, t):
		k = u * folds; i = min(int(k), folds - 1); q = k - i; s = (W[i] + (W[i + 1] - W[i]) * q) * full; e = 1 - t; g = am[i] + (am[i + 1] - am[i]) * q; w = math.sin(2 * math.pi * q); w = math.copysign(abs(w) ** .8, w); a = .045 * g * (.55 + .55 * min(1, e * 2.2)); c = Vector(path(s)); d = Vector(path(s + .01)) - Vector(path(s - .01)); d.normalize(); nn = Vector((d.y, -d.x)); c = c + nn * (a * w + .025 * e * mn.noise(Vector((s * 2, t * 1.6, 3)))) + d * (a * .3 * math.sin(4 * math.pi * q) * e); return (c.x, c.y, .32 + (TZ - .32) * t)
	m = 1 - .42 / (TZ - .32); p.grid(folds * 10, 12, lambda u, v: f(u, v * m), "curtain", (5.4, 1.36), wear=0); p.grid(folds * 10, 4, lambda u, v: f(u, m + v * (1 - m)), "curtain_mesh", (5.4, .42), wear=0)
	for i in range(folds + 1): q = f(i / folds, 1.0); p.tube([(q[0], q[1], q[2] - .01), (q[0], q[1], q[2] + .035)], .0016, "plastic_white", seg=5)
	p.col((2.1, .06, 1.78), (-.05, Y, 1.21), "fabric", layer="soft"); p.col((.06, .95, 1.78), (X, .37, 1.21), "fabric", layer="soft")
@prop("ward_curtain_fallen", desc="curtain torn from half of its hooks, sagging to the floor on one side", **C)
def c7(p):
	track(p, ((-1.0, 0), (1.0, 0)), TZ + .04, 2.75); fl = collider(lambda q: q.box((4, 4, .04), (0, 0, -.018)))
	hooks = lambda u, v: v > .985 and u < .56 and (int(round(u * 60)) % 6 == 0); cloth(p, "curtain", 2.2, 1.95, lambda u, v: (-.96 + u * 1.75 + .02 * math.sin(v * 5), .05 * math.sin(u * 46) * (.6 + .4 * (1 - v)), .15 + v * 1.95), [fl], .036, 85, 9, .05, .2, pin=hooks, smooth=1, dist=.008)
	[p.cyl(.004, .035, (-.96 + i * .175, 0, TZ + .012), "plastic_white", seg=6) for i in range(6)]; p.col((1.0, .08, 1.7), (-.5, 0, 1.2), "fabric", layer="soft")
def folded(p, at, w, d, n, mat, rot=0.0, h=.036, seg=4):
	"""Stack of laundered cloths, each folded so that the front edge shows a soft double lip."""
	z = at[2]; r = p.rng; s = r.random() * 50
	for i in range(n):
		hh = h * r.uniform(.8, 1.3); ww, dd = w * r.uniform(.94, 1.0), d * r.uniform(.94, 1.0); dx, dy, a = r.uniform(-.007, .007), r.uniform(-.007, .007), r.uniform(-2.5, 2.5)
		def ring(z0, ins): return [(x + .004 * mn.noise(Vector((y * 9 + s, z0 * 60, i))), y + .004 * mn.noise(Vector((x * 9 - s, z0 * 60, i))), z0 + .006 * mn.noise(Vector((x * 5 + s, y * 5, i * 1.3)))) for x, y in rrect(ww - 2 * ins, dd - 2 * ins, .024, seg)]
		p.loft([ring(0, .013), ring(hh * .10, .004), ring(hh * .27, 0), ring(hh * .44, .002), ring(hh * .5, .0055), ring(hh * .56, .002), ring(hh * .73, 0), ring(hh * .90, .004), ring(hh, .014), ring(hh + .001, .06)], mat, cap0=False, at=(at[0] + dx, at[1] + dy, z), rot=(0, 0, rot + a), wear=0); z += hh
	return z
def heap(p, mat, w, d, seed, gather=.34, res=.038, bend=.12, stiff=9, at=(0, 0, 0), cols=(), frames=75, lean=.18, thick=.007):
	"""Cloth let go from a hanging, gathered position: it collapses into folds that lie on each other."""
	r = random.Random(seed); n = int(w / .20); ph = [r.uniform(-.5, .5) for _ in range(n + 2)]; am = [r.uniform(.7, 1.2) for _ in range(n + 2)]
	def f(u, v):
		k = u * n; i = min(int(k), n - 1); a = 2 * math.pi * (k + ph[i] * .15); q = am[i] + (am[i + 1] - am[i]) * (k - i); t = 1 - v; return (at[0] + (u - .5) * w * gather + lean * v * v * .6 + .05 * mn.noise(Vector((u * 3, v * 3, seed))), at[1] + .070 * q * math.sin(a) + lean * math.sin(v * 5 + seed) * .8, at[2] + .02 + v * d * .92)
	fl = collider(lambda q: q.box((5, 5, .04), (at[0], at[1], at[2] - .018))) if not cols else None
	cloth(p, mat, w, d, f, list(cols) or [fl], res, frames, stiff, bend, .25, air=1.6, dist=thick, selfcol=True, smooth=2, friction=16)
@prop("linen_shelf", desc="linen rack, folded sheets, blankets and pillows on five shelves", surface="metal", rays=16)
def ls(p):
	from p_pharmacy import rack
	from p_beds import pillow
	lv = (.14, .56, .98, 1.40, 1.82); rack(p, 1.10, .48, 1.95, lv); r = p.rng
	for i, z in enumerate(lv[:4] + (1.82,)):
		x = -.38
		while x < .45 and i < 4 + (r.random() < .5):
			if r.random() < .82: folded(p, (x, .0, z + .003), .31, .40, r.randint(3, 7), r.choice(("sheet", "sheet", "blanket", "sheet_green")), seg=2)
			x += .345
	pillow(p, (-.22, 0, 1.83), (0, 0, 4), .60, .40, .13, seed=3); pillow(p, (.26, 0, 1.83), (0, 0, -8), .58, .40, .13, seed=8); p.col((1.10, .48, 1.95), (0, 0, .975), "metal")
@prop("linen_stack", desc="stack of folded sheets", mount="table", gi="dynamic", surface="fabric", mass=2.0)
def ls2(p): folded(p, (0, 0, 0), .34, .42, 6, "sheet", 4)
@prop("blanket_heap", desc="blanket dropped in a heap on the floor", gi="dynamic", surface="fabric", no_body=True)
def bh(p): p.dirt = .2; heap(p, "blanket", 1.5, 1.3, 4, .36, .044, .8, 13, thick=.012)
@prop("sheet_heap", desc="bed sheet dropped on the floor", gi="dynamic", surface="fabric", no_body=True)
def sh(p): p.dirt = .25; heap(p, "sheet", 1.6, 1.5, 8)
@prop("laundry_cart", desc="canvas laundry cart on castors, full of used linen", surface="fabric", gi="static")
def lc(p):
	w, d, h = .92, .62, .84
	for sx in (-1, 1):
		for sy in (-1, 1): castor(p, (sx * (w / 2 - .09), sy * (d / 2 - .09), .15), .055, .15, p.rng.uniform(0, 360), "steel_dull", tyre="rubber", w=.028)
	p.box((w - .06, d - .06, .02), (0, 0, .165), "plywood", .003, 1); p.tube([(x, y, h) for x, y in rrect(w, d, .06, 5)], .012, "steel_dull", seg=10, closed=True); [p.tube([(sx * (w / 2 - .03), sy * (d / 2 - .03), .17), (sx * (w / 2 - .008), sy * (d / 2 - .008), h)], .010, "steel_dull", seg=8) for sx in (-1, 1) for sy in (-1, 1)]
	def side(k, ins, out):
		lp = []
		for t in range(9): v = t / 8; b = .030 * math.sin(math.pi * v) * out; lp.append([(x * (1 + (b + .012 * mn.noise(Vector((x * 5, y * 5, v * 3)))) / .5) * (.95 + .05 * v) - 0, y * (1 + (b + .012 * mn.noise(Vector((x * 4, y * 6, v * 3 + 5)))) / .35) * (.94 + .06 * v), .178 + (h - .17) * v) for x, y in rrect(w - ins, d - ins, .06, 6)])
		return lp
	o = side(0, .02, 1); i = side(0, .034, 1); p.loft(o + [[(x * 1.02, y * 1.03, h + .014) for x, y in rrect(w, d, .06, 6)]] + i[::-1], "canvas", cap1=False, wear=.4); [p.box((.20, .004, .035), (sx * .2, d / 2 + .022, h - .10), "webbing", .001, 1) for sx in (-1, 1)]
	inner = collider(lambda q: (q.rloft(w - .06, d - .06, .05, [(.42, 0), (.60, 0)], "canvas"), q.box((w + .5, .02, .5), (0, d / 2 - .01, .62)), q.box((w + .5, .02, .5), (0, -d / 2 + .01, .62)), q.box((.02, d, .5), (w / 2 - .01, 0, .62)), q.box((.02, d, .5), (-w / 2 + .01, 0, .62))))
	heap(p, "sheet", 1.5, 1.0, 3, .46, at=(-.06, 0, .60), cols=[inner], frames=60, lean=.04); heap(p, "sheet_green", 1.0, .8, 6, .42, at=(.16, .02, .74), cols=[inner], frames=55, lean=.05)
	p.col((w, d, h - .14), (0, 0, .14 + (h - .14) / 2))
def mop(p, at, rot, h=1.38, spread=.12, wet=1.0):
	with p.push(at, rot):
		p.cyl(.0125, h, (0, 0, h / 2 + .10), "alu", seg=10); p.lathe([(.014, .09), (.024, .10), (.026, .16), (.016, .20)], "plastic_blue", seg=12, cap0=True, cap1=True); r = p.rng
		for i in range(44): a = i / 44 * 6.283 + r.uniform(-.1, .1); q = spread * r.uniform(.5, 1.15); p.tube([(.014 * math.cos(a), .014 * math.sin(a), .13), (.045 * math.cos(a), .045 * math.sin(a), .10 + r.uniform(0, .02)), (q * .8 * math.cos(a + .1), q * .8 * math.sin(a + .1), .035), (q * math.cos(a + .2), q * math.sin(a + .2), .006)], .0045, "cotton_mop", seg=4, end=9)
@prop("cleaning_cart", desc="janitor cart with mop bucket, wringer, mop, bottles and a yellow waste sack", surface="plastic")
def clc(p):
	w, d = .52, 1.10; g = "plastic_grey"; [castor(p, (sx * .20, sy * .46, .13), .052, .13, p.rng.uniform(0, 360), "steel_dull", tyre="rubber", w=.026) for sx in (-1, 1) for sy in (-1, 1)]
	p.rloft(w, d, .05, [(.13, .006), (.134, 0), (.175, 0), (.178, .004), (.165, .010)], g); [p.box((w - .03, .035, .80), (0, y, .57), g, .010, 3) for y in (.02, .50)]; p.rloft(w - .01, .50, .04, [(.50, .005), (.504, 0), (.545, 0), (.548, .004), (.53, .009)], g, at=(0, .26, 0)); p.rloft(w, .54, .04, [(.95, .005), (.954, 0), (1.01, 0), (1.013, .004), (.97, .009)], g, at=(0, .26, 0))
	p.tube([(-.23, -.06, .60), (-.23, -.52, .90), (.23, -.52, .90), (.23, -.06, .60)], .013, "steel_dull", .05, 10); p.tube([(x, y, .905) for x, y in rrect(.44, .40, .05, 4, 0, -.31)], .008, "steel_dull", closed=True, seg=8)
	def sk(t): return [(x * (1 + .06 * mn.noise(Vector((x * 9, y * 9, t * 4)))), y * 1.0 + .012 * mn.noise(Vector((x * 11, y * 8, t * 5 + 3))), .20 + .72 * t) for x, y in rrect(.42 - .06 * (1 - t) ** 3, .38 - .06 * (1 - t) ** 3, .09, 6, 0, -.31)]
	p.loft([sk(t / 9) for t in range(10)] + [[(x * 1.06, -.31 + (y + .31) * 1.06, .90) for x, y in rrect(.44, .40, .05, 6, 0, -.31)], [(x * 1.05, -.31 + (y + .31) * 1.05, .78 + .02 * math.sin(i)) for i, (x, y) in enumerate(rrect(.44, .40, .05, 6, 0, -.31))]], "poly_yellow", cap1=False, wear=0)
	r = p.rng
	for i, (x, y, c, k) in enumerate(((-.16, .16, "plastic_white", 0), (-.06, .15, "plastic_blue", 1), (.05, .17, "plastic_white", 1), (.16, .15, "plastic_teal", 0), (-.14, .34, "plastic_yellow", 1), (.10, .36, "plastic_white", 0))):
		h = .24 if k else .20; p.rloft(.085, .06, .018, [(0, .006), (.004, 0), (h * .62, 0), (h * .78, .012), (h * .86, .022), (h * .88, .024)], c, at=(x, y, .972), rot=(0, 0, r.uniform(-20, 20)), n=3); p.cyl(.013, .03, (x, y, .972 + h * .92), "plastic_dark", seg=10); k and p.box((.018, .055, .022), (x, y + .015, .972 + h * 1.0), "plastic_red", .005, 2)
	folded(p, (-.10, .26, .54), .20, .30, 5, "sheet_green"); [p.cyl(.055, .10, (.12, .14 + i * .12, .592), "paper", seg=16, bevel=.004) for i in range(2)]
	mop(p, (.10, .72, .12), (-9, 3, 0), 1.30, .09); p.col((w, d, .85), (0, 0, .55), "plastic"); bucket(p, (0, .82, 0)); p.col((.40, .34, .42), (0, .82, .21), "plastic")
def bucket(p, at, rot=0):
	with p.push(at, (0, 0, rot)):
		[castor(p, (sx * .14, sy * .11, .075), .024, .075, p.rng.uniform(0, 360), "steel_dull", tyre="rubber", w=.016) for sx in (-1, 1) for sy in (-1, 1)]; p.rloft(.42, .33, .06, [(.07, .05), (.075, .04), (.34, .008), (.355, .0), (.365, .002), (.355, .010), (.33, .016), (.13, .040), (.128, .10)], "plastic_yellow"); p.rloft(.30, .20, .04, [(.130, 0), (.21, -.018)], "plastic_dark", cap1=True) if 0 else p.box((.32, .24, .004), (0, 0, .20), "lens", .001, 1, wear=0)
		p.box((.26, .12, .16), (0, -.09, .42), "plastic_grey", .012, 3); p.box((.20, .07, .10), (0, -.09, .48), "plastic_dark", .008, 2); p.tube([(.14, -.09, .44), (.19, -.09, .44), (.19, -.05, .70)], .010, "steel_dull", .03, 8); p.cyl(.014, .10, (.19, -.045, .72), "plastic_dark", rot=(-8, 0, 0), seg=10); p.label("wet_floor", .09, .13, (0, .1532, .22), (8, 0, 0))
@prop("mop_bucket", desc="wringer bucket with a mop standing in it", gi="dynamic", surface="plastic")
def mb(p): bucket(p, (0, 0, 0), 12); mop(p, (.02, .05, .13), (-7, 9, 0), 1.30, .08); p.col((.42, .34, .5), (0, 0, .25))
@prop("wet_floor_sign", desc="folding wet floor sign, standing", gi="dynamic", surface="plastic", tags="ward17 level38", mass=.9)
def wf(p): wsign(p)
@prop("wet_floor_sign_fallen", desc="folding wet floor sign lying on its side", gi="dynamic", surface="plastic", tags="ward17 level38", mass=.9)
def wf2(p):
	with p.push((-.30, 0, .145), (0, 90, 0)): wsign(p)
def wsign(p):
	for s in (-1, 1):
		with p.push((0, s * .145, 0), (s * 13.5, 0, 0)):
			o = [(-.145, 0), (-.10, 0), (-.085, .035), (.085, .035), (.10, 0), (.145, 0), (.115, .60), (.085, .625), (-.085, .625), (-.115, .60)]; p.prism(o, .010, (0, 0, 0), (0, 0, 0), "plastic_yellow", .002, 2); p.label("wet_floor", .19, .363, (0, s * .0058, .34), (0, 0, 0 if s > 0 else 180))
	p.box((.13, .03, .025), (0, 0, .622), "plastic_yellow", .005)
	p.col((.29, .32, .63), (0, 0, .315)); 
