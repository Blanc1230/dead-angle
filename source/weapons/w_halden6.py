"""HALDEN 6, general-purpose rifle. Monolithic slotted upper, side charging handle, folding-block stock with riser."""
from hs import *
from parts import *
BZ, SZ = 78.0, 146.0
def build():
    w = Weapon("halden6", 840)
    # ---- upper: receiver section, shoulder and slotted fore-end in one piece
    up = ext(csec(37, 57, 101, (8, 11), 1.5), -62, 182, 1.6)
    fo = loft([(166, csec(44, 47, 101, (10.5, 14), (13, 13))), (176, csec(47, 44, 102, (11.5, 14), (14, 14))), (440, csec(47, 44, 102, (11.5, 14), (14, 14))), (452, csec(43.5, 46.5, 101, (10.5, 13), (13, 13)))], c0=1.2, c1=1.2)
    cut(fo, prism(P((150, 20), (210, 20), (182.5, 62), (150, 62)), 60, c=0), prism(P((456, 40), (470, 40), (470, 104), (458, 104), (443.5, 62), (425, 42)), 60, c=0))
    cut(fo, ext(csec(35.5, 53, 94, (8, 10), (9.5, 9.5)), 186, 470, 0, "cavity"))
    ys = [212 + i * 46 for i in range(5)]
    for y in ys: cut(fo, through(slot(y, 75.5, 32, 13, 30, 3), 23.5, .9))
    for s in (1, -1):
        for y in ys[:4]:
            c = pocket(slot(y + 18, 0, 26, 7.5, 30, 2.4), frame((16.5, 0, 51), (0, 1, 0), (1, 0, 1)), 8, .7, out=6); cut(fo, c if s > 0 else xf(c, Matrix.Diagonal((-1, 1, 1, 1))))
        # long shallow facet panel above the slots, and a step where the fore-end meets the receiver
        cut(fo, pocket(P((196, 85.5, 1), (430, 85.5, 1), (434, 87.4, 1), (197, 87.4, 1)), side(23.5, s), .7, .3))
    for i in range(6): cut(fo, through_z(P(*[(x, y + 199 + i * 40, 3.0) for x, y in [(-5, 0), (5, 0), (5, 24), (-5, 24)]]), 44, 53, .7, out=6))
    spine = ext(csec(25, 98, 106, 2.0, 0), -60, 450, .8)
    # ejection side: port with a raised rim, deflector
    rim = prism(P((44, 60.5, 3), (137, 60.5, 3), (146, 93, 3), (53, 93, 3)), 3, 18.6, .8); fuse(up, rim)
    cut(up, pocket(P((52, 64, 3), (131, 64, 3), (138, 89.5, 3), (59, 89.5, 3)), side(20.1), 17, .9, "cavity"))
    cut(up, pocket(P((44, 80.5, 2.2), (168, 80.5, 2.2), (168, 86, 2.2), (44, 86, 2.2)), side(18.5, -1), 9, .6, "cavity"))
    lr = prism(P((38, 77.8, 2), (172, 77.8, 2), (172, 88.6, 2), (38, 88.6, 2)), 2, -18.6, .7); cut(lr, prism(P((44, 80.5, 2.2), (168, 80.5, 2.2), (168, 86, 2.2), (44, 86, 2.2)), 9, -18, 0)); fuse(up, lr)
    cut(up, pocket(P((-54, 63, 2), (26, 63, 2), (36, 74, 2), (-54, 74, 2)), side(18.5), 1.1, .5), pocket(P((-54, 63, 2), (150, 63, 2), (156.5, 74, 2), (-54, 74, 2)), side(18.5, -1), 1.1, .5))
    defl = loft([(33, csec(8, 70, 86, 1, 1, 17)), (45, csec(15, 66, 91, (5, 5), (5, 5), 17))], "alu", .6, .8)
    # ---- lower
    lo = prism(P((-62, 59), (-62, 46), (-44, 42, 3), (97, 42), (97, 59)), 31, c=1.2)
    mw = prism(P((90, 60), (92, 30), (99.5, 5, 1.5), (171, 9, 1.5), (166, 40), (178, 60)), 34, c=2.2)
    lip = prism(P((97.2, 13), (98.4, 3, 1.2), (173.5, 7.4, 1.2), (171.6, 17.4)), 37, c=1.4); cut(lip, *serrations(np.arange(110, 166, 5.0), 3, 18, 18.5, .8, 2.0, 12))
    well = prism(P((103, -10), (164, -6), (160, 70), (99, 70)), 25, c=1, mat="cavity"); flare = prism(P((99.5, 0), (169, 0), (166, 11), (101, 7)), 30, c=2.4)
    fuse(mw, lip); cut(mw, flare, well)
    cut(mw, *[pocket(P((104, 22, 2), (160, 25, 2), (157.5, 38, 2), (102.8, 36, 2)), side(17, s), .9, .5) for s in (1, -1)])
    guard = prism(P((24, 44), (18, 20), (30, 15.5, 3), (84, 15.5, 7), (98, 32), (98, 44)), 14, c=2.0)
    cut(guard, through(P((30, 60), (29.5, 27, 4), (36, 20.6, 5), (81, 20.6, 5), (92, 36, 3), (92, 60)), 7, 1.1))
    cut(lo, through(P((31, 30), (31, 43.5, 1), (90, 43.5, 1), (90, 30)), 15.5, .8))
    bl = [up, fo, spine, *rail(-58, 448, 111), defl, lo, mw, guard, std_grip()]
    # hardware
    for s in (1, -1):
        bl += [pin((s * 15.5, 71, 50.5), (s, 0, 0)), lathe([(-2, 4.6), (.7, 4.6), (1.1, 4.2), (1.1, 2.2), (.5, 1.6)], 28, (s * 15.5, -42, 51.5), (s, 0, 0), "steel"), pin((s * 15.5, -20, 52), (s, 0, 0), 1.5, .35)]
        bl += [screw((s * 23.5, y, 58.5), (s, 0, 0), 2.7, 1.2) for y in (189.5, 433)] + [screw((s * 18.5, y, 94.2 if y > 0 else 58.6), (s, 0, 0), 2.2, .3) for y in (172,)]
        bl.append(socket((s * 18.5, -46, 84.5), (s, 0, 0), 4.6, 1.2)); bl.append(fence(17, 88, 49, s))
    bl += mag_button(17, 88, 49)
    ct = prism(P((103, 49, 2), (121, 49, 2), (126, 61, 2), (119, 71.5, 2), (108, 71.5, 2)), 3.6, -18.0, .9, "steel"); cut(ct, *serrations([110, 113.6, 117.2], 62, 70, 19.8, .6, 1.8, 10, -1)); bl += [ct, pin((-19.5, 113, 54.5), (-1, 0, 0), 1.7, .5)]
    # rear: trunnion plate, hinge half, latch button, cap screws seen from behind the sights
    rp = ext(csec(33, 45, 99, (7, 9), 3), -70, -60, 1.2, "steel"); cut(rp, pocket(P((-9, 64, 2), (9, 64, 2), (9, 74, 2), (-9, 74, 2)), frame((0, -70, 0), (1, 0, 0), (0, 0, 1)), 2, .6, "steel")); bl.append(rp); bl += [screw((x, -70, 91), (0, -1, 0), 2.1, .4) for x in (-9.5, 9.5)]
    # barrel group seen through the slots
    bl.append(lathe([(150, 11), (300, 11), (301, 9.5), (466, 9.5), (466.5, 9)], 28, (0, 0, BZ), mat="steel")); bl.append(lathe([(170, 3.6), (398, 3.6)], 12, (0, 0, 92.0), mat="steel")); bl.append(ext(csec(24, 66, 97, 5, 7), 386, 414, 1, "steel"))
    # muzzle device: faceted, three leaning ports each side
    mz = loft([(463, ngon(9.8, 8, 0, BZ, 22.5)), (467, ngon(12.6, 8, 0, BZ, 22.5)), (531, ngon(12.6, 8, 0, BZ, 22.5)), (541, ngon(10.8, 8, 0, BZ, 22.5))], "steel", .8, .9)
    for i in range(3): cut(mz, through(slot(487 + i * 16.5, BZ, 6.4, 11, 30, 1.6), 11.7, .6)); cut(mz, through_z(P(*[(x, y + 487 + i * 16.5, 1.4) for x, y in [(-2.2, -4), (2.2, -4), (2.2, 4), (-2.2, 4)]]), BZ + 4, BZ + 11.7, .5, "steel"))
    cut(mz, lathe([(480, 4.2), (536, 4.2), (541.02, 6.6), (550, 6.6)], 24, (0, 0, BZ), mat="cavity")); bl += [mz, lathe([(452, 11.4), (453, 12.4), (462, 12.4), (463, 11.4)], 12, (0, 0, BZ), mat="steel")]
    cap = lathe([(446, 4.6), (455, 4.6), (456, 4.0)], 20, (0, 0, 92.5), mat="steel"); cut(cap, box(0, 456, 92.5, 1.2, 1.6, 12, 0, "cavity")); bl.append(cap)
    hs = prism(P((390, 45.5), (396, 32, 3), (407, 30, 3), (434, 45.5)), 21, c=3.0, mat="poly"); cut(hs, *[ext(csec(30, 28, 31.4), 398.5 + i * 3.4, 400 + i * 3.4, 0, "poly") for i in range(3)]); bl.append(hs)
    w.node("Body", bl)
    # ---- moving parts
    bolt = ext(csec(20, 65, 91.5, 3, 3), 40, 141, 1, "chrome"); cut(bolt, pocket(P((62, 80.5, 2), (112, 80.5, 2), (112, 86, 2), (62, 86, 2)), side(10), 1.4, .4, "steel"), *serrations([66 + 6 * i for i in range(7)], 67, 76, 10, .8, 2.4, 25, 1)); fuse(bolt, prism(P((116, 78, 1), (134, 78, 1), (134, 84, 1), (118, 84, 1)), 1.2, 9.8, .4, "steel")); w.node("Bolt", move(bolt, 5.9), (0, 90, BZ))
    ch = [prism(P((150, 80.9), (164, 80.9), (164, 85.6), (150, 85.6)), 14, -17, .5, "steel"), lathe([(0, 5.8), (.8, 6.9), (15.4, 7.4), (17, 6.0)], 8, (-23.5, 157, 83.2), (-1, 0, 0), "steel", 22.5)]; cut(ch[1], *[xf(ext(ngon(20, 8, 0, 0, 22.5), 0, 1.0, 0, "steel"), Matrix.Translation((0, 0, 0))) for _ in range(0)], pocket(ngon(3.2, 6), frame((-40.5, 157, 83.2), (0, -1, 0), (0, 0, 1)), 2.4, .5, "steel")); w.node("ChargingHandle", ch, (-18, 157, 83.2))
    w.node("Trigger", trigger(), TRIG_PIVOT); w.node("Selector", selector(15.5, 6, 49), (0, 6, 49)); magazine(w, rifle_mag((133, 55), 57.5, 22.4, 176, 330, "poly"), (0, 133, 55))
    # ---- stock
    hb = [ext(csec(33, 45, 99, (8, 9), 4), -90, -72.4, 1.4, "alu"), lathe([(46, 5.2), (46.8, 6.2), (63.6, 6.2), (64, 5.6), (64.4, 6.2), (80.6, 6.2), (81, 5.6), (81.4, 6.2), (97.2, 6.2), (98, 5.2)], 24, (-15.5, -71.4, 0), (0, 0, 1), "steel")]
    cut(hb[0], pocket(P((-86, 66, 2), (-77, 66, 2), (-77, 78, 2), (-86, 78, 2)), side(16.5), 3, .7, "cavity")); hb.append(prism(P((-85.2, 66.8, 1.6), (-77.8, 66.8, 1.6), (-77.8, 77.2, 1.6), (-85.2, 77.2, 1.6)), 4, 14.8, .6, "steel"))
    beam = loft([(-210, csec(31, 61, 97, (8, 8), 7)), (-88, csec(31, 58, 97.5, (8, 8), 7))], "alu", 1, 0); cut(beam, ext(csec(5, 96.2, 99), -205, -96, 0, "alu"), *[pocket(P((y - 2, 74, 1), (y + 2, 74, 1), (y + 2, 82, 1), (y - 2, 82, 1)), side(15.5, s), 2, .4, "cavity") for y in (-104, -118, -132, -146) for s in (1, -1)])
    p = P((-152, 101), (-160, 58), (-198, 45), (-246, -17), (-272, -30), (-289, -30), (-289, 103)); butt = facet(p, 37, [(9, 0), (1.4, 5.4), (0, 6.6)], mat="poly")
    cut(butt, through(P((-213, 38, 5), (-268, 38, 5), (-268, -7, 5), (-252, -7, 5)), 18.5, 2.4, "poly"), *[pocket(P((-208, 66, 3), (-268, 66, 3), (-268, 86, 3), (-196, 86, 3)), side(18.5, s), 1.2, .7, "poly") for s in (1, -1)])
    riser = loft([(-287, csec(29, 90, 108, (9, 7), 1)), (-272, csec(31, 90, 112.5, (9, 7), 1)), (-178, csec(31, 90, 112.5, (9, 7), 1)), (-160, csec(29, 90, 104, (9, 7), 1))], "rubber", 1.5, 1.5)
    pad = prism(P((-287, 104, 3), (-300, 103, 5), (-300, -26, 6), (-287, -31, 3)), 38, c=4, mat="rubber", seg=2); cut(pad, *[ext(csec(60, z, z + 2.6), -310, -297.4, 0, "rubber") for z in np.arange(-16, 96, 8.0)])
    lever = prism(P((-162, 56, 2), (-187, 47, 2), (-190, 51.5, 2), (-166, 63, 2)), 22, c=1.2, mat="black")
    w.node("Stock", hb + [beam, butt, riser, pad, lever] + [socket((s * 18.5, -278, 50), (s, 0, 0), 4.6, .6) for s in (1, -1)] + [screw((s * 17.3, y, 76), (s, 0, 0), 2.6, .3) for s in (1, -1) for y in (-261, -207)], (0, -72, 72), scale=.8)
    # ---- markings
    w.text("Body", "L", (107, 31.4), 4.4, "< NORDKANT", .14, "white"); w.text("Body", "L", (107, 26.2), 2.3, "HALDEN 6  KAL 5,6 NK", .12, "white"); w.text("Body", "R", (107, 31), 2.3, "NK VAPENVERK TROMSØ", .12); w.text("Body", "R", (107, 26.4), 2.6, "NR H6-218740", .13)
    w.text("Body", "L", (-50, 66.6), 3.2, "H6", .1); fire_marks(w, 15.5, 6, 49, 3); w.stipple("Body", "RL", grip_panel(), 1.6, .30)
    for i, y in enumerate((-108, -122, -136, -150)): w.text("Stock", "T", (-1.0, y), 2.4, str(i + 1), .1, "white")
    w.text("Stock", "R", (-262, 73), 3.4, "< NORDKANT", .14); w.text("Stock", "L", (-249, 73), 3.4, "< NORDKANT", .14)
    for y in (-23, 17, 57, 97, 147, 207, 247, 287, 327, 367, 407): w.text("Body", "L", (y - 1.5, 102.4), 1.9, str((y + 63) // 10), .08, "white")
    w.worn((0, 135, 6, 30, .75), (-30, 157, 83, 16, .9), (0, 541, 78, 26, .6), (0, 88, 49, 26, .5), (0, 6, 50, 24, .7), (18, 95, 76, 40, .55), (0, -75, 70, 30, .5), (0, 58, 32, 16, .8), (0, 60, 17, 30, .55), (0, 133, -100, 40, .55))
    # ---- contract
    w.marker("Muzzle", (0, 541, BZ)); w.marker("Eject", (21, 95, 78)); w.marker("MagWell", (0, 133, 55), (0, 1, .06), (0, -.06, 1)); w.marker("LightMount", (37, 456, 78)); w.marker("SightLine", (0, 88, SZ)); grip_markers(w, "R"); support(w, (0, 330, 44), "under")
    w.attach += [dict(node="Sight", src="enclosed", pos=(0, 118, 111)), dict(node="Light", src="light", pos=(23.5, 410, 78)), dict(node="SightFront", src="iron_front", pos=(0, 428, 111)), dict(node="SightRear", src="iron_rear", pos=(0, -36, 111))]
    w.meta.update(bolt_travel=.076, trigger_deg=14.0, mag_drop=(0, -.30, 0), hand_pose_r="rifle_grip", hand_pose_l="handguard", colour_scheme="fjord"); return w
