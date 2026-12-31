"""Bedside and treatment equipment."""
from p_common import *; from softkit import *
def leg_base(p, arms=5, r=.29, z=.09, cr=.035, mat="chrome"):
	for i in range(arms): a = 2 * math.pi * i / arms + .3; x, y = math.cos(a), math.sin(a); p.tube([(x * .02, y * .02, z + .02), (x * r * .5, y * r * .5, z + .012), (x * r, y * r, z - .005)], .011, mat, seg=8, sx=1) if 0 else p.tube([(x * .02, y * .02, z + .02), (x * r, y * r, z)], .011, mat, seg=8); castor(p, (x * r, y * r, z), cr * .72, z, p.rng.uniform(0, 360), "steel_dull", tyre="rubber", w=.016)
	p.lathe([(.034, z - .01), (.036, z + .02), (.024, z + .05), (.015, z + .06)], mat, seg=14, cap0=True)
def bag(p, name, at, rot=(0, 0, 0), fill=.62, w=.125, h=.215):
	"""Infusion bag, hanging eyelet at the origin."""
	with p.push(at, rot):
		def sk(s, k=1.0):
			def f(u, v): x, y = u * 2 - 1, v; e = max(0, (1 - abs(x) ** 3) * (1 - abs(y * 2 - 1) ** 5)) ** .5; belly = .007 + .021 * max(0, 1 - ((y - .28) / .55) ** 2); return (x * w / 2 * k * (1 - .10 * max(0, y - .8) / .2), s * belly * e * k, -h - .02 + y * h)
			return f
		p.grid(8, 10, sk(1), "pvc_clear", (w, h), flip=True); p.grid(8, 10, sk(-1), "pvc_clear", (w, h))
		p.grid(8, 6, lambda u, v: (lambda q: (q[0] * .96, q[1] * .9, q[2]))(sk(1)(u, v * fill)), "fluid", (w, h), flip=True); p.grid(8, 6, lambda u, v: (lambda q: (q[0] * .96, q[1] * .9, q[2]))(sk(-1)(u, v * fill)), "fluid", (w, h))
		c = cell(name)["uv"]; vs, uv = [], []
		for j in range(5):
			for i in range(5): u, v = i / 4, j / 4; q = sk(1)(.12 + .76 * (1 - u), .16 + .62 * v); vs.append((q[0], q[1] + .0008, q[2])); uv.append((c[0] + (c[2] - c[0]) * u, c[3] + (c[1] - c[3]) * v))
		p.raw(vs, [[j * 5 + i + 1, j * 5 + i, (j + 1) * 5 + i, (j + 1) * 5 + i + 1][::-1] for j in range(4) for i in range(4)], "pharma", uv, wear=0)
		p.box((w * .8, .003, .02), (0, 0, -.012), "pvc_clear", .001, 1); [p.cyl(.004, .024, (x, 0, -h - .03), "plastic_white" if x > 0 else "plastic_blue", seg=8) for x in (-.018, .018)]
def drip(p, top, end, r=.0018):
	"""Drip chamber and line from a bag port down to end."""
	x, y, z = top; p.lathe([(.002, -.075), (.008, -.07), (.0085, -.015), (.003, -.008), (.003, 0)], "pvc_clear", (x, y, z), seg=10); p.cyl(.0075, .022, (x, y, z - .058), "fluid", seg=10); p.box((.018, .012, .032), (x + .004, y, z - .32), "plastic_white", .003, 1)
	cable(p, [(x, y, z - .075), (x + .004, y, z - .32), (x + .02, y + .03, z - .62), ((x + end[0]) / 2 + .04, (y + end[1]) / 2 + .05, end[2] - .22), (end[0] + .02, end[1], end[2] - .06), end], r, "pvc_clear", seg=5)
