"""THE RESIDENCE, kitchen: island, wall run, tall units, open refrigerator, extractor and counter things."""
import sys, os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from propkit import *
T = "residence any"; S = dict(mount="table", gi="dynamic", movable=True)
def front(w, h, mat="walnut", t=.02, grain="z", gap=.003): return box(w - gap, t, h - gap, .0012, 1, mat, grain)
def sink(w, d, h, mat="steel_brushed"):
    """Undermount bowl, rim at z=0, hanging down."""
    r = .025; lv = [(w, d, r, 0), (w - .004, d - .004, r, -.004), (w - .012, d - .012, r, -h + .02), (w - .03, d - .03, r, -h + .004), (w - .07, d - .07, r, -h), (.05, .05, .024, -h - .002)]; g = group(stack(lv[::-1], mat, 5, 60, True).flip(), lathe([(0, .001), (.03, .001), (.038, .004), (.042, .003), (.042, 0)], 24, "steel_polished").at(0, 0, -h - .001)); return g
def tap(h=.34, reach=.2, mat="steel_brushed"):
    """Swan-neck mixer; spout towards +y."""
    p = fillet([(0, 0, .02), (0, 0, h), (0, reach, h), (0, reach, h - .11)], reach * .48, 9); return group(cyl(.026, .008, .002, 24, mat), cyl(.021, .09, .002, 24, mat), tube(p, .0115, 14, 0, mat), cyl(.0135, .03, .002, 16, mat).at(0, reach, h - .135), tube([(.02, 0, .06), (.055, 0, .066)], .0085, 12, 0, mat), bar([(.05, 0, .066), (.062, 0, .15)], .007, .012, 0, mat, False, (0, 1, 0)))
def hob(w=.78, d=.5):
    g = group(slab(w, d, .006, .006, .0015, 1, 3, "glass_black"), card(.16, .04, "hob_marks").rot(x=90).at(0, d / 2 - .02, .0066))
    for x, y, r in ((-.24, .08, .1), (-.24, -.13, .075), (.0, -.02, .12), (.24, .08, .075), (.24, -.13, .1)):
        for q in (r,): g.append(lathe([(q, 0), (q, .0004), (q - .0015, .0004)], 40, "tint_paper").tint(.12).at(x, y, .0058))
    return g
def tall_handle(l): return group(box(.012, .02, l, .002, 1, "metal_black").at(0, .02, 0), box(.01, .02, .012, .001, 1, "metal_black").at(0, .01, .03), box(.01, .02, .012, .001, 1, "metal_black").at(0, .01, l - .05))
@prop("kitchen_island", tags=T, surface="stone", desc="Kitchen island 2.8 x 1.05 m: black marble waterfall top, walnut fronts, undermount sink with tap, flush hob. Front = working side")
def island(p):
    W, Dp, H, t = 2.8, 1.05, .92, .04; sx, sw, sd = .72, .7, .4; sy = .16
    p.add(plate(rrect(W, Dp, .003, 1), t, [[(x + sx, y + sy) for x, y in rrect(sw, sd, .022, 5)]], .002, 2, "marble_black", "x").at(0, 0, H - t))
    for s in (-1, 1): p.add(box(t, Dp, H - t - .001, .002, 1, "marble_black", "y").at(s * (W / 2 - t / 2), 0, 0))
    p.add(sink(sw - .006, sd - .006, .2).at(sx, sy, H - .012), tap().rot(z=0).at(sx, sy - .24, H)); iw = W - 2 * t
    p.add(box(iw - .02, .60, .10, 0, 1, "metal_black").at(0, .1, 0), box(iw, .012, H - t - .1, 0, 1, "walnut_dark", "z").at(0, -.215, .1), box(iw - .004, .62, .012, 0, 1, "walnut_dark").at(0, .1, .1), box(iw, .02, .085, 0, 1, "metal_black").at(0, .385, H - t - .085), box(iw, .62, .004, 0, 1, "metal_black").at(0, .1, H - t - .09) if False else box(iw, .02, .7, 0, 1, "walnut_dark").at(0, .38, .1))
    xs = [-iw / 2, -.9, 0, .28, 1.16, iw / 2]
    for i in range(5):
        a, b = xs[i], xs[i + 1]; w = b - a; c = (a + b) / 2; p.add(box(.018, .6, .72, 0, 1, "walnut_dark").at(a + .009, .1, .11))
        hs = [.36, .36] if i in (0, 1) else ([.72] if i in (2, 3) else [.24, .24, .24]); z = .105
        for h in hs[::-1]: p.add(front(w, h, "walnut", .02, "z").at(c, .42, z)); z += h
    for i in range(4): c = -iw / 2 + iw * (i + .5) / 4; p.add(front(iw / 4, H - t - .1, "walnut", .018).at(c, -.23, .1))
    p.add(hob().at(-.72, .08, H - .004), box(.03, .03, .003, .001, 1, "plastic_black").at(.05, .3, H)); p.solid(W, .68, H, 0, .1).solid(W, Dp, t, 0, 0, H - t).solid(t, Dp, H, -W / 2 + t / 2).solid(t, Dp, H, W / 2 - t / 2)
