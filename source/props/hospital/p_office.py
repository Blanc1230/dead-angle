"""Desks, chairs, filing, staff room, lockers, vending machine."""
from p_common import *; from softkit import *
from p_ward import crt, keyboard, phone, desk_mess, tower, binder, mouse
def desk(p, w=1.40, d=.70, drawer=0.0, top="laminate_wood"):
	h = .74; b = "enamel_green"; p.box((w, d, .028), (0, 0, h - .014), top, .003, sub=.3); p.rloft(w + .003, d + .003, .003, [(h - .027, -.0006), (h - .001, -.0006)], "alu", cap0=False, cap1=False)
	for s, n in ((1, 3), (-1, 0)):
		x = s * (w / 2 - .22)
		if n:
			p.box((.40, d - .06, .60), (x, 0, .41), b, .004, sub=.3)
			for i in range(n):
				o = drawer if i == 0 else 0; hh = (.15, .15, .27)[i]; zz = .70 - sum((.15, .15, .27)[:i]) - hh / 2 - .005; p.box((.385, .018, hh - .010), (x, -d / 2 + .030 - .014 - o, zz), b, .003); p.box((.11, .014, .012), (x, -d / 2 + .010 - o - .004, zz + hh * .22), "alu", .003, 1); p.cyl(.006, .004, (x + .15, -d / 2 + .006 - o, zz + hh * .25), "steel", "Y", 8)
				if o: p.box((.36, o + .02, .004), (x, -d / 2 + .02 - o / 2, zz - .055), b, .001, 1); [p.box((.003, o + .02, .10), (x + q * .18, -d / 2 + .02 - o / 2, zz - .005), b, .001, 1) for q in (-1, 1)]
			[p.box((.03, d - .10, .11), (x + q * .17, 0, .055), b, .003) for q in (-1, 1)]
		else: [p.box((.032, .032, h - .03), (-w / 2 + .03, q * (d / 2 - .04), (h - .03) / 2), b, .004) for q in (-1, 1)]; p.box((.028, d - .10, .028), (-w / 2 + .03, 0, .10), b, .003)
	p.box((w - .50, .014, .36), (-.19, d / 2 - .06, .53), b, .003, sub=.35); p.col((w, d, .03), (0, 0, h - .014), "wood"); p.col((.40, d - .05, h), (w / 2 - .22, 0, h / 2), "metal"); p.col((w - .4, .02, .36), (-.2, d / 2 - .06, .53), "metal")
D = dict(surface="wood", tags="ward17")
@prop("ward_desk", desc="steel clerical desk 1.4 m, laminate top, drawers; user sits at the back", **D)
def d1(p): desk(p)
@prop("ward_desk_office", desc="clerical desk with old computer, phone, files and papers, drawer open", **D)
def d2(p): desk(p, drawer=.22); z = .74; crt(p, (-.28, .10, z), (0, 0, 172)); keyboard(p, (-.24, -.18, z), (0, 0, 176)); mouse(p, (-.56, -.16, z), 180); phone(p, (.30, .05, z), (0, 0, 200)); [binder(p, (.60 - i * .056, .20, z), i + 2, (0, 0, 180)) for i in range(3)]; desk_mess(p, (.36, -.18, z + .001), 4, .10); tower(p, (-.52, .05, 0), (0, 0, 184))
@prop("ward_office_chair", desc="worn swivel task chair without arms", gi="dynamic", surface="fabric", mass=9)
def oc(p): swivel(p)
@prop("ward_office_chair_fallen", desc="swivel chair tipped over", gi="dynamic", surface="fabric", mass=9)
def oc2(p):
	with p.push((0, -.30, .285), (-97, 0, 12)): swivel(p)
