"""Shared optics and light, own texture set. Origin of every sight: centre of its clamp on the rail top (z = 0 at the rail top)."""
from hs import *
AX = 35.0   # optical axis above the rail top
def clamp(l, w=24, h=9):
    a = ext(csec(w + 6, -5.2, h, (4, 3), (2, 2)), -l / 2, l / 2, 1.2); cut(a, ext(csec(21.4, -9, .15), -l, l, 0)); return a
def enclosed():
    """SKARV: small enclosed sight, faceted body on a riser."""
    L = 46; sec = P((-17, AX - 13.5, -5), (17, AX - 13.5, -5), (17, AX + 15, -7), (-17, AX + 15, -7)); a = loft([(-L / 2, offset(sec, -.6)), (-L / 2 + 5, sec), (L / 2 - 7, sec), (L / 2, offset(sec, -1.2))], "alu", 1.0, 1.0)
    win = P((-12.4, AX - 9.6, 3.5), (12.4, AX - 9.6, 3.5), (12.4, AX + 10.6, 5.5), (-12.4, AX + 10.6, 5.5)); f = lambda q: q[:, [0, 1]]
    c = rings([_y(offset(win, i), y) for y, i in [(-40, 1.6), (-L / 2, 1.6), (-L / 2 + 1.6, 0), (L / 2 - 1.6, 0), (L / 2, 1.6), (40, 1.6)]], "cavity"); cut(a, c)
    # hood over the front, riser, clamp
    ris = loft([(-19, csec(24, 5, AX - 12, 2, 2)), (19, csec(24, 5, AX - 12, 2, 2))], "alu", 1.5, 1.5); cut(ris, through(P((-12, 11, 2), (6, 11, 2), (12, 18.5, 2), (-6, 18.5, 2)), 12, .9)); cl = clamp(38)
    parts = [a, ris, cl]
    # turrets: top cap and right cap, brightness dial on the left
    parts += [lathe([(-3, 6), (1.5, 6), (2.1, 5.4)], 28, (0, -3, AX + 15), (0, 0, 1), "alu"), lathe([(-3, 6), (1.5, 6), (2.1, 5.4)], 28, (17, -3, AX + 3), (1, 0, 0), "alu")]
    cut(parts[-1], box(19.4, -3, AX + 3, 1.6, 9, 1.5, 0, "cavity")); cut(parts[-2], ext(csec(9, AX + 16.4, AX + 19), -3.7, -2.2, 0, "cavity"))
    dial = lathe([(-3, 8.2), (4.0, 8.2), (4.8, 7.4)], 36, (-17, -2, AX - 1), (-1, 0, 0), "alu"); cut(dial, *[lathe([(-.2, .75), (9, .75)], 8, (-17, -2 + 8.5 * math.cos(t), AX - 1 + 8.5 * math.sin(t)), (-1, 0, 0)) for t in np.arange(18) * math.pi / 9]); parts.append(dial)
    parts += [screw((-15, y, 1.5), (-1, 0, 0), 3.6, 2.6) for y in (-10, 10)] + [prism(P((-16, -3, 1), (16, -3, 1), (16, 4.5, 1), (-16, 4.5, 1)), 4, 15.5, 1.2, "steel")]
    glass = [("GlassFront", L / 2 - 5, 1), ("GlassRear", -L / 2 + 3, 1)]
    return parts, [(n, rings([_y(offset(win, .4), y), _y(offset(win, .4), y + 1.0)], "glass")) for n, y, _ in glass]
def reflex():
    """GLIMT: compact open reflex on a riser plate."""
    base = plate(P((-14.5, -24, -3), (14.5, -24, -3), (14.5, 24, -5), (-14.5, 24, -5)), 14, AX - 11.5, 1.2); ris = ext(csec(22, 5, 15, 0, 2), -20, 20, 1.2); cut(ris, through(P((-11, 8.2, 1.2), (7, 8.2, 1.2), (10, 12.8, 1.2), (-8, 12.8, 1.2)), 11, .6))
    prof = P((6, AX - 13), (21, AX - 13), (21, AX + 9, 2), (17, AX + 14.5, 2), (9.5, AX + 14.5, 1.5)); hood = prism(prof, 31, c=2.6, seg=2)
    win = P((-11.6, AX - 9.0, 2.5), (11.6, AX - 9.0, 2.5), (11.6, AX + 11.0, 5), (-11.6, AX + 11.0, 5)); cut(hood, rings([_y(offset(win, i), y) for y, i in [(-10, 1.0), (7, 1.0), (13, 0), (19.6, 0), (21, 1.4), (40, 1.4)]], "cavity"))
    emit = box(0, -7, AX - 11.2, 7, 7, 3, .8, "black"); cut(emit, lathe([(1.5, 1.3), (6, 1.3)], 12, (0, -7, AX - 11.2), (0, 0, 1), "cavity"))
    parts = [base, ris, hood, clamp(36), emit, prism(P((-20, AX - 12.5), (8, AX - 12.5), (8, AX - 6), (2, AX - 8), (-20, AX - 10.5)), 2.6, 13, .6), prism(P((-20, AX - 12.5), (8, AX - 12.5), (8, AX - 6), (2, AX - 8), (-20, AX - 10.5)), 2.6, -13, .6)]
    parts += [screw((-15, y, 1.5), (-1, 0, 0), 3.4, 2.4) for y in (-9, 9)] + [lathe([(-2, 2.6), (.9, 2.6), (1.3, 2.2)], 16, (-14.5, y, AX - 15.5), (-1, 0, 0), "rubber") for y in (-12, -4)] + [screw((x, -18, AX - 11.5), (0, 0, 1), 1.9, .05) for x in (-9, 9)]
    return parts, [("Glass", rings([_y(offset(win, .3), 15.2), _y(offset(win, .3), 16.6)], "glass"))]
