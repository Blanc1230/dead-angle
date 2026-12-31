"""Operating theatre, stretchers, treatment rooms and radiology."""
from p_common import *; from softkit import *; from p_medical import tray_top, monitor, cart, instruments, leads
from p_beds import crumpled as _c
def lamp_head(p, at, rot, r=.30, seed=0, on=False):
	"""Dish with a ring of reflector cells; the light leaves along -Z of the local frame."""
	with p.push(at, rot):
		p.lathe([(.02, .115), (.06, .113), (r * .55, .085), (r * .86, .045), (r, .005), (r + .004, -.012), (r - .004, -.022), (r - .014, -.018)][::-1], "enamel_clean", seg=40, cap1=True); p.lathe([(r - .012, -.014), (.02, -.010)][::-1] and [(.004, -.0135), (r - .012, -.0135)], "plastic_grey", seg=40, cap0=False, rot=(180, 0, 0), at=(0, 0, -.027))
		n = 7 if r > .27 else 5
		for i in range(n + 1):
			a = 2 * math.pi * i / n; x, y, q = (0, 0, r * .25) if i == n else (r * .62 * math.cos(a), r * .62 * math.sin(a), r * .25)
			p.lathe([(q, 0), (q + .004, -.004), (q, -.008), (q - .006, -.006)], "chrome", (x, y, -.0135), seg=20); p.cyl(q - .004, .004, (x, y, -.017), "lit_diffuser" if on else "lens", seg=20, bevel=0); p.lathe([(.016, 0), (.014, -.006), (.002, -.010)][::-1], "chrome", (x, y, -.019), seg=10)
		p.cyl(.019, .10, (0, 0, -.07), "plastic_grey", seg=14, bevel=.006); p.tube([(r + .004, -.10, 0), (r + .05, -.10, -.01), (r + .05, .10, -.01), (r + .004, .10, 0)], .009, "chrome", .03, 8); p.tube([(-r - .004, -.10, 0), (-r - .05, -.10, -.01), (-r - .05, .10, -.01), (-r - .004, .10, 0)], .009, "chrome", .03, 8)
def joint(p, at, r=.034, h=.09, mat="enamel_clean"): p.lathe([(r * .7, 0), (r, .006), (r, h - .006), (r * .7, h)], mat, (at[0], at[1], at[2] - h / 2), seg=18, cap0=True, cap1=True); p.lathe([(r + .001, h * .47), (r + .001, h * .53)], "plastic_dark", (at[0], at[1], at[2] - h / 2), seg=18)
@prop("surgical_lamp", desc="two-headed theatre lamp on ceiling arms, 3.0 m ceiling, heads at 2.0 m; origin at the ceiling plate", mount="ceiling", gi="dynamic")
def sl(p):
	p.lathe([(.20, -.05), (.205, -.045), (.205, -.004), (.19, 0)], "enamel_clean", seg=36, cap0=True, cap1=True); p.cyl(.045, .42, (0, 0, -.25), "enamel_clean", seg=20, bevel=.004); joint(p, (0, 0, -.46), .062, .10); joint(p, (0, 0, -.58), .062, .10)
	for z, a1, l1, a2, l2, r, tilt, spin in ((-.46, 28, .72, -34, .62, .31, 24, 40), (-.58, 196, .62, 235, .56, .23, -30, 100)):
		a = math.radians(a1); e = (l1 * math.cos(a), l1 * math.sin(a), z); b = math.radians(a2); f = (e[0] + l2 * math.cos(b), e[1] + l2 * math.sin(b), z - .20)
		p.tube([(.05 * math.cos(a), .05 * math.sin(a), z), e], .024, "enamel_clean", seg=14, prof=rrect(.038, .058, .016, 3)); joint(p, (e[0], e[1], e[2] - .03), .040, .15)
		p.tube([(e[0] + .02 * math.cos(b), e[1] + .02 * math.sin(b), z - .08), f], .022, "enamel_clean", seg=12, prof=rrect(.036, .052, .015, 3)); joint(p, (f[0], f[1], f[2] - .02), .032, .13); g = Vector((f[0], f[1], f[2] - .34)); q = math.radians(spin); u = Vector((math.cos(q), math.sin(q), 0)); R2 = r + .085
		c = [tuple(g + u * R2 * math.cos(t) + Vector((0, 0, R2 * .75 * math.sin(t)))) for t in [math.pi / 2 * k / 6 for k in range(6, -1, -1)]]; p.tube([(f[0], f[1], f[2] - .08), c[0]], .013, "chrome", seg=10); p.tube(c, .013, "chrome", seg=10, end=9); hub = g + u * R2; p.cyl(.024, .05, tuple(hub), "enamel_clean", rot=(0, 90, spin), seg=14); p.cyl(.012, .07, tuple(g + u * (r + .045)), "chrome", rot=(0, 90, spin), seg=10)
		lamp_head(p, tuple(g + Vector((0, 0, -.02))), (tilt, tilt * .3, spin), r)
	p.col((.20, .20, .62), (0, 0, -.31)); p.col((.66, .66, .16), (1.14, .02, -1.02), rot=(0, 0, 0)); p.col((.50, .50, .16), (-.92, -.63, -1.14))
