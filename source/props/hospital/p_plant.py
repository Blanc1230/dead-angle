"""Plant rooms, basement and storage of the hospital."""
from p_common import *; from softkit import *
def flange(p, at, r, axis="X", mat="iron", bolts=6):
	p.cyl(r * 1.65, .016, at, mat, axis, 20, .003); R3 = {"X": lambda a, q: (at[0], at[1] + q * math.cos(a), at[2] + q * math.sin(a)), "Y": lambda a, q: (at[0] + q * math.cos(a), at[1], at[2] + q * math.sin(a)), "Z": lambda a, q: (at[0] + q * math.cos(a), at[1] + q * math.sin(a), at[2])}[axis]
	[p.cyl(.006, .034, R3(2 * math.pi * i / bolts, r * 1.36), "steel_dull", axis, 6, .001) for i in range(bolts)]
def handwheel(p, at, r=.06, mat="enamel_red", rot=(0, 0, 0)):
	with p.push(at, rot): p.tube([(r * math.cos(a), r * math.sin(a), 0) for a in [2 * math.pi * i / 20 for i in range(20)]], .0065, mat, closed=True, seg=8, end=9); [p.tube([(0, 0, -.004), (r * math.cos(a), r * math.sin(a), 0)], .005, mat, seg=6) for a in (0, 2.09, 4.19)]; p.cyl(.014, .02, (0, 0, -.004), mat, seg=12); p.cyl(.006, .02, (0, 0, .008), "steel", seg=8)
def valve(p, at, r, axis="X", wheel="enamel_red", up=(0, 0, 0)):
	"""Flanged globe valve on a pipe of radius r running along axis; up turns the spindle."""
	with p.push(at, (0, 0, 90 if axis == "Y" else 0) if axis != "Z" else (0, 90, 0)):
		with p.push((0, 0, 0), up):
			p.lathe([(r * 1.1, -.065), (r * 1.5, -.03), (r * 1.6, 0), (r * 1.5, .03), (r * 1.1, .065)], "iron", rot=(0, 90, 0), seg=18); [flange(p, (s * .075, 0, 0), r) for s in (-1, 1)]; p.lathe([(r * 1.2, 0), (r * 1.1, r * 1.7), (r * 1.4, r * 1.75), (r * 1.4, r * 2.2), (r * .7, r * 2.3), (r * .55, r * 2.9), (.010, r * 2.95)], "iron", seg=16); p.cyl(.006, .09, (0, 0, r * 2.9 + .045), "steel", seg=8); handwheel(p, (0, 0, r * 2.9 + .075), max(.05, r * 1.7), wheel)
def lagged(p, pts, r, mat="foil", fil=.12, seg=16):
	p.tube(pts, r, mat, fil, seg, end=.05); q = [Vector(a) for a in pts]
	for a, b in zip(q, q[1:]):
		L = (b - a).length; n = int(L / .45); d = (b - a).normalized()
		for i in range(1, n + 1): c = a + d * (L * i / (n + 1)); p.tube([c - d * .009, c + d * .009], r + .0025, "steel_dull", seg=seg, end=9)
PI = dict(surface="metal", tags="ward17 any", mount="wall")
@prop("pipe_run_200", desc="two lagged pipes and a bare one on brackets, 2.0 m, tiles; origin on the wall", **PI)
def pr(p):
	lagged(p, [(-1, .13, .12), (1, .13, .12)], .055); lagged(p, [(-1, .13, -.04), (1, .13, -.04)], .055, "canvas"); p.tube([(-1, .10, -.18), (1, .10, -.18)], .021, "enamel_red", seg=12)
	for x in (-.6, .6): p.box((.04, .008, .44), (x, .004, -.03), "galv", .001, 1); [p.box((.04, .22, .006), (x, .11, z), "galv", .001, 1) for z in (.058, -.102, -.205)]; p.tube([(x, .20, -.2), (x, .01, -.27)], .008, "galv", seg=6)
	p.col((2.0, .22, .50), (0, .11, -.02))