def micro():
    """Pistol reflex; origin at the slide cut, z = 0 is the cut plane."""
    a = 10.5; base = plate(P((-11, -21, -3), (11, -21, -3), (11, 20, -3), (-11, 20, -3)), 0, 4.6, .8); hood = prism(P((4, 0), (18.5, 0), (18.5, 14, 2), (15.5, 20.6, 1.6), (9.5, 20.6, 1.2)), 26, c=2.0, seg=2)
    win = P((-10, 4.2, 2), (10, 4.2, 2), (10, 17.6, 4.5), (-10, 17.6, 4.5)); cut(hood, rings([_y(offset(win, i), y) for y, i in [(-10, .8), (6, .8), (11, 0), (17.4, 0), (18.5, 1.1), (40, 1.1)]], "cavity"))
    emit = box(0, -6, 5.4, 6, 6, 2.6, .6, "black"); cut(emit, lathe([(0.8, 1.1), (6, 1.1)], 12, (0, -6, 5.4), (0, 0, 1), "cavity")); rib = prism(P((-21, 2), (-14, 2), (-14, 7.4, 1), (-20, 6.4, 1)), 22, c=.8); cut(rib, ext(P((-2.0, 9), (2.0, 9), (2.0, 4.6), (-2.0, 4.6)), -30, -10, 0))
    parts = [base, hood, emit, rib] + [prism(P((-15, 3), (6, 3), (6, 9), (1, 6.5), (-15, 5.6)), 2, s * 10, .5) for s in (1, -1)] + [screw((x, -11.5, 4.6), (0, 0, 1), 1.9, .05) for x in (-6.5, 6.5)] + [lathe([(-2, 2.2), (.8, 2.2), (1.2, 1.8)], 16, (-13, 10, z), (-1, 0, 0), "rubber") for z in (7.5,)]
    return parts, [("Glass", rings([_y(offset(win, .3), 13), _y(offset(win, .3), 14.2)], "glass"))]
def iron_rear():
    """Folded low-profile aperture; stands up only on weapons that use it."""
    b = clamp(24, 22, 5); leaf = prism(P((-11, 4), (11, 4), (11, 8.4, 2), (-7, 9.4, 2)), 16, c=1.2, mat="steel"); cut(leaf, pocket(P((-3.5, -4, 1.5), (3.5, -4, 1.5), (3.5, 6, 1.5), (-3.5, 6, 1.5)), frame((0, 0, 8.7), (1, 0, 0), (0, 1, 0)), 2.6, .5))
    return [b, leaf, *[screw((s * 14, 4, 1.4), (s, 0, 0), 2.6, 1.4) for s in (1, -1)]], []
def iron_front():
    b = clamp(24, 22, 5); leaf = prism(P((-11, 4), (11, 4), (10, 8.6, 2), (-10, 8.6, 2)), 14, c=1.2, mat="steel"); ears = [prism(P((-9, 5), (6, 5), (3, 11, 1.5), (-6, 11, 1.5)), 2.6, s * 7, .6, "steel") for s in (1, -1)]
    return [b, leaf, *ears, *[screw((s * 14, 4, 1.4), (s, 0, 0), 2.6, 1.4) for s in (1, -1)]], []
def light():
    """LYKT: slim light on the right flank. Origin on the handguard surface, body along +y, lens at y = 45."""
    X = 13.5; b = lathe([(-44, 9), (-42.6, 10.4), (12, 10.4), (20, 12.6), (43, 12.6), (44.5, 11.6)], 12, (X, 0, 0), mat="alu", a0=15); cut(b, lathe([(38, 9.6), (43.4, 10.6), (60, 10.6)], 32, (X, 0, 0), mat="cavity"))
    for a0 in range(6): pass
    cut(b, *[lathe([(30 + i * 3.4, 13.4), (30.9 + i * 3.4, 11.7), (31.8 + i * 3.4, 13.4)], 12, (X, 0, 0), a0=15) for i in range(0)])
    mt = [box(3.2, 0, 0, 8.5, 40, 12, 1.2), box(1.0, 0, 0, 4, 46, 15, 1.2)]; cap = lathe([(-52, 6.8), (-51, 7.8), (-43, 7.8), (-42.5, 7)], 24, (X, 0, 0), mat="rubber")
    lens = lathe([(39.5, 9.4), (40.3, 9.4)], 32, (X, 0, 0), mat="lens"); return [b, *mt, cap, lens, *[screw((5, y, 6), (0, 0, 1), 2.6, .6) for y in (-13, 13)]], []
KINDS = dict(enclosed=enclosed, reflex=reflex, micro=micro, iron_rear=iron_rear, iron_front=iron_front, light=light)
from hs import _y
def place(w):
    """Preview only: puts the attachments on the weapon as extra nodes."""
    from preview import shade
    for a in list(w.attach):
        parts, glass = KINDS[a["src"]]()
        for n, g in [("", fuse(parts[0], *parts[1:]))] + glass:
            move(g, *a["pos"])
            if a.get("flip"): xf(g, Matrix.Diagonal((-1, 1, 1, 1)))
            shade(g); w.nodes[a["node"] + n] = dict(obj=g, pivot=(0, 0, 0), parent=None, scale=1); print("ATT", a["node"] + n, tris(g))
