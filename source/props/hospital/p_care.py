"""Oxygen, washing, walking aids and small bedside things."""
from p_common import *; from p_medical import instruments, tray_top
def cylinder(p, r, h, at=(0, 0, 0), rot=(0, 0, 0), body="enamel_green", shoulder="enamel_white", cap=False, gauge=True):
	with p.push(at, rot):
		p.lathe([(r * .72, 0), (r * .94, .008), (r, .03), (r, h * .80)], body, seg=26, cap0=True); p.lathe([(r, h * .80), (r * .97, h * .85), (r * .80, h * .91), (r * .50, h * .945), (r * .30, h * .955)], shoulder, seg=26, cap1=True); p.label("cylinder", r * 1.7, r * 2.2, (0, r + .0006, h * .52), bend=r + .0006, seg=10); p.lathe([(r + .0004, h * .06), (r + .0014, h * .062), (r + .0014, h * .075), (r + .0004, h * .077)], "steel_dull", seg=26)
		if cap: p.lathe([(r * .36, h * .95), (r * .38, h * .955), (r * .38, h * 1.05), (r * .26, h * 1.075), (.001, h * 1.08)], "iron", seg=18); return
		z = h * .955; p.cyl(.016, .05, (0, 0, z + .02), "brass", seg=12); p.box((.034, .034, .036), (0, 0, z + .058), "brass", .004); p.cyl(.008, .03, (0, 0, z + .088), "brass", seg=8); p.cyl(.026, .012, (0, 0, z + .105), "plastic_dark", seg=14, bevel=.004)
		if gauge:
			p.cyl(.012, .07, (.045, 0, z + .058), "brass", "X", 10); p.box((.030, .034, .034), (.085, 0, z + .058), "chrome", .004)
			for dx, rr, n in ((.085, .027, "gauge_o2"), (.125, .022, "gauge_vac")): p.cyl(.006, .03, (dx, 0, z + .085), "brass", seg=8); p.lathe([(rr, 0), (rr + .002, .003), (rr + .002, .018), (rr - .001, .020)], "chrome", (dx, -.008, z + .098 + rr), (-90, 0, 0), 20, cap0=True); p.dial(n, rr - .001, (dx, .0125, z + .098 + rr))
			p.box((.05, .014, .014), (.12, 0, z + .058), "brass", .003, 1); cable(p, [(.145, 0, z + .058), (.17, .02, z - .02), (.10, r + .02, z - .16), (-.04, r + .03, z - .30), (-.09, r * .9, z - .22), (.0, r + .02, z - .12), (.09, r + .015, z - .26)], .0035, "pvc_clear")
@prop("oxygen_cylinder", desc="large oxygen cylinder 1.35 m with regulator, free-standing", surface="metal", gi="dynamic")
def o1(p): cylinder(p, .105, 1.22); p.col((.21, .21, 1.35), (0, 0, .67))
@prop("oxygen_cylinder_trolley", desc="oxygen cylinder strapped to a two-wheel trolley", surface="metal", gi="dynamic")
def o2(p):
	with p.push((0, 0, .03), (5, 0, 0)):
		cylinder(p, .105, 1.22, (0, .02, .02)); p.box((.27, .25, .006), (0, .02, .012), "enamel_dark", .002, 1); [p.tube([(s * .12, -.115, .0), (s * .12, -.115, 1.12), (s * .12, -.20, 1.24)], .012, "enamel_dark", .06, 8) for s in (-1, 1)]; [p.tube([(-.12, -.115, z), (.12, -.115, z)], .009, "enamel_dark", seg=8) for z in (.35, .75, 1.08)]; [p.cyl(.014, .10, (s * .12, -.235, 1.265), "rubber", rot=(40, 0, 0), seg=10, bevel=.004) for s in (-1, 1)]
		for z in (.40, .95): p.tube([(x, .02 + y, z) for x, y in circle(.1085, 22)], 0, "webbing", prof=[(-.0015, -.014), (.0015, -.014), (.0015, .014), (-.0015, .014)], closed=True, end=9, up=(0, 0, 1))
	for s in (-1, 1): p.lathe([(.04, -.016), (.082, -.016), (.088, -.010), (.088, .010), (.082, .016), (.04, .016)], "rubber", (s * .165, -.14, .088), (0, 90, 0), 22); p.cyl(.05, .024, (s * .165, -.14, .088), "enamel_dark", "X", 16, .004)
	p.cyl(.009, .38, (0, -.14, .088), "steel_dull", "X", 8); p.col((.30, .32, 1.35), (0, -.03, .68))
