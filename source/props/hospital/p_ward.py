"""Waiting area, nursing station, corridors."""
from p_common import *; from softkit import *
def shell_seat(p, at, mat, tilt=0, crack=False):
	"""One-piece moulded chair shell; at is the top of its beam mount."""
	with p.push(at, (tilt, 0, 0)):
		prof = [(.235, .012), (.225, .034), (.17, .046), (.05, .030), (-.10, .022), (-.185, .040), (-.232, .110), (-.255, .22), (-.282, .34), (-.300, .425), (-.312, .438)]  # y, z from the front lip to the top of the back
		def f(u, v):
			k = v * (len(prof) - 1); i = min(int(k), len(prof) - 2); t = k - i; y = prof[i][0] + (prof[i + 1][0] - prof[i][0]) * t; z = prof[i][1] + (prof[i + 1][1] - prof[i][1]) * t; x = u * 2 - 1; back = max(0, min(1, (z - .05) / .2)); w = .235 - .012 * back - .055 * max(0, (v - .82) / .18) ** 2 - .03 * max(0, (.10 - v) / .10) ** 2
			wing = .030 * abs(x) ** 3.2; return (x * w, y + wing * back * 1.1, z + wing * (1 - back) * (1 if v > .1 else v * 10))
		nx, ny = 12, 22; top = [f(i / nx, j / ny) for j in range(ny + 1) for i in range(nx + 1)]; k = nx + 1; uv = [(i / nx * .47, j / ny * .75) for j in range(ny + 1) for i in range(nx + 1)]
		F1 = [[j * k + i, j * k + i + 1, (j + 1) * k + i + 1, (j + 1) * k + i] for j in range(ny) for i in range(nx)]
		if crack: F1 = [q for q in F1 if not (q[0] // k > 17 and q[0] % k > 7 + (q[0] // k) % 3)]
		bm = bmesh.new(); V = [bm.verts.new(v) for v in top]; lay = bm.loops.layers.uv.new()
		for q in F1:
			g = bm.faces.new([V[i] for i in q][::-1])
			for l, i in zip(g.loops, q[::-1]): l[lay].uv = uv[i]
		loose = [v for v in bm.verts if not v.link_faces]; loose and bmesh.ops.delete(bm, geom=loose, context="VERTS"); bm.normal_update(); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.007); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); p.add(bm, mat, wear=.7)
		p.box((.26, .20, .02), (0, -.02, .008), "plastic_dark", .003, 1)
def chairs(p, n, mats, missing=(), arms=True, crack=()):
	L = n * .53; p.box((L, .055, .055), (0, -.02, .375), "enamel_dark", .004, sub=.5)
	for s in (-1, 1): x = s * (L / 2 - .22); p.box((.05, .05, .33), (x, -.02, .19), "enamel_dark", .004); p.tube([(x, -.27, .018), (x, -.24, .032), (x, .20, .032), (x, .23, .018)], .02, "enamel_dark", .02, 8); [p.cyl(.022, .014, (x, y, .007), "rubber", seg=12) for y in (-.25, .21)]
	for i in range(n):
		x = -L / 2 + .53 * (i + .5); p.box((.16, .16, .008), (x, -.02, .4055), "enamel_dark", .002, 1)
		if i not in missing: shell_seat(p, (x, 0, .41), mats[i % len(mats)], p.rng.uniform(-.8, .8), i in crack)
	for i in range(n + 1 if arms else 0): x = max(-L / 2 + .008, min(L / 2 - .008, -L / 2 + .53 * i)); p.tube([(x, -.20, .39), (x, -.20, .60), (x, .14, .60), (x, .14, .39)], .010, "enamel_dark", .04, 8); p.box((.036, .30, .018), (x, -.03, .612), "plastic_dark", .006, 2)
	p.col((L, .50, .05), (0, .0, .42), "plastic"); p.col((L, .06, .42), (0, -.28, .64), "plastic"); [p.col((.06, .5, .38), (s * (L / 2 - .22), -.02, .19), "metal") for s in (-1, 1)]
