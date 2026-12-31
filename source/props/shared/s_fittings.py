"""Electrical, safety and heating fittings used by all three buildings. Two styles: classic (cream, rounded) and modern (flat, dark or white)."""
from p_common import *
W = dict(mount="wall", gi="dynamic", surface="plastic", tags="any"); CL = dict(mount="ceiling", gi="dynamic", surface="plastic", tags="any")
def plate(p, mat, w=.086, h=.086, modern=False):
	if modern: p.box((w, .007, h), (0, .0035, 0), mat, .0010, 2)
	else: p.box((w, .009, h), (0, .0045, 0), mat, .0035, 3); p.box((w - .018, .004, h - .018), (0, .0085, 0), mat, .0015, 2)
def rocker(p, x, mat, on, w=.030, h=.052, y=.009): p.box((w, .008, h), (x, y, 0), mat, .0015, 2, rot=(-6 if on else 6, 0, 0)); p.cyl(.0022, .001, (x, y + .0042, -.016), "led_red" if 0 else "plastic_grey", "Y", 8, 0)
def reg_switch(n, d, mat, modern, gang, tags):
	def f(p):
		plate(p, mat, modern=modern); w = (.056 if modern else .050) / gang
		for g in range(gang): rocker(p, -(gang - 1) * w / 2 + g * w, mat, g % 2 == 0, w - .0015, .060 if modern else .046, .0075 if modern else .0115)
		if not modern: [screw(p, (0, .0105, s * .036), (-90, 0, 0), .0028) for s in (-1, 1)]
	prop(n, desc=d, **{**W, "tags": tags})(f)
reg_switch("wall_switch_classic_1", "yellowed rocker switch, one gang", "plastic_cream", False, 1, "ward17 any"); reg_switch("wall_switch_classic_2", "yellowed rocker switch, two gangs", "plastic_cream", False, 2, "ward17 any")
reg_switch("wall_switch_modern_1", "flat dark switch, one gang", "enamel_dark", True, 1, "residence level38"); reg_switch("wall_switch_modern_3", "flat dark switch, three gangs", "enamel_dark", True, 3, "residence level38"); reg_switch("wall_switch_white_2", "flat white switch, two gangs", "plastic_white", True, 2, "level38 any")
def outlet(p, at, face, hole="plastic_dark"):
	x, y, z = at; [p.box((.0035, .0016, .011), (x + s * .0065, y, z + .004), hole, 0, 1, wear=0) for s in (-1, 1)]; p.cyl(.0032, .0016, (x, y, z - .010), hole, "Y", 8, 0)
def reg_socket(n, d, mat, modern, k, tags):
	def f(p):
		w = .086 * (1 if k < 2 else 1.75); plate(p, mat, w, modern=modern); y = .0072 if modern else .0107
		for i in range(k): x = (i - (k - 1) / 2) * .066; p.box((.038, .0014, .046), (x, y, 0), mat, .0006, 1); [outlet(p, (x, y + .0009, q), mat) for q in ((.0,) if modern else (.0,))]
	prop(n, desc=d, **{**W, "tags": tags})(f)
reg_socket("wall_socket_classic", "yellowed wall socket", "plastic_cream", False, 1, "ward17 any"); reg_socket("wall_socket_classic_2", "yellowed double wall socket", "plastic_cream", False, 2, "ward17 any"); reg_socket("wall_socket_modern", "flat dark wall socket", "enamel_dark", True, 1, "residence level38"); reg_socket("wall_socket_modern_2", "flat dark double wall socket", "enamel_dark", True, 2, "residence level38"); reg_socket("wall_socket_white_2", "flat white double wall socket", "plastic_white", True, 2, "level38 any")
@prop("thermostat", desc="round-dial wall thermostat", **W)
def ts(p): p.box((.085, .028, .085), (0, .014, 0), "plastic_cream", .006, 3); p.cyl(.030, .012, (0, .033, 0), "plastic_cream", "Y", 30, .003); [p.box((.0015, .001, .005), (.027 * math.sin(a), .0396, .027 * math.cos(a)), "plastic_dark", 0, 1, rot=(0, math.degrees(a), 0), wear=0) for a in [math.radians(-130 + i * 26) for i in range(11)]]
@prop("smoke_detector", desc="ceiling smoke detector", **CL)
def sd(p): smoke(p); 
def smoke(p):
	p.lathe([(.056, 0), (.057, -.004), (.057, -.012), (.050, -.016)][::-1], "plastic_white", seg=32); p.lathe([(.050, -.013), (.049, -.018), (.049, -.030), (.040, -.040), (.018, -.043), (.002, -.043)][::-1], "plastic_white", seg=32); [p.box((.008, .003, .008), (.0485 * math.cos(a), .0485 * math.sin(a), -.023), "plastic_dark", 0, 1, rot=(0, 0, math.degrees(a) + 90), wear=0) for a in [2 * math.pi * i / 16 for i in range(16)]]; p.cyl(.003, .003, (.025, .012, -.0425), "led_red", seg=8, bevel=0)
