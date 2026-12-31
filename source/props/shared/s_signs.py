"""Turns every cell of signs.json into a mountable sign."""
from p_common import *
L = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "signs.json")))
def make(n, e):
	w, h = e["size"]; k = e["kind"]; t = e["tags"]; lit = n.endswith("_lit"); base = dict(desc=e["desc"], tags=t, gi="dynamic")
	if k in ("plate", "panel"):
		th = .004 if k == "plate" else .018; m = "alu" if k == "panel" or "res_" in n else ("enamel_dark" if "l38" in n else "plastic_white")
		def f(p):
			p.box((w, th, h), (0, th / 2, 0), m, .0008, 1); p.label(n, w - .003, h - .003, (0, th + .0005, 0))
			if k == "panel" or "l38" in n: return
			w > .15 and [screw(p, (s * (w / 2 - .008), th, z), (-90, 0, 0), .0028) for s in (-1, 1) for z in (-(h / 2 - .008), h / 2 - .008)]
		prop(n, mount="wall", surface="metal" if "res" in n or "l38" in n else "plastic", no_body=True, **base)(f)
	elif k == "paint": prop(n, mount="wall", surface="plaster", no_body=True, no_shadow=True, **base)(lambda p: p.label(n, w, h, (0, .0015, 0), mat="signs_flat"))
	elif k == "hang":
		dark = "l38" in n
		def g(p):
			p.box((w + .012, .028, h + .012), (0, 0, -.42 - h / 2), "enamel_dark" if dark else "alu", .003, sub=.6); [p.label(n, w, h, (0, s * .0146, -.42 - h / 2), (0, 0, 0 if s > 0 else 180)) for s in (-1, 1)]; [(p.cyl(.003 if dark else .006, .42, (s * (w / 2 - .08), 0, -.21), "steel", seg=8), p.cyl(.016, .006, (s * (w / 2 - .08), 0, -.003), "steel", seg=14)) for s in (-1, 1)]
		prop(n, mount="ceiling", surface="metal", **{**base, "desc": e["desc"] + ", double sided, hangs 0.42 m below the ceiling"})(g)
	else:
		def b(p):  # exit sign: slim light box, wall or ceiling bracket
			p.box((w + .02, .036, h + .02), (0, .018, 0), "plastic_white", .005, 3, sub=.6); p.label(n, w, h, (0, .0366, 0)); p.cyl(.004, .003, (w / 2 - .012, .037, -h / 2 - .003), "led_green" if lit else "plastic_dark", "Y", 8, 0)
			if lit: p.marker("Light", (0, .12, 0)); p.meta["Light"] = dict(kind="omni", color="#59c795", lumens=30, range=2.6)
			p.meta["light_state"] = "on" if lit else "off"
		prop(n, mount="wall", surface="plastic", **base)(b)
		def c(p):
			p.box((w + .02, .040, h + .02), (0, 0, -.10 - h / 2), "plastic_white", .005, 3, sub=.6); [p.label(n if s > 0 or "left" not in n and "right" not in n else (n.replace("left", "right") if "left" in n else n.replace("right", "left")), w, h, (0, s * .0206, -.10 - h / 2), (0, 0, 0 if s > 0 else 180)) for s in (-1, 1)]; p.cyl(.008, .10, (0, 0, -.05), "alu", seg=10); p.box((.12, .05, .012), (0, 0, -.006), "plastic_white", .003)
			if lit: p.marker("Light", (0, 0, -.32)); p.meta["Light"] = dict(kind="omni", color="#59c795", lumens=40, range=2.8)
			p.meta["light_state"] = "on" if lit else "off"
		prop(n.replace("sign_exit", "sign_exit_ceiling"), mount="ceiling", surface="plastic", **{**base, "desc": e["desc"] + ", double sided on a ceiling stem"})(c)
for _n, _e in L.items(): make(_n, _e)