@prop("operating_table", desc="operating table with segmented vinyl pads, column and heavy base", surface="metal")
def ot(p):
	p.rloft(.52, 1.02, .10, [(0, .006), (.004, 0), (.07, 0), (.10, .012), (.115, .03), (.12, .05)], "steel"); [p.cyl(.030, .03, (sx * .19, sy * .43, .012), "rubber", seg=14) for sx in (-1, 1) for sy in (-1, 1)]; p.box((.06, .16, .035), (.0, .545, .06), "plastic_dark", .008, 2)
	p.rloft(.30, .34, .05, [(.11, 0), (.42, 0)], "steel", cap0=False, cap1=False); p.rloft(.26, .30, .045, [(.40, 0), (.72, 0)], "steel", cap0=False, cap1=False); [p.rloft(.30 + .012 * (i % 2), .34 + .012 * (i % 2), .05, [(.42 + i * .02, 0), (.44 + i * .02, 0)], "rubber", cap0=False, cap1=False) for i in range(8)]; p.box((.34, .46, .10), (0, 0, .76), "steel", .012, 3)
	secs = ((-.78, .30, .30, 6, .02), (-.30, .62, .50, 0, 0), (.33, .60, .50, 0, 0), (.93, .56, .50, -9, -.045))
	for y, L, w, a, dz in secs:
		with p.push((0, y, .84 + dz), (a, 0, 0)):
			p.box((w, L - .012, .014), (0, 0, -.004), "steel", .003); cushion(p, w - .004, L - .016, .058, "vinyl_dark", (0, 0, .004), .03, .010, piping="vinyl_dark")
			for s in (-1, 1): (w > .4) and (p.box((.010, L - .06, .028), (s * (w / 2 + .022), 0, -.006), "chrome", .002), [p.box((.022, .02, .014), (s * (w / 2 + .010), yy, -.006), "steel", .002, 1) for yy in (-L / 2 + .08, L / 2 - .08)])
	p.tube([(-.27, -.25, .834), (-.40, -.25, .834), (-.40, -.25, 1.18), (.40, -.25, 1.18), (.40, -.25, .834), (.27, -.25, .834)], .009, "chrome", .05, 8)
	for s, a in ((-1, 78), (1, 60)):
		with p.push((s * .28, -.30, .86), (0, 0, -s * a)): p.box((.13, .52, .010), (0, .28, 0), "steel", .003); cushion(p, .125, .50, .035, "vinyl_dark", (0, .28, .005), .03, .006)
	p.col((.52, 1.02, .12), (0, 0, .06)); p.col((.32, .36, .68), (0, 0, .46)); p.col((.52, 2.10, .12), (0, .15, .87), "fabric")
