"""Storage clutter, work light and mission items for every map."""
from p_common import *; from softkit import *
from mathutils import noise as mn
def sack(p, mat, r=.26, h=.62, seed=0, lean=0.0, slump=1.0, tie="plastic_dark", at=(0, 0, 0)):
	"""Tied refuse sack: lumpy body with pull folds running into the knot."""
	s = seed * 7.3; nu, nv = 40, 26; z0 = .74
	def f(u, v):
		a = 2 * math.pi * u; d = Vector((math.cos(a), math.sin(a), 0))
		if v < z0: t = v / z0; q = (t ** .55); prof = math.sin(math.pi * min(1, .06 + .94 * q) * .97) ** .52 * (1.06 - .30 * t); zz = h * .74 * (t ** 1.15); rr = r * prof
		elif v < .86: t = (v - z0) / (.86 - z0); rr = r * .56 * (1 - t) ** 1.4 + .020; zz = h * (.74 + .10 * t)
		else: t = (v - .86) / .14; rr = .020 + .070 * t ** .8; zz = h * (.84 + .15 * t)
		l = mn.noise(Vector((d.x * 1.7 + s, d.y * 1.7, zz * 4 + s))); l2 = mn.noise(Vector((d.x * 4.2 + s, d.y * 4.2, zz * 9))); fold = math.sin(a * 9 + 2.2 * mn.noise(Vector((d.x * 2, d.y * 2, s)))) * max(0, (v - .38) / .5) * (1 if v < .86 else 1.6) + .6 * math.sin(a * 17 + s + zz * 6) * max(0, (v - .5) / .4)
		rr = max(.012, rr * (1 + .20 * l * slump + .07 * l2) + fold * (.012 if v < .86 else .014)); flat = max(0, 1 - zz / .05); rr *= 1 + .06 * flat; return (at[0] + d.x * rr + lean * zz ** 1.6, at[1] + d.y * rr, at[2] + max(0.0, zz + .02 * l2 * (zz > .04)))
	p.grid(nu, nv, f, mat, (1.6, .9), wear=0); p.lathe([(.024, h * .82), (.027, h * .835), (.024, h * .85)], tie, (at[0] + lean * (h * .84) ** 1.6, at[1], at[2]), seg=12)
@prop("rubbish_bag_black", desc="tied black refuse sack", gi="dynamic", surface="plastic", tags="any", mass=6)
def rb(p): sack(p, "poly_bag", seed=1, lean=.10)
@prop("rubbish_bag_yellow", desc="tied yellow clinical waste sack", gi="dynamic", surface="plastic", tags="ward17", mass=5)
def rb2(p): sack(p, "poly_yellow", .24, .58, 4, -.12)
@prop("rubbish_bags_pile", desc="heap of three sacks", gi="dynamic", surface="plastic", tags="any")
def rb3(p): sack(p, "poly_bag", .27, .62, 2, .12, 1.2, at=(-.30, 0, 0)); sack(p, "poly_bag", .24, .52, 5, -.2, 1.3, at=(.24, .10, 0)); sack(p, "poly_yellow" if 0 else "poly_bag", .22, .46, 8, .3, 1.4, at=(-.02, .36, 0))
def carton(p, size, open_=0, print_="box_print", crush=0.0, tape=True, at=(0, 0, 0), rot=0):
	w, d, h = size; t = .004
	with p.push(at, (0, 0, rot)):
		sq = lambda x, y, z: (x * (1 + .012 * mn.noise(Vector((x * 6, y * 6, z * 5)))) - math.copysign(crush * math.exp(-((z - h * .55) / .10) ** 2) * (abs(y) < d / 2 - .02), x) * (abs(x) > w / 2 - .01), y * (1 + .012 * mn.noise(Vector((x * 5 + 7, y * 6, z * 5)))), z)
		def wall(a, b, z0, z1, n, inner=False, k=8): p.grid(k, 6, lambda u, v: sq(a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u, z0 + (z1 - z0) * v), "cardboard", (math.dist(a, b), z1 - z0), flip=inner)
		c = [(w / 2, d / 2), (-w / 2, d / 2), (-w / 2, -d / 2), (w / 2, -d / 2)]
		for i in range(4): wall(c[i], c[(i + 1) % 4], 0, h, 0); open_ and wall([q * (1 - 2 * t / w) for q in c[i]], [q * (1 - 2 * t / w) for q in c[(i + 1) % 4]], .004, h, 0, True)
		for i in range(4): x, y = c[i]; p.tube([sq(x, y, z * h / 5) for z in range(6)], .0032, "cardboard", seg=6, end=9, wear=1.0)
		p.box((w, d, .003), (0, 0, .002), "cardboard", 0, 1)
		if open_:
			angs = (118, 128, 100, 135)
			for i in range(4):
				a, b = Vector((*c[i], h)), Vector((*c[(i + 1) % 4], h)); m = (a + b) / 2; L = (b - a).length; fl = min(w, d) / 2 * .96; yaw = math.degrees(math.atan2((a - b).y, (a - b).x))
				with p.push(tuple(m), (0, 0, yaw)): p.box((L - .012, fl, t), (0, 0, 0), "cardboard", .0012, 1, sub=.2, m=xf(rot=(180 - angs[i], 0, 0)) @ Matrix.Translation(Vector((0, fl / 2, 0))))
		else:
			for s in (-1, 1): p.box((w - .002, d / 2 - .002, t), (0, s * d / 4, h - t / 2 + .0004 * s), "cardboard", .0012, 1, sub=.2, rot=(s * .5, 0, 0))
			if tape: p.box((w + .001, .048, .0006), (0, 0, h + .0008), "plastic_cream", 0, 1, sub=.1); [p.box((.0006, .048, .07), (s * (w / 2 + .0024), 0, h - .035), "plastic_cream", 0, 1) for s in (-1, 1)]
		print_ and p.label(print_, min(.26, w * .62), min(.26, w * .62) / 1.3, (0, d / 2 + .0040, h * .48))
