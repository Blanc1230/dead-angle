"""THE RESIDENCE, dining room and kitchen."""
import sys, os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from propkit import *
T = "residence any"; S = dict(mount="table", gi="dynamic", movable=True)
def tapered(w, d, h, r=.04, inset=.03, t=.04, mat="walnut", grain=None):
    """Table top with an undercut edge: thin at the rim, thicker inside."""
    return stack([(w - 2 * inset, d - 2 * inset, r, 0), (w - .004, d - .004, r, t * .62), (w, d, r, t * .68), (w, d, r, t - .002), (w - .004, d - .004, r, t)], mat, 5, 30, True, grain).at(0, 0, h - t)
@prop("dining_table_260", tags=T, surface="wood", desc="Walnut dining table 2.6 x 1.0 m, undercut top, two folded black steel legs")
def dtable(p):
    n = 5
    for i in range(n): p.add(box(2.6 - .008, 1.0 / n - .0006, .001, 0, 1, "walnut", "x").at(0, (i - 2) * 1.0 / n, .7399)) if False else None
    p.add(tapered(2.6, 1.0, .74, .012, .035, .042, "walnut", "x"))
    for s in (-1, 1):
        p.add(bar([(s * .92, -.40, .004), (s * .92, -.40, .69), (s * .92, .40, .69), (s * .92, .40, .004)], .09, .012, .02, "metal_black", True, (0, 0, 1))); p.add(box(.2, .5, .008, .001, 1, "metal_black").at(s * .92, 0, .69))
    p.add(box(1.75, .06, .035, .002, 1, "metal_black").at(0, 0, .663)); p.solid(2.6, 1.0, .05, 0, 0, .69).solid(.1, .82, .69, -.92).solid(.1, .82, .69, .92)
@prop("dining_chair", tags="residence level38 any", surface="wood", desc="Dining chair, walnut frame with curved back rail, wool seat pad")
def dchair(p):
    m = "walnut"; leg = lambda a, b, r0, r1: tube([Vector(a).lerp(Vector(b), t / 5) for t in range(6)], 1, 12, 0, m, scale=lambda t: lerp(r0, r1, t))
    for s in (-1, 1):
        p.add(leg((s * .215, .205, 0), (s * .2, .185, .455), .011, .0185)); b = spline([(s * .205, -.235, 0), (s * .2, -.19, .25), (s * .2, -.185, .44), (s * .212, -.215, .62), (s * .22, -.25, .775)], 5); p.add(tube(b, 1, 12, 0, m, scale=lambda t: .0115 + .008 * math.sin(math.pi * min(1, t * 1.15)) + .002))
        p.add(bar([(s * .2, .18, .415), (s * .2, -.18, .415)], .018, .04, 0, m, False, (0, 0, 1), .005))
    p.add(bar([(-.2, .185, .415), (.2, .185, .415)], .018, .04, 0, m, False, (0, 0, 1), .005), bar([(-.2, -.182, .415), (.2, -.182, .415)], .018, .04, 0, m, False, (0, 0, 1), .005))
    def back(u, v): a = (u - .5) * 1.25; x = math.sin(a) * .245 / math.sin(.625); y = -.262 - .075 * (math.cos(a) - math.cos(.625)) * 2.4 + .03; h = .088 * (1 - .28 * abs(2 * u - 1) ** 3); return (x, y - .03 * v, .745 + (v - .5) * h)
    k = surf(back, 24, 6, m, uv=lambda u, v: (v * .1, u * .52)); k.angle = 60; p.add(thicken(k, .016)); p.nodes["Mesh"][-1].angle = 50
    p.add(cushion(.43, .42, .05, "fabric_charcoal", 1.6, .012, .0028, None, .04, .06, dent=.006, keep=.8, crown=.7, base=.9).at(0, .005, .428)); p.solid(.46, .46, .05, 0, 0, .425).solid(.46, .06, .36, 0, -.25, .475).solid(.42, .42, .42)
