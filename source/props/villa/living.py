"""THE RESIDENCE, living room: seating, tables, media, fire, lamps, drapes."""
import sys, os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from propkit import *
T = "residence any"
def sofa_unit(p, x, w=.95, depth=1.0, arm=0, dent=.02, seed=0, chaise=0., m="fabric_sofa"):
    """One module, back at -y. arm: -1 left, 1 right."""
    aw = .2; d = depth + chaise; iw = w - (aw if arm else 0); cx = x - arm * aw / 2 if arm else x; y0 = -depth / 2
    p.add(box(w - .1, d - .12, .07, .004, 1, "metal_black").at(x, y0 + d / 2, 0))
    p.add(puffbox(w - .006, d - .004, .17, .03, .022, m, 2, .003).at(x, y0 + d / 2, .065))
    p.add(cushion(iw - .008, .21, .44, m, 1.6, .012, .003, None, .06, .025, keep=.6, crown=.5, seed=seed + 5).at(cx, y0 + .108, .23))
    if arm: p.add(cushion(aw - .004, d - .01, .33, m, 1.6, .012, .003, None, .06, .025, keep=.6, crown=.5, seed=seed + 9).at(x + arm * (w / 2 - aw / 2), y0 + d / 2, .23))
    sd = d - .23; p.add(cushion(iw - .014, sd, .185, m, 2.6, .028, .0032, None, .05, .035, dent=dent, keep=.62, seed=seed).rot(z=rnd(-.5, .5)).at(cx + rnd(-.003, .003), y0 + .215 + sd / 2 + rnd(0, .012), .232))
    b = cushion(iw - .05, .42, .17, m, 4.2, .03, .0032, None, .045, .05, keep=.62, crown=.8, seed=seed + 3, base=.35).rot(x=102 + rnd(-3, 3)).rot(z=rnd(-2.2, 2.2), y=rnd(-1.5, 1.5)); lo, _ = b.bounds()
    p.add(b.at(cx, y0 + .235 - lo[1], .405 - lo[2]))
def throw(w, h, mat, seed=0, puff=5.): return pillow(w, h, mat=mat, puff=puff, grow=.012, res=.033, bend=.3, piping=.0025, seed=seed, pn=4)
def prop_up(q, x, tilt, turn, roll=0., y=.15, seat=.418):
    """Leans a throw pillow against the back cushions, standing on the seat."""
    q = q.rot(z=roll).rot(x=tilt).rot(z=turn); lo, hi = q.bounds(); return q.at(x, y - (lo[1] + hi[1]) / 2, seat - lo[2])
@prop("sofa_low_3", tags=T, surface="fabric", desc="Low three-seat modular sofa, wool weave, three loose back cushions, two throw pillows, sat-in seats")
def sofa3(p):
    for i, (x, a) in enumerate(((-.955, -1), (0, 0), (.955, 1))): sofa_unit(p, x, arm=a, dent=(.012, .03, .008)[i], seed=i * 20)
    p.add(prop_up(throw(.48, .48, "linen_ochre", 3), -.70, 66, 9, 7)); p.add(prop_up(throw(.55, .38, "fabric_charcoal", 4), .66, 62, -8))
    p.solid(2.86, 1.0, .4).solid(2.86, .3, .34, 0, -.35, .4).solid(.2, 1.0, .17, -1.33, 0, .4).solid(.2, 1.0, .17, 1.33, 0, .4)
@prop("sofa_low_corner", tags=T, surface="fabric", desc="Low modular sofa with chaise on its left, blanket slipping off the chaise")
def sofac(p):
    sofa_unit(p, -.955, 1.0, 1.0, -1, .012, 41, .62); sofa_unit(p, .022, .95, 1.0, 0, .028, 61); sofa_unit(p, .977, .95, 1.0, 1, .01, 81)
    p.add(prop_up(throw(.5, .5, "linen_ochre", 13), .92, 66, 12, 5)); p.add(prop_up(throw(.5, .5, "linen_pale", 14), -.82, 63, -10, -9))
    seat = puffbox(1.03, 1.66, .455, .05, .05, seg=4, sag=0).at(-.955, .32, 0); p.add(drape(.86, 1.3, [seat, box(6, 6, .05, 0).at(0, 0, -.05)], (-.90, .74, .485), "wool_throw", .036, 60, .007, bend=.35, rotz=12, keep=.7, crumple=.008, dist=.008, pin=lambda u, v: .9 if v < .22 and .1 < u < .9 else 0))
    p.solid(1.95, 1.0, .4, .5).solid(1.0, 1.62, .4, -.955, .31).solid(2.9, .3, .34, 0, -.35, .4).solid(.2, 1.6, .17, -1.36, .3, .4).solid(.2, 1.0, .17, 1.35, 0, .4)