BX = dict(gi="dynamic", surface="paper", tags="any")
@prop("cardboard_box_a", desc="sealed carton 0.45 x 0.35 x 0.32 m, printed", mass=5, **BX)
def ba(p): carton(p, (.45, .35, .32), crush=.004)
@prop("cardboard_box_b", desc="sealed carton 0.60 x 0.40 x 0.40 m, dented", mass=8, **BX)
def bb_(p): carton(p, (.60, .40, .40), print_="box_label", crush=.022)
@prop("cardboard_box_open", desc="open carton, flaps up, empty", mass=.8, **BX)
def bo(p): carton(p, (.50, .38, .30), 1, "box_print")
@prop("cardboard_boxes_stack", desc="stack of five cartons, slightly askew, 1.2 m high", gi="static", surface="paper", tags="any")
def bs(p): carton(p, (.60, .40, .40), print_="box_print", crush=.01, at=(-.02, 0, 0), rot=3); carton(p, (.45, .35, .32), at=(.50, .02, 0), rot=-9, crush=.006); carton(p, (.60, .40, .38), print_="box_label", at=(-.01, -.01, .402), rot=-4, crush=.015); carton(p, (.40, .30, .26), at=(.47, .0, .322), rot=14, print_=None); carton(p, (.45, .35, .32), at=(-.05, .0, .784), rot=7); p.col((.62, .43, 1.1), (-.02, 0, .55)); p.col((.46, .37, .58), (.50, .01, .29))
@prop("cardboard_flat", desc="flattened cartons leaning in a bundle; place against a wall", gi="dynamic", surface="paper", tags="any")
def bf(p): [p.box((.95 - .06 * (i % 3), .008, .70 - .05 * (i % 2)), (.02 * (i % 2), -.02 - .011 * i, .35), "cardboard", .001, 1, sub=.2, rot=(9 + i * .3, 0, 0)) for i in range(5)]
@prop("pallet", desc="wooden pallet 1.2 x 0.8 m", surface="wood", tags="any")
def pal(p): pallet(p); p.col((1.2, .8, .144), (0, 0, .072))
def pallet(p, at=(0, 0, 0)):
	r = p.rng
	with p.push(at):
		for y in (-.35, 0, .35): p.box((1.2, .10, .022), (0, y, .011), "wood", .003, 1, sub=.3); [p.box((.145, .10, .078), (x, y, .061), "wood", .003, 1) for x in (-.527, 0, .527)]
		[p.box((.145, .80, .022), (x, 0, .111), "wood", .003, 1, uvrot=True, sub=.3) for x in (-.527, 0, .527)]; [p.box((1.2, .145 if abs(y) != .19 else .10, .022), (0, y, .133), "wood", .003, 1, sub=.25, rot=(0, r.uniform(-.2, .2), 0)) for y in (-.3275, -.19, 0, .19, .3275)]; [p.cyl(.004, .002, (x + q * .03, y, .1445), "steel_dull", seg=6, bevel=0) for x in (-.527, 0, .527) for y in (-.3275, 0, .3275) for q in (-1, 1)]
