"""TERN 9, compact automatic. A slim faceted tube from receiver to end cap, leaning magazine, folding wire stock."""
from hs import *
from parts import *
BZ, SZ = 77.0, 145.0
def build():
    w = Weapon("tern9", 620); R = 19.6
    rc = ext(csec(31, 55, 101, (7, 10), 1.2), -58, 134, 1.4); spine = ext(csec(23, 98, 106, 1.6, 0), -56, 132, .7)
    cut(rc, pocket(P((50, 66, 2.4), (100, 66, 2.4), (107, 88, 2.4), (57, 88, 2.4)), side(15.5), 13, .7, "cavity"))
    lr = prism(P((34, 79.8, 2), (122, 79.8, 2), (122, 90.2, 2), (34, 90.2, 2)), 2, -15.6, .7); cut(lr, prism(P((40, 82.5, 2), (118, 82.5, 2), (118, 87.5, 2), (40, 87.5, 2)), 9, -15, 0)); fuse(rc, lr); rim = prism(P((43, 63, 2.4), (106, 63, 2.4), (115, 91, 2.4), (52, 91, 2.4)), 3, 15.4, .8); cut(rim, prism(P((50, 66, 2.4), (100, 66, 2.4), (107, 88, 2.4), (57, 88, 2.4)), 20, 15, 0)); fuse(rc, rim)
    cut(rc, pocket(P((40, 82.5, 2), (118, 82.5, 2), (118, 87.5, 2), (40, 87.5, 2)), side(15.5, -1), 9, .5, "cavity"))
    for s in (1, -1): cut(rc, pocket(P((-50, 63, 2), (24, 63, 2), (32, 77, 2), (-50, 77, 2)), side(15.5, s), 1.0, .5))
    lo = prism(P((-58, 57), (-58, 46), (-42, 42, 3), (92, 42), (96, 57)), 28, c=1.1)
    # magazine housing leaning forward along the house angle
    L = math.tan(math.radians(10)); mw = prism(P((84, 58), (86, 38), (92, 12, 1.5), (134, 16, 1.5), (134, 40), (136, 58)), 31, c=2.0); lip = prism(P((90.6, 18), (92.2, 9, 1.2), (136.8, 13.4, 1.2), (136, 22)), 33.5, c=1.3)
    well = prism(P((96.5, 0), (131.5, 0), (131.5 - L * 70 + 6, 70), (96.5 - L * 70 + 6, 70)), 23.6, c=.8, mat="cavity"); fuse(mw, lip); cut(mw, well, *[pocket(P((97, 25, 1.8), (127, 28, 1.8), (124, 46, 1.8), (94, 46, 1.8)), side(15.5, s), .8, .5) for s in (1, -1)])
    guard = prism(P((24, 44), (18, 20), (30, 15.5, 3), (76, 15.5, 6), (90, 30), (92, 44)), 13, c=1.9); cut(guard, through(P((30, 60), (29.5, 27, 4), (36, 20.4, 5), (73.5, 20.4, 5), (84, 34, 3), (85, 60)), 6.5, 1.0)); cut(lo, through(P((31, 30), (31, 43.5, 1), (84, 43.5, 1), (84, 30)), 14, .7))
    # sound suppressor: faceted body, collar, end cap
    sup = lathe([(128, R - 1), (129, R), (322, R), (324, R - 1.6), (326, R - 1.6), (328, R), (374, R), (380, R - 3.4), (381.5, R - 5)], 16, (0, 0, BZ), mat="black", a0=11.25)
    cut(sup, lathe([(352, 5.4), (377, 5.4), (381.6, 8.4), (395, 8.4)], 24, (0, 0, BZ), mat="cavity"))
    for i in range(8): t = math.radians(22.5 + i * 45); cut(sup, xf(pocket(P((334, -3.2, 3), (366, -3.2, 3), (366, 3.2, 3), (334, 3.2, 3)), Matrix.Identity(4), 1.3, .5, "black", out=6), frame((R * math.cos(t) * .985, 0, BZ + R * math.sin(t) * .985), (0, 1, 0), (-math.sin(t), 0, math.cos(t))) if False else frame((R * math.cos(t) * .985, 0, BZ + R * math.sin(t) * .985), (0, 1, 0), np.cross((math.cos(t), 0, math.sin(t)), (0, 1, 0)))))
    # polymer fore-end around the first half
    hs = [(130, csec(45, 50, 99, (11, 13), (12, 12))), (264, csec(45, 50, 99, (11, 13), (12, 12)))]; fe = loft(hs, "poly", 1.6, 1.6)
    cut(fe, prism(P((262, 30), (280, 30), (280, 104), (268, 104), (250, 62), (238, 40)), 60, c=0, mat="poly"), lathe([(100, R + .7), (300, R + .7)], 16, (0, 0, BZ), mat="cavity", a0=11.25))
    for y in [152 + i * 30 for i in range(4)]: cut(fe, through(slot(y, 77, 17, 13, 30, 2.6), 22.5, .9, "poly"))
    for s in (1, -1):
        for y in [150 + i * 30 for i in range(3)]:
            c = pocket(slot(y, 0, 15, 6.5, 30, 2.2), frame((16.5, 0, 56), (0, 1, 0), (1, 0, 1)), 9, .6, "poly", out=6); cut(fe, c if s > 0 else xf(c, Matrix.Diagonal((-1, 1, 1, 1))))
    stop = prism(P((240, 52), (244.5, 41, 2.5), (252, 39.5, 2.5), (258, 52)), 19, c=2.2, mat="poly")
    fspine = ext(csec(23, 96, 106, 1.6, 0), 130, 258, .7, "alu")
    bl = [rc, spine, lo, mw, guard, std_grip(), sup, fe, stop, fspine, *rail(-54, 256, 110)]
    bl += [pin((s * 14, y, 50), (s, 0, 0)) for y in (-38, 70) for s in (1, -1)] + [screw((s * 22.5, 140, 66), (s, 0, 0), 2.3, .9) for s in (1, -1)] + [socket((s * 15.5, -44, 88.5), (s, 0, 0), 4.2, 1.1) for s in (1, -1)]
    bl += [fence(15.5, 78, 49.5, s) for s in (1, -1)] + mag_button(15.5, 78, 49.5) + [prism(P((92, 52, 2), (106, 52, 2), (109, 62, 2), (104, 69, 2), (95, 69, 2)), 3, -16.4, .8, "steel")]
    # hinge block and wire stock
    bl.append(ext(csec(27, 47, 99, (6, 8), 3), -66, -57, 1.1, "steel")); w.node("Body", bl)
    bolt = ext(csec(19, 66.5, 89.5, 3, 3), 40, 110, .8, "steel"); cut(bolt, *serrations([66 + 6 * i for i in range(5)], 69, 78, 9.5, .7, 2.2, 25, 1)); w.node("Bolt", move(bolt, 4.6), (0, 74, BZ))
    ch = [prism(P((106, 82.9), (117, 82.9), (117, 87.1), (106, 87.1)), 12, -15, .4, "steel"), lathe([(0, 5.0), (.8, 5.7), (12.5, 5.7), (13.5, 4.8)], 8, (-20.4, 111.5, 85), (-1, 0, 0), "steel", 22.5)]; w.node("ChargingHandle", ch, (-15, 111.5, 85))
    w.node("Trigger", trigger(), TRIG_PIVOT); w.node("Selector", selector(14, 6, 47.8), (0, 6, 47.8)); magazine(w, stick_mag((113 - 1.5, 52), 33.5, 22, 176, 10), (0, 111.5, 52))
    hb = [ext(csec(27, 47, 99, (6, 8), 3), -84, -67.4, 1.2), lathe([(47, 4.6), (47.8, 5.6), (63.6, 5.6), (64, 5.0), (64.4, 5.6), (81, 5.6), (81.4, 5.0), (81.8, 5.6), (98.2, 5.6), (99, 4.6)], 22, (-13, -66.4, 0), (0, 0, 1), "steel")]
    cut(hb[0], pocket(P((-8, 53, 2), (8, 53, 2), (8, 73, 2), (-8, 73, 2)), frame((0, -84, 0), (1, 0, 0), (0, 0, 1)), 5, .9, "cavity"), pocket(P((-80, 62, 1.6), (-72, 62, 1.6), (-72, 73, 1.6), (-80, 73, 1.6)), side(13.5), 3, .6, "cavity")); hb += [prism(P((-79.3, 62.7, 1.2), (-72.7, 62.7, 1.2), (-72.7, 72.3, 1.2), (-79.3, 72.3, 1.2)), 4, 11.8, .6, "steel"), lathe([(-2, 6.4), (1.0, 6.4), (1.6, 5.8)], 28, (-9, -83, 84), (0, -1, 0), "steel"), lathe([(-2, 6.4), (1.0, 6.4), (1.6, 5.8)], 28, (9, -83, 84), (0, -1, 0), "steel"), *[screw((x, -84, 92.6), (0, -1, 0), 1.7, .3) for x in (-4, 4)], prism(P((-83, 55, 1), (-80, 55, 1), (-80, 71, 1), (-83, 71, 1)), 12, 0, .8, "steel")]
    wire = [tube([(s * 9, -76, 84), (s * 9, -196, 92), (s * 9, -226, 78), (s * 9, -230, -14), (s * 9, -216, -24)] + ([(0, -216, -24)] if True else []), 3.6, 14, "black", 16, 5) for s in (1, -1)] + [cyl((-9, -140, 88.2), (1, 0, 0), 18, 3, 0, 12, "black")]
    pad = prism(P((-223, 92, 4), (-236, 86, 6), (-239, -16, 6), (-222, -24, 4), (-222.5, 0)), 32, c=4.0, mat="rubber", seg=2); cut(pad, *[ext(csec(60, z, z + 2.4), -250, -235.4, 0, "rubber") for z in np.arange(-6, 76, 7.6)])
    w.node("Stock", hb + wire + [pad], (0, -67, 72), scale=.8)
    w.text("Body", "L", (-44, 71.4), 4.0, "< NORDKANT", .14, "white"); w.text("Body", "L", (-44, 66), 2.3, "TERN 9", .12, "white"); w.text("Body", "R", (-44, 71.4), 2.3, "KAL 9 NK", .12); w.text("Body", "R", (-44, 66), 2.3, "NR T9-040912", .13); fire_marks(w, 14, 6, 47.8, 3)
    w.stipple("Body", "RL", grip_panel(), 1.6, .30); w.text("Body", "R", (270, 74.6), 3.4, "NK-D9", .12, "white"); w.text("Body", "L", (270, 74.6), 3.4, "NK-D9", .12, "white")
    for y in (-19, 21, 111, 151, 191, 231): w.text("Body", "L", (y - 1.5, 102.2), 1.9, str((y + 59) // 10), .08, "white")
    w.worn((0, 114, 14, 26, .7), (-26, 111, 85, 15, .9), (0, 382, 77, 26, .6), (0, 78, 49, 24, .5), (0, 6, 50, 24, .7), (15, 78, 77, 34, .5), (0, 58, 32, 16, .8), (0, 55, 17, 28, .55), (0, -72, 72, 28, .5), (0, 85, -120, 30, .6))
    w.marker("Muzzle", (0, 382, BZ)); w.marker("Eject", (16, 78, 78)); w.marker("MagWell", (0, 111.5, 52), (0, math.cos(math.radians(10)), math.sin(math.radians(10))), (0, -math.sin(math.radians(10)), math.cos(math.radians(10)))); w.marker("LightMount", (25.5, 270, 101.5)); w.marker("SightLine", (0, 40, SZ)); grip_markers(w); support(w, (0, 196, 50), "under")
    w.attach += [dict(node="Sight", src="reflex", pos=(0, 62, 110)), dict(node="Light", src="light", pos=(12.0, 224, 101.5))]
    w.meta.update(bolt_travel=.060, trigger_deg=14.0, mag_drop=(0, -.26, .04), hand_pose_r="rifle_grip", hand_pose_l="handguard", sight_height=(SZ - BZ) / 1000, colour_scheme="graphite"); return w
