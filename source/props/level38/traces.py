"""LEVEL 38: the traces of a day that stopped at 17:30. tools/bl source/props/level38/traces.py [--only=...]"""
import sys, os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import propkit
from propkit import *
KW = dict(tags="level38", gi="dynamic", collide=True)


def blob(rx, ry, seed, n=40, h=.0022, mat="coffee_spill", fingers=.25):
    """Flat puddle with an uneven outline and a rounded edge."""
    r = random.Random(seed); ph = [r.uniform(0, 6.28) for _ in range(6)]; O = []
    for i in range(n): a = 2 * math.pi * i / n; k = 1 + fingers * (.5 * math.sin(2 * a + ph[0]) + .35 * math.sin(3 * a + ph[1]) + .3 * math.sin(5 * a + ph[2]) + .15 * math.sin(9 * a + ph[3])); O.append((rx * k * math.cos(a), ry * k * math.sin(a)))
    return plate(O, h, (), h * .45, 2, mat, angle=80)


@prop("l38_cake", mount="table", surface="paper", desc="birthday cake on a board, one slice gone, knife, candles blown out", **KW)
def cake(p):
    r, h, z = .118, .072, .008; p.add(cyl(.155, .006, .002, 48, "cardboard"))
    prof = [(0, 0), (r - .001, 0), (r, .003), (r, h - .008), (r - .008, h), (0, h)]; a = 318                              # the slice that somebody took
    p.add(lathe(prof, 56, "food_cream", arc=a).at(0, 0, .006)); p.add(plate([(0, 0)] + [(r * .93 * math.cos(math.radians(t)), r * .93 * math.sin(math.radians(t))) for t in np.linspace(0, a, 48)], .0008, (), 0, 1, "l38_icing_top").uvfit(axes="xy").at(0, 0, .006 + h))
    for t in (0, a):
        q = math.radians(t)
        for i, m in enumerate(("food_sponge", "food_cream", "food_sponge", "food_cream", "food_sponge")):
            z0, z1 = .003 + i * h / 5, .003 + (i + 1) * h / 5; s = 1 if t else -1
            P = box(r - .006, .0016, z1 - z0 - .0006, 0, 1, m).at((r - .006) / 2 + .001, s * .0006, .006 + z0 - .002).rot(z=t); p.add(P)
    for i in range(18):
        t = math.radians(i * a / 18 + 6); p.add(ball(.0095, 10, "food_cream", .9).at(r * .88 * math.cos(t), r * .88 * math.sin(t), .006 + h - .002))
    for i, t in enumerate((40, 95, 150, 215, 270)): x, y = .052 * math.cos(math.radians(t)), .052 * math.sin(math.radians(t)); p.add(cyl(.0026, .05, .0004, 10, "tint_gloss").tint(*((.5, .12, .10), (.16, .24, .4), (.7, .6, .3))[i % 3]).rot(x=rnd(-6, 6), y=rnd(-6, 6)).at(x, y, .006 + h)); p.add(cyl(.0005, .007, 0, 6, "charcoal").at(x, y, .006 + h + .049))
    p.add(box(.20, .022, .0016, .0004, 1, "steel_polished").at(.20, -.10, .0), box(.10, .018, .012, .004, 2, "plastic_black").at(.35, -.10, 0))
    for i in range(14): p.add(ball(rnd(.0012, .003), 6, "food_sponge").at(rnd(.05, .16), rnd(-.10, -.02), .006))


@prop("l38_cake_plate", mount="table", surface="paper", desc="paper plate with a slice of cake, two bites gone, plastic fork", **KW)
def cake_plate(p):
    p.add(lathe([(0, .002), (.058, .002), (.075, .012), (.086, .013), (.0862, .0142), (.074, .0135), (.057, .0035), (0, .0035)], 40, "paper"))
    O = [(0, .0), (.092, -.022), (.092, .026)]; O = [(-.03, 0.004), (.012, -.013), (.030, -.004), (.052, -.018), (.056, .020), (.008, .014)]
    for i, m in enumerate(("food_sponge", "food_cream", "food_sponge", "food_cream")): p.add(plate(O, .0125, (), .0008, 1, m).at(0, 0, .004 + i * .0125))
    p.add(box(.09, .008, .002, .0006, 1, "plastic_white").rot(z=52).at(-.028, -.036, .006))