@prop("kitchen_wall_run", tags="residence level38 any", surface="stone", desc="Wall kitchen 3.6 m: walnut base units, marble worktop and splashback, floating shelf with light strip, black wall cupboards")
def run_(p):
    W = 3.6; H = .92; p.add(box(W - .02, .5, .1, 0, 1, "metal_black").at(0, -.03, 0), box(W, .56, .012, 0, 1, "walnut_dark").at(0, -.02, .1), box(W, .012, .78, 0, 1, "walnut_dark").at(0, -.29, .1), box(W, .62, .03, .002, 2, "marble_black", "x").at(0, 0, H - .03), box(W, .02, .56, .001, 1, "marble_black", "x").at(0, -.3, H), box(W, .02, .06, 0, 1, "metal_black").at(0, .235, H - .09), box(.018, .58, .79, .001, 1, "walnut", "z").at(W / 2 - .009, -.012, .1), box(.018, .58, .79, .001, 1, "walnut", "z").at(-W / 2 + .009, -.012, .1))
    for i in range(6):
        x = -W / 2 + .3 + i * .6; p.add(box(.018, .54, .75, 0, 1, "walnut_dark").at(x - .291, -.02, .11)) if i else None
        for z, h in (((.105, .245), (.35, .245), (.595, .245)) if i in (1, 4) else ((.105, .735),)): p.add(front(.6, h, "walnut").at(x, .272, z))
    p.add(box(W - .6, .28, .035, .002, 1, "walnut", "x").at(0, -.155, 1.46), box(W - .7, .012, .006, 0, 1, "light_warm").at(0, -.1, 1.4545))
    for i in range(6): p.add(front(.6, .62, "metal_black", .02).at(-W / 2 + .3 + i * .6, .03, 1.86))
    p.add(box(W, .33, .62, .001, 1, "metal_black").at(0, -.145, 1.858)); p.light("Light", 0, .0, 1.44, kind="area", kelvin=2800, lumens=900, range=3., size=[2.9, .05], down=True); p.solid(W, .62, H).solid(W, .28, .04, 0, -.15, 1.455).solid(W, .36, .62, 0, -.13, 1.858)
def oven(w=.594, h=.594):
    g = group(box(w, .02, h, .002, 1, "glass_black").at(0, .01, 0), box(w - .02, .004, .1, 0, 1, "glass_black").at(0, .022, h - .105), box(w - .12, .012, .014, .004, 1, "alu_brushed").at(0, .05, h - .145), card(.09, .02, "screen_clock").at(0, .0245, h - .062))
    for s in (-1, 1): g += [box(.014, .035, .012, .002, 1, "alu_brushed").at(s * (w / 2 - .08), .034, h - .144), cyl(.017, .016, .0015, 28, "alu_brushed").rot(x=-90).at(s * .19, .024, h - .052)]
    return g