@prop("waiting_chairs_4", desc="row of four moulded seats on a steel beam", surface="plastic")
def w4(p): chairs(p, 4, ("plastic_teal", "plastic_teal", "plastic_cream", "plastic_teal"))
@prop("waiting_chairs_3", desc="row of three moulded seats on a steel beam", surface="plastic")
def w3(p): chairs(p, 3, ("plastic_teal",))
@prop("waiting_chairs_broken", desc="row of four seats, one missing, one with a broken back", surface="plastic")
def w5(p): chairs(p, 4, ("plastic_teal", "plastic_cream"), (2,), crack=(0,))
@prop("waiting_chair_loose", desc="seat shell torn off its beam, lying on the floor", gi="dynamic", surface="plastic", mass=2.2)
def w6(p):
	with p.push((0, .12, .245), (100, 0, 14)): shell_seat(p, (0, 0, 0), "plastic_teal")
def counter_run(p, w, front="laminate", band="plastic_teal", ledge=True, z=.74, d=.72, hi=1.12, drawers=(), open_w=()):
	"""Straight staff counter: public side at the front (+Y) with a raised ledge, work surface behind."""
	p.box((w, .035, hi - .10), (0, d / 2 - .02, .10 + (hi - .10) / 2), front, .002, sub=.4); p.box((w, .03, .10), (0, d / 2 - .05, .05), "plastic_dark", .002, 1); p.box((w, .010, .09), (0, d / 2 + .002, .80), band, .003, sub=.5); [p.box((.006, .004, hi - .12), (x, d / 2 - .001, .10 + (hi - .1) / 2), "plastic_dark", 0, 1) for x in [(-w / 2 + w * i / max(1, round(w / .8))) for i in range(1, max(1, round(w / .8)))]]
	p.box((w, d - .06, .030), (0, -.03, z), "laminate_wood", .003, sub=.35); p.box((w, .004, .032), (0, -d / 2 + .001, z), "plastic_dark", .001, 1, sub=.5)
	if ledge: p.box((w + .03, .30, .035), (0, d / 2 - .10, hi + .015), "laminate_wood", .005, sub=.35); p.rloft(w + .034, .304, .006, [(hi, -.0005), (hi + .03, -.0005)], "plastic_dark", at=(0, d / 2 - .10, 0), cap0=False, cap1=False)
	for s in (-1, 1): p.box((.025, d - .05, z - .02), (s * (w / 2 - .013), -.02, (z - .02) / 2), front, .002)
	for x, n in drawers:
		p.box((.42, .52, z - .10), (x, -.08, .06 + (z - .10) / 2), "enamel_grey", .003)
		for i in range(n): h = (z - .13) / n; p.box((.40, .016, h - .01), (x, -d / 2 + .012, .08 + h * (i + .5)), "laminate", .003, rot=(0, 0, 0)); p.box((.12, .016, .010), (x, -d / 2 - .002, .08 + h * (i + .72)), "alu", .003, 1)
	p.col((w, .06, hi), (0, d / 2 - .03, hi / 2), "wood"); p.col((w, d, .05), (0, 0, z), "wood"); p.col((w + .03, .30, .04), (0, d / 2 - .10, hi + .015), "wood"); [p.col((.42, .52, z), (x, -.08, z / 2), "metal") for x, n in drawers]; [p.col((.03, d, z), (s * (w / 2 - .013), 0, z / 2), "wood") for s in (-1, 1)]
def binder(p, at, k, rot=(0, 0, 0), h=.31, w=.052, d=.27, lying=False):
	"""Lever-arch file; spine faces +Y, stands on at."""
	with p.push(at, rot):
		p.box((w, .003, h), (0, d / 2, h / 2), "plastic_dark", .001, 1, wear=0); p.label("binder%d" % (k % 6), w - .002, h - .004, (0, d / 2 + .0018, h / 2)); m = ("enamel_blue", "enamel_red", "enamel_green", "plastic_dark", "enamel_yellow", "plastic_dark")[k % 6]
		for s in (-1, 1): p.box((.003, d, h), (s * (w / 2 - .0015), 0, h / 2), "cardboard" if 0 else "plastic_dark", .001, 1, wear=0)
		p.box((w - .010, d - .03, h - .02), (0, -.005, h / 2), "paper", 0, wear=0, sub=9)
