"""Training hall: plywood walls, targets, barriers."""
from p_common import *; from softkit import *
T = dict(tags="training any", surface="wood")
def framewall(p, w, h, hole=None, mark=None, tyres=False):
	"""Plywood partition on studs, 0.1 m thick, with outrigger feet; hole=(x0, x1, z0, z1)."""
	st, t = .045, .012; zs = [(-w / 2, w / 2, 0, h)]
	if hole: x0, x1, z0, z1 = hole; zs = [q for q in ((-w / 2, x0, 0, h), (x1, w / 2, 0, h), (x0, x1, z1, h), (x0, x1, 0, z0)) if q[1] - q[0] > .02 and q[3] - q[2] > .02]
	for a, b, c, d in zs:
		for s in (-1, 1): p.box((b - a - .002, t, d - c - .002), ((a + b) / 2, s * (.05 - t / 2), (c + d) / 2), "plywood", .002, 1, sub=.4, uvrot=True)
	xs = [-w / 2 + st / 2, w / 2 - st / 2] + ([x0 - st / 2, x1 + st / 2] if hole else []) + [x for x in (0,) if not hole]
	for x in xs: p.box((st, .076, h), (x, 0, h / 2), "wood", .003, 1, uvrot=True, sub=.5)
	for a, b, c, d in zs: [p.box((b - a, .076, st), ((a + b) / 2, 0, z), "wood", .003, 1, sub=.5) for z in (c + st / 2, d - st / 2)]
	if hole:
		for x in (x0, x1): p.box((.014, .104, z1 - z0), (x, 0, (z0 + z1) / 2), "wood", .002, 1, uvrot=True, sub=.5)
		p.box((x1 - x0, .104, .014), ((x0 + x1) / 2, 0, z1), "wood", .002, 1, sub=.5); z0 > .05 and p.box((x1 - x0 + .06, .13, .02), ((x0 + x1) / 2, 0, z0), "wood", .003, 1, sub=.5)
	for x in (-w / 2 + .12, w / 2 - .12):
		for s in (-1, 1): p.box((st, .34, .045), (x, s * .22, .0225), "wood", .003, 1, uvrot=True); p.box((st, .40, .035), (x, s * .185, .19), "wood", .003, 1, uvrot=True, rot=(-s * 42, 0, 0)); p.cyl(.05, .02, (x, s * .34, .055), "iron", seg=14) if 0 else None
	[p.cyl(.0035, .002, (x, s * .0502, z), "steel_dull", "Y", 6, 0) for x in xs for s in (-1, 1) for z in [.12 + i * .45 for i in range(int(h / .45))] if not (hole and x0 < x < x1)]
	if mark: p.label("panel_" + mark, .30, .40, (-w / 2 + (min(.35, (x0 + w / 2) / 2) if hole else .35), .0508, h - .36))
	for a, b, c, d in zs: p.col((b - a, .10, d - c), ((a + b) / 2, 0, (c + d) / 2))
	[p.col((st, .76, .06), (x, 0, .03)) for x in (-w / 2 + .12, w / 2 - .12)]
prop("training_wall_240", desc="plywood wall 2.4 x 2.4 m on feet", **T)(lambda p: framewall(p, 2.4, 2.4, mark="a")); prop("training_wall_120", desc="plywood wall 1.2 x 2.4 m on feet", **T)(lambda p: framewall(p, 1.2, 2.4)); prop("training_wall_low_120", desc="plywood barricade 1.2 x 1.1 m", **T)(lambda p: framewall(p, 1.2, 1.1, mark=None))
prop("training_wall_door_240", desc="plywood wall 2.4 x 2.4 m with a 0.95 x 2.1 m doorway", **T)(lambda p: framewall(p, 2.4, 2.4, (-.475, .475, 0, 2.1), "b")); prop("training_wall_window_240", desc="plywood wall 2.4 x 2.4 m with a window opening 1.0 x 0.9 m", **T)(lambda p: framewall(p, 2.4, 2.4, (-.5, .5, 1.0, 1.9), "c")); prop("training_wall_port_120", desc="barricade 1.2 x 2.0 m with two firing ports", **T)(lambda p: framewall(p, 1.2, 2.0, (-.3, .3, 1.05, 1.45)))
S_ = dict(tags="training", surface="metal")
def steel(p, shape, hang=True):
	for s in (-1, 1): p.tube([(s * .30, -.32, .02), (s * .27, 0, 1.55), (s * .30, .32, .02)], 0, "enamel_dark", prof=rrect(.045, .045, .004, 1), up=(1, 0, 0), fil=.03); [p.box((.10, .10, .008), (s * .30, y, .004), "enamel_dark", .001, 1) for y in (-.32, .32)]
	p.box((.60, .045, .045), (0, 0, 1.555), "enamel_dark", .003)
	with p.push((0, .035, 1.52), (4, 0, 0)):
		o = {"torso": [(-.15, -.98), (.15, -.98), (.20, -.50), (.20, -.26), (.13, -.20), (.09, -.185), (.09, 0 - .02), (.06, .0), (-.06, .0), (-.09, -.02), (-.09, -.185), (-.13, -.20), (-.20, -.26), (-.20, -.50)], "round": [(.15 * math.cos(a), -.30 + .15 * math.sin(a)) for a in [2 * math.pi * i / 28 for i in range(28)]]}[shape]
		p.prism(o, .010, (0, 0, -.08), (0, 0, 0), "enamel_white", .002, 2); r = p.rng
		for x in ((-.06, .06) if shape == "torso" else (-.05, .05)): p.tube([(x, -.02, .0), (x, -.005, -.10 if shape == "torso" else -.26)], .008, "steel_dull", seg=6); p.cyl(.010, .024, (x, .0, -.10 if shape == "torso" else -.26), "steel_dull", "Y", 6, .001)
		for i in range(26 if shape == "torso" else 12): z = -.08 + (r.gauss(-.42, .16) if shape == "torso" else r.gauss(-.30, .06)); x = r.gauss(0, .07 if shape == "torso" else .06); p.lathe([(.016 + r.random() * .012, .0002), (.007, .0012), (.004, .0004)], "steel_dull", (x, .0052, z), (-90, 0, 0), 9, cap1=True, wear=0) if abs(x) < .13 and -1.0 < z < -.12 else None
	p.col((.62, .06, 1.58), (0, 0, .79)); p.col((.40, .03, .98), (0, .05, .95))
