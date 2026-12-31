"""Ceiling, lighting, bed-head services, lifts and doors hardware."""
from p_common import *; from softkit import *
def louvre(p, w, l, z, on, cells=(4, 12)):
	"""Recessed troffer seen from below: tubes, reflector and parabolic louvre; the ceiling plane is z=0."""
	p.rloft(l, w, .01, [(.10, .10), (.085, .012), (.002, .006), (-.002, .0), (-.004, .002), (-.004, .016), (.0, .018)][::-1], "enamel_white", cap0=False, cap1=True, n=1) if 0 else None
	for s in (-1, 1): p.box((l, .022, .006), (0, s * (w / 2 - .011), -.003), "enamel_white", .001, 1, sub=.6); p.box((l - .03, .003, .085), (0, s * (w / 2 - .02), .042), "enamel_white", 0, 1, rot=(s * 8, 0, 0)); p.box((.022, w - .044, .006), (s * (l / 2 - .011), 0, -.003), "enamel_white", .001, 1); p.box((.003, w - .03, .085), (s * (l / 2 - .02), 0, .042), "enamel_white", 0, 1)
	p.box((l - .03, w - .03, .004), (0, 0, .086), "enamel_white", 0, 1, sub=.4)
def tubes(p, l, ys, z, mats, r=.013):
	for y, m in zip(ys, mats):
		if m: p.cyl(r, l - .10, (0, y, z), m, "X", 12, .003, sub=9, wear=0); [p.cyl(r + .0006, .018, (s * (l / 2 - .058), y, z), "alu", "X", 12, .002) for s in (-1, 1)]
		[p.box((.020, .030, .040), (s * (l / 2 - .038), y, z + .010), "plastic_white", .002, 1) for s in (-1, 1)]
def troffer(p, on, w=.60, l=1.20, louv=True, broken=False):
	louvre(p, w, l, 0, on); m = {"on": "lit_tube", "weak": "lit_tube_weak", "off": "tube_off"}[on]; ys = (-.19, 0, .19) if w > .5 else (-.075, .075); mats = [m] * len(ys)
	if on == "weak": mats = ["tube_off", "lit_tube_weak", "tube_off"][:len(ys)]
	if broken: mats[0] = None
	tubes(p, l, ys, .048, mats)
	if louv:
		for i in range(1, 12): p.box((.0012, w - .05, .032), (-l / 2 + l * i / 12, 0, .012), "alu", 0, 1, wear=0)
		for y in ([(a + b) / 2 for a, b in zip(ys, ys[1:])] + [-w / 2 + .03, w / 2 - .03]): p.box((l - .05, .0016, .036), (0, y, .012), "alu", 0, 1, sub=.4, wear=0)
LUM = {"on": dict(light_state="on"), "weak": dict(light_state="flicker"), "off": dict(light_state="off")}
def lamp_meta(p, on, size, z=-.06, lm=None, k=4600):
	p.marker("Light", (0, 0, z)); p.meta["Light"] = dict(kind="area", size=list(size), kelvin=k, lumens=lm or {"on": 3200, "weak": 700, "off": 0}[on], range=7.0); p.meta["light_state"] = LUM[on]["light_state"]
K = dict(mount="ceiling", gi="dynamic", surface="metal", tags="ward17 level38")
for _s, _d in (("on", "lit"), ("weak", "one failing tube, for flicker"), ("off", "dead")):
	def _f(p, s=_s): troffer(p, s); lamp_meta(p, s, (.56, 1.14) if 0 else (1.14, .56)); 
	prop("troffer_120_" + {"on": "lit", "weak": "flicker", "off": "dead"}[_s], desc="recessed 1.2 x 0.6 m fluorescent troffer with louvre, %s; ceiling plane at the origin, needs an opening" % _d, **K)(_f)
@prop("troffer_120_hanging", desc="troffer torn from the ceiling, hanging by one side and its cable, louvre gone", **K)
def th(p):
	with p.push((0, .29, -.02), (-58, 5, 0)):
		with p.push((0, -.30, 0)): troffer(p, "off", louv=False, broken=True)
	cable(p, [(.30, .05, .10), (.34, -.02, -.02), (.28, .0, -.16), (.20, .10, -.12)], .005); cable(p, [(-.40, .24, .12), (-.46, .10, -.10), (-.38, .02, -.30), (-.42, .03, -.62)], .0035, "cable_grey"); [p.tube([(x, .27, .16), (x + .01, .28, -.02)], .002, "steel_dull", seg=5) for x in (-.5, .5)]; p.meta["light_state"] = "off"