def phone(p, at, rot=(0, 0, 0), off=False, mat="plastic_cream"):
	with p.push(at, rot):
		p.loft([[(x, y, z0 + (sl * (y + .10) if j > 1 else 0)) for x, y in rrect(.185 - 2 * i, .205 - 2 * i, .018, 4)] for j, (z0, i, sl) in enumerate(((0, .004, 0), (.004, 0, 0), (.062, .002, -.16), (.068, .008, -.16)))], mat); p.label("phone_keys", .088, .110, (.030, .012, .0525), (90 - 9.1 + 180 - 180, 0, 0)) if 0 else None
		with p.push((-.028, .008, .0585), (-9.1, 0, 0)): c = cell("phone_keys"); u = c["uv"]; w, h = .088, .112; p.raw([(w / 2, h / 2, 0), (-w / 2, h / 2, 0), (-w / 2, -h / 2, 0), (w / 2, -h / 2, 0)], [[0, 1, 2, 3]], c["mat"], [(u[0], u[3]), (u[2], u[3]), (u[2], u[1]), (u[0], u[1])], wear=0)
		h = [(-.0, -.110, .012), (0, -.095, .020), (0, -.05, .022), (0, .05, .022), (0, .095, .020), (0, .110, .012)]
		at2, r2 = ((.064, .0, .075), (-4, 0, 0)) if not off else ((.24, .06, .018), (0, 0, 64))
		with p.push(at2, r2): p.tube(h, .016, mat, .02, 10, prof=rrect(.036, .026, .010, 3)); [p.lathe([(.020, 0), (.025, -.006), (.024, -.022), (.018, -.026)][::-1], mat, (0, s * .088, .018), seg=16, cap0=True, cap1=True) for s in (-1, 1)]
		q = [(.064, .10, .05), (.09, .15, .012), (.06, .19, .008), (-.02, .17, .008), (-.06, .11, .010)] if not off else [(.20, .16, .012), (.13, .20, .008), (.02, .19, .008), (-.06, .12, .010)]
		pts = fillet([Vector(a) for a in q], .03, 6); d = [pts[0]]
		for a, b in zip(pts, pts[1:]): L = (b - a).length; n = max(1, int(L / .003)); d += [a.lerp(b, (i + 1) / n) for i in range(n)]
		p.tube([(v.x + .0045 * math.cos(i * .95), v.y + .0045 * math.sin(i * .95) * .4, v.z + .0045 + .0045 * math.sin(i * .95)) for i, v in enumerate(d)], .0013, "cable_grey", seg=4, end=9)
def crt(p, at, rot=(0, 0, 0)):
	with p.push(at, rot):
		p.lathe([(.115, 0), (.12, .006), (.10, .022), (.06, .034), (.06, .05)], "plastic_cream", seg=24, cap0=True); p.loft([[(x, y, z + .20 - tz) for x, z in rrect(.37 - 2 * i, .32 - 2 * i * .9, .02, 4)][::-1] for y, i, tz in ((-.24, .10, .0), (-.235, .085, .0), (-.10, .035, .0), (-.02, .006, 0), (.10, 0, 0), (.135, 0, 0), (.142, .006, 0))], "plastic_cream", wear=.5)
		p.loft([[(x, y, z + .212) for x, z in rrect(.31 - 2 * i, .235 - 2 * i, .02, 4)][::-1] for y, i in ((.1415, 0), (.1470, .002), (.1480, .006), (.1470, .010), (.1424, .014))], "plastic_grey", cap0=False, cap1=False); p.grid(8, 6, lambda u, v: ((.5 - u) * .286, .1428 + .006 * (1 - (2 * u - 1) ** 2) * (1 - (2 * v - 1) ** 2), .212 + (v - .5) * .211), "screen_off", (.29, .21), wear=0); [p.cyl(.005, .006, (.10 + i * .018, .143, .058), "plastic_dark", "Y", 8) for i in range(3)]; [p.box((.24, .004, .006), (0, -.12 + 0 * i, .352 - .0 * i), "plastic_dark", .001, 1) for i in range(1)]