@prop("dining_bench", tags=T, surface="wood", desc="Walnut bench 1.8 m")
def bench(p): p.add(tapered(1.8, .38, .45, .01, .02, .035, "walnut", "x")); [p.add(bar([(s * .66, -.15, .004), (s * .66, -.15, .41), (s * .66, .15, .41), (s * .66, .15, .004)], .06, .01, .015, "metal_black", True, (0, 0, 1))) for s in (-1, 1)]
@prop("bar_stool", tags="residence level38 any", surface="metal", desc="Counter stool 0.66 m, black steel, cognac leather seat with low back")
def stool(p):
    for x in (-1, 1):
        for y in (-1, 1): p.add(tube([(x * .2, y * .2, .003), (x * .155, y * .155, .63)], .0095, 10, 0, "metal_black"))
    p.add(tube([(-.185, -.185, .2), (.185, -.185, .2), (.185, .185, .2), (-.185, .185, .2)], .0075, 8, .02, "metal_black", True), tube([(-.155, -.155, .625), (.155, -.155, .625), (.155, .155, .625), (-.155, .155, .625)], .009, 8, .02, "metal_black", True))
    p.add(cushion(.4, .38, .055, "leather_cognac", 2.4, .014, .0028, None, .04, .07, dent=.008, keep=.8, crown=.7).at(0, .01, .63)); p.add(surf(lambda u, v: (.2 * math.sin((u - .5) * 2.1) / math.sin(1.05), -.19 - .05 * math.cos((u - .5) * 2.1) + .02 - .012 * v, .705 + v * .15 * (1 - .12 * (2 * u - 1) ** 4)), 16, 5, "leather_cognac", thick=.018)); [p.add(tube([(s * .11, -.16, .625), (s * .11, -.2, .66), (s * .11, -.226, .76)], .006, 8, .02, "metal_black")) for s in (-1, 1)]
    p.solid(.4, .4, .69).solid(.4, .05, .18, 0, -.21, .69)
# --- tableware --------------------------------------------------------------------------------------------------
def plate_(r=.135, mat="ceramic_white"): return lathe([(0, .003), (r * .55, .003), (r * .57, 0), (r * .62, 0), (r * .64, .004), (r * .97, .017), (r, .0195), (r * .985, .021), (r * .66, .009), (r * .6, .0065), (0, .006)], 44, mat, 50)
def bowl_(r=.075, h=.055, mat="ceramic_white"): return lathe([(0, .002), (r * .4, .002), (r * .42, 0), (r * .5, 0), (r * .52, .005), (r * .82, h * .45), (r, h), (r - .003, h + .001), (r * .8, h * .48), (r * .5, .01), (0, .007)], 40, mat, 60)
def glass_w(fill=.0, r=.038, h=.215): 
    q = lambda k: [(.036 * k, .094), (.041 * k, .115), (.042 * k, .135), (.038 * k, .175), (.033 * k, h)]; g = group(lathe([(0, .0025), (.03, .001), (.036, 0), (.0365, .0012), (.012, .005), (.004, .012), (.0033, .05), (.0045, .08), (.018, .086), *q(1), *[(a - .0012, b) for a, b in q(1)][::-1], (.015, .0875), (0, .086)], 32, "glass_clear", 70)); return g.extend([lathe([(0, .0872), (.0155, .0882), (.034, .0945), (.0393, .115), (.0402, min(.135, fill)), (.0402, fill), (0, fill)], 28, "glass_wine", 60)]) or g if fill > .1 else g