@prop("pallets_stack", desc="stack of five pallets", surface="wood", tags="any")
def ps(p):
	for i in range(5):
		with p.push((p.rng.uniform(-.02, .02), p.rng.uniform(-.02, .02), .146 * i), (0, 0, p.rng.uniform(-2.5, 2.5))): pallet(p)
	p.col((1.22, .82, .73), (0, 0, .365))
@prop("pallet_boxes_tarp", desc="pallet of cartons under a tarpaulin", surface="fabric", tags="any")
def pt(p):
	pallet(p); [carton(p, (.56, .37, .38), at=(x, y, .146), print_="box_print", rot=0) for x in (-.29, .29) for y in (-.19, .19)]; m = collider(lambda q: (q.box((1.16, .76, .39), (0, 0, .34), bevel=.02), q.box((.55, .70, .36), (-.28, 0, .70), bevel=.02), q.box((5, 5, .04), (0, 0, -.02))))
	carton(p, (.54, .68, .34), at=(-.28, 0, .53), print_=None); cloth(p, "tarp", 2.35, 1.9, drop(2.35, 1.9, (-.05, 0, 1.02), .05, 6, 3), [m], .045, 85, 14, 1.2, .35, dist=.010, smooth=1); p.col((1.2, .8, .54), (0, 0, .27)); p.col((.58, .74, .36), (-.28, 0, .72))
@prop("tarp_floor", desc="tarpaulin lying in folds on the floor", gi="dynamic", surface="fabric", tags="any", no_body=True)
def tf(p): from p_soft import heap; p.dirt = .3; heap(p, "tarp", 2.2, 1.6, 11, .5, .050, 1.2, 15, thick=.010, lean=.45)
@prop("tarp_draped_large", desc="tarpaulin over stored furniture, 1.7 x 1.2 x 1.1 m", surface="fabric", tags="any")
def td(p):
	m = collider(lambda q: (q.box((1.1, .7, .74), (-.15, 0, .37), bevel=.02), q.box((.42, .42, 1.05), (.40, -.05, .52), bevel=.02), q.box((.5, .4, .92), (-.38, .05, .46), bevel=.02), q.box((6, 6, .04), (0, 0, -.018)))); cloth(p, "tarp", 2.9, 2.5, drop(2.9, 2.5, (0, 0, 1.15), .05, -4, 9), [m], .052, 95, 14, 1.1, .35, dist=.010); p.col((1.2, .8, .80), (-.12, 0, .40)); p.col((.46, .46, 1.08), (.40, -.05, .54))
@prop("cable_drum", desc="wooden cable drum 0.6 m, half wound", surface="wood", gi="static", tags="any")
def cdm(p):
	R0 = .32
	with p.push((0, 0, R0)):
		for s in (-1, 1): p.lathe([(.04, -.012), (R0 - .003, -.012), (R0, -.009), (R0, .009), (R0 - .003, .012), (.04, .012)], "plywood", (0, s * .19, 0), (-90, 0, 0), 40); p.cyl(.05, .004, (0, s * .2035, 0), "steel_dull", "Y", 18, .001); [p.cyl(.009, .008, (.12 * math.cos(a), s * .206, .12 * math.sin(a)), "steel_dull", "Y", 6, .001) for a in (.5, 2.6, 4.7)]
		p.cyl(.13, .36, (0, 0, 0), "wood", "Y", 24, 0); [p.tube([(rr * math.cos(a), -.165 + i * .0195 + .0195 * a / 6.283, rr * math.sin(a)) for a in [2 * math.pi * k / 26 for k in range(27)]], .0095, "cable", seg=6, end=9) for rr, n in ((.225, 17),) for i in range(n)]
	cable(p, [(.12, .16, .53), (.26, .22, .40), (.36, .30, .12), (.44, .42, .010), (.30, .56, .010), (.10, .52, .010)], .0095, "cable"); p.col((.64, .42, .64), (0, 0, .32))
