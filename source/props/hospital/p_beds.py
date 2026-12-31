"""Hospital beds, stretcher, examination couch. Beds lie along Y with the foot end at the front."""
from p_common import *; from softkit import *
DECK = .50
def deck_path(back, knee=0.0, z=DECK, foot=1.0, head=-1.0):
	"""Side profile of the four-part mattress base from the foot to the head end."""
	a, k = math.radians(back), math.radians(knee); h = (-.16, z); p = [(foot, z)]
	if knee: p += [(foot, z), (.52, z + .30 * math.sin(k)), (.16, z)][1:]
	p.append(h); L = h[0] - head; p.append((h[0] - L * math.cos(a), z + L * math.sin(a))); return p
def mattress(q, back, knee=0.0, w=.86, h=.125, mat="vinyl_blue", z=None, piping=None):
	pr = deck_path(back, knee, (z or DECK) + h / 2 + .012); pts = fillet([Vector((0, y, zz)) for y, zz in pr], .16, 7); d = [pts[0]]
	for a, b in zip(pts, pts[1:]): L = (b - a).length; n = max(1, int(L / .12)); d += [a.lerp(b, (i + 1) / n) for i in range(n)]
	T = [(d[min(i + 1, len(d) - 1)] - d[max(i - 1, 0)]).normalized() for i in range(len(d))]; loops = []
	def ring(c, t, ins): n = Vector((1, 0, 0)).cross(t) * -1; n = n if n.z > 0 else -n; return [c + Vector((1, 0, 0)) * x + n * y for x, y in rrect(w - 2 * ins, h - 2 * ins, .034, 4)][::1]
	loops += [ring(d[0] - T[0] * 0, T[0], .022), ring(d[0] + T[0] * .006, T[0], .007), ring(d[0] + T[0] * .022, T[0], 0)]; loops += [ring(c, t, 0) for c, t in zip(d[1:-1], T[1:-1])]; e, t = d[-1], T[-1]; loops += [ring(e - t * .022, t, 0), ring(e - t * .006, t, .007), ring(e, t, .022)]
	q.loft([lp[::-1] for lp in loops] if (loops[0][1] - loops[0][0]).cross(loops[0][2] - loops[0][1]).dot(T[0]) < 0 else loops, mat, wear=.5)
def pillow(p, at, rot=(0, 0, 0), w=.62, d=.40, h=.13, mat="sheet", seed=1, dent=.25):
	from mathutils import noise as mn
	def f(s): 
		def g(u, v):
			x, y = u * 2 - 1, v * 2 - 1; e = max(0, (1 - abs(x) ** 2.6) * (1 - abs(y) ** 2.4)) ** .46; pin = 1 - .07 * (1 - abs(y) ** 2) * abs(x) ** 3 - .06 * (1 - abs(x) ** 2) * abs(y) ** 3; k = 1 - dent * math.exp(-((x * 1.6) ** 2 + (y * 1.5) ** 2)) if s > 0 else .35
			return (x * w / 2 * pin, y * d / 2 * pin, s * h * (.78 if s > 0 else .62) * e * k + .010 * mn.noise(Vector((x * 3 + seed, y * 3, s * 2))) * e + .005 * mn.noise(Vector((x * 9 + seed, y * 6, s))) + h * .22 * (1 - .8 * max(abs(x) ** 4, abs(y) ** 4)))
		return g
	p.grid(22, 16, f(1), mat, (w, d), at, rot, wear=0); p.grid(18, 12, f(-1), mat, (w, d), at, rot, flip=True, wear=0)