@prop("oxygen_cylinders_rack", desc="wall rack with four cylinders behind a chain, two full, one capped", surface="metal")
def o3(p):
	for i in range(4): cylinder(p, .105, 1.22, (-.405 + i * .27, .14, .0), (0, 0, (8, -14, 20, -4)[i]), cap=i != 1, body="enamel_green" if i != 3 else "enamel_dark")
	for z in (.45, .95): p.box((1.16, .04, .05), (0, .0, z), "galv", .003); [p.box((.03, .16, .04), (x, .08, z), "galv", .003, 1) for x in (-.54, -.27, 0, .27, .54)]
	for k in range(46):
		x = -.54 + k * .0235; p.tube([(.010 * math.cos(a), .005 * math.sin(a), 0) for a in [2 * math.pi * i / 8 for i in range(8)]], .0018, "steel_dull", closed=True, seg=4, end=9, at=(x, .262, .95 - .05 * math.sin(math.pi * ((k * .0235) % .54) / .54)), rot=(90 * (k % 2), 0, 0), wear=0)
	p.col((1.16, .28, 1.30), (0, .12, .65))
@prop("oxygen_cylinder_small", desc="portable 2 litre oxygen cylinder lying on its side", mount="floor", gi="dynamic", surface="metal", mass=4)
def o4(p):
	with p.push((-.24, 0, .055), (0, 90, 90 - 70)): cylinder(p, .055, .46, gauge=False)
W_ = dict(surface="tile", tags="ward17 any")
@prop("wash_basin", desc="wall-hung wash basin with elbow taps, trap, splash tiles and a fogged mirror; origin on the wall at floor level", mount="wall", **W_)
def wb(p):
	w, d, z = .56, .43, .85; o = lambda s, k=0: [(x * s, (y * s if y > 0 else y * (s * .5 + .5)) + d / 2 + k, 0) for x, y in rrect(w, d, .12, 6)]
	st = [(-.20, .30), (-.18, .46), (-.12, .74), (-.05, .93), (-.012, 1.0), (.0, 1.0), (.006, .985)]; inn = [(.006, .90), (.0, .86), (-.03, .82), (-.09, .72), (-.125, .50), (-.135, .16)]
	p.loft([[(x, y, z + zz) for x, y, _ in o(s, -.02 * (1 - s))] for zz, s in st] + [[(x, y + .02, z + zz) for x, y, _ in o(s, .03 * (1 - s) * 1.6)] for zz, s in inn], "porcelain", wear=.6); p.cyl(.02, .004, (0, d / 2 + .06, z - .132), "chrome", seg=16)
	for s in (-1, 1): p.cyl(.013, .05, (s * .10, .055, z + .02), "chrome", seg=12); p.tube([(s * .10, .055, z + .05), (s * .10, .16, z + .058)], .007, "chrome", seg=8)
	p.tube([(0, .05, z), (0, .05, z + .11), (0, .19, z + .12), (0, .195, z + .085)], .011, "chrome", .05, 10); p.tube([(0, .24, z - .18), (0, .24, z - .30), (0, .16, z - .36), (0, .10, z - .30), (0, .0, z - .30)], .019, "plastic_white", .05, 10); [p.tube([(s * .10, .05, z - .02), (s * .10, .05, z - .22), (s * .10, .0, z - .28)], .006, "chrome", .03, 6) for s in (-1, 1)]
	p.box((.50, .006, .62), (0, .006, 1.52), "steel", .002, 1, sub=.25); p.box((.485, .001, .605), (0, .0095, 1.52), "mirror_old", 0, 1, wear=0); [p.box((.02, .012, .012), (s * .15, .010, 1.52 + q * .31), "chrome", .002, 1) for s in (-1, 1) for q in (-1, 1)]
	p.box((.50, .11, .012), (0, .055, 1.17), "steel", .003); p.cyl(.03, .10, (-.16, .06, 1.226), "plastic_blue", seg=16, bevel=.003); p.box((.09, .055, .025), (.14, .06, 1.19), "plastic_white", .010, 3); p.col((w, d, .22), (0, d / 2, z - .10))