def batten(p, on, guard=False):
	"""Surface batten, two tubes, 1.25 m."""
	p.prism([(-.05, 0), (.05, 0), (.05, -.02), (.022, -.052), (-.022, -.052), (-.05, -.02)], 1.24, (0, 0, 0), (0, 0, 90), "enamel_white", .002, 1); m = {"on": ("lit_tube", "lit_tube"), "weak": ("lit_tube_weak", "tube_off"), "off": ("tube_off", "tube_off")}[on]
	for y, mm in zip((-.055, .055), m): p.cyl(.013, 1.19, (0, y, -.062), mm, "X", 12, .003, sub=9, wear=0); [p.box((.022, .034, .055), (s * .609, y, -.050), "plastic_white", .003, 1) for s in (-1, 1)]; [p.cyl(.0136, .02, (s * .585, y, -.062), "alu", "X", 12, .002) for s in (-1, 1)]
for _s in ("on", "weak", "off"):
	def _g(p, s=_s): batten(p, s); lamp_meta(p, s, (1.2, .16), -.10, {"on": 2600, "weak": 500, "off": 0}[s])
	prop("batten_125_" + {"on": "lit", "weak": "flicker", "off": "dead"}[_s], desc="surface-mounted twin fluorescent batten 1.25 m, %s" % {"on": "lit", "weak": "one failing tube", "off": "dead"}[_s], **K)(_g)
@prop("batten_125_fallen", desc="batten hanging from its cable at one end, tube missing", **K)
def bf(p):
	with p.push((-.60, 0, -.04), (0, 38, 4)):
		with p.push((.62, 0, 0)): batten(p, "off")
	cable(p, [(-.62, 0, .0), (-.60, .02, -.05), (-.50, .01, -.07)], .004, "cable_grey"); cable(p, [(.45, 0, 0), (.47, .02, -.22), (.42, .0, -.50), (.36, -.02, -.78)], .004, "cable_grey"); p.meta["light_state"] = "off"
def round_lamp(p, on): p.lathe([(.165, 0), (.17, -.004), (.17, -.03), (.160, -.036)][::-1], "enamel_clean", seg=36, cap1=False); p.lathe([(.158, -.034), (.150, -.060), (.11, -.088), (.05, -.102), (.002, -.104)][::-1], "lit_diffuser" if on else "tube_off", seg=36, wear=0); lamp_meta(p, "on" if on else "off", (.28, .28), -.13, 1100 if on else 0)
prop("ceiling_lamp_round_lit", desc="round opal ceiling lamp, lit", **K)(lambda p: round_lamp(p, True)); prop("ceiling_lamp_round_dead", desc="round opal ceiling lamp, dead", **K)(lambda p: round_lamp(p, False))
@prop("emergency_light", desc="twin-head battery emergency light, on; origin on the wall", mount="wall", gi="dynamic", surface="plastic", tags="any")
def el(p): emerg(p, True)
@prop("emergency_light_dead", desc="twin-head battery emergency light, flat battery, one head drooping", mount="wall", gi="dynamic", surface="plastic", tags="any")
def el2(p): emerg(p, False)
def emerg(p, on):
	p.box((.30, .075, .13), (0, .0375, 0), "plastic_cream", .010, 3); p.box((.10, .003, .03), (-.06, .0755, -.02), "plastic_grey", .001, 1); p.cyl(.004, .004, (.04, .077, -.02), "led_green" if on else "led_red", "Y", 8, .001)
	for s, a in ((-1, 24), (1, 24 if on else 70)):
		p.cyl(.010, .03, (s * .085, .04, .075), "plastic_grey", seg=10)
		with p.push((s * .085, .045, .115), (-a, 0, -s * 24)): p.lathe([(.018, -.045), (.034, -.03), (.047, .012), (.048, .020), (.044, .022)], "plastic_cream", rot=(-90, 0, 0), seg=22, cap0=True); p.cyl(.044, .004, (0, .019, 0), "lit_diffuser" if on else "lens", "Y", 22, 0)
	if on: p.marker("Light", (0, .16, .10), (-20, 0, 0)); p.meta["Light"] = dict(kind="spot", kelvin=5200, lumens=260, range=7.0, angle=50)
	p.meta["light_state"] = "on" if on else "off"