def bed_frame(p, back=0.0, knee=0.0, crank=False, rails=(1, 1), body="enamel_cream", board="plastic_cream", inlay="plastic_teal", drop_leg=None):
	W = .92
	for s in (-1, 1): p.box((.035, 1.86, .06), (s * .33, 0, .245), body, .004)
	for y in (-.90, .90): p.box((.74, .04, .06), (0, y, .245), body, .004); [p.box((.05, .07, .10), (s * .36, y, .235), body, .006) for s in (-1, 1)]
	for sx in (-1, 1):
		for sy in (-1, 1):
			if drop_leg == (sx, sy): continue
			castor(p, (sx * .385, sy * .905, .20), .0625, .20, p.rng.uniform(-60, 60), "steel_dull", sy > 0)
	for y in (-.45, .45):  # lifting linkage
		p.cyl(.017, .70, (0, y - .10, .27), "steel_dull", "X", 12)
		for s in (-1, 1): p.prism([(-.02, 0), (.02, 0), (.115, .20), (.075, .20)], .006, (s * .28, y - .10, .27), (0, 0, 90), body, .0015)
	yy = deck_path(back, knee); fz = DECK - .045
	for s in (-1, 1): p.box((.03, 1.94, .05), (s * (W / 2 - .02), 0, fz), body, .004)
	for y in (-.95, -.16, .22, .95): p.box((W - .05, .035, .035), (0, y, fz), body, .003)
	if crank:
		for x in (-.16, .16): p.cyl(.009, 1.05, (x, .48, fz - .05), "steel_dull", "Y", 10); p.tube([(x, .98, fz - .05), (x, 1.045, fz - .05), (x, 1.05, fz - .13), (x, 1.10, fz - .13)], .007, "chrome", .01, 8); p.cyl(.013, .075, (x, 1.12, fz - .13), "plastic_dark", "Y", 12, .003)
	else:
		p.box((.12, .20, .085), (.0, .30, .33), "plastic_grey", .012, 3); p.cyl(.022, .34, (0, .04, .36), "plastic_dark", rot=(90 - 14, 0, 0), seg=14); p.cyl(.011, .30, (0, -.26, .43), "chrome", rot=(90 - 14, 0, 0), seg=10); p.box((.16, .09, .20), (-.15, .62, .34), "plastic_grey", .012, 3); cable(p, [(-.10, .60, .30), (0, .50, .26), (.06, .36, .30)], .004)
	# mattress base: four pressed plates with slots
	segs = list(zip(yy, yy[1:]))
	for (y0, z0), (y1, z1) in segs:
		L = math.hypot(y1 - y0, z1 - z0); a = math.degrees(math.atan2(z1 - z0, y0 - y1)); n = max(2, int(L / .13)); c = ((y0 + y1) / 2, (z0 + z1) / 2)
		with p.push((0, c[0], c[1]), (-a, 0, 0)):
			for s in (-1, 1): p.box((.028, L - .015, .024), (s * .41, 0, -.016), body, .003, 1)
			for i in range(n): p.box((.80, .085, .006), (0, -L / 2 + (i + .5) * L / n, 0), "enamel_grey", .002, 1, sub=1)
	if back > 4: a = math.radians(back); [p.tube([(s * .30, -.55, DECK - .06), (s * .30, -.16 - .52 * math.cos(a), DECK + .52 * math.sin(a) - .02)], .009, "steel_dull", seg=8) for s in (-1, 1)]
	for y, h, s in ((-1.03, .56, -1), (1.03, .40, 1)):  # head and foot boards
		lo = DECK - .10
		p.loft([[(x, y + q * s, lo + .0 + (z + h / 2)) for x, z in rrect(.93 - 2 * i, h - 2 * i, .10 - i, 6)][::s * -1] for q, i in ((-.021, .012), (-.017, .003), (-.009, 0), (.009, 0), (.017, .003), (.021, .012))], board, wear=.8)
		p.loft([[(x, y + q * s, lo + (z + h / 2) - .02) for x, z in rrect(.66 - 2 * i, h * .52 - 2 * i, .05, 5)][::s * -1] for q, i in ((.0205, 0), (.0232, .002))], inlay, cap0=False)
		p.loft([[(x, y + q * s, lo + (z + h - .075)) for x, z in rrect(.24 - 2 * i, .045 - 2 * i, .021, 5)][::s * -1] for q, i in ((.0208, -.004), (.0225, .0))], "plastic_dark", cap0=False)
		for sx in (-1, 1): p.box((.04, .03, .20), (sx * .34, y - s * .035, lo + .0), body, .004); p.cyl(.042, .022, (sx * .47, y, lo + .03), "rubber_grey", "Z", 16, .006)
	for s, up in zip((-1, 1), rails):  # collapsible side rails
		if up is None: continue
		x = s * (W / 2 + .035); z0 = DECK + (.06 if up else -.27); h = .30 if up else .22
		for y0, y1 in ((-.80, .42),):
			ln = y1 - y0; p.tube([(x, y0, z0), (x, y0, z0 + h), (x, y1, z0 + h), (x, y1, z0)], .0125, "chrome", .07, 10)
			p.tube([(x, y0, z0), (x, y1, z0)], .0125, "chrome", seg=10); [p.tube([(x, y0 + ln * k / 6, z0), (x, y0 + ln * k / 6, z0 + h)], .008, "chrome", seg=8) for k in range(1, 6)]
			for y in (y0 + .18, y1 - .18): p.box((.022, .05, (z0 - fz) if up else (fz - z0 - h * .2)), (x - s * .012, y, (z0 + fz) / 2 if up else (fz + z0 + h * .2) / 2), body, .004); p.cyl(.02, .03, (x - s * .012, y, fz), "plastic_dark", "X", 12)
	p.cyl(.013, .05, (-.44, -.95, fz + .04), "steel_dull"); p.cyl(.013, .05, (.44, -.95, fz + .04), "steel_dull")