@prop("toilet_ward", desc="floor-standing toilet with plastic seat, cistern and grab rail", mount="floor", keep_origin=False, **W_)
def tl(p):
	bo = lambda s, sy, z, yo=0: [(x * s, y * sy + yo, z) for x, y in [(.18 * math.cos(a), (.25 if math.sin(a) > 0 else .20) * math.sin(a)) for a in [2 * math.pi * i / 28 for i in range(28)]]]
	p.loft([bo(.62, .80, 0, -.06), bo(.60, .78, .02, -.06), bo(.55, .70, .12, -.05), bo(.66, .80, .24, -.02), bo(.92, .96, .34, 0), bo(1.0, 1.0, .385, 0), bo(1.0, 1.0, .398, 0), bo(.97, .98, .402, 0), bo(.78, .82, .400, 0), bo(.74, .78, .37, 0), bo(.60, .66, .28, .0), bo(.34, .40, .20, -.02), bo(.1, .1, .17, -.03)], "porcelain", wear=.5); p.loft([bo(1.03, 1.02, .404), bo(1.05, 1.03, .412), bo(1.03, 1.02, .422), bo(.80, .84, .422), bo(.74, .80, .412), bo(.76, .81, .404)], "plastic_white", cap0=False, cap1=False)
	with p.push((0, -.20, .43), (84, 0, 0)): p.loft([[(x, y + .20, z) for x, y, _ in bo(s, s, 0)] for z, s in ((0, .98), (.004, 1.03), (.016, 1.03), (.020, 1.0))], "plastic_white")
	p.box((.36, .16, .34), (0, -.30, .58), "porcelain", .020, 3, sub=.3); p.box((.38, .175, .03), (0, -.30, .765), "porcelain", .010, 3); p.cyl(.02, .010, (0, -.30, .784), "chrome", seg=16); p.box((.20, .14, .40), (0, -.27, .20), "porcelain", .03, 3); p.tube([(.16, -.36, .60), (.24, -.37, .60), (.24, -.37, .20)], .006, "chrome", .02, 6)
	p.tube([(-.36, -.38, .72), (-.36, .25, .72)], .016, "chrome", seg=12); p.tube([(-.36, .25, .72), (-.36, .25, .0)], .016, "chrome", seg=12); p.cyl(.035, .006, (-.36, .25, .003), "chrome", seg=16); p.box((.13, .12, .12), (.33, -.32, .70), "plastic_white", .02, 3); p.cyl(.05, .10, (.33, -.27, .62), "paper", "X", 18, .003)
	p.col((.38, .48, .42), (0, 0, .21)); p.col((.38, .18, .40), (0, -.30, .58))
@prop("walking_frame", desc="aluminium walking frame", gi="dynamic", surface="metal", tags="ward17", mass=2.5)
def wf(p):
	for s in (-1, 1): p.tube([(s * .29, .22, .02), (s * .26, .16, .84), (s * .26, -.16, .84), (s * .29, -.24, .02)], .0125, "alu", .09, 10); p.tube([(s * .275, .19, .42), (s * .275, -.20, .42)], .010, "alu", seg=8); p.box((.034, .12, .034), (s * .26, -.02, .842), "plastic_grey", .012, 3); [p.cyl(.018, .035, (s * .29, y, .018), "rubber_grey", seg=12, bevel=.004) for y in (.225, -.243)]
	for z, y in ((.60, .185), (.38, .20)): p.tube([(-.27, y, z), (.27, y, z)], .010, "alu", seg=8)
	p.box((.16, .025, .05), (0, .188, .60), "plastic_blue", .006, 2); p.col((.60, .48, .86), (0, 0, .43))
T_ = dict(mount="table", gi="dynamic", surface="metal", tags="ward17")
@prop("kidney_dish_set", desc="kidney dish with syringe, ampoules, gauze and forceps", mass=.6, **T_)
def kd(p):
	prof = [(math.cos(t) * (.125 if math.sin(t) > 0 else .10), math.sin(t) * .062 + .035 * math.cos(t) ** 2) for t in [2 * math.pi * i / 26 for i in range(26)]]; p.loft([[(x * s, y * s, z) for x, y in prof] for z, s in ((0, .80), (.003, .85), (.034, 1.0), (.036, 1.03), (.035, .99), (.006, .82))], "steel")
	with p.push((-.01, .025, .018), (0, 84, 20)): p.cyl(.0075, .075, (0, 0, 0), "pvc_clear", seg=12, wear=0); p.cyl(.0068, .03, (0, 0, .02), "fluid", seg=10, wear=0); p.cyl(.0045, .06, (0, 0, -.055), "plastic_white", seg=8); p.cyl(.010, .002, (0, 0, -.086), "plastic_white", seg=12); p.cyl(.003, .008, (0, 0, .042), "plastic_white", seg=8); p.cyl(.0006, .035, (0, 0, .062), "steel", seg=5, bevel=0)
	for i in range(3): p.lathe([(.005, 0), (.0055, .002), (.0055, .026), (.0022, .031), (.0032, .036), (.0026, .046), (.001, .048)], "glass_amber" if i < 2 else "pvc_clear", (.165 + .015 * i, .02 - .02 * (i % 2), 0 if i != 1 else .0055), (0, 0 if i != 1 else 90, 40 * i), 10, cap0=True, wear=0)
	[p.box((.075, .075, .0025), (-.18 + .004 * i, .01 + .003 * i, .002 + .0028 * i), "sheet", .001, 1, sub=.02, rot=(0, 0, 9 * i)) for i in range(4)]; instruments(p, (.0, -.075, .0), 86, 3)