def iv_pole(p, h=1.95, bags=1, hook_turn=0):
	leg_base(p); p.cyl(.0125, 1.05, (0, 0, .67), "chrome", seg=12); p.lathe([(.016, 0), (.019, .004), (.019, .05), (.014, .056)], "plastic_dark", (0, 0, 1.17), seg=12); p.cyl(.005, .03, (.026, 0, 1.20), "plastic_dark", "X", 8); p.cyl(.014, .012, (.042, 0, 1.20), "plastic_dark", "X", 10, .003); p.cyl(.0085, h - 1.2, (0, 0, (h + 1.2) / 2), "chrome", seg=10)
	for k in range(2):
		with p.push((0, 0, h), (0, 0, hook_turn + 90 * k)): [p.tube([(0, 0, -.01), (s * .10, 0, .035), (s * .13, 0, .02), (s * .135, 0, .05)], .0035, "chrome", .02, 6) for s in (-1, 1)]
@prop("iv_stand", desc="IV stand on five castors with a half-empty infusion bag and line", gi="dynamic", surface="metal")
def iv(p): iv_pole(p, 1.92, hook_turn=20); a = math.radians(20); x, y = .128 * math.cos(a), .128 * math.sin(a); bag(p, "ivbag0", (x, y, 1.945), (0, 2, 24)); drip(p, (x - .018, y - .006, 1.68), (.06, .10, .92)); p.col((.05, .05, 1.9), (0, 0, .97)); p.col((.5, .5, .10), (0, 0, .06))
@prop("iv_stand_empty", desc="IV stand without bags, hooks turned", gi="dynamic", surface="metal")
def iv2(p): iv_pole(p, 1.74, hook_turn=60); p.col((.05, .05, 1.74), (0, 0, .87)); p.col((.5, .5, .10), (0, 0, .06))
@prop("iv_stand_two_bags", desc="IV stand with two bags, one drained, tangled lines and an infusion pump", gi="dynamic", surface="metal")
def iv3(p):
	iv_pole(p, 1.98, hook_turn=0); bag(p, "ivbag1", (.132, 0, 2.0), (0, 0, 10), .18); bag(p, "ivbag2", (0, .132, 2.0), (0, 0, -70), .75); drip(p, (.114, 0, 1.74), (.03, .11, 1.22)); drip(p, (.0, .114, 1.74), (-.03, .11, 1.22))
	with p.push((0, .055, 1.12)): p.box((.17, .11, .20), (0, .02, 0), "plastic_cream", .012, 3); p.box((.145, .004, .055), (0, .0755, .055), "plastic_dark", .001, 1); p.label("lcd_dead", .10, .030, (0, .0785, .058)); [p.cyl(.008, .004, (-.05 + i * .025, .077, -.005), "plastic_grey", "Y", 10) for i in range(5)]; p.box((.12, .006, .06), (0, .077, -.055), "plastic_grey", .003, 2); p.box((.05, .05, .05), (0, -.05, 0), "plastic_dark", .006, 2)
	p.col((.05, .05, 1.96), (0, 0, .99)); p.col((.18, .14, .22), (0, .07, 1.12), "plastic"); p.col((.5, .5, .10), (0, 0, .06))
def monitor(p, at, screen="off", rot=(0, 0, 0)):
	"""CRT-era bedside monitor with a soft moulded housing."""
	with p.push(at, rot):
		p.loft([[(x, y, z + .145) for x, z in rrect(.34 - 2 * i, .27 - 2 * i, .022, 4)][::-1] for y, i in ((-.17, .055), (-.165, .045), (-.05, .008), (.0, .002), (.105, 0), (.118, .004), (.122, .011))], "plastic_cream", wear=.5)
		p.loft([[(x + .0, y, z + .165) for x, z in rrect(.275 - 2 * i, .195 - 2 * i, .014, 4)][::-1] for y, i in ((.1215, 0), (.1275, .002), (.1285, .006), (.1275, .010), (.1222, .014))], "plastic_dark", cap0=False, cap1=False)
		p.label("ecg_flat", .249, .169, (0, .1229, .165)) if screen == "flat" else p.box((.250, .002, .170), (0, .1222, .165), "screen_off", 0, 1, wear=0)
		p.label("monitor_keys", .27, .040, (0, .1228, .040)); p.tube([(-.10, -.02, .272), (-.10, -.02, .312), (.10, -.02, .312), (.10, -.02, .272)], .009, "plastic_grey", .02, 8); [p.box((.004, .10, .008), (s * .168, -.02, .10 + i * .016), "plastic_dark", .001, 1) for s in (-1, 1) for i in range(5)]
		for i, (c, x) in enumerate((("plastic_blue", -.12), ("plastic_grey", -.08), ("plastic_yellow", -.04))): p.cyl(.010, .012, (-.176, .02 - i * .035, .06), c, "X", 10)
