"""ORSK 12, pump shotgun. Slab steel receiver, ribbed fore-end, shell carrier on the left flank."""
from hs import *
from parts import *
BZ, SZ, TZ = 84.0, 122.0, 52.0
def shell_shape(o, d, l=60, r=10.2, hull="hull"):
    a = lathe([(0, r + .9), (1.4, r + .9), (1.8, r + .2), (15, r + .2), (15.4, r - .2)], 24, o, d, "brass"); b = lathe([(14, r - .25), (l - 2.5, r - .25), (l - 1, r - 1), (l, r - 3)], 24, o, d, hull); cut(b, lathe([(l - 2.2, r * .2), (l + 1, r * .55)], 12, o, d, hull)); cut(a, lathe([(-1, 3.0), (.5, 3.0)], 16, o, d, "cavity")); return fuse(a, b)
def build():
    w = Weapon("orsk12", 920)
    rc = ext(csec(40, 45, 108, (11, 12), 2.5), -54, 172, 1.6, "steel"); cut(rc, prism(P((-70, 30), (-30, 30), (-47, 62), (-60, 80), (-70, 80)), 60, c=0, mat="steel"))
    cut(rc, pocket(P((70, 72, 4), (142, 72, 4), (150, 97, 4), (78, 97, 4)), side(20), 17, .9, "cavity"), through_z(P((-13.5, 66, 6), (13.5, 66, 6), (13.5, 158, 3), (-13.5, 158, 3)), 45, 66, 1.4, "cavity"))
    for s in (1, -1): cut(rc, pocket(P((-34, 58, 2.5), (44, 58, 2.5), (58, 84, 2.5), (-34, 84, 2.5)), side(20, s), 1.1, .6, "steel"))
    guard = prism(P((22, 46), (16, 18), (29, 12, 3), (78, 12, 8), (98, 34), (100, 47)), 15, c=2.4, mat="poly", seg=2); cut(guard, through(P((30, 60), (28.6, 26, 4), (36, 17.4, 5), (74, 17.4, 6), (90, 36, 3), (90, 60)), 7.5, 1.4, "poly"))
    # stock: one tapering slab with a leaning lower line
    out = P((-44, 104), (-126, 101), (-300, 97), (-300, -32), (-283, -38), (-224, 6), (-150, 44), (-60, 50), (-40, 62)); st = facet(out, 39, [(9, 0), (1.6, 6.0), (0, 7.4)], mat="poly"); taper(st, [(-300, 0), (-262, 0), (-160, 3.4), (-90, 3.4), (-44, 0)])
    for s in (1, -1): cut(st, pocket(P((-284, 8, 4), (-246, 34, 5), (-212, 52, 4), (-196, 80, 4), (-284, 80, 4)), side(18.9, s), 2.4, 1.1, "poly")); cut(st, pocket(P((-176, 62, 3), (-74, 62, 3), (-62, 84, 3), (-162, 84, 3)), side(16.2, s), 1.0, .6, "poly"))
    comb = facet(P((-292, 95), (-150, 99), (-158, 103.6), (-288, 101.6)), 27, rounding(3.4, 5, 3), mat="rubber")
    pad = prism(P((-297, 98, 3), (-314, 95, 6), (-316, -26, 7), (-297, -37, 3)), 39, c=(5, 5), mat="rubber", seg=2); cut(pad, *[through(P((-311, z, 1.6), (-302, z, 1.6), (-302, z + 5, 1.6), (-311, z + 5, 1.6)), 19.5, .5, "rubber") for z in np.arange(-18, 84, 10.5)])
    # receiver hardware and rear step
    cut(rc, *[pocket(P((62, 60, 2), (150, 60, 2), (152, 67, 2), (64, 67, 2)), side(20), .9, .5, "steel")])
    # barrel, tube, clamp
    brl = lathe([(168, 13), (182, 13), (190, 11.6), (603, 11.6), (604, 11.0)], 32, (0, 0, BZ), mat="steel"); cut(brl, lathe([(500, 9.2), (602, 9.2), (604.02, 10.2), (620, 10.2)], 32, (0, 0, BZ), mat="cavity"))
    # ventilated heat cover over the barrel, slots on the house angle
    hc = lathe([(196, 16.6), (197, 17.6), (500, 17.6), (504, 16.6)], 40, (0, 0, BZ), mat="alu"); cut(hc, lathe([(150, 15.4), (540, 15.4)], 40, (0, 0, BZ), mat="alu"), box(0, 350, BZ - 12, 60, 400, 28, 0, "alu"))
    CA, SA = math.cos(math.radians(38)), math.sin(math.radians(38))
    for k in range(9):
        y = 222 + k * 32; cut(hc, through_z(P(*[(x, y + 11 + yy, 2.2) for x, yy in [(-4.2, -9), (4.2, -9), (4.2, 9), (-4.2, 9)]]), BZ + 10, BZ + 17.6, .5, "alu"))
        for s in (1, -1): c = pocket(slot(y, 0, 15, 7.4, 30, 2.2), frame((17.4 * CA, 0, BZ + 17.4 * SA), (0, 1, 0), np.cross((CA, 0, SA), (0, 1, 0))), 5, .5, "alu", out=5); cut(hc, c if s > 0 else xf(c, Matrix.Diagonal((-1, 1, 1, 1))))
    hb = [ext(csec(37, BZ - 1, BZ + 5, 0, 1.5), y0, y0 + 10, .8, "alu") for y0 in (204, 486)]
    for q in hb: cut(q, lathe([(150, 12), (540, 12)], 32, (0, 0, BZ), mat="alu"))
    tb = lathe([(168, 13.6), (176, 13.6), (177, 12.6), (556, 12.6), (557, 14.2), (578, 14.2), (582, 11), (583, 9.6)], 28, (0, 0, TZ), mat="steel"); cut(tb, *[xf(pocket(P((560, -1.2), (575, -1.2), (575, 1.2), (560, 1.2)), frame((14.1 * math.cos(a), 0, TZ + 14.1 * math.sin(a)), (0, 1, 0), np.cross((math.cos(a), 0, math.sin(a)), (0, 1, 0))), 1, .4, "steel", out=4), Matrix.Identity(4)) for a in np.arange(12) * math.pi / 6])
    cl = ext(np.array(csec(34, TZ - 14.5, BZ + 13, 9, 9)), 530, 550, 1.4, "alu"); cut(cl, through(P((536, 66.4, 1.4), (544, 66.4, 1.4), (544, 69.6, 1.4), (536, 69.6, 1.4)), 17, .5))
    fsight = prism(P((566, 92), (600, 92), (598, 100), (592, 108), (590, 121.6), (587, 121.6), (584, 104), (572, 98)), 7, c=1.0, mat="steel"); fdot = lathe([(0, 1.7), (.4, 1.7)], 16, (0, 586.6, 119.4), (0, -1, .15), "accent")
    # rear aperture between two ears on a short rail
    ra = rail(-40, 146, 113); rb = ext(csec(22, 104, 107, 1, 0), -48, 160, .7, "steel"); base = box(0, -22, 112.0, 24, 22, 6.0, 1.4, "steel"); ring = lathe([(-2.4, 7.9), (-1.6, 8.6), (1.6, 8.6), (2.4, 7.9)], 32, (0, -22, SZ), mat="steel"); cut(ring, lathe([(-6, 7.0), (-2.4, 7.0), (-1.2, 6.2), (1.2, 6.2), (2.4, 7.0), (6, 7.0)], 32, (0, -22, SZ), mat="cavity")); ears = [prism(P((-33, 113), (-11, 113), (-16, 132, 2), (-26, 132, 2)), 2.4, s * 11.4, .7, "steel") for s in (1, -1)]
    # carrier on the left flank
    cr = prism(P((30, 57, 2), (152, 57, 2), (156, 97, 3), (34, 97, 3)), 3.2, -21.6, 1, "alu"); band = prism(P((31, 68, 1), (153, 68, 1), (153, 84, 1), (31, 84, 1)), 13, -29, 2.0, "rubber"); cut(band, *[cyl((-33, 42 + 21.8 * i + 1.6, 60), (0, 0, 1), 34, 10.1, 0, 24, "rubber") for i in range(5)])
    sh = [shell_shape((-33, 42 + 21.8 * i + 1.6, 48), (0, 0, 1)) for i in range(5)]
    grp = std_grip(52)
    bl = [*hb, hc, rc, guard, st, comb, pad, brl, tb, cl, fsight, fdot, *ra, rb, base, ring, *ears, cr, band, *sh, grp, lathe([(-3, 5.2), (2, 5.2), (2.6, 4.6)], 24, (20, 84, 57), (1, 0, 0), "black")]
    bl += [pin((s * 20, y, z), (s, 0, 0), 2.6) for s in (1, -1) for y, z in ((6, 54), (56, 53))] + [lug((s * 18.5, y0 + 5, BZ + 2), (s, 0, 0), 2.4, .8) for s in (1, -1) for y0 in (204, 486)] + [screw((s * 17, 540, 60), (s, 0, 0), 2.6, 1) for s in (1, -1)] + [socket((s * 18.6, -282, -8), (s, 0, 0), 4.4, .5) for s in (1, -1)] + [screw((-23.2, y, z), (-1, 0, 0), 2.6, .8) for y, z in ((37, 61.5), (150, 92.5))]
    w.node("Body", bl)
    bolt = ext(csec(21, 71, 98.4, 5, 3), 56, 156, 1, "chrome"); cut(bolt, pocket(P((84, 81, 1), (100, 81, 1), (100, 87, 1), (84, 87, 1)), side(10.5), 1.4, .4, "steel")); w.node("Bolt", move(bolt, 7.6), (0, 106, BZ))
    # fore-end: faceted sleeve with leaning ribs
    pm = loft([(262, csec(41, 30, 76, (8, 9), (12, 12))), (270, csec(49, 27, 77, (9, 10), (14, 14))), (404, csec(49, 27, 77, (9, 10), (14, 14))), (416, csec(43, 30, 75, (8, 9), (12, 12)))], "poly", 1.4, 1.4); cut(pm, lathe([(200, 13.2), (500, 13.2)], 28, (0, 0, TZ), mat="cavity"), ext(csec(26, 66, 100), 200, 500, 0, "poly"))
    for i in range(9): y = 280 + i * 14.2; k = 9.0; cut(pm, prism(P((y - 3 - k, 20), (y + 3 - k, 20), (y + 3 + k, 72, 2), (y - 3 + k, 72, 2)), 100, 0, 0, "poly") if False else fuse(*[pocket(P((y - 2.6 - k * .9, 41), (y + 2.6 - k * .9, 41), (y + 2.6 + k * .55, 68, 2), (y - 2.6 + k * .55, 68, 2)), side(24.5, s), 2.0, 1.1, "poly") for s in (1, -1)]))
    for i in range(9): y = 268 + i * 14.2; cut(pm, prism(P((y - 1.6, 20), (y + 1.6, 20), (y + 1.6, 29), (y - 1.6, 29)), 18, 0, 0, "poly"))
    bars = [prism(P((150, 58), (300, 58), (300, 64), (150, 64)), 2.6, s * 15.4, .5, "steel") for s in (1, -1)]; w.node("Pump", [pm, *bars], (0, 338, TZ))
    w.node("Trigger", trigger(), TRIG_PIVOT); lf = plate(P((-12, 68, 3), (12, 68, 3), (12, 154, 2), (-12, 154, 2)), 49, 51.4, .6, "steel"); cut(lf, through_z(P((-4, 120, 3), (4, 120, 3), (4, 170), (-4, 170)), 49, 51.4, .5, "steel")); w.node("ShellLifter", lf, (0, 68, 50.2))
    w.node("Shell", shell_shape((0, 85, 62), (0, 1, 0)), (0, 115, 62))
    w.text("Body", "R", (-26, 74.6), 4.4, "< NORDKANT", .14, "white"); w.text("Body", "R", (-26, 68), 2.5, "ORSK 12   KAL 12", .12, "white"); w.text("Body", "R", (-26, 62.6), 2.3, "NR O12-007745", .13)
    w.text("Body", "L", (-30, 74.6), 3.8, "< NORDKANT", .14, "white"); w.text("Body", "L", (-30, 68.8), 2.5, "ORSK 12", .12, "white")
    w.stipple("Body", "RL", grip_panel(), 1.6, .30)
    for sd in "LR": w.groove("Body", sd, [(-56, 98), (-296, 91.6)], .8, .4)
    w.worn((0, 604, 84, 26, .6), (0, 338, 45, 90, .5), (0, 110, 47, 34, .85), (20, 110, 84, 40, .6), (0, 575, 52, 24, .6), (0, 58, 32, 16, .8), (0, 60, 14, 30, .5), (0, -22, 122, 18, .7))
    w.marker("Muzzle", (0, 604, BZ)); w.marker("Eject", (21, 110, 85)); w.marker("MagWell", (0, 112, 50)); w.marker("LightMount", (32, 575, 66)); w.marker("SightLine", (0, -24, SZ)); grip_markers(w); support(w, (0, 338, 27), "under")
    w.attach += [dict(node="Light", src="light", pos=(17, 540, 66))]
    w.meta.update(bolt_travel=.078, pump_travel=.088, trigger_deg=14.0, mag_drop=(0, -.2, 0), hand_pose_r="rifle_grip", hand_pose_l="pump", sight_height=(SZ - BZ) / 1000, colour_scheme="black"); return w