def handset(p, at, rot=(0, 0, 0)):
	with p.push(at, rot): p.box((.058, .022, .15), (0, 0, 0), "plastic_grey", .006, 3); [p.box((.014, .004, .012), (sx * .012, .012, .05 - i * .024), "plastic_white", .002, 1) for i in range(5) for sx in (-1, 1)]
def bed_cols(p, back, rails=True):
	p.col((.94, 2.02, .20), (0, 0, .52), "metal"); p.col((.86, 1.1, .16), (0, .42, .60), "fabric"); a = math.radians(back); p.col((.86, .84, .16), (0, -.16 - .42 * math.cos(a), .60 + .42 * math.sin(a)), "fabric", (-back, 0, 0)); p.col((.93, .05, .56), (0, -1.03, .68), "plastic"); p.col((.93, .05, .40), (0, 1.03, .60), "plastic")
	if rails: [p.col((.03, 1.24, .32), (s * .495, -.19, .72), "metal") for s in (-1, 1)]
	[p.col((.10, .10, .42), (sx * .385, sy * .905, .21), "metal") for sx in (-1, 1) for sy in (-1, 1)]
def along(back, knee, w, d, lift=.05, head=.0, amp=.03, waves=(5, 9), squeeze=.96, seed=0, x0=0.0, skew=0.0):
	"""Cloth start shape that already follows the mattress profile from the head end down."""
	from mathutils import noise as mn
	pts = [Vector((0, y, z)) for y, z in deck_path(back, knee, DECK + .137 + lift, 1.12)][::-1]; L = [0.0]
	for a, b in zip(pts, pts[1:]): L.append(L[-1] + (b - a).length)
	def f(u, v):
		s = head + v * d * squeeze; i = max(0, min(len(pts) - 2, next((k - 1 for k in range(1, len(L)) if L[k] >= s), len(pts) - 2))); q = pts[i].lerp(pts[i + 1], (s - L[i]) / (L[i + 1] - L[i])); n = mn.noise(Vector((u * waves[0] + seed, v * waves[1], seed))) + .5 * mn.noise(Vector((u * waves[0] * 2.2, v * waves[1] * 2.3 + seed, seed + 3)))
		return (x0 + (u - .5) * w * .97 + skew * v, q.y, q.z + amp * (1 + n))
	return f
def bedding(p, back, seed=0, blanket=True, sheet_kw=None, blanket_at=(.06, .46), blanket_rot=8, knee=0.0):
	m = collider(lambda q: (mattress(q, back, knee), q.box((.94, .05, .5), (0, -1.03, .6)), q.box((.94, .05, .36), (0, 1.03, .56)))); side = [collider(lambda q, s=s: q.box((.02, 1.24, .30), (s * .497, -.19, .71))) for s in (-1, 1)]
	z = DECK + .32 + .75 * math.sin(math.radians(back)); r = p.rng
	cloth(p, "sheet", 1.22, 2.04, along(back, knee, 1.22, 2.04, .03, .02, .035, (5, 10), .95, seed), [m] + side, .034, 60, 8, .05, .2, pin=lambda u, v: v < .02 and .15 < u < .85)
	if blanket:
		b = collider(lambda q: mattress(q, back, knee, h=.15, w=.885))
		f = along(back, knee, 1.30, 1.45, .05, 1.02, .075, (3.2, 5.5), .60, seed + 11, blanket_at[0], .05)
		cloth(p, "blanket", 1.30, 1.45, lambda u, v: (lambda q: (q[0] + .10 * (1 - v) * (u - .3), q[1] + .10 * u, q[2] + .10 * math.exp(-(v / .10) ** 2)))(f(u, v)), [b], .030, 60, 13, 1.1, .45, dist=.010, smooth=3)