@prop("kitchen_tall_units", tags=T, surface="wood", desc="Tall unit wall 1.8 x 2.4 m: pantry, oven with combi oven above, integrated refrigerator (closed)")
def tall(p):
    H = 2.4; p.add(box(1.8, .5, .1, 0, 1, "metal_black").at(0, -.05, 0), box(1.8, .56, H - .1, 0, 1, "walnut_dark", "z").at(0, -.02, .1))
    for s in (-1, 1): p.add(box(.02, .62, H, .001, 1, "walnut", "z").at(s * .91, 0, 0))
    for x, hs in ((-.6, (1.6, .7)), (.6, (.72, 1.58))):
        z = .1
        for h in hs: p.add(front(.6, h).at(x, .272, z)); z += h
        p.add(tall_handle(.5 if x < 0 else .9).at(x + (.26 if x < 0 else -.26), .285, 1.0 if x < 0 else .95))
    p.add(front(.6, .6).at(0, .272, .1), front(.6, .52).at(0, .272, 1.88), oven().at(0, .262, .705), oven(.594, .452).at(0, .262, 1.42), box(.6, .02, .115, 0, 1, "metal_black").at(0, .255, 1.302), box(1.84, .62, .02, .001, 1, "walnut", "x").at(0, 0, H)); p.solid(1.84, .6, H + .02)
