"""KITE C, compact bullpup. One angular polymer shell, magazine behind the grip, light alloy spine."""
from hs import *
from parts import *
BZ, SZ = 80.0, 161.0
def build():
    w = Weapon("kitec", 660)
    out = P((-314, 119), (-118, 119), (152, 110), (231, 103), (245, 64), (152, 47), (110, 45), (-28, 46), (-72, 22), (-176, 1), (-300, -45), (-314, -45))
    sh = facet(out, 48, [(13, 0), (1.6, 8.2), (0, 9.8)], mat="poly2"); taper(sh, [(-314, 2.2), (-200, 0), (56, 0), (246, 3.4)])
    cut(sh, ext(csec(32, 65, 96, 8, 8), 126, 300, 0, "cavity"))
    for y in (156, 187, 218): cut(sh, through(slot(y, 79, 17, 12, 30, 2.6), 21.2, 1.4, "poly2"))
    # leaning step between the front shell and the receiver zone, repeated at the butt
    for s in (1, -1):
        cut(sh, pocket(P((-296, 40, 4), (-204, 40, 4), (-176, 88, 4), (-296, 88, 4)), side(23.0, s), 1.8, 1.0, "poly2")); cut(sh, pocket(P((-296, 20, 3), (-236, 20, 3), (-213, 33, 3), (-296, 33, 3)), side(23.0, s), 1.8, 1.0, "poly2"))
        cut(sh, pocket(P((48, 54, 2.5), (128, 57, 2.5), (133.5, 70, 2.5), (57, 70, 2.5)), side(23.4, s), 1.0, .6, "poly2"))
        cut(sh, *[pocket(slot(y, 101.5, 13, 3.2, 30, 1.2), side(20.5, s), 6, .5, "cavity") for y in ()])
        cut(sh, *[pocket(P((y - 1.6, 9 - .30 * (y + 262), .8), (y + 1.6, 9 - .30 * (y + 262), .8), (y + 1.6 + 5, 9 - .30 * (y + 262) + 12, .8), (y - 1.6 + 5, 9 - .30 * (y + 262) + 12, .8)), side(22.9, s), 1.6, .7, "poly2") for y in (-286, -278, -270, -262, -254, -246)])
    # magazine housing
    mw = facet(P((-80, 42), (-84, 5), (-164, -3), (-170, 42)), 40, [(4, 0), (.9, 2.6), (0, 3.4)], mat="poly2"); fl = prism(P((-90, -9), (-158, -15), (-154, 5), (-92, 9)), 32, c=2.4, mat="poly2"); well = prism(P((-94, -24), (-153.5, -24), (-149, 70), (-90, 70)), 25, c=1, mat="cavity"); fuse(sh, mw); cut(sh, fl, well)
    # ejection side: alloy frame with the port, mirrored blank plate on the left
    fr = prism(P((-160, 60, 3), (-66, 60, 3), (-46, 98, 3), (-140, 98, 3)), 49.4, c=1.0, mat="alu"); fuse(sh, fr); cut(sh, pocket(P((-147, 66.5, 3), (-80, 66.5, 3), (-67, 91, 3), (-134, 91, 3)), side(24.7), 18, .9, "cavity")); cut(sh, pocket(P((-151, 64, 2), (-71, 64, 2), (-55, 94, 2), (-135, 94, 2)), side(24.7, -1), .7, .4, "alu"))
    cut(sh, pocket(P((62, 83.6, 2.2), (142, 81, 2.2), (142, 87.0, 2.2), (62, 89.6, 2.2)), side(21.6, -1), 9, .7, "cavity"))
    # spine and rail
    sp = facet(P((-152, 109), (214, 99), (206, 118), (200, 121.6), (-104, 121.6)), 25, [(1.2, 0), (0, 1.2)]); cut(sp, *[through(slot(y, 114.0, 22, 5.0, 30, 1.6), 12.5, .6) for y in (-64, 176)])
    guard = prism(P((24, 47), (16, 18), (30, 11.5, 4), (80, 11.5, 8), (126, 37), (124, 48)), 17, c=2.6, mat="poly2", seg=2); cut(guard, through(P((31, 60), (29.5, 26, 4), (37, 17, 5), (76, 17, 7), (104, 34, 5), (104, 44, 2), (96, 60)), 8.5, 1.5, "poly2")); cut(sh, through_z(P((32, -5.2, 0), (104, -5.2, 0), (104, 5.2, 0), (32, 5.2, 0))[:, ::-1], 40, 49, 0, "poly2"))
    cheek = facet(P((-306, 117), (-150, 117), (-156, 122.6), (-300, 122.6)), 28, rounding(3, 4, 3), mat="rubber"); pad = prism(P((-311, 118, 3), (-329, 116, 5), (-329, -36, 6), (-311, -46, 3)), 42, c=4.5, mat="rubber", seg=2); cut(pad, *[ext(csec(60, z, z + 2.6), -340, -326.4, 0, "rubber") for z in np.arange(-24, 108, 8.6)])
    # barrel, alloy nose, muzzle device
    nose = loft([(226, ngon(18.6, 8, 0, BZ, 22.5)), (247, ngon(18.6, 8, 0, BZ, 22.5)), (258, ngon(14.6, 8, 0, BZ, 22.5))], "alu", .8, 1.2); brl = lathe([(110, 9.2), (268, 9.2)], 28, (0, 0, BZ), mat="steel")
    mz = lathe([(259, 11), (260, 12.8), (276, 12.8), (276.8, 11.8), (279, 11.8), (279.8, 12.8), (320, 12.8), (331, 10.4), (332, 9.6)], 28, (0, 0, BZ), mat="steel"); cut(mz, lathe([(274, 7.2), (327, 7.2), (332.02, 8.6), (340, 8.6)], 24, (0, 0, BZ), mat="cavity"))
    for k in range(4): d = Vector((math.cos(math.radians(45 + 90 * k)), 0, math.sin(math.radians(45 + 90 * k)))); cut(mz, pocket(slot(300, 0, 28, 5.6, 30, 2.0), frame((d.x * 12.6, 0, BZ + d.z * 12.6), (0, 1, 0), np.cross(d, (0, 1, 0))), 9, .5, "steel", out=5))
    bl = [sh, sp, *rail(-102, 200, 126), guard, std_grip(50, "poly2", 31), cheek, pad, nose, brl, mz]
    bl += [cut(lathe([(-2, 4.2), (.25, 4.2), (.5, 3.9)], 24, (s * x, y, z), (s, 0, 0), "steel"), lathe([(-1.2, 1.9), (3, 1.9)], 6, (s * x, y, z), (s, 0, 0), "cavity")) for s in (1, -1) for x, y, z in ((24, 30, 58), (24, -38, 58), (23.2, -190, 26), (22.3, 142, 58))]
    bl += [socket((s * 21.0, -284, 64), (s, 0, 0), 4.6, .8) for s in (1, -1)]
    # magazine paddle behind the guard, bolt catch behind the well
    pd = prism(P((-78, 5, 2), (-64, 16, 2), (-58, 31, 1.5), (-78, 31, 1.5)), 28, c=1.4, mat="black"); cut(pd, *serrations([-73, -69, -65], 12, 24, 14, .7, 1.8, 20)); bl.append(pd); bl.append(prism(P((-196, 2), (-178, 6), (-178, -4, 2), (-190, -8, 2)), 17, c=1.4, mat="black"))
    w.node("Body", bl)
    bolt = ext(csec(20, 67.6, 90.4, 3, 3), -160, -66, .8, "chrome"); cut(bolt, *serrations([-122 + 6 * i for i in range(6)], 70, 78, 10, .7, 2.2, 25, 1), pocket(P((-140, 82, 1.5), (-90, 82, 1.5), (-90, 86.5, 1.5), (-140, 86.5, 1.5)), side(10), 1.2, .4, "steel")); w.node("Bolt", move(bolt, 10.2), (0, -112, BZ))
    ch = [prism(P((126, 81.6), (138, 81.2), (138, 86.4), (126, 86.8)), 14, -20, .4, "steel"), prism(P((121, 77.5, 2), (140, 77.5, 2), (145, 90.5, 2), (126, 90.5, 2)), 10.5, -29.2, 1.8, "alu")]; cut(ch[1], *serrations([128.4, 132.6, 136.8], 80, 88, 34.4, .8, 2.0, 18, -1)); w.node("ChargingHandle", ch, (-20, 132, 84.0))
    w.node("Trigger", trigger(), TRIG_PIVOT); w.node("Selector", selector(24, 2, 58), (0, 2, 58)); magazine(w, rifle_mag((-123.4, 40), 52, 22.6, 136, 330, "poly", 3), (0, -123.4, 40))
    w.text("Body", "L", (-133, 81.5), 5.4, "KITE C", .14, "white"); w.text("Body", "L", (-140, 73), 2.4, "NORDKANT  KAL 5,6 NK", .12, "white"); w.text("Body", "R", (-288, 74), 4.2, "< NORDKANT", .14); w.text("Body", "R", (-288, 66), 2.4, "NK VAPENVERK TROMSØ", .12); w.text("Body", "R", (-288, 61), 2.6, "NR KC-118306", .13); fire_marks(w, 24, 2, 58, 3)
    w.stipple("Body", "RL", grip_panel(), 1.6, .30); w.stipple("Body", "RL", P((51, 55, 2), (126, 58, 2), (130, 69, 2), (58.5, 69, 2)), 1.6, .28, .1)
    for sd in "LR": w.groove("Body", sd, [(-20, 47), (-34, 70), (-34, 112)], .9, .45); w.groove("Body", sd, [(126, 49), (142, 74), (142, 108)], .9, .45); w.groove("Body", sd, [(-176, 4), (-182, 34), (-164, 66), (-164, 116)], .9, .45)
    for y in (-67, -27, 13, 93, 133, 173): w.text("Body", "L", (y - 1.5, 117.0), 1.9, str((y + 107) // 10), .08, "white")
    w.worn((0, -124, 0, 30, .7), (-32, 132, 84, 18, .9), (0, 332, 80, 26, .6), (0, 2, 58, 24, .7), (24, -108, 78, 40, .55), (0, 58, 32, 16, .8), (0, -70, 18, 18, .8), (0, 60, 13, 30, .5), (0, -320, -40, 30, .6))
    w.marker("Muzzle", (0, 332, BZ)); w.marker("Eject", (25, -104, 80)); w.marker("MagWell", (0, -123.4, 40)); w.marker("LightMount", (26.5, 174, 114.5)); w.marker("SightLine", (0, 22, SZ)); grip_markers(w); support(w, (0, 178, 51), "under")
    w.attach += [dict(node="Sight", src="enclosed", pos=(0, 50, 126)), dict(node="Light", src="light", pos=(13.0, 128, 114.5))]
    w.meta.update(bolt_travel=.066, trigger_deg=14.0, mag_drop=(0, -.24, .02), hand_pose_r="rifle_grip", hand_pose_l="handguard", colour_scheme="moss"); return w