def keyboard(p, at, rot=(0, 0, 0)):
	with p.push(at, rot):
		p.loft([[(x, y, z0 + (.09 * (.08 - y) if j > 0 else 0)) for x, y in rrect(.45 - 2 * i, .165 - 2 * i, .010, 3)] for j, (z0, i) in enumerate(((0, .002), (.012, 0), (.0155, .003)))], "plastic_cream")
		with p.push((0, 0, .0232), (-5.14, 0, 0)): c = cell("keyboard"); u = c["uv"]; w, h = .43, .147; p.raw([(w / 2, h / 2, 0), (-w / 2, h / 2, 0), (-w / 2, -h / 2, 0), (w / 2, -h / 2, 0)], [[0, 1, 2, 3]], c["mat"], [(u[0], u[3]), (u[2], u[3]), (u[2], u[1]), (u[0], u[1])], wear=0)
def tower(p, at, rot=(0, 0, 0)):
	with p.push(at, rot): p.box((.18, .42, .40), (0, 0, .205), "plastic_cream", .006, sub=.3); p.box((.16, .006, .045), (0, .212, .355), "plastic_cream", .002); p.box((.15, .005, .003), (0, .216, .345), "plastic_dark", 0, 1); p.box((.11, .006, .022), (0, .212, .29), "plastic_grey", .002, 1); p.cyl(.012, .006, (.055, .212, .22), "plastic_grey", "Y", 14); p.box((.05, .006, .05), (-.04, .212, .22), "plastic_dark", .002, 1); [p.box((.12, .004, .004), (0, .211, .04 + i * .012), "plastic_dark", 0, 1) for i in range(7)]
def mouse(p, at, rot=0):
	with p.push(at, (0, 0, rot)): p.lathe([(.030, 0), (.032, .006), (.030, .020), (.020, .031), (.004, .035)], "plastic_cream", seg=16, sx=1.0, cap0=True, cap1=True, at=(0, 0, 0)); p.box((.002, .035, .004), (0, .02, .030), "plastic_dark", 0, 1)
def desk_mess(p, at, n=5, rad_=.25, ry=.10, names=("doc_nursing", "doc_tpr", "doc_lab", "doc_note", "doc_text", "doc_count", "doc_consent", "doc_transfer")):
	for i in range(n): r = p.rng; paper(p, r.choice(names), (at[0] + r.uniform(-rad_, rad_), at[1] + r.uniform(-ry, ry), at[2] + .0012 * i), (0, 0, r.choice((0, 180)) + r.uniform(-30, 30)), curl=.003)