@prop("fridge_open", tags="residence level38 any", surface="metal", desc="Refrigerator 0.6 x 0.65 x 2.0 m standing open, lit, stocked shelves; the only light in a dark kitchen")
def fridge(p):
    W, Dp, H = .6, .62, 2.0; y0 = -Dp / 2; p.add(box(W, .03, H, .004, 1, "metal_grey").at(0, y0 + .015, 0))
    for s in (-1, 1): p.add(box(.045, Dp, H, .005, 2, "metal_grey").at(s * (W / 2 - .0225), 0, 0))
    p.add(box(W - .08, Dp, .05, .002, 1, "metal_grey").at(0, 0, H - .05), box(W - .08, Dp, .1, .002, 1, "metal_black").at(0, -.01, 0), front(W, .56, "metal_grey", .05).at(0, Dp / 2 + .028, .1)); iw = W - .09; L = "plastic_white"
    p.add(box(iw, .01, 1.25, 0, 1, L).at(0, y0 + .035, .69), box(iw, Dp - .04, .012, 0, 1, L).at(0, .01, .68), box(iw, Dp - .04, .01, 0, 1, L).at(0, .01, 1.94)); [p.add(box(.006, Dp - .04, 1.26, 0, 1, L).at(s * (iw / 2 - .003), .01, .685)) for s in (-1, 1)]
    for i in range(12): p.add(box(iw * .8, .004, .012, 0, 1, "plastic_grey").at(0, y0 + .042, .8 + i * .09))
    p.add(box(iw - .1, .3, .006, .002, 1, "light_cool").at(0, .02, 1.932), box(.012, .012, 1.0, .002, 1, "light_cool").at(-iw / 2 + .013, .24, .85)); sh = (.90, 1.15, 1.40, 1.64)
    for z in sh: p.add(box(iw - .014, .43, .006, .001, 1, "glass_clear").at(0, -.03, z), box(iw - .012, .016, .016, .002, 1, "alu_brushed").at(0, .19, z - .005))
    for x in (-.125, .125): p.add(stack([(.22, .38, .012, 0), (.235, .42, .012, .19)], "glass_frost", 3, 40, False).at(x, -.02, .695), box(.235, .012, .035, .003, 1, "plastic_white").at(x, .195, .855)); [p.add(ball(rnd(.03, .042), 12, R.choice(("food_apple", "food_green", "food_orange", "food_lemon"))).at(x + rnd(-.06, .06), rnd(-.13, .12), .7 + .05 * (i > 3))) for i in range(7)]
    def bot(x, y, z, r, h, m, c): p.add(lathe([(0, 0), (r * .95, 0), (r, .004), (r, h * .68), (r * .8, h * .76), (r * .35, h * .84), (r * .33, h * .94), (0, h * .94)], 20, m, 50).at(x, y, z), cyl(r * .38, h * .07, .001, 14, "tint_plastic").tint(*c).at(x, y, z + h * .93))
    bot(-.17, .05, sh[0], .038, .22, "tint_gloss", (.8, .1, .05)); p.nodes["Mesh"][-2].tint(.75, .73, .68); bot(-.08, .02, sh[0], .036, .2, "glass_bottle", (.02, .02, .02)); bot(-.07, -.1, sh[0], .036, .2, "glass_bottle", (.5, .4, .1)); bot(.0, .06, sh[0], .033, .19, "liquid_juice", (.1, .3, .08))
    p.add(box(.07, .07, .2, .003, 1, "tint_paper").tint(.62, .66, .7).at(.09, .03, sh[0]), box(.07, .07, .2, .003, 1, "tint_paper").tint(.75, .36, .1).rot(z=12).at(.18, .05, sh[0]))
    for x, y, w, d, h, c in ((-.15, .02, .17, .12, .06, (.7, .75, .78)), (-.14, .02, .15, .11, .05, (.35, .5, .62)), (.06, .03, .13, .18, .075, (.75, .73, .68)), (.19, .0, .09, .16, .11, (.55, .6, .5))): p.add(stack([(w * .9, d * .9, .015, 0), (w, d, .015, h * .85), (w * 1.03, d * 1.03, .016, h * .86), (w * 1.03, d * 1.03, .016, h)], "tint_plastic", 3).tint(*c).at(x, y, sh[1] + (.06 if w == .15 else .0)))
    p.add(cyl(.035, .085, .002, 20, "liquid_jam").at(-.18, .06, sh[2]), cyl(.036, .014, .001, 20, "tint_metal").tint(.75, .6, .3).at(-.18, .06, sh[2] + .085), cyl(.032, .1, .002, 20, "tint_paper").tint(.1, .22, .12).at(-.1, .08, sh[2]), cyl(.033, .012, .001, 20, "tint_metal").tint(.7, .7, .7).at(-.1, .08, sh[2] + .1), cyl(.05, .045, .003, 24, "tint_plastic").tint(.8, .79, .75).at(.02, .06, sh[2]), cyl(.05, .045, .003, 24, "tint_plastic").tint(.8, .79, .75).at(.022, .062, sh[2] + .046), box(.16, .11, .035, .006, 1, "tint_paper").tint(.72, .62, .3).rot(z=-9).at(.15, .05, sh[2]), box(.12, .1, .03, .01, 1, "food_cheese").rot(z=20).at(.15, .04, sh[2] + .035)); p.add(plate_like(.11).at(-.1, .02, sh[3]), box(.1, .06, .03, .01, 1, "food_meat").lump(.006, .03).at(-.1, .02, sh[3] + .012), stack([(.18, .24, .02, 0), (.2, .26, .02, .05), (.19, .25, .02, .07)], "tint_plastic", 3).tint(.7, .72, .74).at(.13, .0, sh[3]))
    p.node("Door", pivot=(-W / 2, Dp / 2 + .004, 0)); dr = group(box(W - .004, .05, 1.33, .005, 2, "metal_grey").at(0, .029, .665), box(W - .07, .01, 1.26, .002, 1, L).at(0, -.002, .7), *[group(box(W - .1, .1, .008, .002, 1, L).at(0, -.05, z), box(W - .1, .005, .07, .002, 1, "glass_frost").at(0, -.1, z), box(W - .1, .008, .01, .002, 1, "alu_brushed").at(0, -.1, z + .066)) for z in (.76, 1.1, 1.42, 1.72)]); dr = group(*[q for g in [dr] for q in g])
    for x, z, r, h, c in ((-.18, .77, .036, .27, (.05, .12, .06)), (-.09, .77, .04, .25, (.75, .74, .7)), (.0, .77, .04, .25, (.75, .74, .7)), (.11, .77, .036, .24, (.6, .3, .06)), (-.15, 1.11, .028, .15, (.55, .06, .04)), (-.07, 1.11, .026, .14, (.7, .55, .1)), (.02, 1.11, .03, .1, (.25, .14, .06)), (.12, 1.11, .03, .12, (.7, .7, .68))): dr.append(lathe([(0, 0), (r, 0), (r, h * .72), (r * .4, h * .85), (r * .4, h), (0, h)], 16, "tint_gloss", 50).tint(*c).at(x, -.05, z))
    dr += [q for q in tall_handle(.7).at(W / 2 - .05, .054, .95)]; w = Vector((-W / 2, Dp / 2 + .004, 0)); p.add([q.at(0, Dp / 2 + .004, 0).rot(z=108, pivot=w) for q in dr])
    p.light("Light", 0, .1, 1.55, kind="omni", kelvin=5200, lumens=300, range=4.5); p.solid(W, Dp, H); p.solid(.09, W, 1.33, -W / 2 - .16, Dp / 2 + .3, .665, rz=18)