@prop("ottoman_low", tags=T, surface="fabric", desc="Square upholstered ottoman matching the modular sofa")
def otto(p):
    p.add(box(.8, .8, .07, .004, 1, "metal_black"), puffbox(.93, .93, .17, .03, .022, "fabric_sofa", 2, .003).at(0, 0, .065), cushion(.93, .93, .185, "fabric_sofa", 2.6, .028, .0032, None, .05, .035, dent=.012, keep=.7, seed=7).rot(z=.8).at(0, 0, .232))
@prop("lounge_chair", tags=T, surface="fabric", desc="Lounge chair: bent black steel frame, tan leather seat and back, small headrest")
def lounge(p):
    m = "leather_cognac"
    for s in (-1, 1): p.add(bar([(s * .33, .36, .008), (s * .33, -.38, .008), (s * .33, -.29, .31), (s * .33, .36, .40)], .034, .012, .035, "metal_black", True, (0, 1, .3)))
    for y, z in ((.30, .383), (-.22, .30), (-.36, .008)): p.add(tube([(-.33, y, z), (.33, y, z)], .009, 10, 0, "metal_black"))
    for s in (-1, 1): p.add(bar([(s * .3, -.2, .3), (s * .3, -.47, .9)], .012, .03, 0, "metal_black", False, (1, 0, 0)))
    p.add(tube([(-.3, -.468, .89), (.3, -.468, .89)], .009, 10, 0, "metal_black"))
    def pad(w, d, h, n, seed):          # channel-stitched leather
        g = group(); cw = d / n
        for i in range(n): g.extend(cushion(w, cw + .004, h, m, 2.6, .02, 0, None, .035, .018, keep=.7, crown=.9, base=.6, seed=seed + i).at(0, -d / 2 + cw * (i + .5), 0))
        return g
    p.add(pad(.6, .62, .085, 5, 1).rot(x=8).at(0, .03, .385)); p.add(pad(.6, .66, .08, 5, 9).rot(x=114).at(0, -.215, .73)); p.add(cushion(.42, .19, .075, m, 4, .02, .002, None, .035, .03, keep=.8, base=.4, seed=20).rot(x=114).at(0, -.30, .945))
    for s in (-1, 1): p.add(bar(fillet([(s * .335, .34, .40), (s * .335, .32, .585), (s * .335, -.30, .555)], .05), .045, .014, 0, "walnut", False, (0, 0, 1), .005))
    p.solid(.7, .72, .47, 0, .02).solid(.66, .2, .6, 0, -.36, .42, rx=0)
@prop("coffee_table_stone", tags=T, surface="stone", desc="Coffee table, two overlapping slabs of black marble on recessed plinths")
def cofft(p):
    p.add(slab(1.3, .72, .045, .008, .003, 2, 2, "marble_black").at(-.12, 0, .29), box(.95, .42, .29, .003, 1, "metal_black").at(-.12, 0, 0), slab(.72, .72, .045, .008, .003, 2, 2, "marble_black").rot(z=0).at(.55, .16, .2), box(.44, .44, .2, .003, 1, "metal_black").at(.55, .16, 0))
    p.solid(1.3, .72, .335, -.12).solid(.72, .72, .245, .55, .16)
@prop("side_table_drum", tags=T, surface="wood", desc="Round walnut drum side table, 0.45 m")
def drum(p):
    p.add(lathe([(0, 0), (.17, 0), (.175, .012), (.175, .02), (.205, .028), (.222, .05), (.225, .07), (.225, .455), (.222, .468), (.215, .472), (.205, .472), (.203, .466), (0, .4655)], 48, "walnut"), plate(circle(.2032, 48), .0012, (), 0, 1, "walnut", "y").at(0, 0, .4654))
