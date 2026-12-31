"""Assemblies used by many ward props: castors, rails, handles, screws, cables."""
from wkit import *
def castor(p, at, r=.05, h=None, turn=0, mat="steel", brake=False, tyre="rubber_grey", w=.024):
	"""Swivel castor; at is the top of its stem on the leg, wheels touch z=0 of the local frame."""
	h = h or at[2]
	with p.push((at[0], at[1], 0), (0, 0, turn)):
		o = r * .55; p.lathe([(r * .72, -w / 2), (r * .97, -w / 2 + .002), (r, -w * .2), (r, w * .2), (r * .97, w / 2 - .002), (r * .72, w / 2)], tyre, (0, o, r), (0, 90, 0), 18); p.cyl(r * .74, w * .8, (0, o, r), "plastic_grey", "X", 14, .002); p.cyl(.007, w + .018, (0, o, r), mat, "X", 8)
		for s in (-1, 1): p.prism([(-.012, r - .012), (.012, r - .012), (.02, r * 2 + .012), (-.03, r * 2 + .012)], .003, (s * (w / 2 + .006), o * .55, 0), (0, 0, 90), mat, .0008, 1)
		p.box((w + .015, r * 1.15, .004), (0, o * .5, r * 2 + .013), mat, .001, 1); p.cyl(.019, .014, (0, 0, r * 2 + .02), mat, seg=12)
		if h > r * 2 + .03: p.cyl(.011, h - r * 2 - .02, (0, 0, (h + r * 2 + .02) / 2), mat, seg=10)
		if brake: p.box((w * .9, .045, .004), (0, o + r * .8, r * 1.55), "plastic_red" if brake == 2 else mat, .001, 1, rot=(-28, 0, 0))
def screw(p, at, rot=(0, 0, 0), r=.005, mat="steel"): p.cyl(r, .003, at, mat, seg=8, bevel=.001, rot=rot, wear=0)
def dhandle(p, at, w=.12, d=.03, r=.005, mat="chrome", rot=(0, 0, 0)):
	"""D handle on a +Y face."""
	with p.push(at, rot): p.tube([(-w / 2, 0, 0), (-w / 2, d, 0), (w / 2, d, 0), (w / 2, 0, 0)], r, mat, fil=.012, seg=8); [p.cyl(r * 1.7, .003, (s * w / 2, .0015, 0), mat, "Y", 10) for s in (-1, 1)]
def cable(p, pts, r=.0035, mat="cable", sag=.0, seg=6, n=6):
	"""Smooth cable through points (Catmull-Rom)."""
	q = [Vector(a) for a in pts]; q = [q[0]] + q + [q[-1]]; out = []
	for i in range(1, len(q) - 2):
		a, b, c, d = q[i - 1:i + 3]
		for k in range(n): t = k / n; out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) - Vector((0, 0, sag * math.sin(math.pi * t))))
	out.append(q[-2]); p.tube(out, r, mat, seg=seg, end=9)
def coil(p, at, r, turns, wire=.004, mat="cable", rot=(0, 0, 0), pitch=.009, seg=6):
	rr = p.rng; p.tube([((r + rr.uniform(-.006, .006)) * math.cos(i / 14 * 2 * math.pi), (r + rr.uniform(-.006, .006)) * math.sin(i / 14 * 2 * math.pi), i / 14 * pitch + rr.uniform(-.002, .002)) for i in range(int(14 * turns) + 1)], wire, mat, seg=seg, at=at, rot=rot, end=9)
def cushion(p, w, d, h, mat, at=(0, 0, 0), r=.03, puff=.012, rot=(0, 0, 0), piping=None, n=4):
	"""Upholstered slab with softened edges, resting on at."""
	p.rloft(w, d, r + .02, [(0, .012), (.004, .005), (h * .22, -.001), (h * .5, -.004), (h * .78, 0), (h * .93, .006), (h, .020), (h + puff * .5, .05), (h + puff * .85, min(w, d) * .22), (h + puff, min(w, d) * .38)], mat, n=n, at=at, rot=rot, wear=.6)
	if piping: p.tube([(x, y, h * .93) for x, y in rrect(w - .012, d - .012, r + .012, n)], .004, piping, seg=6, closed=True, at=at, rot=rot, end=9, wear=.5)
def paper(p, name, at, rot=(0, 0, 0), w=.21, h=.297, curl=.004, mat=None):
	"""Loose sheet lying face up; at is its centre."""
	c = cell(name); u0, v0, u1, v1 = c["uv"]; s = p.rng.random() * 9; f = lambda u, v: ((u - .5) * w, (v - .5) * h, .0006 + curl * (abs(u - .5) * 2) ** 3 * (.5 + .5 * math.sin(s + v * 3)) + curl * .8 * (abs(v - .5) * 2) ** 4 * (.5 + .5 * math.cos(s * 2 + u * 2)))
	nx, ny = 4, 5; vs = [f(i / nx, j / ny) for j in range(ny + 1) for i in range(nx + 1)]; uv = [(u0 + (u1 - u0) * i / nx, v1 + (v0 - v1) * j / ny) for j in range(ny + 1) for i in range(nx + 1)]; k = nx + 1; fs = [[j * k + i, j * k + i + 1, (j + 1) * k + i + 1, (j + 1) * k + i] for j in range(ny) for i in range(nx)]
	p.raw(vs, fs, mat or c["mat"], uv, at=at, rot=rot, wear=0); p.raw(vs, [q[::-1] for q in fs], "paper" if not mat else mat, [(a * .2, b * .3) for a, b in uv] if not mat else uv, at=(at[0], at[1], at[2] - .0004), rot=rot, wear=0)