def leads(p, a, ends):
	for i, e in enumerate(ends): cable(p, [a, (a[0] - .05, a[1] + .02 * i, a[2] - .10), ((a[0] + e[0]) / 2 - .06, (a[1] + e[1]) / 2 + .05, e[2] - .10 - .04 * i), e], .0025, "cable_grey"); p.cyl(.006, .02, e, "plastic_dark", rot=(40, 30 * i, 0), seg=8)
def cart(p, w=.46, d=.40, h=.86, shelves=(.14, .50, .84), mat="enamel_cream", post="alu"):
	for sx in (-1, 1):
		for sy in (-1, 1): p.box((.022, .022, h - .10), (sx * (w / 2 - .011), sy * (d / 2 - .011), .10 + (h - .10) / 2), post, .003); castor(p, (sx * (w / 2 - .03), sy * (d / 2 - .03), .115), .042, .115, p.rng.uniform(-90, 90), "steel_dull", tyre="rubber", w=.02)
	for z in shelves: p.rloft(w - .006, d - .006, .012, [(z - .012, .006), (z - .010, 0), (z + .012, 0), (z + .014, .002), (z + .012, .005), (z + .004, .008)], mat)
def monitor_cart(p, screen):
	cart(p); monitor(p, (0, -.02, .848), screen, (0, 0, -7)); leads(p, (-.19, .02, .91), ((-.25, .16, .62), (-.27, .10, .55), (-.24, .20, .50))); p.box((.32, .26, .11), (.02, -.02, .56), "plastic_grey", .008, 2); p.label("lcd_dead", .10, .028, (-.06, .1115, .575)); [p.cyl(.011, .008, (.05 + i * .035, .113, .565), "plastic_dark", "Y", 12) for i in range(3)]
	paper(p, "doc_tpr", (.04, .02, .157), (0, 0, 20)); cable(p, [(0, -.18, .92), (.02, -.24, .60), (-.06, -.23, .20), (.10, -.30, .02), (.32, -.22, .008)], .004); p.col((.46, .40, .86), (0, 0, .43)); p.col((.36, .30, .30), (0, -.02, 1.0), "plastic")
@prop("patient_monitor_off", desc="patient monitor on a two-shelf cart, screen dark, leads hanging", gi="dynamic")
def pm1(p): monitor_cart(p, "off")
@prop("patient_monitor_flatline", desc="patient monitor on a cart, still running, flat baseline at 04:17", gi="dynamic")
def pm2(p): monitor_cart(p, "flat"); p.marker("ScreenGlow", (0, .30, 1.02)); p.meta["ScreenGlow"] = dict(kind="omni", color="#7fd8a0", lumens=14, range=1.6)
@prop("overbed_table", desc="overbed table on a C-frame, chipped laminate top", gi="dynamic", surface="wood")
def obt(p):
	for x, s in ((-.30, 1),): p.box((.045, .045, .62), (-.33, 0, .42), "enamel_cream", .004); p.box((.034, .034, .34), (-.33, 0, .76), "chrome", .003)
	for y in (-.19, .19): p.box((.70, .032, .026), (.0, y, .075), "enamel_cream", .004); [castor(p, (x, y, .062), .024, .062, p.rng.uniform(0, 360), "steel_dull", tyre="rubber", w=.016) for x in (-.33, .33)]
	p.box((.04, .41, .03), (-.33, 0, .09), "enamel_cream", .004); p.box((.42, .06, .022), (-.14, 0, .926), "enamel_grey", .003); p.box((.80, .42, .024), (.02, 0, .95), "laminate_wood", .003, corner=("Z", .04, 5), sub=.3); p.rloft(.806, .426, .043, [(.943, .0), (.9435, -.002), (.9565, -.002), (.957, .0)], "plastic_dark", at=(.02, 0, 0), cap0=False, cap1=False); p.cyl(.006, .10, (-.31, .06, .90), "chrome", "Y", 8); p.cyl(.013, .03, (-.31, .12, .90), "plastic_dark", "Y", 10, .004)
	p.col((.80, .42, .03), (.02, 0, .95), "wood"); p.col((.05, .05, .86), (-.33, 0, .5), "metal"); p.col((.72, .42, .08), (0, 0, .06), "metal")