@prop("rug_wool", tags=T, surface="carpet", desc="Hand-tufted wool rug 3.0 x 2.0 m with softly waved edge", texel=.12, collide=False)
def rug(p): _rug(p, 3.0, 2.0, "rug_wool", 1)
@prop("rug_wool_large", tags=T, surface="carpet", desc="The same wool rug, 4.2 x 2.9 m", texel=.14, collide=False)
def rugl(p): _rug(p, 4.2, 2.9, "rug_wool", 6)
@prop("rug_dark", tags="residence level38 any", surface="carpet", desc="Dark flat-woven rug 2.4 x 1.7 m, one corner turned up", texel=.12, collide=False)
def rugd(p): _rug(p, 2.4, 1.7, "rug_dark", 2, .06)
def _rug(p, w, d, m, seed, curl=0.):
    def f(u, v):
        x, y = (u - .5) * w, (v - .5) * d; e = min(u, 1 - u) * w; g = min(v, 1 - v) * d; b = min(1, min(e, g) / .012 + .15); z = .013 * min(1, b) + max(0, .0018 * nz(x * 3 + seed, y * 3, seed) + .0035 * max(0, nz(x * 1.1, y * 1.3, seed + 4)))
        c = max(0, 1 - math.hypot(w / 2 - x, d / 2 - y) / .28) if curl else 0; return (x + .004 * nz(y * 4, seed) - c * c * .05, y + .004 * nz(x * 4, seed + 9) - c * c * .05, z + c * c * curl)
    p.add(surf(f, 44, 30, m, uv=lambda u, v: (u * w, v * d))); p.solid(w, d, .012)
@prop("fireplace_linear", tags=T, surface="stone", mount="wall", desc="Linear gas fireplace, 1.8 m, chimney breast of black marble 0.41 m deep, steel surround, ember bed and logs, glows. Stands against the wall, no niche needed; origin on the wall at floor level")
def fire(p):
    p.add(plate(rrect(2.6, 1.3, .0), .1, [rrect(1.72, .42, .0)], .003, 1, "marble_black").rot(x=90).at(0, .1, .65)); p.add(frame(1.74, .44, .018, .11, .0015, "metal_black").at(0, .052, .43))
    p.add(box(1.72, .012, .42, 0, 1, "fire_soot").at(0, -.3, .44), box(1.72, .34, .012, 0, 1, "fire_soot").at(0, -.13, .432), box(1.72, .34, .012, 0, 1, "fire_soot").at(0, -.13, .85))
    for s in (-1, 1): p.add(box(.012, .34, .42, 0, 1, "fire_soot").at(s * .86, -.13, .44))
    p.add(box(1.5, .16, .03, .004, 1, "metal_black").at(0, -.12, .444)); p.node("Embers", "dynamic")
    for i in range(70): p.add(box(rnd(.015, .04), rnd(.015, .035), rnd(.012, .025), .004, 1, "ember" if R.random() < .55 else "charcoal").rot(rnd(-30, 30), rnd(-30, 30), rnd(0, 180)).at(rnd(-.72, .72), -.12 + rnd(-.06, .06), .468 + rnd(0, .012)))
    for x, a, l in ((-.42, 9, .42), (-.1, -14, .5), (.33, 7, .46), (.1, 38, .36)): p.add(cyl(.032, l, .004, 11, "wood_charred", .027).lump(.007, .05, l * 40).at(0, 0, -l / 2).rot(y=90).rot(z=a, y=rnd(-7, 7)).at(x, -.12 + rnd(-.02, .02), .515 + (abs(a) > 20) * .05))
    for l in p.nodes.values(): [q.at(0, .312, 0) for q in l]                                          # the back of the niche touches the wall, no hole needed
    p.node("Mesh"); p.add(box(2.6, .312, .43, .002, 1, "marble_black", "x"), box(2.6, .312, .438, .002, 1, "marble_black", "x").at(0, 0, .862)) if False else None
    for w, h, x, z in ((2.6, .43, 0, 0), (2.6, .438, 0, .862), (.43, .432, -1.085, .43), (.43, .432, 1.085, .43)): p.add(box(w, .312, h, .001, 1, "marble_black", "x").at(x, .156, z))
    p.light("Light", 0, .30, .6, kind="omni", kelvin=1900, lumens=420, range=5., flicker=True); p.solid(2.6, .41, .44, 0, .205).solid(2.6, .41, .44, 0, .205, .86).solid(.44, .41, .42, -1.08, .205, .44).solid(.44, .41, .42, 1.08, .205, .44).solid(1.72, .03, .42, 0, .015, .44)