def stretcher(p, sheet=False, rails=True, raised=0):
	for sx in (-1, 1):
		for sy in (-1, 1): castor(p, (sx * .25, sy * .74, .23), .10, .23, p.rng.uniform(-50, 50), "steel_dull", sy > 0, tyre="rubber", w=.034)
	for s in (-1, 1): p.tube([(s * .25, -.86, .245), (s * .25, .86, .245)], .019, "enamel_grey", seg=12); p.tube([(s * .275, -.98, .76), (s * .275, .98, .76)], .017, "chrome", seg=12)
	for y in (-.74, .74): p.cyl(.017, .50, (0, y, .245), "enamel_grey", "X", 12)
	p.rloft(.44, 1.10, .06, [(.262, .02), (.266, .0), (.31, -.004), (.314, .002), (.300, .008), (.275, .02)], "plastic_grey")
	for y in (-.42, .42): p.cyl(.036, .44, (0, y, .50), "steel", seg=18); p.cyl(.047, .22, (0, y, .38), "enamel_grey", seg=18, bevel=.004); p.box((.34, .10, .05), (0, y, .72), "enamel_grey", .006); p.lathe([(.056, 0), (.05, .02), (.040, .05), (.038, .07)], "rubber", (0, y, .49), seg=18)
	for s in (-1, 1): p.tube([(s * .16, s * .98, .76), (s * .16, s * 1.06, .78), (-s * .16, s * 1.06, .78), (-s * .16, s * .98, .76)], .012, "chrome", .05, 8) if s > 0 else None; [p.tube([(sx * .20, s * .97, .765), (sx * .20, s * 1.05, .79), (sx * .20, s * 1.13, .80)], .012, "chrome", .04, 8) for sx in (-1, 1)]; [p.cyl(.017, .11, (sx * .20, s * 1.10, .797), "rubber", "Y", 12, .004) for sx in (-1, 1)]
	a = raised; ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
	p.box((.54, 1.24, .014), (0, .34, .778), "steel_dull", .003); cushion(p, .55, 1.245, .070, "vinyl_dark", (0, .34, .786), .04, .010, piping="vinyl_dark")
	with p.push((0, -.29, .778), (-a, 0, 0)): p.box((.54, .66, .014), (0, -.335, 0), "steel_dull", .003); cushion(p, .55, .66, .070, "vinyl_dark", (0, -.335, .008), .04, .010, piping="vinyl_dark")
	if a > 4: [p.tube([(s * .20, -.70, .76), (s * .20, -.29 - .40 * ca, .775 + .40 * sa)], .008, "steel_dull", seg=8) for s in (-1, 1)]
	for s in (-1, 1):
		up = rails if isinstance(rails, bool) else s in rails
		zt = 1.06 if up else .72; p.tube([(s * .315, -.42, .77), (s * .325, -.50, zt), (s * .325, .52, zt), (s * .315, .44, .77)], .011, "chrome", .06, 10); [p.tube([(s * .315, y - .0, .77), (s * .325, y - .04, zt)], .007, "chrome", seg=8) for y in (-.2, .02, .24)]
	p.cyl(.007, .6, (.27, -.80, 1.08), "chrome", seg=8)
	p.col((.58, 1.95, .14), (0, 0, .80), "fabric"); p.col((.46, 1.3, .30), (0, 0, .42)); [p.col((.10, .22, .24), (sx * .25, sy * .74, .12)) for sx in (-1, 1) for sy in (-1, 1)]