def plate_like(r): return lathe([(0, .002), (r * .6, .002), (r * .62, 0), (r * .66, .003), (r, .016), (r - .002, .018), (r * .62, .007), (0, .006)], 32, "ceramic_white", 50)
@prop("extractor_ceiling", tags=T, surface="metal", mount="ceiling", desc="Ceiling extractor over an island, black steel box 1.2 x 0.6 m on two rods, filters, light strip, 0.75 m drop", collide=False)
def extr(p):
    z = -.95; p.add(frame(1.2, .6, .03, .2, .002, "metal_black").rot(x=90).at(0, .3, z + .1), box(1.2, .6, .012, .001, 1, "metal_black").at(0, 0, z + .19), *[box(.36, .5, .01, .001, 1, "metal_mesh").at(x, 0, z + .02) for x in (-.375, 0, .375)], box(1.1, .02, .004, 0, 1, "light_warm").at(0, .255, z + .003))
    for i in range(9): p.add(box(1.13, .008, .012, .001, 1, "alu_brushed").at(0, -.2 + i * .05, z + .012))
    for s in (-1, 1): p.add(tube([(s * .4, 0, z + .19), (s * .4, 0, 0)], .012, 12, 0, "metal_black"), cyl(.04, .012, .002, 20, "metal_black").at(s * .4, 0, -.012))
    p.light("Light", 0, .25, z, kind="area", kelvin=2900, lumens=700, range=3., size=[1.1, .04], down=True)
@prop("frying_pan", tags=T, surface="metal", mass=1.4, desc="Cast frying pan with a wooden spoon and the start of a sauce", **S)
def pan(p): p.add(lathe([(0, 0), (.105, 0), (.112, .003), (.138, .042), (.14, .045), (.136, .045), (.108, .006), (0, .005)], 44, "metal_black", 50), bar([(0, -.135, .036), (0, -.2, .05), (0, -.34, .062)], .024, .009, .05, "metal_black", False, (0, 0, 1), .004), lathe([(0, .0072), (.08, .0075), (.1, .006)], 26, "food_sauce", 180).lump(.0012, .03)); p.add([ball(rnd(.008, .014), 8, "food_orange", .6).lump(.002, .01, i).at(rnd(-.06, .06), rnd(-.06, .06), .008) for i in range(10)]); p.add(tube([(.02, .02, .016), (.13, .15, .062), (.2, .235, .09)], .006, 8, .03, "oak"), stack([(.03, .05, .012, 0), (.04, .06, .018, .004), (.03, .05, .012, .008)], "oak", 4, 60).rot(z=-40, x=-8).at(.01, .01, .01))
@prop("saucepan", tags="residence level38 any", surface="metal", mass=1.6, desc="Steel saucepan with lid askew", **S)
def pot(p): p.add(cup(.1, .12, .002, 40, "steel_fine", .1), tube([(-.098, 0, .1), (-.13, 0, .102), (-.29, 0, .112)], .009, 10, .02, "metal_black"), group(lathe([(0, .014), (.06, .011), (.095, .002), (.103, 0), (.103, .002), (.06, .013), (0, .016)], 40, "steel_fine", 50), cyl(.016, .018, .004, 16, "metal_black").at(0, 0, .016)).rot(y=5).at(.02, .012, .124))
@prop("cutting_board_veg", tags=T, surface="wood", mass=1.2, desc="Cutting board with half-chopped vegetables and a chef's knife", **S)
def cutb(p):
    p.add(slab(.44, .3, .025, .012, .003, 2, 3, "oak", "x")); p.add([cyl(rnd(.013, .017), rnd(.004, .009), .001, 12, "food_orange").rot(rnd(-8, 8), rnd(-8, 8)).at(-.1 + rnd(-.05, .06), rnd(-.08, .06), .025 + (i % 5 == 0) * .007) for i in range(18)], lathe([(0, 0), (.004, .004), (.012, .05), (.017, .13), (.012, .15), (0, .152)], 14, "food_orange", 180).rot(x=90, y=0).rot(z=35).at(-.14, .1, .042), [ball(rnd(.006, .012), 7, "food_green", .7).lump(.004, .01, i).at(.06 + rnd(-.03, .05), .06 + rnd(-.04, .04), .025) for i in range(14)])
    kn = group(plate([(0, 0), (.13, .0), (.19, .016), (.215, .044), (.0, .05)], .0022, (), .0008, 1, "steel_fine"), slab(.125, .024, .017, .008, .003, 1, 3, "metal_black").at(-.066, .032, -.007)); p.add(kn.rot(z=-24).at(-.02, -.05, .026))
