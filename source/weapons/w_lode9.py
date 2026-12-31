"""LODE P9, service handgun. Tall slab slide with leaning serrations, reflex cut, squared guard."""
from hs import *
from parts import *
BZ, SZ = 69.0, 92.4
T17 = math.tan(math.radians(17))
SHEAR = Matrix(((1, 0, 0, 0), (0, 1, T17, 0), (0, 0, 1, 0), (0, 0, 0, 1)))
def build():
    w = Weapon("lode9", 200)
    # ---- frame: grip, tail, dust cover and guard from one outline each
    fr = facet(P((-34, 51), (-38, 44), (-30, 37), (30, 35), (84, 35), (92, 39.5), (150, 39.5), (153, 51)), 25, [(1.4, 0), (0, 1.4)], mat="poly")
    gp = P((-44, 47.5), (-49.5, 45, 2.5), (-32, 31, 13), (-20.5, 16, 14), (-25.5, -8, 34), (-33.5, -36, 24), (-39.5, -51.5, 2), (-38, -54.5, 1.5), (8.5, -54.5, 2), (9.5, -48, 3), (13.4, -36, 22), (21.8, -8, 26), (28.5, 14, 5), (28, 47.5), step=6); g = facet(gp, 30.4, rounding(14, 12.6, 10, 2.3), mat="poly")
    guard = prism(P((18, 40), (17, 18), (28, 11, 3), (75, 11, 5), (86.5, 20, 3), (83, 40)), 13, c=2.2, mat="poly", seg=2); cut(guard, through(P((26, 44), (24.6, 24, 4), (31, 16.4, 5), (70, 16.4, 5), (78.5, 25, 4), (76, 44)), 6.5, 1.4, "poly"), *[ext(csec(30, 10, 22, 0, 0), 83.5, 90, 0, "poly") for _ in range(0)])
    cut(guard, *[xf(box(0, 0, 0, 20, 1.3, 1.6, 0, "poly"), Matrix.Translation((0, 85.0 - .55 * 0, 23.5 + 3.0 * i))) for i in range(4)])
    cut(fr, *[through(P((102 + i * 11, 36), (107 + i * 11, 36), (107 + i * 11, 43.0, .6), (102 + i * 11, 43.0, .6)), 12.5, .5, "poly") for i in range(4)], *[pocket(P((93, 45, .8), (160, 45, .8), (160, 47.6, .8), (93, 47.6, .8)), side(12.5, s), 1.5, .4, "poly") for s in (1, -1)])
    fuse(fr, g, guard); cut(fr, xf(box(0, 0, -20, 23.6, 35.4, 90, 1.5, "cavity"), SHEAR), ext(csec(16, 47, 60), -30, 100, 0, "cavity"))
    cut(fr, xf(box(0, 0, -56, 26, 40, 5, 1.5, "poly"), SHEAR))
    # thumb shelf and controls
    for s in (1, -1): cut(fr, pocket(P((14, 20.5, 5), (31, 20.5, 5), (31, 34, 5), (14, 34, 5)), side(15.2, s), 2.2, 1.4, "poly"))
    bl = [fr] + [pin((s * 12.5, y, z), (s, 0, 0), r, .4) for s in (1, -1) for y, z, r in ((62, 40.5, 1.9), (-27, 42.5, 1.6))]
    sst = prism(P((22, 45, 1.2), (60, 45, 1.2), (60, 48.8, 1.2), (40, 48.8, 1.2), (35, 52.4, 1.2), (24, 52.4, 1.2)), 3, -13.6, .7, "black"); cut(sst, *serrations([26, 29, 32], 49.6, 53, 15.1, .5, 1.5, 10, -1)); bl.append(sst); bl += [prism(P((67, 43.4, 1.4), (80, 43.4, 1.4), (80, 48.8, 1.4), (67, 48.8, 1.4)), 2.6, s * 13.2, .7, "black") for s in (1, -1)]
    mb = lathe([(-3, 4.6), (1.9, 4.6), (2.5, 4.0)], 24, (-12.6, 22, 27.4), (-1, 0, 0), "black"); cut(mb, *[box(-15.1, 22, 27.4 + z, 1, 12, .7, 0, "black") for z in (-2, 0, 2)]); bl += [mb, lathe([(-3, 4.6), (.6, 4.6), (1.0, 4.2)], 24, (12.6, 22, 27.4), (1, 0, 0), "black")]
    bl.append(ext(csec(14.2, 44, 57.3, 1.2, 0), -36, -21, .6, "black"))      # rail and ejector block, closes the channel of the slide towards the eye
    bl.append(plate(P((-4.5, 100, 1), (4.5, 100, 1), (4.5, 132, 1), (-4.5, 132, 1)), 38.9, 40, .3, "steel")); w.node("Body", bl)
    # ---- slide
    sl = ext(csec(26.6, 51.6, 86, (6, 7.5), .6), -42, 158, 1.2, "alu2"); cut(sl, prism(P((149, 44), (170, 44), (170, 67), (162, 67)), 40, c=0, mat="alu2"), prism(P((-50, 40), (-37, 40), (-43, 60), (-50, 60)), 40, c=0, mat="alu2"), ext(csec(15, 50, 58), -60, 170, 0, "cavity"))
    # long shallow flat along the flank, broken by the serrations
    cut(sl, *[pocket(P((8, 54, 1), (104, 54, 1), (113, 77, 1), (17, 77, 1)), side(13.3, s), .7, .45, "alu2") for s in (1, -1)])
    cut(sl, *serrations([-33 + 5.6 * i for i in range(7)], 54.5, 77.5, 13.3, 1.1, 3.4, 20), *serrations([121 + 5.6 * i for i in range(5)], 54.5, 77.5, 13.3, 1.1, 3.4, 20))
    cut(sl, pocket(P((22, 66.5, 1.5), (62, 66.5, 1.5), (62, 100), (22, 100)), side(13.3), 21.8, .5, "cavity"), prism(P((-34.8, 81.2), (8.5, 81.2), (8.5, 110), (-34.8, 110)), 30, c=0, mat="alu2"))
    for s in (1, -1): cut(sl, pocket(slot(88, 76.6, 26, 6.0, 30, 1.8), side(12.6, s), 3.0, .7, "cavity"))
    # sighting plane: fine lines along the top
    cut(sl, *[ext(P((x - .5, 86.2), (x + .5, 86.2), (x, 85.5)), 64, 144, 0, "alu2") for x in (-3, -1.5, 0, 1.5, 3)])
    hood = ext(csec(17.8, 62, 85.5, (4, 5), 1), 23, 61.3, .6, "steel"); cut(hood, pocket(P((25, -2, .4), (25, 2, .4), (31, 2, .4), (31, -2, .4)), frame((0, 0, 85.5), (0, 1, 0), (-1, 0, 0)), 2, .2, "cavity")); ex = prism(P((7, 68, 1), (22, 68, 1), (22, 72.4, 1), (7, 72.4, 1)), 2, 13.0, .5, "steel")
    brl = lathe([(60, 7.2), (159.2, 7.2), (160.2, 6.2)], 28, (0, 0, BZ), mat="chrome"); cut(brl, lathe([(120, 4.4), (157.4, 4.4), (160.22, 5.6), (170, 5.6)], 24, (0, 0, BZ), mat="cavity")); cut(sl, lathe([(120, 7.7), (156, 7.7), (159, 8.8), (170, 8.8)], 28, (0, 0, BZ), mat="cavity"), lathe([(120, 4.4), (170, 4.4)], 20, (0, 0, 56.6), mat="cavity"))
    rod = lathe([(100, 4.0), (153, 4.0), (153.6, 3.4)], 20, (0, 0, 56.6), mat="steel"); fs = prism(P((146, 84), (155.5, 84), (154.5, 89.4, .6), (149, 89.4, .6)), 3.6, c=.4, mat="black"); dot = lathe([(-.5, 1.35), (.3, 1.35)], 16, (0, 148.4, 87.6), (0, -1, 0), "accent"); bp = ext(csec(17, 57, 80.4, 3, 1.5), -43, -41.4, .4, "black")
    w.node("Slide", [sl, hood, brl, rod, fs, dot, ex, bp], (0, 0, BZ)); w.node("Trigger", trigger(0, -8, -7), (0, 50, 39))
    m = [xf(box(0, 0, -4, 21.8, 32.8, 98, 2.6, "steel"), SHEAR)]; cut(m[0], *[pocket(P(*[(y + T17 * z, z, 1.4) for y, z in [(-4 - 1.5, z0 - 1.5), (-4 + 1.5, z0 - 1.5), (-4 + 1.5, z0 + 1.5), (-4 - 1.5, z0 + 1.5)]]), side(10.9, s), 2, .3, "cavity") for z0 in (28, 14, 0, -14) for s in (1, -1)])
    foot = facet(P((-41.5, -55), (-43.0, -63, 2), (9.0, -63, 3), (9.0, -55)), 28, rounding(4, 5, 3), mat="poly"); m += [foot, xf(box(0, 0, 44.6, 12.5, 25, 3.4, .8, "poly2"), SHEAR)] + [xf(box(s * 8.5, -1, 47.5, 2.2, 22, 5, .8, "steel"), SHEAR) for s in (1, -1)]; magazine(w, (m, xf(move(cartridge((0, -13, 0), 4.9, 28.5), 0, 0, 46.5), SHEAR)), (0, 0, 0))
    w.text("Slide", "L", (59, 66.5), 4.4, "< NORDKANT", .14, "white"); w.text("Slide", "L", (47, 59.6), 2.4, "LODE P9   KAL 9 NK", .12, "white"); w.text("Slide", "R", (66, 59), 2.6, "NR P9-552071", .13); w.text("Body", "R", (96, 41), 1.9, "", .1)
    w.stipple("Body", "RL", P(*[(y + T17 * z, z, 3) for y, z in [(-14.5, -44), (15, -44), (15, 6), (4, 16), (-10, 6)]]), 1.5, .30)
    w.worn((0, 160, 69, 14, .7), (0, 55, 84, 22, .5), (0, -36, 70, 18, .7), (-15, 30, 50, 12, .8), (0, 45, 28, 12, .7), (0, -16, -56, 22, .6), (0, 130, 66, 20, .55))
    ca, sa = math.cos(math.radians(17)), math.sin(math.radians(17)); w.marker("Muzzle", (0, 160, BZ)); w.marker("Eject", (14, 42, 76)); w.marker("MagWell", (0, 0, 0), (0, ca, -sa), (0, sa, ca)); w.marker("LightMount", (0, 140, 28)); w.marker("SightLine", (0, -34, SZ)); w.marker("GripR", (15, -4, 6), (0, .99, -.12), (1, 0, 0)); w.marker("GripL", (-20, 12, -8), (0, .85, -.52), (-1, 0, 0))
    w.attach += [dict(node="Sight", src="micro", pos=(0, -13, 81.2), parent="Slide")]; w.meta.update(bolt_travel=.038, trigger_deg=12.0, mag_drop=(0, -.20, .06), hand_pose_r="pistol_grip", hand_pose_l="pistol_support", colour_scheme="slate"); return w