def swivel(p):
	for i in range(5): a = i * 2 * math.pi / 5 + .2; x, y = math.cos(a), math.sin(a); p.tube([(x * .02, y * .02, .115), (x * .16, y * .16, .108), (x * .285, y * .285, .078)], .017, "plastic_dark", seg=8, prof=rrect(.036, .026, .008, 2)); castor(p, (x * .285, y * .285, .075), .026, .075, p.rng.uniform(0, 360), "plastic_dark", tyre="plastic_dark", w=.034)
	p.cyl(.030, .10, (0, 0, .13), "plastic_dark", seg=16, bevel=.004); p.cyl(.024, .16, (0, 0, .24), "plastic_dark", seg=14); p.cyl(.013, .10, (0, 0, .36), "chrome", seg=12); p.box((.20, .24, .035), (0, -.01, .415), "enamel_dark", .006)
	with p.push((0, 0, .43)): cushion(p, .47, .46, .055, "vinyl_green", (0, .02, .004), .07, .018, n=6); p.rloft(.44, .43, .07, [(-.004, .03), (.0, .015), (.018, .004), (.022, .006)], "plastic_dark", at=(0, .02, 0), n=6)
	p.tube([(0, -.06, .405), (0, -.27, .405), (0, -.30, .47), (0, -.27, .78)], .012, "enamel_dark", .05, 8, prof=rrect(.055, .010, .003, 2)); p.tube([(.10, .05, .41), (.24, .08, .41)], .006, "chrome", seg=8); p.cyl(.011, .04, (.25, .082, .41), "plastic_dark", rot=(0, 90, 12), seg=10, bevel=.004)
	with p.push((0, -.262, .70), (90, 0, 180)):
		def bk(i, z): return [(x, y, z - .10 * (x / .22) ** 2 * .35) for x, y in rrect(.41 - 2 * i, .34 - 2 * i, .10, 7)]
		p.loft([bk(.02, -.022), bk(.004, -.018), bk(0, -.006)], "plastic_dark", cap1=False); p.loft([bk(.006, -.006), bk(0, .0), bk(-.002, .016), bk(.006, .030), bk(.024, .040), bk(.07, .046)], "vinyl_green", cap0=False)
	p.col((.46, .46, .10), (0, .02, .46)); p.col((.42, .06, .36), (0, -.25, .72)); p.col((.50, .50, .12), (0, 0, .07), "plastic")
def cabinet(p, n=4, open_i=None, o=.0):
	w, d, h = .47, .62, 1.33 if n == 4 else .72; b = "enamel_green"; f = .03 if not open_i is None else 0
	if open_i is None: p.box((w, d, h - .02), (0, -.01, .02 + (h - .02) / 2), b, .005, sub=.3)
	else:
		for s in (-1, 1): p.box((.012, d, h - .02), (s * (w / 2 - .006), -.01, .02 + (h - .02) / 2), b, .003, sub=.3)
		p.box((w, d, .014), (0, -.01, h - .007), b, .004); p.box((w, d, .014), (0, -.01, .027), b, .003); p.box((w - .02, .010, h - .04), (0, -d / 2 - .004, h / 2), b, .002, 1)
	p.box((w - .02, d - .04, .03), (0, -.01, .015), "plastic_dark", .002, 1); dh = (h - .06) / n
	for i in range(n):
		z = .045 + dh * (i + .5); y = d / 2 - .004 + (o if i == open_i else 0); p.box((w - .026, .020, dh - .010), (0, y, z), b, .004); p.box((.14, .010, .022), (0, y + .013, z + .01), "steel_dull", .004); p.box((.09, .006, .040), (0, y + .0115, z + .075), "steel_dull", .002, 1); p.box((.076, .002, .028), (0, y + .0152, z + .075), "paper", 0, 1); p.cyl(.008, .006, (.17, y + .012, z + .09), "steel", "Y", 10)
		if i == open_i:
			[p.box((.003, o + .04, dh * .62), (s * (w / 2 - .035), y - o / 2, z - .02), b, .001, 1) for s in (-1, 1)]; p.box((w - .07, o + .04, .003), (0, y - o / 2, z - dh * .40), b, .001, 1); r = p.rng
			for k in range(int(o / .012)): p.box((w - .10, .004, dh * .60 + r.uniform(-.006, .012)), (r.uniform(-.004, .004), y - .03 - k * .0125, z - .01), r.choice(("cardboard", "cardboard", "enamel_blue", "paper")), 0, wear=0, sub=9, rot=(r.uniform(-7, 7), 0, 0))
	p.col((w, d, h), (0, 0, h / 2)); open_i is not None and p.col((w - .03, o, dh), (0, d / 2 + o / 2, .045 + dh * (open_i + .5)))