def tumbler(r=.036, h=.09, fill=0., n=28): g = group(lathe([(0, 0), (r * .9, 0), (r * .92, .002), (r, h), (r - .0018, h), (r * .92 - .0018, .008), (0, .007)], n, "glass_clear", 60)); return group(g, lathe([(0, .0075), (r * .9, .0085), (lerp(r * .92, r, fill / h) - .002, fill), (0, fill)], n, "liquid_water", 60)) if fill else g
def cutlery(kind):
    m = "steel_fine"
    if kind == "knife": q = [(-.009, -.11), (-.0085, .0), (-.0085, .06), (-.004, .095), (.004, .112), (.0085, .1), (.0095, .06), (.007, -.0), (.0085, -.11), (0, -.115)]; return plate(q[::-1], .0028, (), .0009, 1, m, "y").warp(lambda x, y, z: (x, y, z + .0016 * (y < -.0) * 1.))
    n, w = (("fork", .012) if kind == "fork" else ("spoon", .019)); hs = [(-.105, .0075), (-.09, .0085), (-.02, .0045), (.02, .004), (.035, .0055)]; g = Group()
    if n == "fork":
        g.append(plate([(a, y) for y, a in hs] + [(w, .052), (w, .06), (-w, .06), (-w, .052)] + [(-a, y) for y, a in hs[::-1]], .002, (), .0007, 1, m, "y")); g.extend(box(.0032, .045, .002, .0007, 1, m, "y").at(x, .081, 0) for x in (-.0104, -.0035, .0035, .0104))
    else: g.append(plate([(a, y) for y, a in hs] + [(w * math.sin(t), .073 - .03 * math.cos(t)) for t in [.35 + .22 * i for i in range(12)]] + [(-w * math.sin(t), .073 - .03 * math.cos(t)) for t in [.35 + .22 * i for i in range(12)]][::-1] + [(-a, y) for y, a in hs[::-1]], .002, (), .0007, 1, m, "y"))
    return g.warp(lambda x, y, z: (x, y, z + .010 * smooth((y - .0) / .05) * (1 - 1.25 * smooth((y - .045) / .055)) + (.007 * (x / w) ** 2 * smooth((y - .045) / .02) if n == "spoon" else 0) + .004 * smooth(-(y + .02) / .09)))
def small(id, desc, f, surface="tile", mass=.4, **k):
    @prop(id, tags=T + " level38" if k.pop("office", False) else T, desc=desc, surface=surface, mass=mass, **{**S, **k})
    def g(p): p.add(f())
small("plate_dinner", "Dinner plate 27 cm", lambda: plate_()); small("bowl_small", "Small bowl 15 cm", lambda: bowl_())
small("plate_stack", "Stack of six plates and four bowls", lambda: group(*[plate_(.135).rot(z=rnd(0, 90)).at(rnd(-.002, .002), rnd(-.002, .002), i * .0075) for i in range(6)], *[bowl_(.072).at(rnd(-.002, .002), rnd(-.002, .002), .045 + i * .0125) for i in range(4)]), mass=2.5)
small("wine_glass", "Wine glass, empty with a trace", lambda: glass_w(), "glass", .15); small("wine_glass_red", "Wine glass one third full of red wine", lambda: glass_w(.127), "glass", .3)
small("wine_glass_fallen", "Wine glass on its side", lambda: group(*[q.rot(x=90 + 6).rot(z=30) for q in glass_w()]).at(0, 0, .041), "glass", .15)
small("tumbler_water", "Water glass, half full", lambda: tumbler(fill=.05), "glass", .3, office=True); small("tumbler", "Water glass, empty", lambda: tumbler(), "glass", .2, office=True)
def bottle(kind=0, level=.16):
    q = [(0, .012), (.024, .006), (.031, 0), (.0365, .004), (.0372, .012), (.0372, .185), (.033, .212), (.018, .238), (.0142, .25), (.0138, .285), (.0152, .287), (.0152, .297), (.0138, .299), (.0095, .299)]; g = group(lathe(q, 32, "glass_bottle", 60)); lab = lathe([(.0375, .06), (.0375, .155)], 28, "wine_label", arc=250.); lab.uv = np.array([[0, 0]] * len(lab.uv)); n = 28
    u = []; [u.extend(((k / n + kind) / 4, -1 + 0.) if False else ((kind + a) / 4, -b) for a, b in ((k / n, 1), ((k + 1) / n, 1), ((k + 1) / n, 0), (k / n, 0))) for k in range(n)]; lab.uv = np.array(u); return group(g, lab.rot(z=-125 + 90)) 