@prop("bedhead_panel", desc="bed-head service panel 1.6 m: gas outlets, sockets, nurse call, reading lamp, monitor rail", mount="wall", surface="metal")
def bp(p):
	w = 1.6; p.box((w, .075, .26), (0, .0375, 0), "enamel_cream", .012, 3, sub=.35); p.box((w - .01, .012, .06), (0, .078, .075), "plastic_teal", .003, sub=.5)
	for i, n in enumerate(("gas_o2", "gas_air", "gas_vac")):
		x = .58 - i * .13; p.box((.10, .010, .11), (x, .079, -.035), "plastic_white", .004); p.cyl(.026, .024, (x, .092, -.050), "chrome", "Y", 20, .004); p.cyl(.013, .026, (x, .094, -.050), "plastic_dark", "Y", 14); p.label(n, .066, .036, (x, .0845, -.004))
	for i in range(4): socket(p, (.12 - i * .10, .0755, -.04), "red" if i == 3 else None)
	p.box((.09, .008, .11), (-.45, .079, -.035), "plastic_white", .004); p.cyl(.014, .010, (-.45, .085, -.01), "plastic_red", "Y", 16, .003); p.cyl(.008, .008, (-.45, .084, -.055), "plastic_dark", "Y", 10); cable(p, [(-.45, .09, -.058), (-.46, .13, -.20), (-.40, .12, -.42), (-.42, .10, -.55)], .003, "cable_grey"); p.box((.026, .022, .08), (-.42, .10, -.58), "plastic_white", .006, 2); p.cyl(.008, .006, (-.42, .112, -.565), "plastic_red", "Y", 10)
	p.box((w - .1, .012, .026), (0, .062, .185), "chrome", .003, sub=.6); [p.box((.03, .06, .02), (x, .03, .185), "steel_dull", .003, 1) for x in (-.6, 0, .6)]; p.box((.10, .04, .04), (-.66, .08, .09), "plastic_grey", .005); p.tube([(-.66, .10, .11), (-.68, .14, .34), (-.60, .26, .42)], .008, "chrome", .04, 8)
	with p.push((-.60, .28, .42), (52, 0, -20)): p.lathe([(.018, .05), (.030, .035), (.058, -.02), (.062, -.03), (.057, -.030)][::-1], "enamel_cream", seg=20, cap1=True); p.cyl(.022, .02, (0, 0, -.004), "tube_off", seg=12)
	bottle_vac(p, (.32, .10, -.13)); p.col((w, .10, .30), (0, .05, .0))
def bottle_vac(p, at):
	with p.push(at): p.lathe([(.040, -.17), (.044, -.165), (.044, -.03), (.036, -.022)], "pvc_clear", seg=18, cap0=True, cap1=True, wear=0); p.lathe([(.046, -.034), (.046, -.008), (.02, .0)], "plastic_dark", seg=18, cap0=True, cap1=True); p.dial("gauge_vac", .0235, (0, .0365, .034)); p.lathe([(.024, 0), (.026, .004), (.026, .030)], "chrome", (0, .006, .034), (-90, 0, 0), 18, cap0=True); p.cyl(.007, .05, (0, 0, .01), "brass", seg=8); cable(p, [(.03, .02, -.012), (.07, .06, -.10), (.05, .05, -.32), (.10, .03, -.42)], .004, "pvc_clear")
def socket(p, at, red=None, style="ward", rot=(0, 0, 0)):
	with p.push(at, rot):
		m = "plastic_red" if red else "plastic_cream"; p.box((.082, .009, .082), (0, .0045, 0), m, .003, 2); p.lathe([(.024, .010), (.022, .0085), (.021, -.000 + .001), (.001, .001)][::-1], m, rot=(-90, 0, 0), seg=20, wear=0) if 0 else p.cyl(.0245, .003, (0, .0094, 0), "plastic_grey", "Y", 22, .001); [p.box((.0035, .002, .010), (s * .0075, .0113, .004), "plastic_dark", 0, 1) for s in (-1, 1)]; p.cyl(.003, .002, (0, .0112, -.010), "plastic_dark", "Y", 8, 0)