@prop("smoke_detector_hanging", desc="smoke detector dangling from its wires", **CL)
def sd2(p):
	p.lathe([(.056, 0), (.057, -.004), (.050, -.008), (.02, -.008), (.002, -.007)][::-1], "plastic_white", seg=28)
	with p.push((.02, .01, -.11), (24, 12, 0)): smoke(p)
	[cable(p, [(.008 * i, 0, -.006), (.02 + .01 * i, .02, -.05), (.02 + .004 * i, .008, -.105)], .0012, m) for i, m in enumerate(("plastic_red", "cable"))]
def deflector(p, z, up=False):
	p.cyl(.0165, .0014, (0, 0, z), "chrome", seg=20, bevel=0); [p.box((.010, .003, .0014), (.0195 * math.cos(a), .0195 * math.sin(a), z), "chrome", 0, 1, rot=(0, 0, math.degrees(a)), wear=0) for a in [2 * math.pi * i / 12 for i in range(12)]]
@prop("sprinkler", desc="pendant sprinkler head with escutcheon", **{**CL, "surface": "metal"})
def sp(p): p.lathe([(.034, 0), (.036, -.003), (.022, -.010), (.013, -.011)][::-1], "chrome", seg=24); p.cyl(.011, .022, (0, 0, -.020), "chrome", seg=6, bevel=.001); [p.tube([(s * .008, 0, -.029), (s * .014, 0, -.040), (s * .011, 0, -.054), (0, 0, -.061)], .0024, "chrome", .008, 6) for s in (-1, 1)]; p.cyl(.0026, .022, (0, 0, -.043), "plastic_red", seg=8); deflector(p, -.064)
@prop("sprinkler_pipe_200", desc="red sprinkler pipe 2 m with one head and hangers, tiles; origin on the ceiling", mount="ceiling", gi="static", surface="metal", tags="ward17 residence any")
def spp(p):
	p.tube([(-1, 0, -.16), (1, 0, -.16)], .021, "enamel_red", seg=14); [p.cyl(.005, .14, (x, 0, -.07), "steel_dull", seg=8) for x in (-.7, .7)]; [p.lathe([(.024, -.012), (.025, .012)], "galv", (x, 0, -.16), (0, 90, 0), 14) for x in (-.7, .7)]; p.lathe([(.024, -.035), (.030, -.030), (.030, .030), (.024, .035)], "enamel_red", (0, 0, -.16), (0, 90, 0), 16); p.cyl(.013, .05, (0, 0, -.20), "enamel_red", seg=12); p.cyl(.011, .016, (0, 0, -.232), "brass", seg=6)
	[p.tube([(s * .008, 0, -.240), (s * .014, 0, -.251), (s * .011, 0, -.264), (0, 0, -.270)], .0024, "brass", .008, 6) for s in (-1, 1)]; p.cyl(.017, .0014, (0, 0, -.273), "brass", seg=18, bevel=0); p.col((2, .06, .06), (0, 0, -.16))
def grille(p, w, h, mat, slats, wall=True, dark="screen_off"):
	b = .026
	for s in (-1, 1): p.box((w, .012, b), (0, .006, s * (h - b) / 2), mat, .002, 2, sub=9); p.box((b, .012, h - 2 * b), (s * (w - b) / 2, .006, 0), mat, .002, 2, sub=9)
	p.box((w - b, .002, h - b), (0, .001, 0), "rubber", 0, 1, wear=0); n = slats
	for i in range(n): p.box((w - 2 * b, .0015, (h - 2 * b) / n * 1.05), (0, .0065, -h / 2 + b + (h - 2 * b) * (i + .5) / n), mat, 0, 1, sub=9, rot=(38, 0, 0))
	[screw(p, (s * (w / 2 - b / 2), .012, 0), (-90, 0, 0), .0035) for s in (-1, 1)]