@prop("wine_bottle", tags=T, surface="glass", mass=1.3, desc="Red wine bottle with label, corked", **S)
def wb(p): p.add(bottle(0), cyl(.0148, .045, .001, 20, "foil_red").at(0, 0, .256))
@prop("wine_bottle_open", tags=T, surface="glass", mass=.9, desc="Opened red wine bottle, cork beside it", **S)
def wb2(p): p.add(bottle(1), cyl(.011, .044, .001, 14, "cork").rot(y=90).rot(z=30).at(.075, .02, .011)); p.solid(.075, .075, .3)
@prop("whisky_bottle", tags=T, surface="glass", mass=1.1, desc="Square whisky decanter with stopper, one third full", **S)
def whisk(p): p.add(stack([(.082, .082, .012, 0), (.086, .086, .012, .004), (.086, .086, .012, .15), (.07, .07, .03, .165), (.034, .034, .016, .178), (.03, .03, .0149, .205), (.036, .036, .0179, .208), (.036, .036, .0179, .214)], "glass_clear", 4, 45), stack([(.07, .07, .008, .009), (.074, .074, .008, .012), (.074, .074, .008, .06)], "liquid_whisky", 3, 45), stack([(.024, .024, .008, .205), (.024, .024, .008, .216), (.045, .045, .008, .222), (.045, .045, .008, .255), (.038, .038, .008, .26)], "glass_clear", 3, 45))
@prop("candle_holder", tags=T, surface="metal", mass=.4, desc="Black candle holder with a half-burnt candle, unlit", **S)
def candle(p): p.add(lathe([(0, 0), (.05, 0), (.052, .003), (.05, .006), (.012, .009), (.008, .02), (.008, .1), (.015, .11), (.017, .122), (.0125, .122), (0, .118)], 30, "metal_black", 60), lathe([(0, .115), (.011, .115), (.0112, .24), (.009, .246), (.004, .243), (0, .243)], 18, "wax", 60).lump(.0012, .02), tube([(0, 0, .243), (.001, .001, .252), (.003, 0, .256)], .0008, 5, 0, "charcoal"))
@prop("candle_lit", tags=T, surface="metal", mass=.4, desc="The same candle, lit (small light marker)", **S)
def candle2(p): candle(p); p.add(lathe([(0, .252), (.003, .256), (.0052, .264), (.0035, .276), (0, .29)], 10, "flame", 180)); p.light("Light", 0, 0, .28, kind="omni", kelvin=1900, lumens=14, range=2.5, flicker=True)
def napkin(): return surf(lambda u, v: ((u - .5) * .2 + .008 * math.sin(v * 9), (v - .5) * .13 + .006 * math.sin(u * 8 + 1), .004 + .012 * abs(nz(u * 4, v * 3, 2)) + .01 * math.exp(-((u - .3 - v * .3) / .08) ** 2)), 14, 10, "linen_grey", thick=.003)
FOOD = "food"
def meal(k):
    """Half-eaten plate."""
    g = group(plate_())
    for i in range((5, 3, 7, 4)[k]): a = rnd(0, 6.28); r = rnd(.0, .05); g.append(box(rnd(.018, .03), rnd(.012, .02), rnd(.008, .013), .004, 1, "food_meat").lump(.003, .015, i + k * 9).rot(rnd(-15, 15), rnd(-15, 15), rnd(0, 180)).at(.03 + r * math.cos(a) * .6, r * math.sin(a) * .7, .0085))
    for i in range((9, 5, 4, 12)[k]): g.append(ball(rnd(.007, .011), 8, "food_green" if R.random() < .6 else "food_orange", .8).lump(.002, .01, i).at(-.045 + rnd(-.025, .025), rnd(-.035, .035), .007 + rnd(0, .006)))
    g.append(surf(lambda u, v: (.055 * math.sqrt(u) * math.cos(6.283 * v) * (1 + .3 * nz(math.cos(6.283 * v), math.sin(6.283 * v), k)) + .01, .05 * math.sqrt(u) * math.sin(6.283 * v) * (1 + .3 * nz(math.cos(6.283 * v), 3, k)), .0072 + .001 * (1 - u)), 3, 18, "food_sauce")); return g