@prop("filing_cabinet_4", desc="four-drawer filing cabinet", surface="metal", tags="ward17 any")
def f4(p): cabinet(p)
@prop("filing_cabinet_4_open", desc="four-drawer filing cabinet, third drawer pulled out with folders", surface="metal", tags="ward17 any", keep_origin=True)
def f4o(p): cabinet(p, 4, 2, .40)
@prop("filing_cabinet_2", desc="two-drawer filing cabinet", surface="metal", tags="ward17 any")
def f2(p): cabinet(p, 2)
def lockers(p, n, doors=(), h=1.80, w=.32, d=.48):
	W = n * w; b = "enamel_grey"
	for i in range(n + 1): p.box((.010, d, h - .10), (-W / 2 + i * w, 0, .10 + (h - .10) / 2), b, .002, 1, sub=.35)
	p.box((W + .012, d, .016), (0, 0, h - .008), b, .003, sub=.35); p.box((W, d, .012), (0, 0, .106), b, .002, 1); p.box((W, .008, h - .12), (0, -d / 2 + .004, .1 + (h - .1) / 2), b, .001, 1, sub=.35); [p.box((.03, .03, .10), (sx * (W / 2 - .02), sy * (d / 2 - .02), .05), b, .003, 1) for sx in (-1, 1) for sy in (-1, 1)]
	A = dict(doors)
	for i in range(n):
		x = -W / 2 + i * w + .006; ang = A.get(i, 0)
		with p.push((x, d / 2 + .001, 0), (0, 0, ang)):
			dw = w - .012; p.box((dw, .016, h - .135), (dw / 2, .0, .115 + (h - .135) / 2), b, .003, sub=.35)
			for q in range(5): p.box((dw * .55, .004, .006), (dw / 2, .0095, h - .16 - q * .022), "plastic_dark", 0, 1); p.box((dw * .55, .010, .003), (dw / 2, .011, h - .154 - q * .022), b, .001, 1)
			p.box((.022, .020, .075), (dw - .035, .014, 1.02), "steel_dull", .004); p.box((.06, .003, .03), (dw / 2, .0095, h - .30), "alu", .001, 1); p.box((.05, .002, .021), (dw / 2, .0112, h - .30), "paper", 0, 1)
		if ang: p.box((w - .016, d - .03, .006), (-W / 2 + (i + .5) * w, 0, h - .33), b, .001, 1); p.cyl(.008, w - .02, (-W / 2 + (i + .5) * w, 0, h - .40), "steel_dull", "X", 8); i % 2 == 0 and p.tube([(-W / 2 + (i + .5) * w, .02, h - .39), (-W / 2 + (i + .5) * w, .02, h - .43), (-W / 2 + (i + .5) * w - .0, -.16, h - .52), (-W / 2 + (i + .5) * w, .19, h - .52), (-W / 2 + (i + .5) * w, .02, h - .43)], .002, "steel", seg=5)
	p.col((W, d, h), (0, 0, h / 2)); [p.col((.02, w, h - .14), (-W / 2 + i * w + .006, d / 2 + w / 2, h / 2)) for i, a in A.items() if a > 70]
@prop("lockers_4", desc="bank of four staff lockers, closed", surface="metal", tags="ward17 any")
def l4(p): lockers(p, 4)
@prop("lockers_4_open", desc="bank of four staff lockers, two doors standing open", surface="metal", tags="ward17 any", keep_origin=True)
def l4o(p): lockers(p, 4, ((1, 96), (2, 35)))
@prop("ward_bench", desc="changing-room bench 1.4 m, wooden slats", surface="wood", tags="ward17 any")
def be(p):
	[p.box((1.40, .082, .026), (0, y, .437), "wood", .004, sub=.4) for y in (-.14, -.047, .047, .14)]
	for x in (-.52, .52): p.tube([(x, -.17, .012), (x, -.15, .41), (x, .15, .41), (x, .17, .012)], .014, "enamel_dark", .03, 8, prof=rrect(.032, .032, .004, 1)); p.box((.04, .33, .02), (x, 0, .415), "enamel_dark", .003); [p.box((.05, .05, .012), (x, s * .17, .006), "rubber", .002, 1) for s in (-1, 1)]
	p.box((1.04, .025, .025), (0, 0, .20), "enamel_dark", .003); [p.box((.025, .30, .025), (x, 0, .20), "enamel_dark", .003) for x in (-.52, .52)]; p.col((1.40, .37, .05), (0, 0, .425)); [p.col((.05, .37, .40), (x, 0, .2), "metal") for x in (-.52, .52)]