@prop("l38_lunch", mount="table", surface="paper", desc="half-eaten lunch box, rice, vegetables, chopsticks across the corner", **KW)
def lunch(p):
    w, d, h = .22, .15, .042; o = rrect(w, d, .022, 5); i = rrect(w - .004, d - .004, .020, 5); p.add(plate(o, .0018, (), 0, 1, "tint_plastic").tint(.05, .05, .055)); p.add(plate(o, h, (i,), .0008, 1, "tint_plastic").tint(.05, .05, .055)); p.add(box(.0016, d - .006, h - .006, 0, 1, "tint_plastic").tint(.05, .05, .055).at(.02, 0, .001))
    for k in range(150): x, y = rnd(-.100, .008), rnd(-.064, .064); lv = .024 * smooth((.03 - x) / .10) * (1 if y > -.02 else .55); p.add(ball(.0036, 6, "food_rice", .55).rot(x=rnd(-70, 70), z=rnd(0, 180)).at(x, y, .002 + rnd(0, max(.002, lv))))
    p.add(surf(lambda u, v: (-.10 + .108 * u, -.066 + .132 * v, .003 + .020 * smooth((1 - u) * 1.3) * (1 if v > .4 else .5) + .002 * nz(u * 9, v * 9)), 12, 12, "food_rice"))
    for k in range(13): p.add(slab(rnd(.018, .03), rnd(.012, .018), rnd(.006, .010), .004, .002, 1, 3, "food_green").rot(x=rnd(-16, 16), y=rnd(-16, 16), z=rnd(0, 180)).at(rnd(.036, .096), rnd(.012, .058), .003 + rnd(0, .010)))
    for k in range(5): p.add(cyl(.010, .005, .001, 14, "food_orange").rot(x=rnd(-30, 30), y=rnd(-30, 30)).at(rnd(.034, .096), rnd(-.014, .02), .004 + rnd(0, .010)))
    for k in range(4): p.add(slab(.036, .020, .011, .006, .003, 2, 4, "food_meat").rot(x=rnd(-9, 9), z=rnd(-25, 25)).at(.048 + (k % 2) * .036, -.052 + (k // 2) * .024, .003 + .004 * (k % 2)))
    for s in (0, 1): p.add(tube([(-.10, -.10 + s * .011, h + .003), (.125, -.045 + s * .016, h + .003)], .0026, 8, mat="bamboo"))
    p.add(slab(w + .004, d + .004, .006, .022, .001, 1, 5, "glass_tint").rot(z=24).at(-.02, .19, 0))


@prop("l38_spill", mount="table", surface="paper", desc="paper cup lying on its side, coffee over the desk edge", **KW)
def spill(p):
    C = lathe([(0, 0), (.028, 0), (.0295, .001), (.0405, .104), (.0425, .105), (.0425, .108), (.0395, .108), (.0285, .004), (0, .004)], 32, "paper"); S = lathe([(.0335, .030), (.0392, .082), (.0385, .082), (.0328, .030)], 32, "cardboard", close=True); p.add(group(C, S).rot(y=84).at(-.07, .0, .0415).rot(z=20))
    p.add(blob(.105, .07, 3).at(.10, .035, 0)); p.add(blob(.030, .018, 8, 24).at(.24, .10, 0)); p.add(blob(.012, .010, 9, 18).at(.275, .02, 0)); p.add(blob(.016, .008, 4, 18).at(-.02, .10, 0))


@prop("l38_spill_floor", mount="floor", surface="wet", desc="coffee that ran off the desk, on carpet", **{**KW, "collide": False})
def spill_floor(p): S = dict(h=.0008, mat="coffee_stain"); p.add(blob(.16, .11, 12, 48, **S)); p.add(blob(.03, .03, 14, 20, **S).at(.22, .06, 0)); p.add(blob(.018, .022, 15, 18, **S).at(-.2, -.09, 0))


@prop("l38_leaflet", mount="table", surface="paper", desc="fire-drill leaflet, slightly bent, 148 x 210 mm", **KW)
def leaflet(p): p.add(surf(lambda u, v: (-.074 + .148 * u, -.105 + .21 * v, .0006 + .006 * (v - .5) ** 2 + .004 * smooth((u - .7) / .3) * smooth((v - .6) / .4)), 6, 8, "l38_leaflet", uv=lambda u, v: (u, 1 - v), thick=.0003))


@prop("l38_leaflet_wall", mount="wall", surface="paper", desc="the same leaflet in an acrylic frame", **KW)
def leaflet_wall(p): p.add(box(.168, .005, .23, .001, 1, "plastic_white").at(0, .0025, -.115)); p.add(card(.148, .21, "l38_leaflet").at(0, .0056, -.105))


@prop("l38_phone", mount="table", surface="glass", desc="smartphone face up, incoming call", **KW)
def phone(p): p.add(slab(.072, .148, .0078, .011, .0018, 2, 6, "metal_black")); p.add(flat(.067, .139, "screen_phone").at(0, 0, .0080))


@prop("l38_display_call", mount="wall", surface="glass", desc="85-inch wall display, video call still running", **KW)
def display_call(p): p.add(box(1.90, .045, 1.09, .004, 2, "metal_black").at(0, .0245, -.545)); p.add(card(1.872, 1.053, "screen_call").at(0, .0476, -.5265))


@prop("l38_lift_display", mount="wall", surface="glass", desc="floor display above a lift, showing 38", **KW)
def lift_display(p): p.add(box(.26, .018, .13, .002, 1, "metal_black").at(0, .009, -.065)); p.add(card(.24, .12, "screen_lift").at(0, .0186, -.06))


@prop("l38_call_panel", mount="wall", surface="metal", desc="lift call plate of the tower, display showing 38, both buttons, down lit", **KW)
def call_panel(p):
    p.add(box(.11, .010, .24, .002, 1, "metal_black").at(0, .005, -.12), card(.072, .048, "l38_call_display").at(0, .0103, .044))
    for z, on in ((.012, False), (-.052, True)): s = 1 if on else -1; p.add(lathe([(.0165, 0), (.0205, 0), (.0205, .005), (.0195, .006), (.0175, .006), (.0165, .005)], 28, "steel_polished", close=True).rot(x=-90).at(0, .010, z), cyl(.0163, .0045, .0008, 28, "led_amber" if on else "plastic_dark").rot(x=-90).at(0, .010, z), plate([(-.0065, -s * .0045), (.0065, -s * .0045), (0, s * .0065)][::s], .0006, (), 0, 1, "void" if on else "steel_polished").rot(x=-90).at(0, .0146, z))


@prop("l38_cabin_panel", mount="wall", surface="metal", desc="operating panel of a lift for the upper third of the tower, 38 lit", **KW)
def cabin_panel(p): p.add(box(.24, .014, .62, .003, 1, "steel_brushed").at(0, .007, -.31), card(.20, .42, "l38_cabin").at(0, .0146, -.24), box(.13, .002, .076, .0005, 1, "metal_black").at(0, .0145, .197), card(.111, .074, "l38_call_display").at(0, .0157, .198))


@prop("sign_l38_3802", mount="wall", surface="metal", desc="door plate 3802 Conference Room B", **{**KW, "collide": False})
def plate_b(p): p.add(box(.2, .004, .2, .0008, 1, "metal_black").at(0, .002, -.1), card(.197, .197, "l38_plate_3802").at(0, .0045, -.0985))


@prop("l38_direction", mount="ceiling", surface="metal", desc="suspended direction sign of the reception, another text on each side, hangs 0.42 m below the ceiling", **KW)
def direction(p):
    w, h = 1.04, .38; p.add(box(w + .012, .028, h + .012, .003, 1, "metal_black").at(0, 0, -.426 - h), card(w, h, "l38_direction", (0, 0, 1, .5)).at(0, .0146, -.42 - h), Part([(w / 2, 0, 0), (-w / 2, 0, 0), (-w / 2, 0, h), (w / 2, 0, h)], [4], [0, 1, 2, 3], [(0, -1), (1, -1), (1, -.5), (0, -.5)], "l38_direction").rot(z=180).at(0, -.0146, -.42 - h))
    for s in (-1, 1): p.add(cyl(.003, .42, 0, 8, "steel_brushed").at(s * (w / 2 - .08), 0, -.42), cyl(.016, .006, .001, 14, "steel_brushed").at(s * (w / 2 - .08), 0, -.006))
    p.solid(w + .012, .03, h + .012, 0, 0, -.426 - h)


for _n, _m, _d in (("light", "marble_white", "light"), ("dark", "marble_black", "black")): prop(f"l38_plinth_{_n}", mount="floor", surface="stone", desc=f"plinth of {_d} marble for a sculpture, 0.95 m, shadow gap at the floor", **KW)(lambda p, m=_m: p.add(box(.40, .40, .05, 0, 1, "metal_black"), box(.46, .46, .90, .003, 2, m, "z").at(0, 0, .05)) and p.solid(.46, .46, .95))


def letters(p, s, size, depth, gap=0.):
    """Cut steel letters from the project's own open typeface."""
    f = bpy.data.fonts.load(os.path.join(propkit.ROOT, "game/assets/fonts/IBMPlexSansTC-Medium.ttf")); c = bpy.data.curves.new("t", "FONT"); c.body = s; c.font = f; c.size = size; c.extrude = depth / 2; c.bevel_depth = .0012; c.bevel_resolution = 1; c.align_x = "CENTER"; c.space_character = 1.10; c.resolution_u = 5
    o = bpy.data.objects.new("t", c); bpy.context.scene.collection.objects.link(o); e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = bpy.data.meshes.new_from_object(e); bpy.data.objects.remove(o)
    V = np.array([v.co for v in me.vertices]); ln = [len(q.vertices) for q in me.polygons]; lv = [i for q in me.polygons for i in q.vertices]; uv = V[lv][:, :2]; P = Part(V, ln, lv, uv, "l38_steel_letters", angle=32); bpy.data.meshes.remove(me); P.rot(x=90); P.rot(z=180); return P


@prop("l38_name", mount="wall", surface="metal", desc="company name in cut steel letters, 7 m, stands 25 mm off the wall", **{**KW, "collide": False})
def name(p): P = letters(p, "ORREN VALE CAPITAL", .80, .024); p.add(P.at(0, .036, 0)); [p.add(cyl(.004, .026, 0, 8, "metal_black").rot(x=-90).at(x, 0, .28)) for x in np.linspace(-3.0, 3.0, 13)]


@prop("l38_name_small", mount="wall", surface="metal", desc="company name in small steel letters, 1.7 m", **{**KW, "collide": False})
def name_small(p): p.add(letters(p, "ORREN VALE CAPITAL", .34, .010).at(0, .012, 0))


if __name__ == "__main__": build()