def _cut(a, b): return group(*[q for q in group(cutlery("knife")).rot(z=a[2]).at(*a[:2], .0)], *[q for q in group(cutlery("fork")).rot(z=b[2]).at(*b[:2], .0)])
@prop("place_setting_eaten", tags=T, surface="tile", desc="Place setting, half-eaten meal, crossed cutlery, wine and water glass, crumpled napkin. Front = the diner's side", mount="table", gi="dynamic", collide=False)
def ps1(p): _setting(p, 0)
@prop("place_setting_eaten_b", tags=T, surface="tile", desc="Second half-eaten setting, knife fallen aside", mount="table", gi="dynamic", collide=False)
def ps2(p): _setting(p, 1)
@prop("place_setting_eaten_c", tags=T, surface="tile", desc="Third setting, barely touched, glass overturned", mount="table", gi="dynamic", collide=False)
def ps3(p): _setting(p, 2)
@prop("place_setting_empty", tags=T, surface="tile", desc="Clean place setting, never used", mount="table", gi="dynamic", collide=False)
def ps4(p):
    p.add(plate_(), plate_(.1).at(0, 0, .0085)); q = napkin(); p.add(box(.09, .19, .008, .003, 1, "linen_grey").at(-.2, 0, 0)); p.add(cutlery("fork").rot(z=0).at(-.2, 0, .008), group(cutlery("knife")).at(.17, 0, 0), cutlery("spoon").at(.2, 0, 0), group(*glass_w()).at(.16, -.2, 0), group(*tumbler()).at(.08, -.22, 0)); p.nodes["Mesh"][:] = [q.rot(z=180) for q in p.nodes["Mesh"]]
def _setting(p, k):
    g = group(meal(k)); c = [((.02, .01, 65), (-.03, -.02, -40)), ((.19, .05, 12), (.03, -.01, 70)), ((.17, 0, 2), (-.17, 0, -3))][k]; kn = group(cutlery("knife")).rot(z=c[0][2]).at(c[0][0], c[0][1], .021 if k == 0 else 0); fk = cutlery("fork").rot(z=c[1][2]).at(c[1][0], c[1][1], .02 if k < 2 else 0); g.extend(kn); g.extend(fk)
    g.append(napkin().rot(z=(20, 80, 5)[k]).at((-.23, -.24, -.24)[k], (.02, -.05, .03)[k], 0)); g.extend(glass_w((.122, .109, 0)[k]).at(.17, -.2, 0) if k < 2 else [q.rot(x=96).rot(z=50).at(.2, -.14, .041) for q in glass_w()]); g.extend(tumbler(fill=(.04, .06, .055)[k]).at(.07, -.23, 0)); p.add([q.rot(z=180) for q in g])
@prop("serving_dish", tags=T, surface="tile", mass=2, desc="Serving dish with the rest of a roast and a carving fork", **S)
def serve(p):
    p.add(stack([(.3, .18, .08, 0), (.32, .2, .09, .004), (.38, .25, .11, .045), (.384, .254, .112, .048), (.376, .246, .11, .048), (.31, .19, .085, .01), (.01, .01, .004, .009)], "ceramic_black", 6, 60, False)); p.add(cyl(.05, .15, .02, 18, "food_meat", .042, 3).lump(.012, .05, 4).rot(y=90).at(-.12, .0, .055)); [p.add(cyl(.045, .008, .003, 16, "food_meat").lump(.004, .03, i).rot(y=70 + i * 6).at(.05 + i * .022, rnd(-.01, .01), .035)) for i in range(4)]
    for i in range(16): p.add(ball(rnd(.012, .018), 9, "food_orange" if i % 3 else "food_green").lump(.004, .02, i).at(rnd(-.12, .12), R.choice((-1, 1)) * rnd(.055, .08), .012))
    p.add(cutlery("fork").scale(1.35).rot(z=70, x=-6).at(.16, .02, .05))
@prop("bread_board", tags=T, surface="wood", mass=1, desc="Bread board with a cut loaf, slices, crumbs and a bread knife", **S)
def bread(p):
    p.add(slab(.42, .24, .018, .03, .004, 2, 4, "oak", "x")); l = subdiv(box(.2, .1, .075, .02, 1, "food_bread"), 1).lump(.006, .05, 2).at(-.07, 0, .017); p.add(l)
    for i in range(3): p.add(slab(.09, .07, .012, .03, .003, 1, 4, "food_crumb").rot(x=(0, 0, 12)[i], z=90 + rnd(-20, 20)).at(.09 + i * .028, rnd(-.03, .02), .019 + i * .008))
    for i in range(26): p.add(box(*[rnd(.0015, .004) for _ in range(3)], 0, 1, "food_bread").at(rnd(-.05, .2), rnd(-.1, .1), .018))
    p.add(group(plate([(0, 0), (.19, .004), (.21, .018), (.2, .03), (0, .03)], .0018, (), .0005, 1, "steel_fine"), slab(.12, .028, .016, .008, .003, 1, 3, "walnut_dark").at(-.06, .016, -.007)).rot(z=8).at(-.02, -.112, .022))