@prop("cable_coil", desc="coiled cable on the floor", gi="dynamic", surface="plastic", tags="any", mass=3)
def cc(p): coil(p, (0, 0, .010), .17, 6, .007, "cable", pitch=.011); cable(p, [(.17, 0, .08), (.24, .06, .03), (.34, .02, .008), (.42, .10, .008)], .007, "cable")
def worklight(p, on):
	for i in range(3): a = 2 * math.pi * i / 3 + .5; x, y = math.cos(a), math.sin(a); p.tube([(x * .03, y * .03, .62), (x * .46, y * .46, .02)], .011, "enamel_yellow", seg=8); p.cyl(.017, .03, (x * .463, y * .463, .018), "rubber", seg=10); p.tube([(x * .02, y * .02, .24), (x * .28, y * .28, .27)], .006, "steel_dull", seg=6)
	p.cyl(.017, .52, (0, 0, .46), "enamel_yellow", seg=12); p.cyl(.013, .80, (0, 0, 1.08), "steel_dull", seg=12); [p.lathe([(.022, 0), (.026, .004), (.026, .04), (.020, .046)], "plastic_dark", (0, 0, z), seg=12) for z in (.60, .70, 1.0)]; p.tube([(-.28, 0, 1.49), (.28, 0, 1.49)], 0, "enamel_yellow", prof=rrect(.028, .028, .003, 1))
	for s in (-1, 1):
		with p.push((s * .165, .02, 1.58), (16 if s < 0 else 26, 0, -s * 12)):
			p.rloft(.24, .19, .016, [(-.055, .05), (-.05, .035), (-.01, .008), (.0, 0), (.030, 0), (.036, .004), (.034, .012)], "enamel_dark", rot=(-90, 0, 0), cap1=False, at=(0, 0, 0)); p.box((.21, .004, .16), (0, .030, 0), "lit_diffuser" if on else "lens", .001, 1, wear=0); [p.box((.008, .055, .15), (-.08 + i * .04, -.050, 0), "enamel_dark", .001, 1) for i in range(5)]; [p.box((.004, .008, .19), (-.075 + i * .05, .040, 0), "steel_dull", .001, 1) for i in range(4)]; [p.box((.24, .008, .004), (0, .040, z), "steel_dull", .001, 1) for z in (-.05, .05)]; p.tube([(-.125, 0, 0), (-.135, 0, -.105), (.135, 0, -.105), (.125, 0, 0)], .005, "steel_dull", .015, 6)
	cable(p, [(.165, -.03, 1.54), (.05, -.05, 1.35), (.03, -.02, 1.0), (.035, -.02, .60), (.12, -.10, .10), (.25, -.30, .008), (.12, -.52, .008), (-.15, -.46, .008)], .0045); p.col((.10, .10, 1.45), (0, 0, .72)); p.col((.60, .16, .24), (0, .02, 1.56)); p.meta["light_state"] = "on" if on else "off"
	if on: p.marker("Light", (0, .08, 1.58), (-20, 0, 0)); p.meta["Light"] = dict(kind="spot", kelvin=4000, lumens=4200, range=14.0, angle=58)