@prop("knife_block", tags=T, surface="wood", mass=2, desc="Walnut knife block, one knife missing", **S)
def kb(p):
    p.add(slab(.1, .16, .22, .012, .003, 1, 3, "walnut", "z").rot(x=-14).at(0, 0, .018)); p.nodes["Mesh"][0].warp(lambda x, y, z: (x, y, max(z, 0)))
    for i, (x, y) in enumerate(((-.025, -.02), (.025, -.02), (-.025, .03), (0, .055))): p.add(slab(.018, .026, .11, .008, .003, 1, 3, "metal_black").at(x, y, .215).rot(x=-14).at(0, 0, .018))
    for x, y in ((-.025, -.02), (.025, -.02), (-.025, .03), (.025, .03), (0, .055)): p.add(box(.004, .036, .001, 0, 1, "void").at(x, y, .2202).rot(x=-14).at(0, 0, .018))
@prop("kettle", tags="residence level38 any", surface="metal", mass=1.2, desc="Matt black gooseneck kettle on its base", **S)
def kettle(p): p.add(cyl(.085, .018, .003, 36, "plastic_black"), lathe([(0, .02), (.08, .02), (.082, .024), (.07, .13), (.058, .15), (.056, .158), (.03, .163), (0, .164)], 40, "metal_black", 40), cyl(.012, .016, .004, 14, "walnut").at(0, 0, .163), tube(spline([(0, .072, .045), (0, .115, .06), (0, .125, .1), (0, .13, .15), (0, .165, .172), (0, .18, .165)], 6), 1, 12, 0, "metal_black", scale=lambda t: lerp(.0085, .005, t)), bar([(0, -.055, .15), (0, -.11, .165), (0, -.13, .12), (0, -.122, .05)], .02, .012, .03, "walnut", False, (0, 1, 0), .004))
@prop("dish_towel_hung", tags=T, surface="fabric", mount="wall", desc="Linen kitchen towel over a rail", gi="dynamic", collide=False)
def towel(p): p.add(tube([(-.25, 0, 0), (-.25, .05, 0), (.25, .05, 0), (.25, 0, 0)], .006, 10, .015, "metal_black"), hung(.42, .46, .3, "linen_grey", .05, .009))
def hung(w, front_, back, mat, y, r, thick=.004, seed=1, folds=3):
    """Cloth folded over a rail at height 0."""
    n = 22
    def f(u, v):
        s = v * (front_ + back + math.pi * r) - back; x = (u - .5) * w
        if s < 0: q, z = y - r, s
        elif s < math.pi * r: a = s / r; q, z = y - r * math.cos(a), r * math.sin(a)
        else: q, z = y + r, -(s - math.pi * r)
        d = min(1, -z / .12) if z < 0 else 0; k = 1 if q > y else -.35; return (x * (1 - .06 * d) + .01 * d * nz(z * 4, seed), q + d * k * (.012 * (1 + math.sin(u * 6.283 * folds + seed)) + .01 * nz(u * 3, z * 5, seed)), z + .006 * nz(u * 4, seed, 3) * d)
    return surf(f, n, 30, mat, thick=thick)
@prop("soap_bottles", tags="residence level38 any", surface="plastic", mass=.6, desc="Hand soap and washing-up liquid by the sink", **S)
def soap(p):
    def b(x, y, r, h, m, a): p.add(lathe([(0, 0), (r - .002, 0), (r, .003), (r, h * .72), (r * .85, h * .8), (.011, h * .83), (.011, h * .9), (0, h * .9)], 26, m, 45).at(x, y, 0), cyl(.012, .012, .001, 16, "plastic_black").at(x, y, h * .88), tube([(x, y, h * .93), (x, y, h * 1.04)], .004, 8, 0, "plastic_black"), group(slab(.016, .045, .009, .006, .002, 1, 3, "plastic_black").at(0, .012, 0)).rot(z=a).at(x, y, h * 1.03))
    b(-.05, 0, .034, .16, "glass_bottle", 20); b(.045, .01, .03, .18, "ceramic_white", -30)
if __name__ == "__main__": build()