@prop("nursing_station", desc="nurses' station: 3.0 m counter with ledge, side return, two old computers, binders, phone, papers", surface="wood", rays=20)
def ns(p):
	w = 3.0; counter_run(p, w, drawers=((-.95, 4), (.35, 3))); z = .755
	with p.push((-w / 2 - .02 + .36, -.92, 0), (0, 0, 90)): counter_run(p, 1.12, drawers=((.25, 3),))
	for x, r in ((-.45, 176), (.92, 188)): crt(p, (x, .02, z), (0, 0, r)); keyboard(p, (x + .02, -.24, z), (0, 0, 180 + r - 180)); mouse(p, (x - .30, -.22, z), r)
	tower(p, (1.18, -.08, 0), (0, 0, 182)); phone(p, (.32, -.12, z), (0, 0, 168)); desk_mess(p, (.45, -.20, z + .002), 5, .10); desk_mess(p, (-1.05, -.18, z + .002), 4, .16)
	for i in range(7): binder(p, (.02 + i * .056 - .0, .12, z), i, (0, 0, 180)); 
	binder(p, (.52, .10, z), 4, (0, 14, 180)); 
	p.box((.24, .32, .07), (-1.22, .02, z + .035), "plastic_grey", .006, 2); p.box((.22, .30, .055), (-1.22, .01, z + .045), "paper", .002, 1); desk_mess(p, (-.6, .255, 1.1545), 2, .3, .0); p.cyl(.04, .10, (1.36, .02, z + .05), "plastic_dark", seg=16); [p.cyl(.004, .15, (1.36 + .015 * math.cos(i * 2), .02 + .015 * math.sin(i * 2), z + .11), ("plastic_blue", "plastic_red", "plastic_dark")[i % 3], rot=(8 * math.cos(i * 2), 8 * math.sin(i * 2), 0), seg=6) for i in range(4)]
	p.box((.20, .14, .17), (.80, .24, 1.235), "pvc_clear", .004, 1) if 0 else p.label("notice_quiet", .21, .15, (-.15, .325, .98))
	cable(p, [(-.45, .22, z + .10), (-.40, .26, z - .1), (-.3, .2, .3), (-.2, .24, .05)], .004)
@prop("reception_counter", desc="waiting-area reception counter 2.4 m with glazed screen, talk hole and pass slot", surface="wood", rays=24)
def rc(p):
	w = 2.4; counter_run(p, w, "laminate_wood", "enamel_green", drawers=((.8, 3),)); y = .30
	for x in (-w / 2 + .02, -.40, .40, w / 2 - .02): p.box((.035, .05, .92), (x, y, 1.133 + .46), "alu", .003)
	p.box((w, .05, .035), (0, y, 2.07), "alu", .003, sub=.6); p.box((w, .05, .025), (0, y, 1.146), "alu", .003, sub=.6)
	for a, b in ((-w / 2 + .037, -.418), (-.382, .382), (.418, w / 2 - .037)): zb = 1.158 + (.10 if a == -.382 else 0); p.box((b - a, .006, 2.05 - zb), ((a + b) / 2, y, (2.05 + zb) / 2), "glass_dirty", 0, wear=0)
	p.lathe([(.055, -.006), (.075, -.006), (.075, .006), (.055, .006)], "alu", (0, y, 1.62), (90, 0, 0), 24); p.label("notice_quiet", .24, .17, (.78, y + .0045, 1.75), (0, 2, 0)); p.label("notice_red", .15, .212, (-.80, y + .0045, 1.62), (0, -3, 0)); crt(p, (-.35, -.0, .755), (0, 0, 168)); keyboard(p, (-.32, -.25, .755), (0, 0, 176)); phone(p, (.18, -.12, .755), (0, 0, 190), True); desk_mess(p, (.75, -.16, .757), 4, .2); p.col((w, .03, .92), (0, y, 1.6), "glass", layer="glass")
@prop("ward_telephone", desc="old desk telephone", mount="table", gi="dynamic", surface="plastic", mass=.8)
def tp(p): phone(p, (0, 0, 0))
@prop("ward_telephone_off_hook", desc="desk telephone, receiver lying beside it", mount="table", gi="dynamic", surface="plastic", mass=.8)
def tp2(p): phone(p, (0, 0, 0), off=True)
@prop("computer_old", desc="yellowed CRT computer with keyboard and mouse, dark", mount="table", gi="dynamic", surface="plastic")
def co(p): crt(p, (0, -.08, 0)); keyboard(p, (0, .20, 0), (0, 0, 4)); mouse(p, (-.29, .20, 0), 8); cable(p, [(-.29, .17, .008), (-.27, .10, .004), (-.20, -.02, .004), (-.16, -.2, .004)], .002, "cable_grey"); p.col((.37, .38, .36), (0, -.12, .18), "plastic"); p.col((.45, .17, .03), (0, .2, .015), "plastic")
@prop("binders_row", desc="row of eight lever-arch files, one leaning", mount="table", gi="dynamic", surface="paper")
def bi(p): [binder(p, (.21 - i * .056, 0, 0), i) for i in range(8)]; binder(p, (-.285, 0, .003), 9, (0, -13, 0))
@prop("binder_open", desc="open file with patient notes", mount="table", gi="dynamic", surface="paper", mass=.7)
def bo(p):
	for s in (-1, 1): p.box((.26, .31, .003), (s * .155, 0, .004), "plastic_dark", .001, 1); p.box((.225, .297, .02 if s > 0 else .009), (s * .148, 0, .016 if s > 0 else .010), "paper", .001, 1); paper(p, "doc_nursing" if s > 0 else "doc_lab", (s * .148, 0, .0275 if s > 0 else .016), (0, 0, 180))
	p.box((.05, .31, .003), (0, 0, .002), "plastic_dark", .001, 1); [p.tube([(-.03, y, .008), (-.02, y, .045), (.02, y, .045), (.03, y, .02)], .002, "chrome", .015, 6) for y in (-.04, .04)]