@prop("log_basket", tags=T, surface="wood", desc="Black steel log holder with split firewood")
def logs(p):
    for s in (-1, 1): p.add(bar([(s * .3, .17, 0), (s * .3, .17, .5), (s * .3, -.17, .5), (s * .3, -.17, 0)], .02, .02, .012, "metal_black", True, (1, 0, 0)))
    for y in (-.14, .14): p.add(box(.6, .02, .02, .002, 1, "metal_black").at(0, y, .02))
    rows = ((5, .032), (6, .118), (5, .200), (6, .285), (4, .365))                                              # wedges alternate point up, point down
    for k, (n, z) in enumerate(rows):
        for i in range(n): up = (i + k) % 2; p.add(split_log(rnd(.30, .35), rnd(.078, .090)).rot(x=(90 if up else -90) + rnd(-14, 14)).rot(z=90 + rnd(-3, 3)).at((i - (n - 1) / 2) * .098 + rnd(-.006, .006), rnd(-.02, .02), z + (.0 if up else .062)))
def split_log(l, r=.085):
    """Quarter-split log along x: two rough cleft faces and a bark arc, the point at +y."""
    a = [D(-38 + 76 * i / 6) for i in range(7)]; q = [(r * .95, 0)] + [(r * .95 - r * math.cos(t), r * math.sin(t)) for t in a[::-1]]; q = [(x - r * .4, y) for x, y in q]; b = plate(q[::-1], l, (), .003, 1, "firewood", "z", 25); s = R.random() * 40; b.mats = ["firewood", "bark"]; n = b.normals(); c = np.add.reduceat(b.v[b.lv], np.cumsum(b.ln) - b.ln, 0) / b.ln[:, None]
    b.fm = np.where((np.abs(n[:, 2]) < .5) & (n[:, 0] < -.55) & (c[:, 0] < -r * .15), 1, 0).astype(np.int32); return b.lump(.006, .07, s).at(0, 0, -l / 2).rot(y=90)
@prop("tv_75", tags=T, surface="glass", mount="wall", desc="75-inch flat television, off, thin black bezel, on a wall bracket", gi="dynamic")
def tv(p):
    p.add(box(1.664, .018, .954, .003, 2, "plastic_black").at(0, .062, -.477), box(1.2, .035, .5, .012, 2, "plastic_black").at(0, .035, -.32), box(.5, .02, .3, .002, 1, "metal_black").at(0, .01, -.15)); p.add(card(1.654, .938, "screen_off").at(0, .0713, -.467), box(.05, .004, .004, .001, 1, "led_red").at(.0, .0705, -.4765)); p.size = (1.664, .072, .954)
@prop("media_console", tags=T, surface="wood", desc="Low floating-look media sideboard in walnut, slatted sliding fronts, 2.4 m")
def media(p):
    p.add(box(2.2, .34, .1, .003, 1, "metal_black").at(0, -.02, 0), box(2.4, .44, .025, .002, 2, "walnut").at(0, 0, .1), box(2.4, .44, .025, .002, 2, "walnut").at(0, 0, .475), box(2.35, .012, .35, 0, 1, "walnut").at(0, -.205, .125))
    for x in (-1.1875, -.4, .4, 1.1875): p.add(box(.025, .43, .35, .0015, 1, "walnut", "z").at(x, 0, .125))
    for a, b in ((-1.17, -.415), (.415, 1.17)):
        n = 34; w = (b - a) / n; p.add(box(b - a, .008, .345, 0, 1, "walnut_dark").at((a + b) / 2, .188, .1275))
        for i in range(n): p.add(box(w * .62, .014, .344, .0025, 1, "walnut", "z").at(a + w * (i + .5), .2, .128))
    p.add(box(.76, .4, .015, .0015, 1, "walnut").at(0, -.01, .29))