@prop("pipe_valves", desc="manifold: two pipes with three valves, pressure gauge and drip stains, 1.6 m wide", **PI)
def pv(p):
	for z, r, m in ((.20, .030, "enamel_grey"), (-.20, .030, "enamel_grey")): p.tube([(-.80, .14, z), (.80, .14, z)], r, m, seg=14)
	for x in (-.45, .05, .5): p.tube([(x, .14, .20), (x, .14, -.20)], .024, "enamel_grey", seg=12); valve(p, (x, .14, 0), .024, "Z", "enamel_red" if x < .4 else "enamel_blue", (90, 0, 0)) if 0 else None; [p.lathe([(.024, -.04), (.040, -.03), (.040, .03), (.024, .04)], "iron", (x, .14, z), seg=14) for z in (.20, -.20)]
	for x, c in ((-.45, "enamel_red"), (.05, "enamel_red"), (.5, "enamel_blue")):
		with p.push((x, .14, 0), (0, 90, 0)): p.lathe([(.028, -.055), (.042, -.025), (.045, 0), (.042, .025), (.028, .055)], "iron", rot=(0, 90, 0), seg=16); [flange(p, (s * .065, 0, 0), .024) for s in (-1, 1)]
		p.lathe([(.034, 0), (.030, .045), (.040, .047), (.040, .060), (.018, .064), (.014, .085)], "iron", (x, .14, 0), (-90, 0, 0), 14); p.cyl(.006, .07, (x, .25, 0), "steel", "Y", 8); handwheel(p, (x, .272, 0), .055, c, (-90, 0, 0))
	p.cyl(.008, .07, (-.2, .14, .255), "brass", seg=10); p.lathe([(.05, 0), (.052, .004), (.052, .026), (.047, .029)], "steel_dull", (-.2, .128, .34), (-90, 0, 0), 22, cap0=True); p.dial("gauge_water", .046, (-.2, .1555, .34)); [p.box((.04, .14, .008), (x, .07, z - .034), "galv", .001, 1) for x in (-.7, .72) for z in (.2, -.2)]; [p.box((.05, .008, .52), (x, .004, 0), "galv", .001, 1) for x in (-.7, .72)]; p.col((1.6, .30, .50), (0, .15, 0))
@prop("pipe_vertical", desc="floor-to-ceiling riser pair 2.8 m with clamps", mount="floor", surface="metal", tags="ward17 any")
def pve(p): lagged(p, [(-.09, 0, 0), (-.09, 0, 2.8)], .06); p.tube([(.09, .0, 0), (.09, .0, 2.8)], .034, "enamel_white", seg=14); [p.box((.36, .02, .03), (0, -.055, z), "galv", .002, 1) for z in (.6, 1.6, 2.5)]; [p.lathe([(.062, -.012), (.064, .012)], "galv", (-.09, 0, z), seg=16) for z in (.6, 1.6, 2.5)]; [p.lathe([(.038, 0), (.055, .004), (.055, .010), (.036, .014)], "plastic_white", (.09, 0, z), seg=16) for z in (0, 2.78)]; p.col((.34, .16, 2.8), (0, 0, 1.4))
@prop("boiler", desc="cast heating boiler with burner, flue, gauges and pipework", surface="metal", tags="ward17")
def bo(p):
	w, d, h = 1.00, 1.45, 1.35; p.box((w + .10, d + .12, .12), (0, 0, .06), "cardboard" if 0 else "iron", .008, sub=.4); p.rloft(w, d, .10, [(.12, .01), (.13, 0), (h, 0), (h + .03, .012), (h + .04, .04)], "enamel_blue", n=5); [p.rloft(w + .012, d + .012, .106, [(z, 0), (z + .03, 0)], "steel_dull", n=5, cap0=False, cap1=False) for z in (.32, .78, 1.24)]
	p.box((.66, .06, .78), (0, d / 2 + .02, .62), "iron", .012, 3); [p.cyl(.018, .14, (-.36, d / 2 + .04, z), "iron", seg=12) for z in (.38, .86)]; handwheel(p, (.27, d / 2 + .09, .62), .05, "iron", (-90, 0, 0)); p.cyl(.05, .02, (0, d / 2 + .055, .86), "iron", "Y", 18, .004); p.cyl(.030, .006, (0, d / 2 + .067, .86), "screen_off", "Y", 16, .001)
	p.cyl(.15, .22, (0, d / 2 + .16, .50), "enamel_red", "Y", 28, .012); p.box((.24, .20, .22), (.0, d / 2 + .36, .50), "enamel_red", .014, 3); p.cyl(.10, .14, (.19, d / 2 + .34, .50), "plastic_dark", "X", 22, .010); p.box((.12, .10, .12), (-.02, d / 2 + .34, .67), "plastic_grey", .006); [p.cyl(.007, .005, (-.05 + i * .03, d / 2 + .392, .69), c, "Y", 8, .001) for i, c in enumerate(("led_red", "plastic_grey", "plastic_grey"))]; cable(p, [(.02, d / 2 + .34, .72), (.18, d / 2 + .2, .9), (.35, d / 2 + .05, 1.25)], .006)
	p.box((.50, .12, .26), (.10, d / 2 - .02, h - .12), "enamel_grey", .008); [(p.lathe([(.048, 0), (.05, .004), (.05, .018), (.046, .02)], "steel_dull", (.24 - i * .13, d / 2 + .04, h - .08), (-90, 0, 0), 20, cap0=True), p.dial(n, .0455, (.24 - i * .13, d / 2 + .0605, h - .08))) for i, n in enumerate(("gauge_temp", "gauge_water", "gauge_temp"))]; [p.cyl(.010, .010, (.24 - i * .06, d / 2 + .045, h - .19), ("plastic_red", "plastic_dark", "led_amber")[i], "Y", 12, .002) for i in range(3)]
	p.cyl(.125, .50, (0, -.38, h + .28), "galv", seg=26, bevel=0); p.tube([(0, -.38, h + .45), (0, -.38, h + .78), (0, -1.05, h + .98)], .125, "galv", .22, 22); [p.lathe([(.128, -.015), (.132, 0), (.128, .015)], "steel_dull", (0, -.38, h + z), seg=26) for z in (.12, .5)]
	for s in (-1, 1): lagged(p, [(s * .30, .10, h), (s * .30, .10, h + .42), (s * .30, -.95, h + .42)], .060); flange(p, (s * .30, .10, h + .05), .045, "Z")
	valve(p, (-.30, .10, h + .20), .030, "Z", "enamel_red", (0, 0, 0)) if 0 else handwheel(p, (-.40, .10, h + .20), .05, "enamel_red", (0, -90, 0)); p.cyl(.008, .10, (-.35, .10, h + .20), "steel", "X", 8); p.label("sign_hv", .13, .16, (-.34, d / 2 + .0008, 1.14)); p.col((w + .1, d + .12, h + .05), (0, 0, (h + .05) / 2)); p.col((.40, .40, .40), (.05, d / 2 + .26, .50)); p.col((.8, .3, .9), (0, -.38, h + .45))