@prop("stretcher", desc="hydraulic patient stretcher, back rest slightly raised, rails up", surface="metal")
def st(p): stretcher(p, raised=22)
@prop("stretcher_sheet", desc="flat stretcher with a creased sheet slipping off one side, one rail down", surface="metal")
def st2(p):
	stretcher(p, rails=(1,)); m = collider(lambda q: (q.box((.565, 1.95, .09), (0, -.02, .825), bevel=.02), q.box((.03, 1.0, .30), (.33, 0, .92)), q.box((4, 4, .04), (0, 0, -.018)), q.box((.5, 1.2, .3), (0, 0, .4))))
	cloth(p, "sheet", 1.35, 1.95, crumpled(1.35, 1.95, (-.20, .02, .95), (.92, .90), .05, (5, 9), 5, 11), [m], .036, 80, 8, .05, .2)
@prop("stretcher_jammed", desc="stretcher wedged in a 0.95 m doorway: turned, nose down on a collapsed castor, pad and sheet dragged; origin at the door centre", surface="metal", keep_origin=True)
def st3(p):
	with p.push((.03, .10, -.07), (5.5, -3.5, 27)): stretcher(p, rails=(-1,))
	m = collider(lambda q: ([q.push((.03, .10, -.07), (5.5, -3.5, 27)), q.box((.565, 1.95, .09), (0, -.02, .825), bevel=.02), q.box((.5, 1.2, .3), (0, 0, .4)), q.pop()], q.box((5, 5, .04), (0, 0, -.018))))
	from mathutils import noise as mn; M = xf((.03, .10, -.07), (5.5, -3.5, 27))
	cloth(p, "sheet", 1.35, 1.75, lambda u, v: tuple(M @ Vector(((u - .5) * 1.35 * .92 - .14, (v - .5) * 1.75 * .92 + .10, .905 + .05 * mn.noise(Vector((u * 6, v * 9, 2)))))), [m], .038, 85, 8, .05, .22, friction=30)
@prop("exam_couch", desc="examination couch with paper roll and step stool", surface="fabric")
def ec(p):
	for sx in (-1, 1):
		for y in (-.78, .72): p.box((.032, .032, .56), (sx * .28, y, .28), "enamel_cream", .004); p.cyl(.022, .012, (sx * .28, y, .008), "rubber", seg=12)
	for y in (-.78, .72): p.box((.55, .028, .028), (0, y, .16), "enamel_cream", .003); 
	for sx in (-1, 1): p.box((.03, 1.84, .045), (sx * .28, 0, .58), "enamel_cream", .003); p.box((.022, 1.48, .022), (sx * .28, -.03, .16), "enamel_cream", .003)
	p.box((.56, 1.84, .018), (0, 0, .606), "plywood", .002, 1); cushion(p, .60, 1.26, .075, "vinyl_green", (0, .29, .615), .04, .012, piping="vinyl_green")
	with p.push((0, -.345, .613), (-18, 0, 0)): cushion(p, .60, .60, .075, "vinyl_green", (0, -.30, .004), .04, .012, piping="vinyl_green")
	p.cyl(.062, .50, (0, -1.02, .62), "paper", "X", 22, .003); p.cyl(.011, .62, (0, -1.02, .62), "chrome", "X", 8); [p.box((.004, .14, .05), (s * .30, -.97, .61), "enamel_cream", .001, 1) for s in (-1, 1)]
	def strip(u, v): y = -.95 + v * 1.72; z = .782 + (-.38 - y) * math.tan(math.radians(18)) if y < -.36 else .7085 if y > -.31 else .713; z = z - (.012 if y < -.36 else 0) + .0015 * math.sin(v * 60) * math.sin(u * 7 + v * 9); return ((u - .5) * .49 + .004 * math.sin(v * 7), y, z + .002)
	p.grid(8, 46, strip, "paper", (.5, 1.7), wear=0); p.box((.46, .34, .025), (-.02, 1.18 - .02, .20), "rubber_grey", .005); [p.box((.024, .024, .19), (-.02 + sx * .20, 1.16 + sy * .14, .095), "steel_dull", .003, 1) for sx in (-1, 1) for sy in (-1, 1)]
	p.col((.60, 1.9, .70), (0, 0, .35), "fabric"); p.col((.46, .34, .22), (-.02, 1.16, .11), "metal")