@prop("vent_grille_wall_60x30", desc="louvred air grille 0.6 x 0.3 m, painted, dusty", mount="wall", gi="dynamic", surface="metal", tags="ward17 any")
def vg(p): grille(p, .60, .30, "enamel_white", 12)
@prop("vent_grille_wall_30x15", desc="louvred air grille 0.3 x 0.15 m", mount="wall", gi="dynamic", surface="metal", tags="any")
def vg2(p): grille(p, .30, .15, "enamel_white", 6)
@prop("vent_grille_dark_60x15", desc="slim dark grille 0.6 x 0.15 m", mount="wall", gi="dynamic", surface="metal", tags="residence level38")
def vg3(p): grille(p, .60, .15, "enamel_dark", 7)
@prop("vent_diffuser_60", desc="square four-way ceiling diffuser 0.6 m", mount="ceiling", gi="dynamic", surface="metal", tags="ward17 level38")
def vd(p):
	p.rloft(.595, .595, .004, [(.02, .075), (-.003, .062), (-.006, .0), (-.002, .0)], "enamel_white", n=1, cap0=False, cap1=False); p.box((.44, .44, .002), (0, 0, .03), "rubber", 0, 1, wear=0)
	for i in range(4): s = .44 - i * .105; p.rloft(s, s, .003, [(.022, .045), (.021, .046), (-.006, .001), (-.007, .0)], "enamel_white", n=1, cap0=False, cap1=False)
	p.box((.085, .085, .003), (0, 0, -.005), "enamel_white", .001, 1)
@prop("vent_grille_floor_loose", desc="grille fallen off the wall, lying on the floor", mount="floor", gi="dynamic", surface="metal", tags="ward17 any", mass=1.2)
def vf(p):
	with p.push((0, 0, .0), (90, 0, 0)): grille(p, .60, .30, "enamel_white", 12)
def radiator(p, w, mat="enamel_cream", valve_=True, secs=None):
	h, d, z0 = .60, .10, .14; n = int(w / .046); pr = []
	for i in range(n):  # column sections of a panel radiator
		x = -w / 2 + .023 + i * w / n
		for y in (.030, .105): p.rloft(.040, .030, .013, [(z0, .010), (z0 + .012, .001), (z0 + .03, 0), (z0 + h - .03, 0), (z0 + h - .012, .001), (z0 + h, .010)], mat, at=(x, y, 0), n=2, wear=1.0)
	[p.tube([(-w / 2 - .004, y, z), (w / 2 + .004, y, z)], .015, mat, seg=10) for y in (.030, .105) for z in (z0 + .045, z0 + h - .045)]; [p.tube([(x, .030, z), (x, .105, z)], .013, mat, seg=8) for x in (-w / 2 + .01, w / 2 - .01) for z in (z0 + .045, z0 + h - .045)]
	for x in (-w * .32, w * .32): p.box((.03, .06, .02), (x, .015, z0 + .10), mat, .003, 1); p.box((.03, .06, .02), (x, .015, z0 + h - .10), mat, .003, 1)
	x = w / 2 + .05; p.tube([(w / 2, .067, z0 + .045), (x, .067, z0 + .045), (x, .067, 0)], .010, "enamel_white", .012, 10); p.lathe([(.014, 0), (.019, .004), (.019, .03), (.014, .034)], "brass", (x, .067, z0 + .03), seg=12); p.lathe([(.017, 0), (.022, .006), (.021, .05), (.014, .058)], "plastic_white", (x, .067, z0 + .064), seg=14, cap1=True); p.tube([(-w / 2, .067, z0 + .045), (-x, .067, z0 + .045), (-x, .067, 0)], .010, "enamel_white", .012, 10); p.lathe([(.012, 0), (.030, .001), (.030, .005), (.012, .008)], "enamel_white", (x, .067, 0), seg=14)
	p.col((w, .13, h), (0, .067, z0 + h / 2))