prop("work_light_on", desc="twin LED work light on a tripod, 1.68 m, lit", gi="dynamic", surface="metal", tags="any", keep_origin=True)(lambda p: worklight(p, True)); prop("work_light_off", desc="twin LED work light on a tripod, off", gi="dynamic", surface="metal", tags="any", keep_origin=True)(lambda p: worklight(p, False))
# --- mission items
MI = dict(mount="table", gi="dynamic", tags="any")
@prop("document_case_sealed", desc="mission item: sealed aluminium document case with numbered seal", surface="metal", mass=3.5, **MI)
def dcs(p):
	w, d, h = .42, .31, .10; p.rloft(w, d, .022, [(.004, .004), (.008, 0), (.055, 0), (.057, .001)], "alu", n=4); p.rloft(w + .002, d + .002, .022, [(.0565, .002), (.059, 0), (.092, 0), (.098, .005)], "alu", n=4); p.rloft(w + .004, d + .004, .022, [(.0545, 0), (.0605, 0)], "plastic_dark", cap0=False, cap1=False); [p.box((.030, .030, .100), (sx * (w / 2 - .013), sy * (d / 2 - .013), .051), "steel_dull", .008, 3) for sx in (-1, 1) for sy in (-1, 1)]
	for s in (-1, 1): p.box((.040, .007, .034), (s * .135, d / 2 + .003, .057), "chrome", .003, 2); p.box((.022, .006, .014), (s * .135, d / 2 + .008, .062), "chrome", .002, 1); [p.box((.045, .008, .022), (s * .12, -d / 2 - .002, z), "steel_dull", .002, 1) for z in (.05,)]
	p.box((.050, .010, .024), (0, d / 2 + .003, .057), "plastic_dark", .002, 1); [p.cyl(.005, .012, (-.012 + i * .012, d / 2 + .006, .057), "brass", "X", 12, .001) for i in range(3)]; p.tube([(-.06, d / 2 + .002, .057), (-.06, d / 2 + .036, .057), (.06, d / 2 + .036, .057), (.06, d / 2 + .002, .057)], .007, "plastic_dark", .014, 8); [p.box((.018, .010, .020), (s * .06, d / 2 + .004, .057), "chrome", .002, 1) for s in (-1, 1)]
	p.label("case_tag", .16, .056, (.07, .03, .0986), (90, 0, 180)) if 0 else p.raw([(-.15, -.025, .0985), (.01, -.025, .0985), (.01, .031, .0985), (-.15, .031, .0985)][::1], [[0, 1, 2, 3]], "print_gloss", (lambda u: [(u[2], u[1]), (u[0], u[1]), (u[0], u[3]), (u[2], u[3])])(cell("case_tag")["uv"]), wear=0)
	p.box((.13, .0006, .020), (.135, d / 2 + .0112, .057), "plastic_red", 0, 1); p.tube([(.125, d / 2 + .011, .054), (.120, d / 2 + .024, .040), (.118, d / 2 + .026, .020)], .0012, "steel", seg=5); p.box((.016, .004, .024), (.118, d / 2 + .027, .010), "enamel_red", .001, 1, rot=(10, 0, 0))
@prop("encrypted_drive_case", desc="mission item: encrypted drive in a small rugged case, lid open", surface="plastic", mass=1.8, **MI)
def edc(p):
	w, d = .26, .20; p.rloft(w, d, .022, [(0, .010), (.006, .002), (.05, 0), (.054, .004), (.052, .010), (.040, .012)], "plastic_dark", n=4); p.rloft(w - .026, d - .026, .012, [(.038, 0), (.044, 0)], "foam_dark", n=3); [p.box((.014, .012, .05), (sx * .06, d / 2 + .003, .028), "plastic_dark", .004) for sx in (-1, 1)]; [p.box((.026, .012, .030), (sx * .085, d / 2 + .006, .044), "plastic_grey", .003) for sx in (-1, 1)]
	p.box((.125, .080, .020), (-.015, .0, .050), "enamel_dark", .006, 3); q = cell("drive_label")["uv"]; p.raw([(-.07, -.032, .0604), (.040, -.032, .0604), (.040, .028, .0604), (-.07, .028, .0604)], [[0, 1, 2, 3]], "print_gloss", [(q[2], q[1]), (q[0], q[1]), (q[0], q[3]), (q[2], q[3])], wear=0); p.cyl(.003, .002, (.042, .034, .0608), "led_amber", seg=8, bevel=0); cable(p, [(.055, 0, .050), (.085, .01, .056), (.095, -.04, .050), (.08, -.065, .048), (.05, -.062, .048)], .003, "cable"); p.box((.016, .024, .008), (.045, -.062, .049), "steel_dull", .001, 1)
	with p.push((0, -d / 2 - .002, .052), (68, 0, 0)): p.rloft(w, d, .022, [(.0, .012), (-.004, .004), (.0, 0), (.022, 0), (.030, .008), (.032, .02)], "plastic_dark", n=4, at=(0, d / 2, 0), cap0=False); p.rloft(w - .02, d - .02, .012, [(-.001, 0), (.004, 0)][::-1], "foam_dark", n=3, at=(0, d / 2, 0)) if 0 else p.box((w - .022, d - .022, .012), (0, d / 2, .006), "foam_dark", .004, 2, sub=.05)
	p.col((w, d, .06), (0, 0, .03)); p.col((w, .10, .19), (0, -.14, .14))