def locker(p, drawer=0.0, door=0.0):
	w, d, h = .46, .42, .80; b = "enamel_cream"; f = "laminate"
	for s in (-1, 1): p.box((.018, d, h - .10), (s * (w / 2 - .009), 0, .10 + (h - .10) / 2), b, .003); [castor(p, (s * .18, y, .10), .036, .10, p.rng.uniform(0, 360), "steel_dull", tyre="rubber", w=.018) for y in (-.16, .16)]
	p.box((w - .036, .012, h - .10), (0, -d / 2 + .008, .10 + (h - .10) / 2), b, .002, 1); [p.box((w - .036, d - .02, .014), (0, 0, z), b, .002, 1) for z in (.115, .40, .62)]
	p.rloft(w + .03, d + .03, .03, [(h - .004, .004), (h, 0), (h + .020, 0), (h + .024, .003), (h + .036, .003), (h + .040, .006), (h + .038, .010), (h + .026, .014)], "plastic_cream"); p.tube([(-w / 2 - .01, -.12, h - .06), (-w / 2 - .05, -.12, h - .06), (-w / 2 - .05, .12, h - .06), (-w / 2 - .01, .12, h - .06)], .007, "chrome", .02, 8)
	with p.push((0, drawer, 0)):
		p.box((w - .044, .016, .150), (0, d / 2 - .006, .712), f, .003); dhandle(p, (0, d / 2 + .002, .712), .11, .026)
		if drawer > .02: p.box((w - .06, d - .04, .004), (0, -.01, .655), b, .001, 1); [p.box((.004, d - .04, .09), (s * (w / 2 - .032), -.01, .70), b, .001, 1) for s in (-1, 1)]; paper(p, "doc_note", (.03, .08, .661), (0, 0, 12), .15, .20)
	with p.push((-(w / 2 - .022), d / 2 - .006, 0), (0, 0, door)): p.box((w - .044, .016, .275), ((w - .044) / 2, 0, .262), f, .003); dhandle(p, (w - .09, .008, .30), .11, .026, rot=(0, 90, 0))
	if door > 5: p.rloft(.25, .18, .03, [(0, .01), (.004, 0), (.05, -.006), (.056, -.010), (.058, -.006), (.052, -.002), (.010, .006)], "steel", at=(0, -.02, .124))
	p.col((w, d, h - .06), (0, 0, .47)); p.col((w + .03, d + .03, .05), (0, 0, h + .015), "plastic")