@prop("hospital_bed_a", desc="motorised ward bed, back rest raised, rumpled sheet and thrown-back blanket", surface="metal")
def bed_a(p):
	bed_frame(p, 27); mattress(p, 27); bedding(p, 27, 3); a = math.radians(27); pillow(p, (.05, -.16 - .62 * math.cos(a), DECK + .62 * math.sin(a) + .165), (-27, 0, 7), seed=4); handset(p, (.525, .14, .62), (0, 6, 90)); cable(p, [(.52, .14, .545), (.51, .20, .42), (.40, .28, .33), (.10, .42, .30)], .004); bed_cols(p, 27)
@prop("hospital_bed_b", desc="crank ward bed lying flat, rail down on one side, stained mattress with folded blanket and pillow", surface="metal")
def bed_b(p):
	bed_frame(p, 0, 0, True, (1, 0), "enamel_white", "enamel_white", "laminate"); mattress(p, 0, mat="vinyl_green"); pillow(p, (-.06, -.72, DECK + .145), (0, 0, -6), seed=9, dent=.4)
	for i in range(4): cushion(p, .46 - i * .006, .33 - i * .004, .026, "blanket", (.05 + p.rng.uniform(-.006, .006), .62 + p.rng.uniform(-.006, .006), DECK + .138 + i * .030), .02, .004, (0, 0, 4 + p.rng.uniform(-2, 2)))
	bed_cols(p, 0, False); p.col((.03, 1.24, .32), (-.495, -.19, .72), "metal")
@prop("hospital_bed_c", desc="crank ward bed, knee break raised, sheet dragged down one side to the floor", surface="metal")
def bed_c(p):
	p.dirt = .6
	bed_frame(p, 12, 14, True, (0, None), "enamel_cream", "enamel_cream", "laminate"); mattress(p, 12, 14); m = collider(lambda q: (mattress(q, 12, 14), q.box((3, 3, .04), (0, 0, -.018)), q.box((.94, .05, .5), (0, -1.03, .6)), q.box((.94, .05, .36), (0, 1.03, .56)), q.box((.10, 1.9, .3), (.40, 0, .36))))
	cloth(p, "sheet", 1.75, 1.80, along(12, 14, 1.75, 1.80, .03, .10, .045, (7, 9), .90, 21, .40, .10), [m], .036, 90, 8, .05, .22, dist=.008, pin=lambda u, v: u < .03 and .12 < v < .85); pillow(p, (-.12, -.70, DECK + .27), (-10, 4, 24), seed=2, dent=.3); bed_cols(p, 12, False)
@prop("hospital_bed_tilted", desc="ward bed with a missing castor, tilted onto one corner, mattress slid half off", surface="metal")
def bed_t(p):
	p.dirt = .35
	with p.push((0, 0, -.045), (-4.6, 8.8, 5)):
		bed_frame(p, 20, 0, False, (0, 1), drop_leg=(1, 1))
	with p.push((.24, .22, .02), (-4.6, 10.5, -9)): mattress(p, 6, 0, mat="vinyl_blue", z=DECK + .015)
	m = collider(lambda q: ([q.push((.24, .22, .02), (-4.6, 10.5, -9)), mattress(q, 6, 0, z=DECK + .015), q.pop()], q.box((3.4, 3.4, .04), (0, 0, -.018))))
	M = xf((.24, .22, .035), (-4.6, 10.5, -9)); f = along(6, 0, 1.45, 1.75, .03, .22, .05, (6, 8), .92, 33, .16, .10); cloth(p, "sheet", 1.45, 1.75, lambda u, v: tuple(M @ Vector(f(u, v))), [m], .038, 95, 8, .05, .22, dist=.008, friction=30, pin=lambda u, v: (v < .03 and u > .55) or (u > .97 and v < .4))
	p.col((1.0, 2.1, .30), (.03, 0, .48), "metal", (-4.6, 8.8, 5)); p.col((.88, 2.0, .14), (.24, .22, .58), "fabric", (-4.6, 10.5, -9)); p.col((.93, .05, .56), (-.02, -1.05, .72), "plastic", (-4.6, 8.8, 5)); p.col((.93, .05, .40), (.05, 1.02, .55), "plastic", (-4.6, 8.8, 5))
@prop("hospital_bed_frame", desc="bare bed frame without mattress, for storage rooms", surface="metal")
def bed_f(p): bed_frame(p, 0, 0, True, (1, 1), "enamel_grey", "enamel_cream", "laminate"); bed_cols(p, 0)