@prop("papers_scattered_a", desc="patient records scattered on the floor, 1.2 m patch", gi="dynamic", surface="paper", no_body=True, no_shadow=False)
def pa(p): scatter(p, 17, .60)
@prop("papers_scattered_b", desc="loose sheets, sparse, 1.6 m patch", gi="dynamic", surface="paper", no_body=True)
def pb(p): scatter(p, 9, .80)
def scatter(p, n, R_, names=("doc_nursing", "doc_tpr", "doc_lab", "doc_note", "doc_text", "doc_count", "doc_consent", "doc_transfer")):
	r = p.rng
	for i in range(n): a = r.uniform(0, 6.283); q = R_ * r.random() ** .7; paper(p, names[i % len(names)], (q * math.cos(a), q * math.sin(a), .0008 + .0011 * i), (0, 0, r.uniform(0, 360)), curl=r.choice((.002, .004, .012, .03)))
@prop("xray_films_scattered", desc="X-ray films and envelopes on the floor", gi="dynamic", surface="plastic", no_body=True)
def xs(p):
	r = p.rng
	for i, (n, w, h) in enumerate((("film_chest", .355, .432), ("film_hand", .24, .30), ("film_spine", .20, .40), ("film_skull", .254, .305), ("film_pelvis", .43, .354), ("film_hand", .24, .30))): a = i * 1.05 + .3; q = .16 + .26 * r.random(); paper(p, n, (q * math.cos(a), q * math.sin(a), .001 + .0016 * i), (0, 0, r.uniform(0, 360)), w, h, r.choice((.004, .010, .018)), "print_gloss")
	[p.box((.37, .45, .003), (.30 * s, -.28 * s, .002), "cardboard", .001, 1, rot=(0, 0, 30 * s + 14)) for s in (-1, 1)]
def board(p, w, h, items, frame="alu"):
	p.box((w - .02, .012, h - .02), (0, .008, 0), "cork", 0, wear=0, sub=.3); [p.box((w, .022, .022), (0, .011, s * (h / 2 - .011)), frame, .003) for s in (-1, 1)]; [p.box((.022, .022, h - .04), (s * (w / 2 - .011), .011, 0), frame, .003) for s in (-1, 1)]
	for n, x, z, a, s in items:
		c = cell(n); k = s / c["px"][1]; p.label(n, c["px"][0] * k, s, (x, .0155 + .0012 * abs(x), z), (p.rng.uniform(-.8, 0), a, 0)); p.cyl(.005, .008, (x, .020, z + s / 2 - .012), p.rng.choice(("plastic_red", "plastic_blue", "plastic_yellow")), "Y", 8, .002)