@prop("hifi_amp", tags=T, surface="metal", mount="table", desc="Integrated amplifier, brushed front, three knobs", movable=True, mass=9)
def amp(p):
    p.add(box(.43, .33, .1, .003, 2, "metal_black").at(0, -.01, .014), box(.434, .012, .102, .0025, 2, "alu_brushed").at(0, .16, .013))
    for x, r in ((.15, .026), (-.06, .012), (-.1, .012)): p.add(cyl(r, .02, .002, 32, "alu_brushed").rot(x=-90).at(x, .166, .064), box(.0015, .001, r * .6, 0, 1, "plastic_black").at(x, .1865, .064 + r * .3))
    p.add(card(.07, .022, "screen_amber").at(.055, .1665, .054)); p.add(cyl(.002, .002, 0, 8, "led_green").rot(x=-90).at(-.19, .166, .064))
    for x in (-.17, .17):
        for y in (-.13, .13): p.add(cyl(.018, .014, .002, 16, "rubber_black").at(x, y, 0))
    for i in range(9): p.add(box(.26, .006, .001, 0, 1, "void").at(0, -.12 + i * .02, .1138))
@prop("speaker_tower", tags=T, surface="wood", desc="Floor-standing loudspeaker, walnut cabinet, exposed drivers")
def spk(p):
    p.add(slab(.26, .36, .02, .01, .003, 1, 3, "metal_black"), slab(.21, .32, 1.0, .012, .003, 2, 4, "walnut", "z").at(0, 0, .035), box(.17, .25, .02, 0, 1, "metal_black").at(0, 0, .016))
    def drv(r, z): return group(lathe([(r * 1.12, 0), (r * 1.12, .005), (r * 1.02, .0065), (r, .003), (r * .93, .0045), (r * .86, .0005), (r * .35, -.016 * r / .08), (r * .33, -.006 * r / .08), (0, .001)], 40, "rubber_black").rot(x=-90), lathe([(r * 1.2, 0), (r * 1.2, .004), (r * 1.12, .005), (r * 1.1, 0)], 40, "alu_brushed").rot(x=-90)).at(0, .1602, z)
    p.add(drv(.078, .47), drv(.078, .67), drv(.062, .84), drv(.018, .965))
@prop("record_player", tags=T, surface="wood", mount="table", desc="Belt-drive turntable, record on the platter, arm lifted, clear lid open", gi="dynamic", movable=True, mass=6)
def turn(p):
    p.add(slab(.44, .35, .045, .006, .003, 2, 3, "walnut").at(0, 0, .02))
    for x in (-.18, .18):
        for y in (-.13, .13): p.add(cyl(.02, .02, .002, 20, "alu_brushed").at(x, y, 0))
    c = (-.055, 0); p.add(cyl(.15, .018, .002, 64, "alu_brushed").at(*c, .067), lathe([(0, 0), (.149, 0), (.1505, .0012), (.149, .0022), (.066, .0018), (.052, .0018), (.0515, .0026), (0, .0026)], 64, "vinyl_record").at(*c, .085), flat(.1, .1, "record_label").at(*c, .0878), cyl(.0035, .016, .001, 10, "steel_polished").at(*c, .085))
    p.add(cyl(.026, .03, .002, 28, "metal_black").at(.155, -.1, .065), cyl(.011, .05, .001, 20, "alu_brushed").at(.155, -.1, .065)); a = tube([(.155, -.155, .108), (.155, -.1, .108), (.15, .06, .1035), (.128, .105, .099)], .004, 10, .02, "alu_brushed"); p.add(a, cyl(.014, .024, .002, 20, "metal_black").rot(x=90).at(.155, -.135, .108), box(.013, .03, .007, .001, 1, "metal_black").rot(z=26).at(.122, .115, .0945))
    p.add(cyl(.014, .006, .001, 24, "alu_brushed").at(.185, .13, .065)); p.node("Glass", "dynamic"); lid = group(box(.43, .34, .003, .001, 1, "glass_clear").at(0, .17, .055), box(.43, .003, .055, 0, 1, "glass_clear").at(0, .34, 0), box(.003, .34, .055, 0, 1, "glass_clear").at(-.2135, .17, 0), box(.003, .34, .055, 0, 1, "glass_clear").at(.2135, .17, 0))
    p.add(lid.rot(x=62).at(0, -.17, .07)); p.solid(.44, .35, .09)
@prop("records_leaning", tags=T, surface="paper", mount="table", desc="A row of twenty records, some leaning", gi="dynamic")
def recs(p):
    x = 0
    for i in range(22): t = rnd(.0028, .0042); a = 0 if i < 15 else (i - 14) * 1.7; p.add(sleeve(i, t).rot(z=-90).rot(y=a).at(x, 0, 0)); x += t + rnd(.0003, .001) + a * .0011