RD = dict(mount="wall", surface="metal", tags="ward17 any")
prop("radiator_100", desc="two-column steel radiator 1.0 m with valve; origin on the wall at floor level", **RD)(lambda p: radiator(p, 1.0)); prop("radiator_60", desc="two-column steel radiator 0.6 m", **RD)(lambda p: radiator(p, .6)); prop("radiator_140", desc="two-column steel radiator 1.4 m", **RD)(lambda p: radiator(p, 1.4))
def extinguisher(p, wall=True):
	r = .078; p.lathe([(.0, 0), (r - .012, 0), (r - .002, .006), (r, .018), (r, .39), (r - .008, .425), (r - .032, .452), (.022, .462), (.020, .475)][1:], "enamel_red", seg=28, cap0=True); p.lathe([(r + .001, .004), (r + .002, .020), (r + .001, .024)], "plastic_dark", seg=28); p.lathe([(.022, .470), (.024, .474), (.024, .492), (.016, .496)], "brass", seg=16, cap1=True)
	p.box((.030, .040, .032), (0, 0, .508), "steel_dull", .004); p.box((.020, .150, .005), (0, .050, .528), "steel_dull", .002, 1, rot=(5, 0, 0)); p.box((.020, .145, .005), (0, .048, .556), "enamel_dark", .002, 1, rot=(14, 0, 0)); p.tube([(-.028, .030, .532), (.022, .030, .532)], .0022, "chrome", seg=6); p.tube([(-.028 - .012 + .012 * math.cos(a), .030, .532 + .012 * math.sin(a)) for a in [2 * math.pi * i / 14 for i in range(14)]], .0016, "chrome", closed=True, seg=5, end=9); p.box((.012, .004, .02), (.024, .032, .520), "plastic_red", .002, 1)
	p.lathe([(.016, 0), (.018, .002), (.018, .012), (.016, .014)], "chrome", (.020, 0, .508), (0, 90, 0), 16, cap1=True); cable(p, [(0, -.018, .510), (-.05, -.05, .53), (-.112, -.03, .42), (-.098, .0, .20), (-.090, .012, .10)], .010, "rubber", seg=8); p.lathe([(.011, 0), (.012, .05), (.018, .085), (.019, .10), (.016, .10)][::-1], "plastic_dark", (-.089, .013, .020), seg=12); p.label("extinguisher", .150, .195, (0, r + .0006, .235), bend=r + .0006, seg=10)
@prop("fire_extinguisher", desc="6 kg powder extinguisher, standing", mount="floor", gi="dynamic", surface="metal", tags="any", mass=9.5)
def fe(p): extinguisher(p); p.col((.17, .17, .56), (0, 0, .28))
@prop("fire_extinguisher_wall", desc="powder extinguisher on a wall hook with bracket; origin on the wall at the bottle foot", mount="wall", gi="dynamic", surface="metal", tags="any")
def fe2(p):
	p.box((.10, .004, .22), (0, .002, .36), "steel_dull", .001, 1); [p.box((.014, .055, .008), (s * .028, .03, .462), "steel_dull", .002, 1) for s in (-1, 1)]
	with p.push((0, .096, 0)): extinguisher(p)
	p.tube([(x, .096 + y, .16) for x, y in circle(.080, 24)], .003, "plastic_dark", closed=True, seg=6, end=9); p.col((.17, .18, .56), (0, .095, .28))
@prop("fuse_box", desc="surface-mounted distribution board, closed steel door", mount="wall", gi="dynamic", surface="metal", tags="any")
def fb(p): p.box((.36, .10, .48), (0, .05, 0), "enamel_grey", .005, sub=.3); p.box((.34, .012, .46), (0, .104, 0), "enamel_grey", .004, sub=.3); p.cyl(.012, .010, (.14, .112, 0), "steel", "Y", 12, .002); p.box((.012, .004, .004), (.14, .118, 0), "plastic_dark", 0, 1); p.label("hv", .15, .056, (-.03, .1106, .13)); [p.cyl(.005, .03, (-.172, .106, z), "steel_dull", seg=8) for z in (-.17, .17)]; [p.cyl(.013, .05, (x, .05, .262), "galv", seg=12) for x in (-.10, -.05, .02)]; [p.lathe([(.020, 0), (.020, .010), (.014, .012)], "galv", (x, .05, .238), seg=6) for x in (-.10, -.05, .02)]
@prop("fuse_box_open", desc="distribution board, door open, breakers with one tripped, tags", mount="wall", gi="dynamic", surface="metal", tags="any")
def fb2(p):
	for s in (-1, 1): p.box((.004, .10, .48), (s * .178, .05, 0), "enamel_grey", .001, 1); p.box((.36, .10, .004), (0, .05, s * .238), "enamel_grey", .001, 1)
	p.box((.355, .004, .475), (0, .003, 0), "enamel_grey", 0, 1); p.box((.31, .004, .43), (0, .058, 0), "enamel_cream", .002, 1)
	for j, z in enumerate((.11, -.05)):
		p.box((.27, .003, .055), (0, .0605, z), "plastic_dark", 0, 1); [(p.box((.0275, .014, .046), (-.115 + i * .029, .066, z), "plastic_white", .002, 1), p.box((.010, .012, .014), (-.115 + i * .029, .077, z + (-.009 if (i, j) == (5, 0) else .009)), "plastic_red" if i == 0 and j == 0 else "plastic_dark", .002, 1)) for i in range(9)]; p.label("breaker_tags", .26, .028, (0, .0606, z - .048))
	with p.push((-.178, .10, 0), (0, 0, 108)): p.box((.34, .010, .46), (.17, 0, 0), "enamel_grey", .003, sub=.3); p.label("doc_note", .13, .18, (.17, -.0058, .06), (0, 0, 180)); p.label("hv", .15, .056, (.15, .0058, .13))
	[p.cyl(.013, .05, (x, .05, .262), "galv", seg=12) for x in (-.10, -.05, .02)]; [cable(p, [(x, .05, .235), (x + .02, .062, .20), (x * .6 + .03, .055, .16)], .004, "cable") for x in (-.10, -.05, .02)]; p.col((.36, .11, .48), (0, .055, 0))