@prop("notice_board", desc="cork notice board 1.2 x 0.9 m with rosters, posters and notes", mount="wall", surface="wood")
def nb(p): board(p, 1.2, .9, (("notice_roster", .36, .24, -1.5, .22), ("notice_red", .02, .20, 1, .30), ("notice_quiet", -.33, .28, 2, .16), ("doc_transfer", -.42, -.12, -2, .297), ("doc_note", -.16, -.20, 5, .28), ("calendar", .14, -.21, -1, .26), ("sticky", .33, -.05, 8, .075), ("sticky", .42, -.10, -6, .075), ("doc_text", .42, -.27, 3, .24)))
@prop("notice_board_small", desc="cork board 0.8 x 0.6 m, mostly empty with pins and torn corners", mount="wall", surface="wood")
def nb2(p): board(p, .8, .6, (("doc_text", -.18, .06, 4, .297), ("sticky", .12, .10, -9, .075), ("notice_quiet", .18, -.13, -3, .14)))
@prop("poster_hand_washing", desc="hand washing poster in a clip frame", mount="wall", surface="paper", gi="dynamic")
def ph(p): p.box((.44, .010, .61), (0, .005, 0), "plastic_grey", .002, 1); p.label("poster_hands", .425, .595, (0, .0106, 0)); [p.box((.03, .014, .012), (0, .007, s * .300), "chrome", .002, 1) for s in (-1, 1)]
@prop("poster_evacuation", desc="evacuation plan in an aluminium frame", mount="wall", surface="glass", gi="dynamic")
def pe(p): p.box((.60, .010, .43), (0, .005, 0), "plastic_dark", .001, 1); [p.box((.60, .018, .014), (0, .009, s * .208), "alu", .003) for s in (-1, 1)]; [p.box((.014, .018, .402), (s * .293, .009, 0), "alu", .003) for s in (-1, 1)]; p.label("poster_evac", .57, .405, (0, .0112, 0), mat="print_gloss")
@prop("wall_clock_0417", desc="institutional wall clock stopped at 04:17", mount="wall", gi="dynamic", surface="plastic")
def wc(p):
	r = .155; p.lathe([(r - .01, 0), (r, .004), (r, .034), (r - .006, .044), (r - .016, .046), (r - .018, .036)], "plastic_dark", rot=(-90, 0, 0), seg=48, cap0=True); p.dial("clock_face", .137, (0, .030, 0))
	for n, L, w, a, o in (("Hour", .078, .010, 30 * (4 + 17 / 60), .032), ("Minute", .112, .007, 17 * 6, .0345), ("Second", .118, .0024, 41 * 6, .037)):
		with p.push((0, o, 0), (0, -a, 0)): p.box((w, .0016, L + .02), (0, 0, L / 2 - .01), "plastic_red" if n == "Second" else "plastic_dark", 0, wear=0)
	p.cyl(.008, .010, (0, .036, 0), "plastic_dark", "Y", 12); p.lathe([(r - .017, .040), (r * .6, .0425), (.001, .0435)], "glass", rot=(-90, 0, 0), seg=36, wear=0)
def rail(p, L, ends):
	"""Vinyl-clad crash rail with handrail nose, 0.85 m centre height is up to the mapper."""
	pr = [(.0, -.07), (.018, -.07), (.026, -.045), (.034, .010), (.060, .028), (.078, .045), (.080, .062), (.066, .074), (.045, .072), (.032, .055), (.020, .045), (.0, .045)]; p.tube([(-L / 2, 0, 0), (L / 2, 0, 0)], 0, "plastic_teal", prof=pr, up=(0, 0, 1), caps=True, end=.03)
	for s in ends: p.loft([[(s * (L / 2 + dx), y * k, .0 + z * (k * .3 + .7)) for y, z in pr][::s] for dx, k in ((0, 1.02), (.03, 1.0), (.05, .8), (.056, .4))], "plastic_grey")
	[p.box((.004, .001, .09), (x, .030, -.03), "plastic_dark", 0, 1) for x in ()]; p.col((L, .08, .15), (0, .04, 0), "plastic")