@prop("water_pump", desc="horizontal circulation pump with motor on a skid", surface="metal", gi="dynamic", tags="ward17 any")
def wp(p):
	p.box((.86, .34, .05), (0, 0, .025), "enamel_grey", .004, sub=.3); [p.box((.10, .24, .06), (x, 0, .08), "iron", .005) for x in (-.24, .05)]; p.cyl(.105, .30, (-.10, 0, .215), "enamel_blue", "X", 28, .012); [p.box((.27, .006, .022), (-.10, .108 * math.cos(a), .215 + .108 * math.sin(a)), "enamel_blue", .001, 1, rot=(-90 + math.degrees(a) + 0, 0, 0)) for a in [2 * math.pi * i / 18 for i in range(18)]]; p.lathe([(.108, 0), (.112, .01), (.112, .07), (.095, .085), (.02, .09)], "plastic_dark", (-.25, 0, .215), (0, -90, 0), 26, cap1=True); p.box((.13, .09, .07), (-.08, 0, .345), "plastic_dark", .008)
	p.cyl(.022, .12, (.11, 0, .215), "steel", "X", 14); p.cyl(.05, .05, (.11, 0, .215), "enamel_yellow", "X", 20, .004); p.lathe([(.07, 0), (.12, .015), (.135, .045), (.135, .075), (.10, .10), (.05, .11)], "enamel_blue", (.20, 0, .215), (0, 90, 0), 28, cap0=True, cap1=True); p.cyl(.042, .14, (.36, 0, .215), "enamel_blue", "X", 18); flange(p, (.42, 0, .215), .045); p.cyl(.040, .18, (.245, .07, .38), "enamel_blue", seg=18); flange(p, (.245, .07, .47), .042, "Z"); cable(p, [(-.08, .05, .34), (-.10, .20, .20), (-.20, .24, .03), (-.36, .30, .01)], .007); p.col((.86, .34, .46), (0, 0, .23))