def lightbox(p, on):
	w, h = .92, .54; p.rloft(w, h, .012, [(0, 0), (.075, 0), (.080, .004), (.080, .030), (.072, .034)], "enamel_grey", cap1=False, rot=(-90, 0, 0)); p.box((w - .065, .006, h - .065), (0, .070, 0), "lit_diffuser" if on else "tube_off", .001, 1, sub=1); p.box((w - .06, .008, .024), (0, .086, h / 2 - .048), "alu", .002); [p.cyl(.009, .010, (w / 2 - .06 - i * .03, .083, -h / 2 + .016), "plastic_dark", "Y", 10) for i in range(2)]
	s = "_lit" if on else ""; p.label("film_chest" + s, .355, .432, (.24, .0745, .0), (0, 1.5, 0)); p.label("film_pelvis" + s, .35, .29, (-.20, .0745, .06), (0, -2, 0)); on and p.marker("Light", (0, .16, 0)); cable(p, [(-.40, .01, -.27), (-.42, .012, -.45), (-.40, .012, -.72)], .0035, "cable_grey")
	if on: p.meta["Light"] = dict(kind="area", size=[.86, .48], kelvin=6500, lumens=700, range=4.0)
@prop("xray_lightbox_on", desc="X-ray light box, lit, two films clipped up", mount="wall", gi="dynamic", surface="metal")
def lb(p): lightbox(p, True)
@prop("xray_lightbox_off", desc="X-ray light box, dark, two films left hanging", mount="wall", gi="dynamic", surface="metal")
def lb2(p): lightbox(p, False)
@prop("anaesthesia_machine", desc="anaesthesia machine: gas panel, vaporisers, bellows, monitor, breathing hoses, drawers", surface="metal")
def am(p):
	w, d = .66, .60; b = "plastic_cream"; p.box((w, d, .10), (0, 0, .17), "enamel_grey", .012, 3, corner=("Z", .04, 4)); [castor(p, (sx * .27, sy * .24, .13), .058, .13, p.rng.uniform(0, 360), "steel_dull", sy > 0, tyre="rubber", w=.028) for sx in (-1, 1) for sy in (-1, 1)]
	p.box((.50, .40, .54), (.06, -.06, .49), b, .012, 3, sub=.25); [(p.box((.46, .014, .155), (.06, .146, .305 + i * .17), "enamel_clean", .005), p.box((.20, .012, .012), (.06, .160, .36 + i * .17), "alu", .003, 1)) for i in range(3)]
	p.box((w, d - .04, .035), (0, 0, .78), "steel", .008, 2, corner=("Z", .03, 4)); p.box((w - .02, .30, .62), (0, -.13, 1.12), b, .014, 3, sub=.3); p.box((w - .08, .008, .34), (0, .022, 1.24), "enamel_grey", .003); p.label("anaes_panel", .56, .33, (0, .0268, 1.24))
	for i, c in enumerate(("plastic_yellow", "plastic_blue")): p.box((.09, .10, .15), (-.12 + i * .12, .07, .96), "enamel_clean", .012, 3); p.cyl(.036, .04, (-.12 + i * .12, .07, 1.05), c, seg=20, bevel=.006); p.box((.05, .004, .05), (-.12 + i * .12, .122, .93), "screen_off", .001, 1)
	p.cyl(.085, .012, (.20, .12, .805), "plastic_dark", seg=26); p.lathe([(.080, 0), (.080, .20), (.066, .235), (.03, .25), (.001, .252)], "pvc_clear", (.20, .12, .81), seg=26); p.lathe([(.055 + .010 * (i % 2), .008 + i * .010) for i in range(10)] + [(.002, .10)], "rubber", (.20, .12, .81), seg=20)
	p.box((.05, .05, .34), (-.36, .10, .95), "steel", .006); p.lathe([(.055, 0), (.06, .006), (.06, .12), (.055, .126)], "pvc_clear", (-.40, .16, .82), seg=20, cap0=True, cap1=True); p.lathe([(.052, .01), (.052, .10)], "sheet", (-.40, .16, .82), seg=16, cap1=True)
	for k, dx in enumerate((0, .05)):  # corrugated hoses
		q = fillet([Vector(v) for v in ((-.42 + dx, .18, .95), (-.44 + dx, .30, .98), (-.40 + dx, .44, .70), (-.28 + dx, .46, .52), (-.16 + dx * .5, .40, .66), (-.10, .30, .815))], .16, 8); pts = [q[0]]
		for a, c in zip(q, q[1:]): L = (c - a).length; n = max(1, int(L / .012)); pts += [a.lerp(c, (i + 1) / n) for i in range(n)]
		T = [(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized() for i in range(len(pts))]; x = Vector((1, 0, 0)); lo = []
		for i, (a, t) in enumerate(zip(pts, T)): x = (x - t * x.dot(t)).normalized(); y = t.cross(x); r = .0125 + .002 * (i % 2); lo.append([a + x * r * math.cos(v * math.pi / 4) + y * r * math.sin(v * math.pi / 4) for v in range(8)])
		p.loft(lo, "plastic_blue" if k else "pvc_clear" and "plastic_white")
	p.lathe([(.008, 0), (.012, -.02), (.05, -.07), (.062, -.13), (.05, -.20), (.02, -.225), (.002, -.23)][::-1], "rubber", (-.36, .22, .92), seg=16, rot=(0, 0, 20), sx=.75)
	monitor(p, (.02, -.12, 1.43), "off", (0, 0, 4)); [p.cyl(.05, .52, (x, -.36, .52), c, seg=18, bevel=.014) for x, c in ((-.10, "enamel_green"), (.10, "enamel_blue"))]; [p.box((.05, .04, .05), (x, -.36, .81), "brass", .005) for x in (-.10, .10)]; leads(p, (-.16, -.08, 1.49), ((-.36, .02, 1.20), (-.37, -.04, 1.14)))
	p.col((w, d, .80), (0, 0, .40)); p.col((w, .34, .66), (0, -.12, 1.12), "plastic"); p.col((.36, .30, .30), (.02, -.12, 1.58), "plastic")
@prop("scrub_sink", desc="double stainless scrub sink with knee panels, tall spouts and soap dispensers", mount="floor", surface="metal")
def ss(p):
	w, d = 1.50, .58; zt = .92
	for s in (-1, 1):  # two basins as nested lofts
		p.rloft(.70, .46, .07, [(zt, -.024), (zt + .002, -.018), (zt - .002, .0), (zt - .20, .03), (zt - .235, .06), (zt - .25, .20)], "steel", at=(s * .36, .02, 0), cap0=False, wear=.3); p.cyl(.03, .004, (s * .36, .02, zt - .248), "steel_dull", seg=16)
		p.tube([(s * .36, -.24, zt), (s * .36, -.24, zt + .30), (s * .36, -.05, zt + .34), (s * .36, -.02, zt + .24)], .011, "chrome", .08, 10); p.lathe([(.022, 0), (.020, .02), (.013, .03)], "chrome", (s * .36, -.24, zt), seg=14); p.lathe([(.014, 0), (.014, .03), (.011, .034)], "chrome", (s * .36, -.017, zt + .205), seg=12)
		p.box((.60, .03, .36), (s * .36, .285, .55), "steel", .006, sub=.3); p.box((.10, .09, .22), (s * .36 + .24, -.255, zt + .38), "plastic_white", .012, 3); p.label("sanitiser", .075, .095, (s * .36 + .24, -.2095, zt + .40)); p.box((.05, .05, .02), (s * .36 + .24, -.22, zt + .255), "plastic_grey", .005)
	p.box((w, .05, .05), (0, .262, zt - .024), "steel", .012, 3, sub=.3); p.box((w, .06, .05), (0, -.245, zt - .024), "steel", .003, sub=.3); [p.box((x1 - x0, .46, .05), ((x0 + x1) / 2, .01, zt - .026), "steel", .002, 1) for x0, x1 in ((-w / 2, -.70), (-.02, .02), (.70, w / 2))]
	p.box((w, .018, .52), (0, -d / 2 + .009, zt + .24), "steel", .003, sub=.3); p.box((w, .05, .60), (0, -d / 2 + .03, .60), "steel_dull", .004, sub=.4); [p.box((.04, .40, .05), (s * (w / 2 - .06), -.06, zt - .26), "steel_dull", .004) for s in (-1, 1)]; [p.tube([(s * .36, .02, zt - .25), (s * .36, .02, zt - .42), (s * .36, -.24, zt - .48)], .02, "plastic_grey", .05, 10) for s in (-1, 1)]; [p.box((.03, .03, .70), (s * (w / 2 - .06), .20, .35), "steel_dull", .004) for s in (-1, 1)]
	p.col((w, d, .28), (0, 0, zt - .14)); p.col((w, .06, 1.1), (0, -d / 2 + .03, .60))
@prop("worktop_stainless_150", desc="stainless worktop, 1.5 m, undershelf, splashback", surface="metal")
def wt(p): worktop(p, 1.5)
@prop("worktop_stainless_sink", desc="stainless worktop 1.8 m with one sink and tap", surface="metal")
def wt2(p): worktop(p, 1.8, True)
def worktop(p, w, sink=False):
	d, z = .62, .90
	if sink:
		sx, sw, sd = .45, .46, .38; x0, x1 = sx - sw / 2, sx + sw / 2; [p.box((b - a, d, .04), ((a + b) / 2, 0, z - .02), "steel", .004, sub=.35) for a, b in ((-w / 2, x0 - .02), (x1 + .02, w / 2))]; [p.box((sw + .04, (d - sd - .04) / 2, .04), (sx, s * (sd + .04 + (d - sd - .04) / 2) / 2, z - .02), "steel", .002, 1) for s in (-1, 1)]
		p.rloft(sw, sd, .05, [(z + .001, -.022), (z, 0), (z - .16, .012), (z - .19, .04), (z - .195, .15)], "steel", at=(sx, 0, 0), cap0=False); p.cyl(.025, .004, (sx, 0, z - .193), "steel_dull"); p.tube([(sx, -.24, z), (sx, -.24, z + .24), (sx, -.06, z + .26), (sx, -.05, z + .18)], .010, "chrome", .07, 10); [p.cyl(.018, .03, (sx + s * .09, -.24, z + .02), "chrome", seg=12, bevel=.005) for s in (-1, 1)]; p.tube([(sx, 0, z - .19), (sx, 0, z - .40), (sx, -.2, z - .44)], .018, "plastic_grey", .05, 8)
	else: p.box((w, d, .04), (0, 0, z - .02), "steel", .004, sub=.35)
	p.box((w, .015, .10), (0, -d / 2 + .008, z + .05), "steel", .003, sub=.4); p.box((w - .06, d - .08, .022), (0, 0, .26), "steel_dull", .003, sub=.5)
	for x in (-w / 2 + .04, w / 2 - .04): [(p.box((.035, .035, z - .06), (x, y, (z - .02) / 2 + .01), "steel_dull", .003), p.cyl(.02, .03, (x, y, .015), "rubber", seg=10)) for y in (-d / 2 + .05, d / 2 - .04)]
	p.col((w, d, .05), (0, 0, z - .025)); p.col((w - .06, d - .08, .03), (0, 0, .26)); [p.col((.05, d - .06, z), (x, 0, z / 2)) for x in (-w / 2 + .04, w / 2 - .04)]