@prop("bedside_locker", desc="bedside locker with drawer and door, closed", surface="metal")
def bl(p): locker(p)
@prop("bedside_locker_open", desc="bedside locker with the drawer pulled out and the door ajar", surface="metal")
def bl2(p): locker(p, .20, 62)
def tray_top(p, w, d, z, mat="steel", lip=.03): p.rloft(w, d, .025, [(z - .003, .004), (z, 0), (z + lip, -.004), (z + lip + .003, -.010), (z + lip + .001, -.014), (z + lip - .002, -.006), (z + .003, .006)], mat, wear=.6)
def instruments(p, at, rot=0, n=7, mat="chrome"):
	with p.push(at, (0, 0, rot)):
		for i in range(n):
			x = -.12 + i * .036 + p.rng.uniform(-.006, .006); a = p.rng.uniform(-7, 7); L = p.rng.uniform(.12, .17); k = i % 4
			with p.push((x, p.rng.uniform(-.012, .012), .003), (0, 0, a)):
				if k == 0: p.box((.008, L * .62, .003), (0, -.02, 0), mat, .001, 1); p.prism([(-.004, 0), (.004, 0), (.003, .035), (-.002, .042)], .001, (0, L * .29, .0), (-90, 0, 0), mat, 0)
				elif k in (1, 2):
					for s in (-1, 1): p.tube([(s * .012, -L * .42, .0), (s * .007, -L * .1, .001), (0, L * .05, .001), (-s * .002, L * .5, .001)], .0022, mat, seg=5, end=9); p.tube([(s * .013 + .010 * math.cos(t * math.pi / 5), -L * .42 - .010 + .012 * math.sin(t * math.pi / 5), 0) for t in range(10)], .0018, mat, seg=5, closed=True, end=9)
				else: p.tube([(0, -L * .5, 0), (0, L * .32, 0), (.012, L * .46, .004), (.026, L * .44, .004)], .0025, mat, .01, 6)
@prop("instrument_trolley", desc="stainless two-tier instrument trolley with trays, kidney dish and instruments", gi="dynamic")
def it(p):
	w, d, h = .72, .46, .88
	for sx in (-1, 1):
		for sy in (-1, 1): p.cyl(.0125, h - .10, (sx * (w / 2 - .02), sy * (d / 2 - .02), .10 + (h - .10) / 2), "steel", seg=12); castor(p, (sx * (w / 2 - .02), sy * (d / 2 - .02), .11), .045, .11, p.rng.uniform(0, 360), "steel_dull", w=.02)
	for z in (.22, .84): tray_top(p, w - .01, d - .01, z, lip=.014)
	for y in (-1, 1): p.tube([(-w / 2 + .02, y * (d / 2 - .02), .90), (-w / 2 + .02, y * (d / 2 - .02), .945), (w / 2 - .02, y * (d / 2 - .02), .945), (w / 2 - .02, y * (d / 2 - .02), .90)], .006, "chrome", .02, 8)
	p.box((.50, .34, .003), (.06, 0, .8455), "sheet_green", .001, 1, sub=1); tray_top(p, .32, .22, .850, lip=.02); instruments(p, (0, 0, .855), 4)
	prof = [(math.cos(t) * (.075 if math.sin(t) > 0 else .055) + 0, math.sin(t) * (.055) + .022 * math.cos(t) ** 2) for t in [2 * math.pi * i / 20 for i in range(20)]]; p.loft([[(x * s, y * s, z) for x, y in prof] for z, s in ((0, .82), (.004, .86), (.036, 1.0), (.038, 1.03), (.037, .99), (.007, .83))], "steel", at=(.25, .02, .847), rot=(0, 0, 70))
	with p.push((-.16, .02, .224)): p.lathe([(.045, 0), (.05, .004), (.078, .06), (.082, .063), (.076, .061), (.046, .006)], "steel", cap0=True, cap1=True, seg=20)
	p.box((.24, .15, .055), (.14, -.02, .252), "steel_dull", .006, 2, corner=("Z", .015, 3)); p.col((w, d, .06), (0, 0, .85)); p.col((w, d, .04), (0, 0, .22)); [p.col((.03, .03, .8), (sx * (w / 2 - .02), sy * (d / 2 - .02), .42)) for sx in (-1, 1) for sy in (-1, 1)]