def sleeve(i, t=.0035): u, v = (i % 4) / 4, (i // 4 % 4) / 4; return group(box(.315, t, .315, .0008, 1, "tint_paper").tint(rnd(.05, .8), rnd(.05, .6), rnd(.05, .5)), card(.314, .314, "record_sleeves", (u, v, u + .25, v + .25)).at(0, t / 2 + .0003, .0005))
@prop("floor_lamp_arc", tags=T, surface="metal", desc="Slim floor lamp, black stem, linen drum shade, lit", gi="dynamic")
def flamp(p):
    p.add(cyl(.15, .018, .004, 48, "metal_black"), tube([(0, 0, .015), (0, 0, 1.52)], .008, 12, 0, "metal_black"), cyl(.014, .03, .002, 16, "metal_black").at(0, 0, .018))
    p.add(_shade(.2, .19, .27).at(0, 0, 1.27)); p.add(ball(.032, 16, "bulb_warm").at(0, 0, 1.37)); p.add(tube([(.05, 0, 1.36), (.05, 0, 1.22)], .0012, 5, 0, "metal_black"), ball(.005, 8, "metal_black").at(.05, 0, 1.21)); p.light("Light", 0, 0, 1.4, kind="omni", kelvin=2700, lumens=600, range=6.); p.add(tube([(0, -.15, .006), (.02, -.35, .004), (.18, -.55, .004), (.2, -.9, .004)], .003, 5, .1, "rubber_black")); p.solid(.3, .3, .02).solid(.05, .05, 1.25).solid(.38, .38, .27, 0, 0, 1.27)
def _shade(rb, rt, h, mat="shade_linen", t=.0015): return group(lathe([(rb, 0), (rt, h), (rt - t, h), (rb - t, 0)], 48, mat, close=True), lathe([(rb + .001, 0), (rb + .001, .006), (rb - .003, .006), (rb - .003, 0)], 48, "metal_black", close=True), lathe([(rt + .001, h - .006), (rt + .001, h), (rt - .003, h), (rt - .003, h - .006)], 48, "metal_black", close=True), *[tube([(0, 0, h - .02), (rt * math.cos(a), rt * math.sin(a), h - .004)], .0015, 5, 0, "metal_black") for a in (0, 2.09, 4.19)])
@prop("reading_lamp", tags=T, surface="metal", desc="Reading floor lamp with articulated arm and small spun-metal head, lit", gi="dynamic")
def rlamp(p):
    p.add(cyl(.125, .02, .004, 40, "metal_black"), tube([(0, 0, .02), (0, 0, 1.12)], .0075, 12, 0, "metal_black"), cyl(.014, .04, .003, 16, "brass").at(0, 0, 1.1)); e = (0, .4, 1.3); p.add(tube([(0, -.13, 1.075), e], .006, 10, 0, "metal_black"), cyl(.018, .05, .003, 16, "metal_black").rot(x=68).at(0, -.17, 1.055))
    h = group(lathe([(.014, .1), (.018, .1), (.022, .085), (.05, .055), (.075, .0), (.0735, .0), (.048, .053), (.02, .082), (.0, .082)][::-1], 36, "metal_black", 60), cyl(.02, .012, 0, 16, "bulb_warm").at(0, 0, .045), ball(.012, 12, "brass").at(0, 0, .1)); p.add(h.rot(x=24).at(0, e[1] + .035, e[2] - .105)); p.light("Light", 0, .45, 1.2, kind="spot", kelvin=2700, lumens=420, range=4., angle=48, down=True); p.solid(.25, .25, .02).solid(.04, .04, 1.12)
@prop("pendant_dome", tags=T, surface="metal", mount="ceiling", desc="Matt black dome pendant 0.45 m on a 1.1 m cable, white inside, lit", gi="dynamic", collide=False)
def pend(p):
    p.add(cyl(.055, .025, .003, 28, "metal_black").at(0, 0, -.025), tube([(0, 0, -.02), (0, 0, -1.02)], .0025, 6, 0, "rubber_black"), cyl(.02, .07, .004, 20, "brass").at(0, 0, -1.07)); q = [(.225 * math.sin(a), -1.07 - .2 * (1 - math.cos(a))) for a in [math.pi / 2 * i / 12 for i in range(13)]]
    p.add(lathe(q[::-1][:-1] + [(.02, -1.07)], 56, "metal_black", 60)); p.add(lathe([(a - .0025, b - .0015) for a, b in q[1:]] , 56, "enamel_white", 60).flip().flip()); p.add(lathe([(.2225, -1.2715), (.225, -1.27)], 56, "metal_black")); p.add(ball(.045, 18, "bulb_warm").at(0, 0, -1.22)); p.light("Light", 0, 0, -1.2, kind="spot", kelvin=2700, lumens=800, range=6., angle=70, down=True)
@prop("pendant_linear", tags="residence level38 any", surface="metal", mount="ceiling", desc="Linear pendant 1.8 m, black extrusion, warm diffuser, 1.2 m drop, lit", gi="dynamic", collide=False)
def plin(p):
    p.add(box(1.8, .035, .055, .002, 1, "metal_black").at(0, 0, -1.255), box(1.79, .027, .003, 0, 1, "light_warm").at(0, 0, -1.2575), box(.5, .05, .025, .002, 1, "metal_black").at(0, 0, -.025))
    for s in (-1, 1): p.add(tube([(s * .2, 0, -.02), (s * .82, 0, -1.2)], .0009, 4, 0, "steel_polished"), cyl(.006, .012, .001, 10, "metal_black").at(s * .82, 0, -1.203))
    p.add(tube([(.1, 0, -.02), (.12, .01, -.6), (.1, 0, -1.2)], .002, 5, .3, "rubber_black")); p.light("Light", 0, 0, -1.265, kind="area", kelvin=2700, lumens=1800, range=6., size=[1.8, .06], down=True)
@prop("wall_lamp_bar", tags=T, surface="metal", mount="wall", desc="Wall light, vertical brass bar with opal tube, lit", gi="dynamic", collide=False)
def wlamp(p): p.add(cyl(.045, .02, .003, 28, "brass").rot(x=-90), box(.018, .012, .5, .003, 1, "brass").at(0, .035, -.25), box(.012, .035, .012, .002, 1, "brass").at(0, .015, -.006), cyl(.014, .46, .012, 20, "light_warm").at(0, .056, -.23)); p.light("Light", 0, .09, 0, kind="omni", kelvin=2700, lumens=350, range=4.)
@prop("table_lamp_ceramic", tags=T, surface="plaster", mount="table", desc="Table lamp, ribbed black ceramic base, linen shade, lit", gi="dynamic")
def tlamp(p):
    q = [(0, 0), (.055, 0)] + [(lerp(.06, .085, math.sin(math.pi * i / 24)) + .003 * math.cos(i * math.pi), .005 + .2 * i / 24) for i in range(25)] + [(.03, .215), (.012, .22), (.012, .27), (0, .27)]; p.add(lathe(q, 40, "ceramic_black", 60), _shade(.15, .12, .2).at(0, 0, .26), ball(.028, 14, "bulb_warm").at(0, 0, .3)); p.light("Light", 0, 0, .34, kind="omni", kelvin=2700, lumens=400, range=4.5); p.solid(.17, .17, .25).solid(.28, .28, .2, 0, 0, .26)
def _cur(id, w, h, m, seed, desc, g=1., folds=None):
    @prop(id, tags="residence any", surface="fabric", desc=desc, layer="soft", texel=.12)
    def c(p): p.add(curtain(w, h, folds, .115, m, seed, gather=g)); p.solid(w, .08, h)
_cur("curtain_heavy_120", 1.2, 2.9, "curtain_heavy", 3, "Heavy lined drape 1.2 x 2.9 m, hangs in soft folds, blocks sight"); _cur("curtain_heavy_240", 2.4, 2.9, "curtain_heavy", 8, "Heavy lined drape 2.4 x 2.9 m, drawn"); _cur("curtain_heavy_open", .55, 2.9, "curtain_heavy", 5, "Heavy drape pushed aside, tight folds 0.55 m wide", folds=7)
_cur("curtain_tall_300", 3.0, 5.6, "curtain_heavy", 12, "Double-height drape 3.0 x 5.6 m")
@prop("curtain_rail_300", tags=T, surface="metal", mount="ceiling", desc="Recessed-look black curtain rail 3.0 m", collide=False, gi="dynamic")
def crail(p): p.add(box(3, .024, .03, .002, 1, "metal_black").at(0, 0, -.03))
if __name__ == "__main__": build()