@prop("glove_box", desc="carton of examination gloves, one glove pulled out", mass=.3, **{**T_, "surface": "paper"})
def gb(p):
	p.box((.24, .125, .07), (0, 0, .035), "cardboard_white", .002, 1); p.label("glove_box", .185, .066, (0, .0632, .035)); p.box((.12, .05, .001), (0, 0, .0702), "plastic_dark", 0, 1); from mathutils import noise as mn
	p.grid(10, 9, lambda u, v: ((u - .5) * .10 * (1 - .35 * v), .018 * math.sin(u * 9 + v * 5) + .02 * v, .070 + .055 * math.sin(v * 2.2) + .012 * mn.noise(Vector((u * 5, v * 5, 1)))), "glove", (.1, .1), wear=0)
@prop("meal_tray", desc="plastic tray with a covered dish, cup and cutlery", mass=1.0, **{**T_, "surface": "plastic"})
def mt(p):
	p.rloft(.42, .30, .03, [(0, .012), (.003, .006), (.016, 0), (.018, .001), (.016, .006), (.006, .012)], "plastic_teal", n=5); p.lathe([(.085, .006), (.115, .012), (.122, .020), (.119, .021)], "porcelain", (-.07, 0, 0), seg=28, cap0=True); p.lathe([(.108, .019), (.112, .021), (.108, .035), (.085, .058), (.04, .070), (.014, .072), (.013, .084), (.010, .088)], "steel", (-.07, 0, 0), seg=28, cap1=True); p.lathe([(.028, .006), (.034, .009), (.038, .075), (.036, .077), (.034, .072), (.030, .014)], "plastic_white", (.13, .06, 0), seg=18, cap0=True, cap1=True)
	for i, L in enumerate((.17, .16)): p.box((.010, L, .002), (.10 + i * .026, -.05, .008), "steel", .001, 1); p.lathe([(.001, 0), (.016, .001), (.014, .003), (.001, .0025)], "steel", (.10 + i * .026, -.05 + L / 2 + .008, .007), seg=12, sx=.8)
	p.box((.07, .05, .018), (.15, -.06, .015), "sheet", .005, 2)
@prop("tv_wall_old", desc="old CRT television on a wall arm, dark", mount="wall", gi="dynamic", surface="plastic")
def tv(p):
	p.box((.14, .02, .22), (0, .01, 0), "enamel_dark", .004); p.tube([(0, .02, 0), (0, .24, 0), (0, .24, -.13)], .02, "enamel_dark", .05, 10, prof=rrect(.04, .04, .005, 1)); p.box((.46, .36, .012), (0, .30, -.14), "enamel_dark", .003); [p.box((.012, .30, .06), (s * .225, .30, -.12), "enamel_dark", .003, 1) for s in (-1, 1)]
	with p.push((0, .32, -.134), (0, 0, 14)):
		p.loft([[(x, y, z + .205 - tz) for x, z in rrect(.47 - 2 * i, .38 - 1.7 * i, .02, 4)][::-1] for y, i, tz in ((-.22, .11, 0), (-.21, .10, 0), (-.05, .03, 0), (.02, .004, 0), (.16, 0, 0), (.20, 0, 0), (.206, .006, 0))], "plastic_dark", wear=.5); p.grid(8, 6, lambda u, v: ((.5 - u) * .38, .207 + .012 * (1 - (2 * u - 1) ** 2) * (1 - (2 * v - 1) ** 2), .225 + (v - .5) * .285), "screen_off", (.38, .28), wear=0); p.box((.40, .004, .022), (0, .207, .045), "plastic_grey", .001, 1); [p.cyl(.006, .006, (-.12 + i * .03, .210, .045), "plastic_dark", "Y", 8) for i in range(5)]
	cable(p, [(.10, .12, .02), (.16, .06, -.10), (.08, .02, -.24), (.06, .008, -.40)], .004); p.col((.48, .46, .40), (0, .32, .07))