for _l, _e, _n in ((2.0, (), "200"), (1.0, (), "100"), (2.0, (-1, 1), "200_ends"), (1.0, (-1, 1), "100_ends")): prop("handrail_" + _n, desc="vinyl corridor handrail %.0f m%s; origin on the wall" % (_l, " with end caps" if _e else ", tiles end to end"), mount="wall", surface="plastic")(lambda p, l=_l, e=_e: rail(p, l, e))
def bumper(p, L): p.tube([(-L / 2, 0, 0), (L / 2, 0, 0)], 0, "plastic_grey", prof=[(y, z) for y, z in ((0, -.10), (.012, -.10), (.024, -.085), (.030, -.05), (.030, .05), (.024, .085), (.012, .10), (0, .10))], up=(0, 0, 1)); p.col((L, .03, .20), (0, .015, 0), "plastic")
prop("wall_bumper_200", desc="wall protection rail, 0.2 m high, 2 m, tiles", mount="wall", surface="plastic")(lambda p: bumper(p, 2.0))
prop("corner_guard", desc="vinyl corner guard 1.2 m for outside corners; origin at the corner on the floor", mount="wall", surface="plastic", gi="dynamic")(lambda p: p.prism([(0, 0), (.055, 0), (.055, .0), (.055, -.0025), (-.0, -.0025), (-.0025, 0), (-.0025, .055), (0, .055)], 1.2, (0, 0, .66), (90, 0, 0), "plastic_grey", .0008, 1))
@prop("sanitiser_dispenser", desc="wall dispenser for hand sanitiser", mount="wall", gi="dynamic", surface="plastic")
def sd(p): p.box((.12, .095, .24), (0, .0475, 0), "plastic_white", .014, 3); p.label("sanitiser", .088, .11, (0, .0956, .035)); p.box((.09, .05, .025), (0, .085, -.105), "plastic_teal", .008, 2); p.cyl(.006, .02, (0, .06, -.13), "plastic_dark", seg=8); p.box((.02, .003, .06), (-.047, .0955, .03), "lens", .001, 1)
@prop("sharps_box", desc="yellow sharps container with bracket", mount="wall", gi="dynamic", surface="plastic")
def sb(p): p.box((.16, .006, .10), (0, .003, -.02), "steel_dull", .002, 1); p.box((.17, .12, .22), (0, .068, 0), "plastic_yellow", .012, 3, taper=(1.06, 1.06)); p.box((.186, .133, .035), (0, .068, .115), "plastic_red", .010, 3); p.box((.10, .05, .012), (0, .068, .136), "plastic_dark", .003, 1); p.label("sharps", .115, .138, (0, .1312, -.005), (1.9, 0, 0))
@prop("waste_bin_pedal", desc="steel pedal bin 45 l", gi="dynamic", surface="metal", mass=5)
def wb(p):
	p.lathe([(.165, 0), (.168, .004), (.168, .035), (.160, .040), (.160, .50), (.166, .505), (.166, .52)], "steel", seg=28, cap0=True); p.lathe([(.170, .515), (.172, .52), (.170, .545), (.150, .575), (.09, .595), (.002, .600)], "steel", seg=28, cap0=True); p.box((.07, .08, .012), (0, .19, .025), "plastic_dark", .004); p.tube([(-.05, -.165, .50), (-.05, -.20, .52), (.05, -.20, .52), (.05, -.165, .50)], .006, "plastic_dark", .015, 6); p.label("sharps", .12, .145, (0, .1622, .33), bend=.1605)
@prop("waste_bin_yellow", desc="clinical waste bin with a flap lid and yellow liner", surface="plastic")
def wb2(p):
	p.rloft(.44, .40, .05, [(0, .035), (.006, .028), (.62, .004), (.66, 0), (.665, .004)], "plastic_yellow"); p.rloft(.46, .42, .055, [(.645, .004), (.65, 0), (.70, 0), (.735, .02), (.745, .06)], "plastic_yellow"); p.rloft(.475, .435, .06, [(.628, .008), (.652, -.002), (.656, .004)], "poly_yellow", cap0=False, cap1=False); p.box((.14, .06, .02), (0, .20, .05), "plastic_dark", .006); p.label("sharps", .20, .24, (0, .1905, .38), (2.6, 0, 0)); p.col((.46, .42, .74), (0, 0, .37))