prop("target_steel_torso", desc="hanging steel torso target on an A-frame, splash marks", **S_)(lambda p: steel(p, "torso")); prop("target_steel_round", desc="hanging steel disc target on an A-frame", **S_)(lambda p: steel(p, "round"))
def papert(p, n, h=.74, hit=0):
	p.box((.50, .34, .03), (0, 0, .015), "enamel_dark", .003); [p.box((.022, .045, 1.62), (s * .20, 0, .84), "wood", .003, 1, uvrot=True) for s in (-1, 1)]; [p.box((.04, .06, .12), (s * .20, 0, .08), "enamel_dark", .003) for s in (-1, 1)]; w = h * 300 / 480 if n != "target_rings" else .46; h = h if n != "target_rings" else .46; z = 1.66 - h / 2
	p.box((w, .005, h), (0, .026, z), "cardboard", .001, 1, sub=.15); p.label(n, w - .004, h - .004, (0, .0292, z)); [p.box((.045, .001, .030), (s * (w / 2 - .03), .0297, z + q * (h / 2 - .01)), "plastic_cream", 0, 1, rot=(0, 30 * s * q, 0)) for s in (-1, 1) for q in (-1, 1)]; r = p.rng
	for i in range(hit): x, zz = r.gauss(0, .06), z + r.gauss(.0, .09); p.cyl(.0045, .0006, (x, .0296, zz), "rubber", "Y", 7, 0, wear=0)
	p.col((.50, .34, .04), (0, 0, .02)); p.col((w, .05, h), (0, .01, z), "paper"); [p.col((.03, .05, 1.6), (s * .20, 0, .82)) for s in (-1, 1)]
prop("target_paper_threat", desc="paper silhouette on a stand, scored, bullet holes", tags="training", surface="wood", gi="dynamic")(lambda p: papert(p, "target_threat", hit=17)); prop("target_paper_civilian", desc="paper silhouette with raised hands: do not shoot", tags="training", surface="wood", gi="dynamic")(lambda p: papert(p, "target_civil", hit=0)); prop("target_paper_rings", desc="ring target on a stand", tags="training", surface="wood", gi="dynamic")(lambda p: papert(p, "target_rings", hit=11))
@prop("training_barrel", desc="blue plastic barrel 0.88 m", tags="training any", surface="plastic")
def br(p): barrel(p)
def barrel(p): p.lathe([(.27, 0), (.285, .01), (.288, .03), (.283, .05), (.290, .20), (.296, .28), (.300, .30), (.296, .32), (.294, .44), (.296, .56), (.300, .58), (.296, .60), (.290, .68), (.283, .83), (.288, .85), (.285, .875), (.27, .88), (.262, .872), (.258, .86), (.01, .862)], "plastic_blue", seg=36, cap0=True, cap1=True); [p.cyl(.030, .018, (x, .0, .868), "plastic_dark", seg=14, bevel=.003) for x in (-.17, .17)]; p.col((.54, .54, .88), (0, 0, .44))
@prop("training_sandbags", desc="low sandbag wall 1.2 x 0.45 m", tags="training any", surface="fabric")
def sb(p):
	from mathutils import noise as mn
	r = p.rng
	def bag(at, rot, seed):
		def f(u, v): a = 2 * math.pi * v; x = (2 * u - 1); e = max(0, 1 - abs(x) ** 6) ** .5; k = 1 + .10 * mn.noise(Vector((x * 2 + seed, math.cos(a), math.sin(a)))); return (x * .245 + .012 * math.cos(a * 2) * (1 - e), .140 * math.copysign(abs(math.cos(a)) ** .75, math.cos(a)) * (.35 + .65 * e) * k, .064 + .068 * math.copysign(abs(math.sin(a)) ** .62, math.sin(a)) * max(.16, e) * k)
		p.grid(14, 18, f, "canvas", (.5, .5), at, rot, flip=True, wear=0)
	for j in range(4):
		n = 3 if j % 2 == 0 else 2
		for i in range(n):
			for y in (-.12, .12): bag(((i - (n - 1) / 2) * .435 + r.uniform(-.012, .012), y + r.uniform(-.01, .01), j * .108), (0, 0, r.uniform(-5, 5)), r.random() * 40)
	p.col((1.24, .50, .44), (0, 0, .22))
@prop("training_tape_marker", desc="yellow floor tape cross 0.4 m", tags="training", surface="plastic", gi="dynamic", no_body=True, no_shadow=True)
def tm(p):
	p.dirt = .25; [p.box((.40, .05, .0008), (0, 0, .0008 + .0006 * i), "plastic_yellow", 0, 1, sub=.08, rot=(0, 0, a)) for i, a in enumerate((45, -45))]