@prop("kitchenette", desc="staff-room kitchenette 1.8 m: base units, sink, wall cupboards, kettle, microwave, mugs", surface="wood", rays=24)
def kt(p):
	w, d, h = 1.80, .60, .88; b = "laminate"; y0 = -.02
	p.box((w, d - .06, h - .14), (0, y0 - .02, .10 + (h - .14) / 2), b, .002, sub=.4); p.box((w, .02, .10), (0, d / 2 - .09, .05), "plastic_dark", .002, 1)
	for i in range(4):
		x = -w / 2 + w / 4 * (i + .5); zc = .47; p.box((w / 4 - .005, .018, .70), (x, d / 2 - .035, zc), "laminate", .002, sub=.4, rot=(0, .7 if i == 2 else 0, 0)); p.box((.10, .018, .010), (x + (.10 if i % 2 == 0 else -.10), d / 2 - .02, .78), "alu", .003, 1)
	sx = -.42; sw, sd = .42, .36; [p.box((bb - a, d, .035), ((a + bb) / 2, 0, h - .018), "laminate_wood", .004, sub=.35) for a, bb in ((-w / 2, sx - sw / 2 - .015), (sx + sw / 2 + .015, w / 2))]; [p.box((sw + .03, (d - sd - .03) / 2, .035), (sx, s * (sd + .03 + (d - sd - .03) / 2) / 2, h - .018), "laminate_wood", .002, 1) for s in (-1, 1)]
	p.rloft(sw, sd, .05, [(h + .001, -.03), (h + .003, -.026), (h + .001, .002), (h - .14, .012), (h - .165, .04), (h - .17, .15)], "steel", at=(sx, 0, 0), cap0=False); p.tube([(sx, -.23, h), (sx, -.23, h + .22), (sx, -.05, h + .24), (sx, -.04, h + .17)], .010, "chrome", .06, 10); p.box((.05, .012, .012), (sx + .03, -.20, h + .07), "chrome", .003, 1)
	p.box((w, .012, .50), (0, -d / 2 + .006, h + .25), "porcelain", .001, 1, sub=.5); [p.box((w, .0135, .002), (0, -d / 2 + .006, h + .10 * i), "plastic_grey", 0, 1) for i in range(1, 5)]; [p.box((.002, .0135, .50), (-w / 2 + .15 * i, -d / 2 + .006, h + .25), "plastic_grey", 0, 1) for i in range(1, 12)]
	for i in range(3):
		x = -w / 2 + w / 3 * (i + .5); op = i == 2; [p.box((.016, .31, .60), (x + s * (w / 6 - .008), -d / 2 + .16, 1.72), b, .002, 1) for s in (-1, 1)]; [p.box((w / 3, .31, .016), (x, -d / 2 + .16, z), b, .002, 1) for z in (1.428, 2.012, 1.72)]; p.box((w / 3, .008, .58), (x, -d / 2 + .008, 1.72), b, 0, 1)
		with p.push((x - w / 6 + .003, -d / 2 + .325, 1.72), (0, 0, 72 if op else 0)): p.box((w / 3 - .006, .018, .59), (w / 6 - .003, .0, 0), "laminate", .002, sub=.4); p.box((.012, .018, .10), (w / 3 - .05, .016, -.2), "alu", .003, 1)
	for i in range(5): x = .42 + i * .085; p.lathe([(.034, 0), (.037, .004), (.038, .088), (.036, .090), (.034, .086), (.033, .008)], ("porcelain", "plastic_blue", "porcelain", "enamel_green", "porcelain")[i], (x, -.16 + .03 * (i % 2), 1.438 if i > 1 else h), seg=16, cap0=True, cap1=True) if i > 1 else (p.lathe([(.034, 0), (.037, .004), (.038, .088), (.036, .090), (.034, .086), (.033, .008)], "porcelain", (.02 + i * .11, .10 + .05 * i, h), seg=16, cap0=True, cap1=True), p.tube([(.02 + i * .11 + .037, .10 + .05 * i, h + .070), (.02 + i * .11 + .062, .10 + .05 * i, h + .060), (.02 + i * .11 + .060, .10 + .05 * i, h + .030), (.02 + i * .11 + .037, .10 + .05 * i, h + .020)], .005, "porcelain", .01, 6))
	with p.push((.60, -.04, h), (0, 0, -6)): p.box((.48, .36, .28), (0, 0, .15), "plastic_white", .008, sub=.3); p.box((.33, .006, .22), (.06, .181, .15), "plastic_dark", .003); p.box((.28, .004, .15), (.06, .1835, .15), "screen_off", .001, 1); p.box((.10, .006, .22), (-.18, .181, .15), "plastic_grey", .002, 1); p.label("lcd_dead", .07, .02, (-.18, .1847, .235)); [p.box((.018, .004, .012), (-.203 + (i % 3) * .023, .186, .19 - i // 3 * .02), "plastic_white", .001, 1) for i in range(12)]; p.box((.014, .022, .18), (-.105, .192, .15), "plastic_dark", .004)
	with p.push((.16, -.14, h), (0, 0, 40)): p.lathe([(.078, 0), (.08, .004), (.08, .02), (.074, .022), (.076, .03), (.060, .19), (.052, .20), (.02, .206), (.012, .225), (.002, .227)], "steel", seg=24, cap0=True); p.tube([(0, -.055, .185), (0, -.115, .19), (0, -.12, .06), (0, -.075, .04)], .010, "plastic_dark", .03, 8); p.lathe([(.020, 0), (.012, .03)], "steel", (0, .058, .15), (-50, 0, 0), 12)
	p.label("doc_note", .15, .2, (-.30, -d / 2 + .0132, h + .36), (0, 3, 0)); p.col((w, d, h), (0, 0, h / 2)); p.col((w, .33, .62), (0, -d / 2 + .16, 1.72))
@prop("ward_vending_machine", desc="drinks vending machine, dark, out of order", surface="metal")
def vm(p):
	w, d, h = .86, .74, 1.83; p.box((w, d - .06, h - .06), (0, -.03, .06 + (h - .06) / 2), "enamel_blue", .010, 3, sub=.4); p.box((w - .06, d - .12, .06), (0, -.03, .03), "plastic_dark", .003, 1); p.box((w, .055, h - .08), (0, d / 2 - .030, .07 + (h - .08) / 2), "plastic_dark", .012, 3, sub=.4); p.label("vending", w - .05, (w - .05) * 780 / 420, (0, d / 2 - .0018, .98)); p.box((w - .055, .005, 1.12), (0, d / 2 + .0035, 1.10), "glass", 0, wear=0)
	p.box((.60, .02, .17), (0, d / 2 - .010, .245), "plastic_grey", .005); p.box((.54, .02, .12), (0, d / 2 - .004, .245), "screen_off", .004, 1); p.box((.06, .015, .09), (.30, d / 2 + .003, .50), "steel_dull", .003); p.box((.003, .006, .03), (.30, d / 2 + .011, .52), "plastic_dark", 0, 1); p.cyl(.012, .012, (.37, d / 2 + .002, .90), "steel", "Y", 12); cable(p, [(-.30, -.38, .10), (-.42, -.42, .02), (-.52, -.34, .006)], .005); p.col((w, d, h), (0, 0, h / 2))
@prop("ward_water_dispenser", desc="bottled-water dispenser, bottle a quarter full", surface="plastic", gi="dynamic", tags="ward17 level38 any")
def wd(p):
	p.box((.31, .32, .94), (0, 0, .48), "plastic_white", .016, 3, sub=.35); p.box((.25, .02, .30), (0, .156, .70), "plastic_grey", .006); p.box((.22, .06, .012), (0, .17, .555), "plastic_dark", .003); [(p.cyl(.012, .04, (x, .175, .76), c, "Y", 10), p.box((.025, .03, .012), (x, .19, .775), c, .004, 1)) for x, c in ((-.05, "plastic_blue"), (.05, "plastic_red"))]; p.lathe([(.12, .94), (.13, .955), (.13, .975)], "plastic_grey", seg=28, cap0=True, cap1=True)
	r = .134; p.lathe([(.03, .95), (.032, 1.0), (.10, 1.035), (r, 1.07), (r, 1.12), (r - .006, 1.13), (r, 1.14), (r, 1.20), (r - .006, 1.21), (r, 1.22), (r, 1.33), (r - .02, 1.352), (.02, 1.356)], "pvc_clear", seg=28, cap1=True, wear=0); p.lathe([(.03, .99), (.096, 1.036), (r - .006, 1.073), (r - .006, 1.13)], "fluid", seg=28, cap1=True, wear=0); p.col((.31, .32, .95), (0, 0, .475)); p.col((.26, .26, .40), (0, 0, 1.15))
