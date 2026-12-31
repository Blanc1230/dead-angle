"""THE RESIDENCE, study and walls: shelves, books, desk, pictures, objects."""
import sys, os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from propkit import *
T = "residence any"; S = dict(mount="table", gi="dynamic", movable=True)
SP = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "spines.json")))
def book(i, t=.03, h=.23, d=.16, detail=1):
    """Standing book, spine towards +y, thickness along x, bottom z=0. i picks the spine from the 32-cell atlas."""
    i %= 32; c = SP[i]; u, v = (i % 16) / 16, (i // 16) / 2; g = Group(); cv = .0022
    g.append(box(t - 2 * cv, d - .008, h - .006, 0, 1, "paper_edge").at(0, -.002, .003))
    for s in (-1, 1): g.append(box(cv, d, h, .0006 if detail else 0, 1, "tint_cloth").tint(*c).at(s * (t / 2 - cv / 2), 0, 0))
    n = 3 if detail else 2; sp = surf(lambda a, b: (-(a - .5) * t, d / 2 + .003 * math.sin(math.pi * a), b * h), n, 1, "book_spines", uv=lambda a, b: (lerp(u + .004, u + .0585, a), -lerp(v + .496, v + .004, b))); sp.angle = 60; g.append(sp); return g
def lying(i, t, h, d): return book(i, t, h, d).rot(y=90).at(-h / 2 + h, 0, t / 2) if False else book(i, t, h, d).at(0, 0, -h / 2).rot(y=90).at(h / 2 - h / 2, 0, t / 2)
def row(w, hmax=.29, seed=0, depth=.16, lean_=True, fill=1., front=.0, detail=1):
    """Books standing in a row from x=0 to w; heights and depths vary, a few lean, gaps at the end."""
    rr = random.Random(seed); x = 0; g = Group(); run_ = rr.randint(0, 31)
    while x < w * fill - .02:
        t = rr.choice((.014, .018, .022, .026, .03, .036, .044, .05)); h = min(hmax - .012, rr.uniform(.18, .25) if rr.random() < .8 else rr.uniform(.25, .30)); d = min(depth, h * rr.uniform(.62, .74))
        if x + t > w: break
        b = book(run_, t, h, d, detail); run_ += rr.choice((1, 1, 3, 7)); a = 0
        g.extend(b.rot(z=rr.gauss(0, .5)).at(x + t / 2, front - d / 2 - abs(rr.gauss(0, .007)), 0)); x += t + rr.uniform(.0002, .0014)
    if lean_ and x < w - .10:
        t, h = .024, .215; a = 14; g.extend(book(run_ + 5, t, h, .15).rot(y=-a).at(x + t / 2 + h * math.sin(D(a)) * .0 + .006 + h * math.sin(D(a)), front - .08, t / 2 * math.sin(D(a)))) if False else g.extend(book(run_ + 5, t, h, .15).at(t / 2, 0, 0).rot(y=-a).at(x + .003 + h * math.sin(D(a)) * 0, front - .085, 0).mirror("x").mirror("x"))
    return g
def stack_(n, seed=0, big=False):
    rr = random.Random(seed); z = 0; g = Group()
    for i in range(n): t = rr.uniform(.018, .045); h = rr.uniform(.21, .27) * (1.3 if big else 1) * (1 - i * .035); d = h * .72; g.extend(lying(rr.randint(0, 31), t, h, d).rot(z=rr.gauss(0, 6)).at(0, 0, z)); z += t
    return g, z
@prop("bookshelf_240", tags="residence level38 any", surface="wood", desc="Wall-high bookshelf 2.4 x 2.45 m, walnut shelves in a black steel frame, about 150 books, ceramics, boxes, gaps")
def shelf(p):
    W, H, Dp = 2.4, 2.45, .33; zs = [.06, .42, .78, 1.14, 1.5, 1.86]; xs = [-1.19, -.4, .4, 1.19]
    for x in xs:
        for y in (-Dp / 2 + .01, Dp / 2 - .01): p.add(box(.02, .02, H, .0015, 1, "metal_black", "z").at(x, y, 0))
        p.add(box(.018, Dp - .04, .018, .001, 1, "metal_black").at(x, 0, H - .018), box(.018, Dp - .04, .018, .001, 1, "metal_black").at(x, 0, .02))
    for z in zs + [2.2]: p.add(box(W - .02, Dp - .01, .026, .0015, 1, "walnut", "x").at(0, 0, z))
    p.add(box(.78, .008, .33, 0, 1, "walnut_dark").at(0, -Dp / 2 + .02, .447), box(.78, .008, .33, 0, 1, "walnut_dark").at(-.8, -Dp / 2 + .02, 1.527)); p.node("Books", "dynamic"); F = Dp / 2 - .035
    plan = {(0, 0): ("s", 4, 1), (1, 0): ("r", 1, .7), (2, 0): ("b",), (0, 1): ("r", 2, 1), (1, 1): ("r", 3, .55, "vase"), (2, 1): ("r", 4, .95), (0, 2): ("r", 5, .6, "stack"), (1, 2): ("r", 6, 1), (2, 2): ("r", 7, .5, "photo"), (0, 3): ("r", 8, .9), (1, 3): ("sculpt",), (2, 3): ("r", 9, 1), (0, 4): ("r", 10, .45, "bowl"), (1, 4): ("r", 11, .85), (2, 4): ("r", 12, .7), (0, 5): ("r", 13, 1), (1, 5): ("r", 14, .6), (2, 5): ("boxes",)}
    for (i, j), q in plan.items():
        x0, x1 = xs[i] + .016, xs[i + 1] - .016; z = zs[j] + .0262; w = x1 - x0; hm = (zs + [2.2])[j + 1] - zs[j] - .03
        if q[0] == "r": p.add(row(w, hm, q[1] * 13, .2, q[2] < .95, q[2], F, 0).at(x0, 0, z))
        if q[0] == "s": p.add(stack_(5, 3, True)[0].at(x0 + .2, .02, z), stack_(3, 9, True)[0].at(x0 + .56, .0, z))
        if q[0] in ("b", "boxes"): [p.add(slab(.33, .26, .24, .006, .002, 1, 2, "tint_cloth").tint(*c).at(x0 + .2 + k * .36, .0, z), box(.07, .003, .035, .0005, 1, "brass").at(x0 + .2 + k * .36, .1315, z + .13), card(.055, .022, "paper").at(x0 + .2 + k * .36, .1335, z + .137)) for k, c in enumerate(((.10, .10, .11), (.23, .20, .16)))]
        ex = q[3] if len(q) > 3 else q[0]; x = x1 - .15
        if ex == "vase": p.add(lathe([(0, 0), (.05, 0), (.075, .03), (.082, .08), (.06, .15), (.03, .19), (.034, .21), (.029, .21), (.025, .19), (0, .17)], 32, "ceramic_black", 60).at(x, 0, z))
        if ex == "stack": g, t = stack_(4, 21); p.add(g.at(x + .0, .02, z), ball(.035, 20, "marble_white").at(x, .02, z + t))
        if ex == "photo": p.add(photo(0).rot(z=-14).at(x - .02, .03, z))
        if ex == "bowl": p.add(lathe([(0, .006), (.045, .004), (.05, 0), (.06, .004), (.11, .05), (.13, .085), (.126, .086), (.105, .054), (.055, .012), (0, .012)], 36, "walnut", 60).at(x - .04, 0, z))
        if ex == "sculpt": p.add(box(.12, .1, .025, .002, 1, "marble_black").at((x0 + x1) / 2, 0, z), ring(.085, .02, "brass").at((x0 + x1) / 2, 0, z + .122)); p.add(stack_(3, 33)[0].at(x0 + .17, .02, z), lying(2, .02, .24, .17).at(x1 - .28, .02, z))
    p.solid(W, Dp, H)
def ring(r, t, mat): return surf(lambda u, v: ((r + t * math.cos(v * 6.2832) * (1 + .5 * math.sin(u * 6.2832))) * math.cos(u * 6.2832), t * .8 * math.sin(v * 6.2832) + .02 * math.sin(u * 12.566), (r + t * math.cos(v * 6.2832) * (1 + .5 * math.sin(u * 6.2832))) * math.sin(u * 6.2832)), 40, 12, mat, True, True)
def photo(k, w=.17, h=.22, mat="walnut"):
    u, v = (k % 4) / 4, (k // 4) / 2; g = group(frame(w, h, .013, .014, .0015, mat), card(w - .02, h - .02, "photo_mat").at(0, .001, .01), card(w - .05, h - .055, "photos", (u, v, u + .25, v + .5)).at(0, .0015, .0275), card(w - .022, h - .022, "glass_clear").at(0, .004, .011), box(w - .01, .003, h - .01, 0, 1, "walnut_dark").at(0, -.006, .005)); return group(*[q.rot(x=12) for q in g], box(.03, .003, h * .8, .001, 1, "walnut_dark").rot(x=-16).at(0, -.092, .002))
@prop("photo_frame_a", tags="residence level38 any", surface="wood", mass=.3, desc="Standing framed photograph, coast", **S)
def pf(p): p.add(photo(0))
@prop("photo_frame_b", tags="residence level38 any", surface="wood", mass=.3, desc="Standing framed photograph, two people on a pier", **S)
def pf2(p): p.add(photo(1, .22, .17, "metal_black"))
@prop("photo_frame_c", tags="residence level38 any", surface="wood", mass=.3, desc="Standing framed photograph, mountain", **S)
def pf3(p): p.add(photo(2, .15, .2, "alu_brushed"))
def _set(id, desc, f, turned=False, **k):
    @prop(id, tags="residence level38 any", surface="paper", desc=desc, **{**S, "mass": 3., **k})
    def g(p): q = f(); p.add([x.rot(z=180) for x in group(q)] if turned else q)      # turned: the reader's side becomes the front
_set("books_row_60", "Row of standing books, 0.6 m", lambda: row(.6, .3, 71, .2, False).at(-.3, .09, 0)); _set("books_row_35", "Short row of books, last one leaning", lambda: row(.35, .3, 88, .2, True, .8).at(-.17, .09, 0)); _set("books_stack", "Four books lying in a stack", lambda: stack_(4, 6)[0]); _set("books_stack_tall", "Floor stack of nine books", lambda: stack_(9, 14, True)[0], mass=9.)
def cover(k, w=.25, d=.31, t=.022): u, v = (k % 2) / 2, (k // 2) / 2; return group(box(w - .008, d - .008, t - .004, 0, 1, "paper_edge").at(0, 0, .002), box(w, d, .002, .0006, 1, "tint_paper").tint(.12, .12, .12).at(0, 0, 0), flat(w, d, "book_covers", (u, v, u + .5, v + .5), t, "tint_paper").copy() if False else flat(w, d, "book_covers", (u + .002, v + .002, u + .498, v + .498)).at(0, 0, t + .0002), box(w, d, .002, .0004, 1, "tint_paper").tint(.3, .28, .25).at(0, 0, t - .002), box(.002, d, t, 0, 1, "tint_paper").tint(.25, .22, .2).at(-w / 2 + .001, 0, 0))
_set("coffee_table_books", "Two large picture books, reading glasses on top", lambda: group(cover(0, .27, .33, .03).rot(z=-4), cover(1, .24, .30, .024).rot(z=11).at(.01, 0, .03), specs().rot(z=30).at(.02, -.03, .055)), True, mass=3.)
_set("magazines_fan", "Three magazines fanned out", lambda: group(cover(3, .22, .29, .006).rot(z=-24), cover(2, .22, .29, .006).rot(z=-6).at(.03, 0, .006), cover(1, .22, .29, .006).rot(z=15).at(.06, .01, .012)), True, mass=1.)
def specs(): return group(*[tube([(s * .032 + .022 * math.cos(a), .002, .02 + .018 * math.sin(a)) for a in [i / 16 * 6.2832 for i in range(16)]], .0012, 6, 0, "plastic_dark", True) for s in (-1, 1)], tube([(-.011, .002, .024), (0, .003, .028), (.011, .002, .024)], .0012, 6, .01, "plastic_dark"), *[tube([(s * .054, 0, .026), (s * .058, -.01, .026), (s * .05, -.11, .024), (s * .048, -.138, .006)], .0013, 6, .008, "plastic_dark") for s in (-1, 1)])
def openbook():
    f = lambda s: surf(lambda u, v: (s * u * .148, (v - .5) * .21, .0125 + .013 * max(0, math.sin(math.pi * min(1, u * 1.02 + .05))) ** .6 * (1 - u * .5) + .0025 * (1 - u)), 12, 2, "page_text", uv=lambda u, v: (.5 + s * u * .5, -(1 - v))); a = f(1); b = f(-1).flip(); return group(a, b, box(.304, .216, .003, .001, 1, "tint_cloth").tint(*SP[9]), *[box(.146, .208, .0095, .002, 1, "paper_edge").at(s * .074, 0, .003) for s in (-1, 1)])
_set("book_open", "Open book, face up", openbook, True, mass=.5)
@prop("desk_study", tags=T, surface="wood", desc="Study desk 1.8 x 0.8 m, walnut top on black steel, two slim drawers")
def desk(p):
    p.add(stack([(1.74, .74, .012, 0), (1.796, .796, .012, .02), (1.8, .8, .012, .022), (1.8, .8, .012, .034), (1.796, .796, .012, .036)], "walnut", 4, 30, True, "x").at(0, 0, .714)); [p.add(bar([(s * .8, -.34, .006), (s * .8, -.34, .7), (s * .8, .34, .7), (s * .8, .34, .006)], .03, .03, .004, "metal_black", True, (1, 0, 0), .002)) for s in (-1, 1)]; p.add(box(1.57, .03, .03, .002, 1, "metal_black").at(0, -.34, .685), box(1.0, .5, .075, .002, 1, "metal_black").at(0, .08, .637)); [p.add(box(.485, .016, .066, .0012, 1, "walnut", "x").at(s * .247, .338, .642)) for s in (-1, 1)]; p.solid(1.8, .8, .12, 0, 0, .63).solid(.04, .72, .63, -.8).solid(.04, .72, .63, .8)
@prop("desk_lamp", tags="residence level38 any", surface="metal", mount="table", desc="Slim LED desk lamp, black, lit", gi="dynamic", movable=True, mass=2)
def dl(p):
    p.add(cyl(.085, .014, .003, 36, "metal_black"), tube([(0, 0, .01), (0, 0, .42)], .006, 10, 0, "metal_black"), cyl(.011, .03, .002, 16, "metal_black").at(0, 0, .405), box(.02, .46, .012, .002, 1, "metal_black").at(0, .17, .425), box(.014, .3, .002, 0, 1, "light_neutral").at(0, .235, .4232)); p.light("Light", 0, .235, .42, kind="spot", kelvin=3000, lumens=380, range=2.5, angle=62, down=True); p.solid(.17, .17, .02).solid(.03, .46, .44, 0, .17)
def _art(id, tex, w, h, desc, fr="walnut", d=.035, uv=(0, 0, 1, 1), mat_=0., glass=False):
    @prop(id, tags="residence level38 any", surface="wood", mount="wall", desc=desc, gi="dynamic")
    def a(p):
        p.add(frame(w, h, .014, d, .0015, fr).at(0, d / 2, -h / 2), box(w - .02, .01, h - .02, 0, 1, "walnut_dark").at(0, .008, -h / 2 + .01)); i = .006 + mat_
        if mat_: p.add(card(w - .026, h - .026, "photo_mat").at(0, d - .010, -h / 2 + .013))
        p.add(card(w - .028 - 2 * mat_ + (0 if mat_ else .002), h - .028 - 2 * mat_, tex, uv).at(0, d - (.0085 if mat_ else .006), -h / 2 + .014 + mat_))
        if glass: p.node("Glass", "dynamic"); p.add(card(w - .026, h - .026, "glass_clear").at(0, d - .003, -h / 2 + .013))
_art("art_field_large", "art_field", 1.2, 1.6, "Large abstract painting 1.2 x 1.6 m, blue-black over ochre, thin walnut frame. Origin = picture centre"); _art("art_ink", "art_ink", .9, 1.2, "Gestural ink on paper 0.9 x 1.2 m, black frame", "metal_black"); _art("art_strata_wide", "art_strata", 2.2, 1.1, "Wide layered landscape 2.2 x 1.1 m, over the sofa"); _art("art_arcs", "art_arcs", .9, .9, "Hard-edged arcs 0.9 x 0.9 m", "metal_black")
_art("art_photo_a", "art_photo", .6, .72, "Sea photograph 1 of 3, white mount, black frame, glazed", "metal_black", .025, (0, 0, .3333, 1), .08, True); _art("art_photo_b", "art_photo", .6, .72, "Sea photograph 2 of 3", "metal_black", .025, (.3334, 0, .6666, 1), .08, True); _art("art_photo_c", "art_photo", .6, .72, "Sea photograph 3 of 3", "metal_black", .025, (.6667, 0, 1, 1), .08, True)
@prop("sculpture_ring", tags="residence level38 any", surface="metal", mass=4, desc="Brass ring sculpture on a black marble block", **S)
def scu(p): p.add(box(.2, .14, .05, .002, 2, "marble_black"), ring(.14, .03, "brass").at(0, 0, .215))
@prop("sculpture_plinth", tags="residence level38 any", surface="stone", desc="Smooth abstract stone form on a white plinth, 1.6 m")
def scp(p):
    p.add(box(.36, .36, .95, .003, 2, "plaster_white")); p.add(surf(lambda u, v: (lambda a, b: ((.13 * math.sin(b) * (1 + .35 * math.sin(a * 2 + b * 1.6)) * math.cos(a) + .05 * math.sin(b * 2.3)), (.10 * math.sin(b) * (1 + .3 * math.cos(a * 2 - b)) * math.sin(a)), .30 * (1 - math.cos(b)) + .95))(u * 6.2832, .06 + v * (math.pi - .08)), 40, 30, "marble_white", True)); p.solid(.36, .36, .95).solid(.26, .22, .6, 0, 0, .95)
@prop("chess_board", tags=T, surface="wood", mass=2, desc="Chess board with an unfinished game", **S)
def chess(p):
    p.add(box(.42, .42, .02, .002, 1, "walnut_dark")); [p.add(box(.0469, .0469, .0012, 0, 1, "walnut" if (i + j) % 2 else "oak").at(-.164 + i * .047, -.164 + j * .047, .0196)) for i in range(8) for j in range(8)]
    P = {"p": [(.013, 0), (.013, .005), (.006, .012), (.0045, .026), (.008, .028), (.0045, .03), (.008, .038), (0, .046)], "k": [(.016, 0), (.016, .006), (.007, .016), (.0055, .05), (.011, .053), (.007, .056), (.012, .072), (.004, .076), (.004, .086), (0, .087)], "r": [(.015, 0), (.015, .006), (.008, .013), (.007, .034), (.011, .038), (.011, .048), (.007, .048), (.007, .044), (0, .044)], "b": [(.015, 0), (.015, .006), (.006, .014), (.005, .04), (.009, .042), (.005, .044), (.009, .054), (.003, .066), (0, .067)]}
    for i, (x, y, k, w) in enumerate(((0, 1, "p", 1), (1, 2, "p", 1), (3, 3, "p", 1), (5, 1, "p", 1), (6, 1, "p", 1), (6, 0, "k", 1), (4, 0, "r", 1), (2, 3, "b", 1), (0, 6, "p", 0), (1, 5, "p", 0), (3, 4, "p", 0), (5, 6, "p", 0), (7, 5, "p", 0), (6, 7, "k", 0), (3, 7, "r", 0), (4, 4, "b", 0))): p.add(lathe(P[k], 14, "oak" if w else "walnut_dark", 50).at(-.164 + x * .047 + rnd(-.004, .004), -.164 + y * .047 + rnd(-.004, .004), .0208))
    p.add(lathe(P["p"], 14, "oak", 50).rot(x=78, z=30).at(.25, .06, .012), lathe(P["b"], 14, "walnut_dark", 50).at(.26, -.04, 0))
@prop("letters_pile", tags="residence level38 any", surface="paper", mass=.2, desc="Small pile of opened letters and envelopes", **S)
def letters(p):
    for i, (w, d, k) in enumerate(((.22, .11, 0), (.21, .297, 1), (.21, .297, 2), (.22, .11, 0), (.162, .114, 0))): p.add(paper_sheet(w, d, None if k == 0 else k - 1, seed=i).rot(z=(8, -12, 21, -33, 14)[i]).at(rnd(-.03, .03), rnd(-.03, .03), .0004 + i * .0011))
def paper_sheet(w, d, doc=None, curl=.004, seed=0):
    """A4-like sheet with a slight curl. doc = cell of the 4 x 2 documents atlas."""
    uv = (lambda u, v: (.0, .0)) if doc is None else (lambda u, v, a=(doc % 4) / 4, b=(doc // 4) / 2: (a + u * .25, -(b + (1 - v) * .5))); q = surf(lambda u, v: ((u - .5) * w, (v - .5) * d, curl * (abs(nz(u * 2 + seed, v * 2, 3)) + (u - .5) ** 2 * 2 * (v - .3))), 4, 5, "documents" if doc is not None else "tint_paper", uv=uv); q.tint(.72, .70, .64) if doc is None else 0; return q
if __name__ == "__main__": build()