@prop("gas_outlets_wall", desc="wall plate with O2, air and vacuum outlets and a flow meter", mount="wall", gi="dynamic", surface="metal")
def go(p):
	p.box((.44, .022, .16), (0, .011, 0), "enamel_cream", .005)
	for i, n in enumerate(("gas_o2", "gas_air", "gas_vac")): x = .14 - i * .14; p.box((.11, .010, .12), (x, .026, 0), "plastic_white", .004); p.cyl(.027, .026, (x, .040, -.016), "chrome", "Y", 20, .004); p.cyl(.013, .028, (x, .042, -.016), "plastic_dark", "Y", 14); p.label(n, .072, .040, (x, .0315, .034))
	p.box((.03, .05, .03), (.14, .075, -.016), "brass", .004); p.lathe([(.013, 0), (.013, .13), (.010, .135)], "pvc_clear", (.14, .095, .0), seg=14, wear=0); p.cyl(.014, .03, (.14, .095, -.012), "chrome", seg=14); p.cyl(.013, .02, (.14, .118, -.012), "enamel_green", "Y", 12, .004); p.lathe([(.032, -.10), (.034, -.096), (.034, -.03), (.02, -.022)], "pvc_clear", (.14, .095, -.004), seg=16, cap0=True, wear=0)
# --- ceiling
TT = dict(mount="ceiling", gi="static", surface="plaster", tags="ward17")
def tgrid(p, nx, ny, s=.60, skip=()):
	for i in range(nx + 1): p.box((.024, ny * s, .004), (-nx * s / 2 + i * s, 0, -.002), "enamel_white", 0, 1, sub=.6, wear=0); p.box((.003, ny * s, .035), (-nx * s / 2 + i * s, 0, .018), "enamel_white", 0, 1, sub=9, wear=0)
	for j in range(ny + 1): p.box((nx * s, .024, .0038), (0, -ny * s / 2 + j * s, -.0019), "enamel_white", 0, 1, sub=.6, wear=0); p.box((nx * s, .003, .035), (0, -ny * s / 2 + j * s, .018), "enamel_white", 0, 1, sub=9, wear=0)
def tile(p, at, mat="mineral", rot=(0, 0, 0), s=.592): p.box((s, s, .015), at, mat, .002, 1, sub=.2, rot=rot)
@prop("ceiling_tile_stained", desc="0.6 m mineral tile with water stain, sagging, for the ceiling grid", **TT)
def ct1(p):
	c = cell("tile_stain")["uv"]; n = 10; vs = [((i / n - .5) * .596, (j / n - .5) * .596, .004 - .020 * (16 * (i / n) * (1 - i / n) * (j / n) * (1 - j / n))) for j in range(n + 1) for i in range(n + 1)]; uv = [(c[0] + (c[2] - c[0]) * i / n, c[1] + (c[3] - c[1]) * j / n) for j in range(n + 1) for i in range(n + 1)]
	p.raw(vs, [[j * (n + 1) + i, (j + 1) * (n + 1) + i, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i + 1] for j in range(n) for i in range(n)], "tile_stain", uv, wear=0)
@prop("ceiling_open_120", desc="1.2 x 1.2 m of ceiling grid with tiles missing, cables, duct and one tile hanging; needs an opening and 0.35 m of void", **TT)
def ct2(p):
	tgrid(p, 2, 2); tile(p, (-.30, .30, .010)); tile(p, (.36, -.20, -.10), "mineral_wet", (-62, 6, 4)); p.box((1.2, .004, .34), (0, -.60, .18), "plastic_dark", 0, 1); p.box((1.2, .004, .34), (0, .60, .18), "plastic_dark", 0, 1); p.box((.004, 1.2, .34), (.60, 0, .18), "plastic_dark", 0, 1); p.box((.004, 1.2, .34), (-.60, 0, .18), "plastic_dark", 0, 1); p.box((1.2, 1.2, .004), (0, 0, .35), "plastic_dark", 0, 1)
	p.cyl(.065, 1.18, (.0, -.30, .24), "foil", "X", 18, 0, sub=.12); p.cyl(.024, 1.18, (0, .12, .28), "enamel_red", "X", 12); p.box((1.18, .12, .004), (0, .40, .20), "galv", .001, 1); [p.tube([(x, -.02, .34), (x, -.02, .02)], .002, "steel_dull", seg=5) for x in (-.02, .58)]
	for i in range(5): x = -.15 + i * .11; r = p.rng; cable(p, [(x - .1, .40, .22), (x, .10, .16 - .02 * i), (x + .04, -.10, .02 - .05 * i), (x + .02 + r.uniform(-.1, .1), -.18, -.20 - .09 * i)], .0035 + .001 * (i % 3), ("cable", "cable_grey")[i % 2])
	coil(p, (.24, -.36, .06), .09, 3, .004, "cable", (74, 0, 20))