@prop("crash_cart", desc="emergency crash cart with five labelled drawers, defibrillator, oxygen cylinder and an IV pole", surface="metal")
def cc(p):
	w, d, z0, z1 = .66, .48, .14, .92; b = "enamel_red"
	p.box((w, d - .02, z1 - z0), (0, -.01, (z0 + z1) / 2), b, .008, 3, sub=.3); [castor(p, (sx * .27, sy * .19, .145), .055, .145, p.rng.uniform(0, 360), "steel_dull", sy > 0, tyre="rubber") for sx in (-1, 1) for sy in (-1, 1)]; p.box((w + .03, d + .02, .03), (0, 0, z0 - .002), "plastic_grey", .010, 3, corner=("Z", .04, 4))
	z = z0 + .03
	for i, (n, h, o) in enumerate((("cart_misc", .20, 0), ("cart_circ", .15, 0), ("cart_iv", .13, .10), ("cart_airway", .12, 0), ("cart_drugs", .10, .035))):
		y = d / 2 - .012 + o; p.box((w - .05, .02, h - .008), (0, y, z + h / 2), "enamel_white", .004); p.box((w - .16, .016, .010), (0, y + .014, z + h - .030), "alu", .003, 1); p.label(n, .22, .044, (-.12, y + .0106, z + h - .062))
		if o: p.box((w - .08, .28, .004), (0, y - .14, z + .01), "enamel_grey", .001, 1); [p.box((.004, .28, h * .6), (s * (w / 2 - .042), y - .14, z + h * .34), "enamel_grey", .001, 1) for s in (-1, 1)]; [p.carton("carton%d" % (i * 3 + k), (.05, .10, h * .3), (-.20 + k * .075, y - .10 + .01 * (k % 3), z + .012), (0, 0, 4 * (k % 3 - 1))) for k in range(6)]
		z += h
	p.rloft(w + .02, d + .02, .03, [(z1, .004), (z1 + .004, 0), (z1 + .022, 0), (z1 + .025, .004), (z1 + .022, .010), (z1 + .010, .014)], "plastic_grey"); p.tube([(w / 2, -.17, .86), (w / 2 + .07, -.17, .86), (w / 2 + .07, .17, .86), (w / 2, .17, .86)], .011, "chrome", .03, 10)
	with p.push((-.12, .0, z1 + .012), (0, 0, 6)):  # defibrillator
		p.box((.32, .29, .15), (0, 0, .075), "plastic_dark", .014, 3); p.box((.13, .006, .085), (-.07, .146, .088), "screen_off", .002, 1); [p.cyl(.016 if i == 0 else .009, .010, (.05 + .032 * i, .149, .10), ["plastic_red", "plastic_yellow", "plastic_grey"][i], "Y", 14, .003) for i in range(3)]; p.box((.11, .004, .035), (.075, .1465, .045), "plastic_grey", .001, 1)
		for s in (-1, 1): p.box((.075, .12, .035), (s * .085, .02, .168), "plastic_grey", .010, 3); p.box((.03, .10, .035), (s * .085, .02, .20), "plastic_dark", .010, 3); coil(p, (s * .12, -.10, .155), .025, 3, .004, pitch=.007)
	p.cyl(.05, .46, (-w / 2 - .06, -.06, .42), "enamel_green", seg=18, bevel=.012); p.lathe([(.05, 0), (.045, .025), (.022, .045), (.016, .06)], "enamel_white", (-w / 2 - .06, -.06, .65), seg=18); p.box((.05, .03, .03), (-w / 2 - .06, -.06, .72), "brass", .004); p.box((.13, .13, .015), (-w / 2 - .06, -.06, .19), "steel_dull", .003); p.box((.02, .06, .30), (-w / 2 - .006, -.06, .42), "steel_dull", .002); p.tube(circle(.052, 16) and [(x, y, .55) for x, y in circle(.052, 16)], .004, "webbing", closed=True, at=(-w / 2 - .06, -.06, 0), seg=6)
	p.cyl(.009, .95, (.30, -.20, 1.37), "chrome", seg=10); [p.tube([(.30, -.20, 1.835), (.30 + s * .08, -.20, 1.87), (.30 + s * .11, -.20, 1.86), (.30 + s * .115, -.20, 1.885)], .0035, "chrome", .015, 6) for s in (-1, 1)]
	p.col((w + .03, d + .02, .84), (0, 0, .54)); p.col((.34, .30, .18), (-.12, 0, 1.03), "plastic")