@prop("ammo_box", desc="steel ammunition box, olive, stencilled", surface="metal", mass=7, **{**MI, "mount": "floor"})
def amb(p):
	w, d, h = .29, .155, .19; m = "enamel_green"; p.box((w, d, h - .02), (0, 0, (h - .02) / 2), m, .006, 3, corner=("Z", .012, 3)); p.box((w + .006, d + .006, .024), (0, 0, h - .012), m, .005, 3, corner=("Z", .014, 3)); [p.box((w - .06, .004, .008), (0, s * (d / 2 + .001), z), m, .002, 1) for s in (-1, 1) for z in (.03, .14)]
	p.box((.05, .010, .075), (w / 2 + .004, 0, h - .045), m, .002, 1, rot=(0, 0, 90)); p.tube([(w / 2 + .010, -.028, h - .02), (w / 2 + .014, -.028, h - .085), (w / 2 + .014, .028, h - .085), (w / 2 + .010, .028, h - .02)], .003, "steel_dull", .008, 6); p.tube([(-.085, 0, h), (-.075, 0, h + .022), (.075, 0, h + .022), (.085, 0, h)], .005, m, .012, 8); p.label("ammo_print", .20, .075, (0, d / 2 + .0008, .085))
@prop("ammo_box_open", desc="ammunition box, lid open, cartons inside", surface="metal", mass=5, **{**MI, "mount": "floor"})
def amb2(p):
	w, d, h = .29, .155, .17; m = "enamel_green"; p.rloft(w, d, .012, [(0, .003), (.003, 0), (h, 0), (h + .001, .002), (h - .002, .004), (.006, .005)], m, n=3); [p.box((.085, .062, .05), (-.092 + i * .092, -.034 + j * .068, .118 + (.004 * ((i + j) % 2))), "cardboard", .002, 1) for i in range(3) for j in range(2) if (i, j) != (2, 1)]
	with p.push((-w / 2 - .004, 0, h), (0, -112, 0)): p.rloft(w + .006, d + .006, .014, [(0, 0), (.022, 0), (.025, .003)], m, n=3, at=(w / 2, 0, 0), cap0=False); p.box((w - .01, d - .01, .003), (w / 2, 0, .016), "rubber", 0, 1)
	p.label("ammo_print", .20, .075, (0, d / 2 + .0008, .085)); p.col((w, d, h), (0, 0, h / 2))
@prop("field_dressing_pouch", desc="sealed field dressing pouch", surface="fabric", mass=.15, **MI)
def fd(p): fdress(p)
def fdress(p, at=(0, 0, 0), rot=(0, 0, 0)):
	with p.push(at, rot):
		w, d = .135, .095; f = lambda s: (lambda u, v: ((.5 - u) * w, (.5 - v) * d, .0135 + s * .0125 * max(0, (1 - abs(2 * u - 1) ** 5) * (1 - abs(2 * v - 1) ** 4)) ** .5 + .0012 * mn.noise(Vector((u * 7, v * 6, s))))); c = cell("dressing")["uv"]; n, m = 14, 10; vs = [f(1)(i / n, j / m) for j in range(m + 1) for i in range(n + 1)]; uv = [(c[0] + (c[2] - c[0]) * i / n, c[3] + (c[1] - c[3]) * j / m) for j in range(m + 1) for i in range(n + 1)]
		p.raw(vs, [[j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i] for j in range(m) for i in range(n)], "print", uv, wear=0); p.grid(n, m, f(-1), "canvas_od", (w, d), flip=True, wear=0); [p.box((.008, d, .002), (s * (w / 2 + .002), 0, .0135), "canvas_od", .0005, 1, sub=.02) for s in (-1, 1)]
@prop("medical_pouch", desc="olive trauma pouch with cross patch, zipped", surface="fabric", mass=.7, **MI)
def mpou(p):
	w, d, h = .20, .15, .085; p.rloft(w, d, .035, [(0, .010), (.008, .002), (.035, -.003), (.062, -.001), (h - .008, .010), (h, .030), (h + .002, .055)], "canvas_od", n=5, wear=0); p.tube([(x, y, .045) for x, y in rrect(w + .010, d + .010, .040, 5)], .0025, "plastic_dark", closed=True, seg=6, end=9); [p.box((.025, d + .012, .003), (x, 0, h * .5), "webbing", .001, 1, sub=.05) for x in ()]; p.box((.05, .05, .002), (0, 0, h + .0025), "canvas", .001, 1); [p.box(s, (0, 0, h + .004), "plastic_red", 0, 1) for s in ((.034, .012, .0012), (.012, .034, .0012))]; p.box((.022, .004, .008), (.05, d / 2 + .008, .045), "webbing", .001, 1); p.tube([(-.06, -d / 2 - .002, .06), (-.06, -d / 2 - .02, .072), (.06, -d / 2 - .02, .072), (.06, -d / 2 - .002, .06)], .004, "webbing", .01, 6)