def ecab(p, open_=False):
	w, d, h = .80, .32, 1.90; b = "enamel_grey"
	for s in (-1, 1): p.box((.014, d, h - .10), (s * (w / 2 - .007), 0, .10 + (h - .1) / 2), b, .003, sub=.4)
	p.box((w, d, .014), (0, 0, h - .007), b, .003); p.box((w, d, .10), (0, 0, .05), "plastic_dark", .003); p.box((w - .01, .010, h - .11), (0, -d / 2 + .006, .1 + (h - .1) / 2), b, .001, 1, sub=.4)
	def leaf(x0, ww, sgn, a):
		with p.push((x0, d / 2 + .002, 0), (0, 0, a)): p.box((ww - .004, .018, h - .125), (sgn * ww / 2, 0, .11 + (h - .12) / 2), b, .004, sub=.35); p.box((.026, .022, .13), (sgn * (ww - .05), .016, 1.05), "plastic_dark", .006); [p.box((ww * .5, .003, .006), (sgn * ww / 2, .0105, .28 + i * .022), "plastic_dark", 0, 1) for i in range(8)]; return
	leaf(-w / 2 + .004, w / 2 - .004, 1, 104 if open_ else 0); leaf(w / 2 - .004, w / 2 - .004, -1, 0)
	if not open_: p.label("hv", .24, .09, (-.20, d / 2 + .0118, 1.55)); [p.cyl(.012, .012, (.10 + i * .06, d / 2 + .016, 1.62), c, "Y", 14, .003) for i, c in enumerate(("led_red", "plastic_dark", "plastic_yellow"))]; p.lathe([(.043, 0), (.045, .012), (.042, .014)], "plastic_dark", (.18, d / 2 + .011, 1.45), (-90, 0, 0), 20, cap0=True); p.dial("gauge_vac", .041, (.18, d / 2 + .0255, 1.45))
	else:
		p.box((w - .05, .006, h - .18), (0, -d / 2 + .03, .1 + (h - .1) / 2), "galv", .001, 1, sub=.5); r = p.rng
		for j, z in enumerate((1.60, 1.28, .96)):
			p.box((w - .10, .012, .035), (0, -.09, z), "alu", .001, 1)
			for i in range(11 if j else 7): ww = .056 if j else .092; x = -w / 2 + .09 + i * ww; p.box((ww - .003, .072, .085 if j else .14), (x, -.05, z), "plastic_grey" if r.random() < .7 else "plastic_dark", .003, 1); p.box((.012, .016, .022), (x, -.006, z + (.012 if r.random() < .8 else -.016)), "plastic_dark" if j else "plastic_red", .002, 1)
			[p.box((w - .10, .05, .035), (0, -.09, z - .16), "plastic_grey", .003, 1)]
		p.label("breaker_tags", w * .7, .11, (.0, -.088, 1.43)); [cable(p, [(-.32 + i * .07, -.05, 1.56 - .32 * (i % 3)), (-.30 + i * .07, .0 + .01 * (i % 2), 1.42 - .32 * (i % 3)), (-.28 + i * .066, -.04, 1.36 - .32 * (i % 3))], .0035, ("cable", "plastic_red", "plastic_blue", "plastic_yellow")[i % 4]) for i in range(10)]; [cable(p, [(-.2 + i * .1, -.06, .92), (-.22 + i * .11, .02, .6), (-.15 + i * .08, -.05, .30), (-.15 + i * .08, -.05, .12)], .009) for i in range(5)]
	p.col((w, d, h), (0, 0, h / 2)); open_ and p.col((.02, w / 2, h - .12), (-w / 2, d / 2 + w / 4, h / 2))
@prop("electrical_cabinet", desc="free-standing switch cabinet, two doors, warning label", surface="metal", tags="ward17 any")
def ec(p): ecab(p)
@prop("electrical_cabinet_open", desc="switch cabinet with one door open, breakers and wiring", surface="metal", tags="ward17 any", keep_origin=True)
def eco(p): ecab(p, True)
@prop("cable_tray_200", desc="ladder tray 0.3 m wide with cables, 2.0 m, tiles; origin at the top of the hangers", mount="ceiling", surface="metal", tags="ward17 any", gi="static")
def ct(p):
	z = -.35
	for s in (-1, 1): p.box((2.0, .003, .06), (0, s * .15, z), "galv", 0, 1, sub=.5); p.box((2.0, .014, .003), (0, s * .144, z + .03), "galv", 0, 1, sub=.5)
	[p.box((.03, .30, .012), (-.9 + i * .3, 0, z - .024), "galv", .001, 1) for i in range(7)]; [p.cyl(.005, .35, (x, s * .165, z / 2), "steel_dull", seg=8) for x in (-.6, .6) for s in (-1, 1)]; [p.box((.04, .37, .025), (x, 0, z - .040), "galv", .002, 1) for x in (-.6, .6)]; r = p.rng
	for i in range(13): y = -.125 + i * .0205; rr = r.choice((.005, .007, .010)); m = r.choice(("cable", "cable", "cable_grey", "enamel_blue")); q = [(-1 + k * .4, y + (r.uniform(-.008, .008) if 0 < k < 5 else 0), z - .018 + rr + (r.uniform(0, .010) if 0 < k < 5 else 0)) for k in range(6)]; cable(p, q, rr, m, n=3)
	p.col((2.0, .34, .10), (0, 0, z))