@prop("fruit_bowl", tags="residence level38 any", surface="wood", mass=2, desc="Turned walnut bowl with apples, pears and lemons", **S)
def fruit(p):
    p.add(lathe([(0, .004), (.06, .004), (.065, 0), (.075, .003), (.13, .05), (.155, .085), (.15, .088), (.122, .055), (.07, .014), (0, .012)], 48, "walnut", 60))
    ap = lambda r, m: group(lathe([(0, r * .28), (r * .25, r * .06), (r * .55, r * .08), (r * .9, r * .55), (r, r * 1.05), (r * .85, r * 1.55), (r * .5, r * 1.8), (r * .2, r * 1.72), (0, r * 1.5)], 18, m, 180), tube([(0, 0, r * 1.5), (r * .06, 0, r * 2.05)], .0012, 5, 0, "walnut_dark"))
    for i, (x, y, z, r, m) in enumerate(((-.05, -.03, .02, .038, "food_apple"), (.05, -.04, .02, .037, "food_apple_green"), (0, .055, .02, .039, "food_apple"), (0, 0, .068, .036, "food_apple_green"))): p.add(ap(r, m).rot(rnd(-35, 35), rnd(-35, 35), rnd(0, 360), (0, 0, r)).at(x, y, z))
    for x, y, a in ((-.075, .055, 30), (.085, .035, -50), (.005, -.085, 10)): p.add(lathe([(0, 0), (.007, .004), (.012, .01), (.024, .024), (.027, .04), (.024, .056), (.011, .071), (.006, .077), (0, .08)], 16, "food_lemon", 180).lump(.0012, .012).at(0, 0, -.04).rot(y=90).rot(z=a).at(x, y, .064))
@prop("espresso_cup", tags="residence level38 any", surface="tile", mass=.25, desc="Espresso cup on a saucer, half drunk", **S)
def esp(p): p.add(plate_(.06), cup(.031, .052, .003, 26, "ceramic_white", .021, foot=.0).at(0, 0, .006), tube(spline([(.029, 0, .047), (.045, 0, .046), (.045, 0, .028), (.026, 0, .024)], 5), .0032, 8, 0, "ceramic_white"), cyl(.0262, .001, 0, 22, "liquid_coffee").at(0, 0, .036), cutlery("spoon").scale(.55).rot(z=60).at(.034, .036, .0165))
@prop("vase_tall", tags="residence level38 any", surface="tile", mass=2, desc="Tall matt black vase with three bare branches", **{**S, "movable": False})
def vase(p):
    p.add(lathe([(0, 0), (.055, 0), (.075, .02), (.085, .12), (.07, .26), (.035, .34), (.032, .37), (.038, .385), (.034, .385), (.028, .37), (.03, .34), (0, .33)], 40, "ceramic_black", 60))
    def branch(a, d, l, r, dep):
        pts = [a]; v = Vector(d).normalized()
        for i in range(7): v = (v + Vector((rnd(-.16, .16), rnd(-.16, .16), rnd(-.02, .1)))).normalized(); pts.append(pts[-1] + v * l / 7)
        p.add(tube(spline(pts, 2), 1, 5, 0, "bark", scale=lambda t: r * (1 - .75 * t)))
        if dep:
            for i in range(R.randint(2, 4)): k = R.randint(2, 6); branch(pts[k], v + Vector((rnd(-1, 1), rnd(-1, 1), rnd(0, .6))), l * rnd(.3, .5), r * .55, dep - 1)
    for i in range(3): a = i * 2.1 + .4; branch(Vector((.01 * math.cos(a), .01 * math.sin(a), .3)), (.28 * math.cos(a), .28 * math.sin(a), 1), rnd(.6, .8), .005, 2)
    p.solid(.17, .17, .385)
if __name__ == "__main__": build()