@prop("security_camera_dome", desc="ceiling dome camera, dark bubble", **CL)
def sc(p): p.lathe([(.060, 0), (.062, -.004), (.062, -.026), (.054, -.034)][::-1], "plastic_white", seg=30); p.lathe([(.050, -.032), (.047, -.048), (.036, -.064), (.018, -.073), (.001, -.075)][::-1], "screen_off", seg=30, wear=0)
@prop("security_camera_bullet", desc="wall camera on a bracket, housing with sunshield", mount="wall", gi="dynamic", surface="metal", tags="any")
def sc2(p):
	p.lathe([(.038, 0), (.038, .008), (.020, .014)], "enamel_white", rot=(-90, 0, 0), seg=20, cap0=True, cap1=True); p.tube([(0, .01, 0), (0, .06, 0), (0, .10, .035)], .011, "enamel_white", .03, 10); p.lathe([(.016, -.016), (.020, 0), (.016, .016)], "enamel_white", (0, .10, .045), seg=14, cap0=True, cap1=True)
	with p.push((0, .16, .085), (-14, 0, 12)): p.lathe([(.024, -.10), (.030, -.095), (.031, .08), (.033, .085), (.033, .098), (.028, .100), (.027, .088)], "enamel_white", rot=(-90, 0, 0), seg=24, cap0=True); p.cyl(.027, .003, (0, .088, 0), "screen_off", "Y", 22, 0); p.cyl(.011, .004, (0, .090, 0), "lens", "Y", 18, .001); p.grid(10, 2, lambda u, v: (.038 * math.cos(math.pi * u), -.09 + v * .22, .038 * math.sin(math.pi * u)), "enamel_white", (.12, .22), flip=True, wear=0); p.grid(10, 2, lambda u, v: (.0365 * math.cos(math.pi * u), -.09 + v * .22, .0365 * math.sin(math.pi * u)), "enamel_white", (.12, .22), wear=0)
	cable(p, [(0, .06, .07), (.02, .03, .05), (.025, .0, .03)], .003, "cable_grey")
@prop("fire_alarm_button", desc="break-glass fire alarm call point", **W)
def fa(p): p.box((.10, .045, .10), (0, .0225, 0), "plastic_red", .005, 3); p.label("fire_call", .084, .047, (0, .0456, .018)); p.box((.058, .004, .034), (0, .0455, -.026), "plastic_white", .002, 1); p.cyl(.009, .003, (0, .048, -.026), "plastic_dark", "Y", 14, .001)
@prop("fire_bell", desc="red fire alarm bell", **{**W, "surface": "metal"})
def fbell(p): p.cyl(.03, .03, (0, .015, 0), "enamel_red", "Y", 18, .003); p.lathe([(.075, .022), (.077, .024), (.074, .042), (.060, .058), (.035, .066), (.002, .068)], "enamel_red", rot=(-90, 0, 0), seg=32); p.cyl(.007, .008, (0, .069, 0), "steel", "Y", 6, .001)
@prop("junction_box", desc="round junction box with conduits", **W)
def jb(p): p.cyl(.042, .035, (0, .0175, 0), "plastic_grey", "Y", 24, .004); [screw(p, (s * .028, .035, 0), (-90, 0, 0), .004) for s in (-1, 1)]; p.tube([(0, .014, .03), (0, .014, .5)], .010, "plastic_grey", seg=10); p.tube([(-.03, .014, 0), (-.5, .014, 0)], .010, "plastic_grey", seg=10); [p.box((.04, .004, .015), (x, .010, z), "galv", .001, 1) for x, z in ((0, .3), )]
@prop("conduit_200", desc="steel conduit 2 m with clips, tiles; along X", mount="wall", gi="dynamic", surface="metal", tags="any")
def cd(p): p.tube([(-1, .014, 0), (1, .014, 0)], .0105, "galv", seg=10); [p.box((.016, .028, .034), (x, .013, 0), "galv", .002, 1) for x in (-.75, 0, .75)]