@prop("ward_workbench", desc="maintenance workbench with vice, drawers, pegboard and tools", surface="wood", tags="ward17 any", rays=24)
def wbn(p):
	w, d, h = 1.60, .65, .88; p.box((w, d, .045), (0, 0, h - .022), "wood", .005, 2, sub=.25)
	for s in (-1, 1): [p.box((.05, .05, h - .045), (s * (w / 2 - .05), q * (d / 2 - .05), (h - .045) / 2), "enamel_green", .004) for q in (-1, 1)]; p.box((.04, d - .14, .04), (s * (w / 2 - .05), 0, .18), "enamel_green", .003)
	p.box((w - .10, .04, .04), (0, -d / 2 + .05, .18), "enamel_green", .003, sub=.5); p.box((w - .12, d - .12, .02), (0, 0, .21), "plywood", .002, 1, sub=.4); p.box((.44, d - .08, .40), (.50, 0, h - .25), "enamel_green", .004); [(p.box((.42, .018, .115), (.50, d / 2 - .035, h - .115 - i * .128), "enamel_green", .003), p.box((.14, .016, .012), (.50, d / 2 - .020, h - .10 - i * .128), "alu", .003, 1)) for i in range(3)]
	p.box((w, .018, .75), (0, -d / 2 + .010, h + .40), "plywood", .002, 1, sub=.4); 
	with p.push((-.50, .16, h), (0, 0, 8)):  # vice
		p.box((.14, .20, .03), (0, -.02, .015), "enamel_blue", .005); p.box((.10, .10, .10), (0, -.05, .08), "enamel_blue", .010, 3); p.box((.13, .045, .055), (0, -.005, .145), "enamel_blue", .006); p.box((.13, .045, .055), (0, .085, .145), "enamel_blue", .006); p.box((.06, .26, .05), (0, .06, .075), "enamel_blue", .006); [p.box((.12, .006, .03), (0, y, .155), "steel_dull", .001, 1) for y in (.0205, .0595)]; p.cyl(.011, .12, (0, .22, .09), "steel", "Y", 10); p.cyl(.006, .20, (.02, .265, .09), "steel", "X", 8, rot=(0, 80, 0))
	hy = -d / 2 + .024
	for i in range(5): L = .14 + .035 * i; x = -.68 + i * .055; p.box((.013, .005, L), (x, hy, h + .55 - L / 2), "chrome", .001, 1); [p.lathe([(.008, 0), (.015, .001), (.015, .005), (.008, .006)], "chrome", (x, hy - .003, h + .55 - z), (-90, 0, 0), 12) for z in (0, L)]
	for i in range(4): x = -.34 + i * .055; p.cyl(.004, .14, (x, hy + .004, h + .44), "steel", seg=8); p.cyl(.013, .09, (x, hy + .012, h + .555), ("plastic_red", "plastic_yellow", "plastic_blue", "plastic_dark")[i], seg=10, bevel=.004)
	p.cyl(.013, .30, (.02, hy + .015, h + .40), "wood", seg=10); p.box((.11, .028, .030), (.02, hy + .015, h + .56), "iron", .004); p.prism([(0, 0), (.34, .05), (.35, .10), (.08, .13), (0, .12)], .002, (.16, hy, h + .42), (0, 0, 0), "steel_dull", 0); p.box((.12, .022, .12), (.13, hy + .006, h + .48), "wood", .012, 3); coil(p, (.60, hy + .01, h + .48), .10, 5, .006, "cable", (90, 0, 0))
	p.rloft(.40, .20, .02, [(0, .01), (.004, 0), (.13, 0), (.135, .004)], "enamel_red", at=(.30, -.10, h)); p.tube([(-.16 + .30, -.10, h + .13), (-.14 + .30, -.10, h + .19), (.14 + .30, -.10, h + .19), (.16 + .30, -.10, h + .13)], .008, "steel_dull", .02, 8); p.lathe([(.05, 0), (.053, .004), (.053, .12), (.05, .124)], "galv", (-.05, -.16, h), seg=18, cap0=True, cap1=True); p.carton("carton3", (.11, .07, .05), (-.18, -.17, .22)); p.box((.38, .28, .20), (-.35, .0, .32), "cardboard", .003); p.lathe([(.10, 0), (.14, .22), (.143, .225), (.136, .22), (.098, .008)], "plastic_dark", (.05, .06, .22), seg=22, cap0=True, cap1=True)
	p.col((w, d, .06), (0, 0, h - .03)); p.col((w, d - .1, .20), (0, 0, .24)); p.col((.44, d - .08, .42), (.50, 0, h - .25), "metal"); p.col((w, .03, .78), (0, -d / 2 + .012, h + .40))