@prop("ceiling_open_60", desc="one missing 0.6 m tile with wires hanging down", **TT)
def ct3(p):
	tgrid(p, 1, 1); [p.box((.6 if a == 0 else .004, .004 if a == 0 else .6, .30), ((0, s * .30, .16) if a == 0 else (s * .30, 0, .16)), "plastic_dark", 0, 1) for a in (0, 1) for s in (-1, 1)]; p.box((.6, .6, .004), (0, 0, .31), "plastic_dark", 0, 1); p.cyl(.03, .59, (.08, .06, .22), "foil", "X", 12, 0, sub=.1)
	for i in range(3): cable(p, [(-.25 + i * .05, .28, .20), (-.05 + i * .06, .1, .12), (.02 + i * .05, -.02, -.10), (.0 + i * .09, .03, -.34 - .16 * i)], .004, ("cable", "cable_grey", "cable")[i])
@prop("ceiling_tile_broken_floor", desc="broken mineral tile and dust on the floor", mount="floor", gi="dynamic", surface="plaster", tags="ward17", no_body=True)
def ct4(p):
	r = p.rng; bm_pts = [(0, 0), (.30, .02), (.29, .22), (.12, .30), (.02, .27)]; p.prism([(x, z) for x, z in bm_pts], .015, (-.22, -.10, .0085), (-90, 0, 12), "mineral", .001, 1); p.prism([(0, 0), (.24, -.02), (.20, .16), (.06, .24)], .015, (.06, .02, .018), (-86, 4, 60), "mineral", .001, 1); p.prism([(0, 0), (.13, .02), (.08, .14)], .015, (.0, -.26, .0085), (-90, 0, -40), "mineral_wet", .001, 1)
	for i in range(34): a = r.uniform(0, 6.28); q = .42 * r.random() ** .6; s = r.uniform(.006, .035); p.box((s, s * r.uniform(.5, 1), .012), (q * math.cos(a), q * math.sin(a), .006), "mineral", .001, 1, rot=(r.uniform(-8, 8), 0, r.uniform(0, 180)))
# --- lifts and doors
@prop("elevator_doors", desc="closed stainless lift doors 1.1 x 2.1 m in a steel surround; origin on the floor in the wall plane", mount="floor", surface="metal", tags="ward17 level38", keep_origin=True)
def ed(p): lift(p, 0)
@prop("elevator_doors_ajar", desc="lift doors stopped 25 cm apart, dark shaft behind", mount="floor", surface="metal", tags="ward17", keep_origin=True)
def ed2(p): lift(p, .25)
def lift(p, gap):
	W, H = 1.10, 2.10
	for s in (-1, 1): p.box((.12, .10, H + .12), (s * (W / 2 + .06), .02, (H + .12) / 2), "steel", .004, sub=.5); x = s * (W / 4 + gap / 2 * .5 + .0015 + gap * .25 - gap * .25); dx = s * (W / 4 + gap / 2); p.box((W / 2 - .002 - 0, .035, H), (dx, -.045 - .0, H / 2 + .012), "steel", .003, sub=.4); p.box((.012, .004, .09), (dx - s * (W / 4 - .05), -.026, 1.0), "steel_dull", .001, 1); p.box((W / 2 - .06, .003, .22), (dx, -.0265, .16), "steel_dull", .001, 1, sub=.3)
	p.box((W + .24, .10, .12), (0, .02, H + .06), "steel", .004, sub=.5); p.box((W + .02, .14, .012), (0, -.02, .004), "alu", .001, 1, sub=.4); [p.box((W, .004, .004), (0, -.05 + i * .02, .0105), "plastic_dark", 0, 1) for i in range(4)]; p.label("lift_display" if gap == 0 else "lift_display_off", .10, .066, (0, .0706, H + .06)); gap and p.box((W, .01, H), (0, -.30, H / 2), "rubber", 0, 1); gap and [p.box((.24 - .02, .005, H), (s * W / 2 * 1.0, -.2, H / 2), "rubber", 0, 1, rot=(0, 0, 90)) for s in (-1, 1)]
	p.col((W + .24, .12, H + .12), (0, -.02, (H + .12) / 2))
@prop("elevator_call_panel", desc="lift call plate with two buttons, down lit", mount="wall", gi="dynamic", surface="metal", tags="ward17 level38")
def ec1(p): p.box((.11, .010, .24), (0, .005, 0), "steel", .002); [(p.cyl(.020, .008, (0, .012, z), "steel_dull", "Y", 20, .002), p.cyl(.014, .004, (0, .0165, z), m, "Y", 16, .001)) for z, m in ((.03, "plastic_grey"), (-.03, "led_amber"))]; p.label("lift_display", .06, .04, (0, .0104, .085))
@prop("elevator_cabin_panel", desc="car operating panel with floor buttons", mount="wall", gi="dynamic", surface="metal", tags="ward17 level38")
def ec2(p): p.box((.24, .014, .62), (0, .007, 0), "steel", .003, sub=.3); p.label("lift_panel", .20, .42, (0, .0146, -.03)); p.label("lift_display_off", .11, .07, (0, .0146, .235))
F_ = dict(mount="wall", gi="dynamic", surface="metal", tags="ward17 level38")
@prop("door_push_bar", desc="panic bar for a 0.95 m fire door leaf; origin on the leaf face, centre", **F_)
def pb_(p): [p.box((.05, .05, .15), (s * .36, .025, 0), "steel", .008, 3) for s in (-1, 1)]; p.tube([(-.36, .072, -.02), (.36, .072, -.02)], .016, "enamel_red", seg=12); [p.box((.022, .045, .05), (s * .36, .055, -.008), "steel", .005) for s in (-1, 1)]; [p.box((.018, .014, .95), (.36, .008, s * .55), "steel_dull", .002, 1, sub=.5) for s in (-1, 1)]
@prop("door_closer", desc="overhead door closer with folding arm; origin on the leaf face", **F_)
def dc(p): p.box((.24, .045, .06), (0, .0225, 0), "alu", .006, 3); p.cyl(.014, .02, (.07, .025, .04), "steel_dull", seg=12); p.box((.21, .022, .007), (-.02, .06, .053), "alu", .002, 1, rot=(0, 0, 22)); p.box((.21, .022, .007), (-.03, .13, .058), "alu", .002, 1, rot=(0, 0, -24)); p.box((.07, .03, .03), (.07, .172, .06), "alu", .003)
@prop("door_kick_plate", desc="stainless kick plate 0.85 x 0.25 m, scuffed", **F_)
def dk(p): p.box((.85, .0016, .25), (0, .0008, 0), "steel_dull", .0004, 1, sub=.2); [p.cyl(.004, .002, (sx * .41, .002, sz * .11), "steel", "Y", 8, .0005) for sx in (-1, 0, 1) for sz in (-1, 1)]
@prop("door_lever_set", desc="lever handle with long escutcheon and cylinder; origin at the spindle", **F_)
def dl(p): p.box((.045, .008, .22), (0, .004, -.03), "steel", .003); p.cyl(.011, .05, (0, .030, 0), "steel", "Y", 14); p.tube([(0, .052, 0), (.035, .058, 0), (.125, .055, 0)], .0095, "steel", .02, 12); p.cyl(.0095, .008, (0, .010, -.085), "brass", "Y", 14); p.box((.0015, .002, .008), (0, .0145, -.085), "plastic_dark", 0, 1)
@prop("door_magnet_holder", desc="magnetic hold-open unit for fire doors", **F_)
def dm(p): p.box((.10, .035, .10), (0, .0175, 0), "plastic_white", .006, 3); p.cyl(.028, .02, (0, .045, 0), "steel_dull", "Y", 20, .003)