@prop("step_ladder", desc="aluminium A-frame step ladder, 1.7 m, open", surface="metal", tags="any", gi="dynamic")
def sla(p):
	h = 1.70; fy = .30; ry = -.62; top = .02
	def at(t, y0): return y0 + (top - y0) * t
	for s in (-1, 1):
		x0, x1 = .24, .17; p.tube([(s * x0, fy, .02), (s * x1, top, h)], 0, "alu", prof=rrect(.022, .055, .003, 1), up=(1, 0, 0)); p.tube([(s * (x0 + .02), ry, .02), (s * (x1 + .01), top - .05, h - .04)], 0, "alu", prof=rrect(.020, .040, .003, 1), up=(1, 0, 0)); [p.box((.04, .07, .035), (s * (x0 + d_), y, .018), "rubber", .006) for y, d_ in ((fy, 0), (ry, .02))]; p.tube([(s * .215, at(.42, fy), .75), (s * .225, at(.42, ry) + .02, .72)], .005, "steel_dull", seg=6)
	for i in range(1, 6): t = i / 6.3; p.box((2 * (.24 - .07 * t) - .02, .085, .025), (0, at(t, fy), h * t), "alu", .003, sub=9); [p.box((2 * (.24 - .07 * t) - .03, .004, .003), (0, at(t, fy) + q * .022, h * t + .014), "rubber", 0, 1) for q in (-1, 0, 1)]
	[p.tube([(-.23 + .02 * i, at((.2 + .28 * i), ry), h * (.2 + .28 * i)), (.23 - .02 * i, at((.2 + .28 * i), ry), h * (.2 + .28 * i))], .009, "alu", seg=6) for i in range(3)]; p.box((.40, .22, .03), (0, -.01, h + .012), "plastic_red", .008); p.col((.46, .20, 1.5), (0, .10, .8), rot=(10, 0, 0)); p.col((.46, .12, 1.6), (0, -.30, .8), rot=(-19, 0, 0))
def crate(p, w=.80, d=.60, h=.55, stencil=True):
	n = 4; bh = h / n
	for s in (-1, 1):
		for i in range(n): p.box((w, .018, bh - .006), (0, s * (d / 2 - .009), bh * (i + .5)), "wood", .002, 1, sub=.4, rot=(0, p.rng.uniform(-.4, .4), 0)); p.box((.018, d - .04, bh - .006), (s * (w / 2 - .009), 0, bh * (i + .5)), "wood", .002, 1, sub=.4)
		for x in (-1, 1): p.box((.07, .018, h), (x * (w / 2 - .05), s * (d / 2 + .009), h / 2), "wood", .002, 1, uvrot=True, sub=.4)
		[p.cyl(.004, .003, (x * (w / 2 - .05) + q * .018, s * (d / 2 + .0185), bh * (i + .5)), "steel_dull", "Y", 6, 0) for x in (-1, 1) for q in (-1, 1) for i in range(n)]
	for i in range(5): p.box((w + .02, (d + .036) / 5 - .005, .018), (0, -d / 2 - .018 + (d + .036) / 5 * (i + .5), h + .009), "wood", .002, 1, sub=.4)
	stencil and p.label("box_print", .26, .20, (.02, d / 2 + .0008, h * .5), mat="print"); p.col((w + .02, d + .036, h + .018), (0, 0, (h + .018) / 2))
@prop("wood_crate", desc="nailed softwood crate 0.8 x 0.6 x 0.57 m", surface="wood", tags="any")
def cr(p): crate(p, stencil=False)
@prop("wood_crate_small", desc="softwood crate 0.5 x 0.4 x 0.35 m", surface="wood", tags="any")
def cr2(p): crate(p, .50, .40, .33, False)
