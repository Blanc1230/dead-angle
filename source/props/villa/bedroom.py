"""THE RESIDENCE, bedrooms and hall: beds, wardrobe, clothes, luggage, coats."""
import sys, os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from propkit import *
T = "residence any"; S = dict(mount="table", gi="dynamic", movable=True)
MW, ML, MT = 1.6, 2.0, .47                                                      # mattress width, length, top
def bed_base(p, w=MW):
    """Head at -y. Platform with recessed plinth, upholstered headboard."""
    p.add(box(w - .1, ML - .25, .12, .003, 1, "metal_black").at(0, .02, 0)); W = w + .16; L = ML + .1
    for s in (-1, 1): p.add(box(.09, L, .17, .004, 2, "walnut", "y").at(s * (W / 2 - .045), .03, .12))
    p.add(box(W - .18, .09, .17, .004, 2, "walnut", "x").at(0, L / 2 - .015, .12), box(W - .02, .06, .17, .003, 1, "walnut", "x").at(0, -L / 2 + .06, .12), box(W - .18, L - .1, .02, 0, 1, "walnut_dark").at(0, .03, .235))
    n = 3; hw = (w + .3) / n
    for i in range(n): p.add(puffbox(hw - .003, .74, .075, .012, .028, "fabric_grey", 4, .002, 3).rot(x=90).at(-(w + .3) / 2 + hw * (i + .5), -ML / 2 - .035, .61))
    p.add(box(w + .3, .03, .85, .003, 1, "walnut_dark").at(0, -ML / 2 - .125, .12)); m = puffbox(w, ML, .23, .06, .035, "linen_white", 3, .006, 5).at(0, 0, .245); p.add(m); return m
def bed_solid(p, w=MW): p.solid(w + .16, ML + .1, .5, 0, .03).solid(w + .3, .12, .97, 0, -ML / 2 - .08)
def bpillow(seed, dent=.02): return pillow(.68, .45, mat="linen_white", puff=5.2, grow=.03, bend=.12, res=.034, seed=seed, dent=0)
def lean(q, ax, x, y, z, rz=0): q = q.rot(x=ax).rot(z=rz); lo, _ = q.bounds(); return q.at(x, y, z - lo[2])
def duvet(w, l, onto, at, mat="linen_white", crumpled=(1., 1.), waves=0., rot=0., res=.05, frames=55, thick=.03, seed=1, fold=0., keep=.75, top=None):
    """Quilt: a contracted, waved sheet falls and settles, then gets loft."""
    s = seed * 7.3
    def sh(u, v): x, y = (u - .5) * w * crumpled[0], (v - .5) * l * crumpled[1]; return (x + waves * nz(u * 5 + s, v * 4, 1) + waves * .5 * nz(u * 11, v * 9 + s, 4), y + waves * nz(u * 4, v * 6 + s, 9))
    q = drape(w, l, onto, at, mat, res, frames, 0., .9, 12., .5, rot, False, 1., 0., .012 if waves else .004, 14., sh, .018); q = q if not top else q.warp(top)
    q = q.at(0, 0, .0); n = len(q.v); q = thicken(q.flip(), thick) if False else q; b = q.copy(); s_ = subdiv(q, 1) if keep >= 1.5 else q; g = thicken(s_, thick * .9); g.angle = 180.; return reduce(g, keep) if keep < 1 else g
@prop("bed_platform_made", tags=T, surface="fabric", desc="Platform bed 1.6 x 2.0 m, made: duvet, four pillows, throw across the foot")
def bed1(p):
    m = bed_base(p); base = [puffbox(MW, ML, .47, .06, .04, seg=3, sag=0), box(MW + .16, ML + .1, .29, .02).at(0, .03, 0), box(6, 6, .05, 0).at(0, 0, -.05)]
    d = duvet(2.15, 1.72, base, (0, .24, .56), rot=0, seed=3, waves=.012, thick=.03, res=.05); p.add(d.at(0, 0, .012)); fo = surf(lambda u, v: ((u - .5) * 1.66, -.60 + v * .3 + .008 * nz(u * 7, v, 3), .512 + .024 * math.sin(math.pi * v) + .008 * nz(u * 9, v * 3, 8)), 40, 8, "linen_white", thick=.02); p.add(fo)
    for i, (x, y, a) in enumerate(((-.39, -.83, 62), (.40, -.84, 64), (-.37, -.68, 48), (.39, -.67, 46))): p.add(lean(bpillow(i + 3), a, x, y, .475, rnd(-3, 3)))
    p.add(drape(2.35, .62, [puffbox(1.80, 1.74, .56, .05, .05, seg=3, sag=0).at(0, .24, 0), base[1], base[2]], (.06, .74, .60), "wool_throw", .045, 70, .01, .12, dist=.008, rotz=-4, keep=.75, crumple=.01).at(0, 0, .004)); bed_solid(p)
@prop("bed_platform_unmade", tags=T, surface="fabric", desc="The same bed slept in: duvet thrown back in heavy folds, dented pillows, creased sheet")
def bed2(p):
    m = bed_base(p); p.add(surf(lambda u, v: ((u - .5) * 1.56, (v - .5) * 1.94, .476 + .006 * abs(nz(u * 9 + 3 * nz(u * 3, v * 3, 1), v * 5, 2)) + .007 * abs(nz(u * 3 + v * 7, v * 2, 7)) - .012 * math.exp(-((u - .32) / .16) ** 2 - ((v - .45) / .3) ** 2)), 56, 64, "linen_white"))
    base = [puffbox(MW, ML, .485, .06, .04, seg=3, sag=0), box(MW + .16, ML + .1, .29, .02).at(0, .03, 0), box(6, 6, .05, 0).at(0, 0, -.05)]
    p.add(duvet(2.1, 2.0, base, (.10, .40, .70), crumpled=(.80, .56), waves=.085, rot=17, seed=5, thick=.036, res=.042, frames=64, keep=.62).at(0, 0, .014))
    for x, y, a, r in ((-.42, -.72, 16, 9), (.36, -.78, 58, -7)): q = bpillow(int(x * 100)); [k.warp(lambda x_, y_, z_: (x_, y_, z_ - .05 * math.exp(-(x_ / .16) ** 2 - ((y_ - .02) / .12) ** 2) * smooth(z_ / .1))) for k in q]; p.add(lean(q, a, x, y, .482, r))
    p.add(lean(bpillow(77), 4, .16, -.36, .49, 38)); bed_solid(p)
@prop("bed_single_guest", tags=T, surface="fabric", desc="Guest bed 1.0 x 2.0 m, grey cover, one pillow")
def bed3(p):
    w = 1.0; bed_base(p, w); base = [puffbox(w, ML, .47, .06, .04, seg=3, sag=0), box(w + .16, ML + .1, .29, .02).at(0, .03, 0), box(6, 6, .05, 0).at(0, 0, -.05)]; p.add(duvet(1.5, 1.7, base, (0, .22, .56), "linen_grey", waves=.012, seed=9, res=.05).at(0, 0, .012), lean(bpillow(5), 30, 0, -.74, .475, 3)); bed_solid(p, w)
@prop("bedside_table", tags=T, surface="wood", desc="Bedside table, one drawer slightly open, open shelf")
def bside(p):
    p.add(box(.5, .4, .022, .002, 2, "walnut", "x").at(0, 0, .43), box(.5, .4, .02, .002, 1, "walnut", "x").at(0, 0, .06), box(.46, .38, .015, 0, 1, "walnut", "x").at(0, 0, .27), box(.47, .012, .36, 0, 1, "walnut_dark").at(0, -.19, .075), box(.42, .32, .06, .002, 1, "metal_black").at(0, 0, 0)); [p.add(box(.02, .4, .352, .001, 1, "walnut", "z").at(s * .24, 0, .079)) for s in (-1, 1)]
    p.add(box(.454, .018, .135, .0015, 1, "walnut", "x").at(0, .235, .29), box(.43, .33, .008, 0, 1, "oak").at(0, .06, .30), *[box(.01, .33, .09, 0, 1, "oak").at(s * .215, .06, .30) for s in (-1, 1)], box(.1, .012, .012, .002, 1, "metal_black").at(0, .25, .405)); p.solid(.5, .4, .452)
@prop("telephone_desk", tags="residence level38 any", surface="plastic", mass=1, desc="Cordless-free black desk telephone with coiled cord, receiver on the hook", **S)
def phone(p): _phone(p, True)
@prop("telephone_off_hook", tags="residence level38 any", surface="plastic", mass=1, desc="Desk telephone, receiver lying beside it, cord stretched", **S)
def phone2(p): _phone(p, False)
def _phone(p, on):
    b = stack([(.17, .2, .015, 0), (.172, .202, .016, .004), (.172, .202, .016, .02), (.16, .19, .014, .026)], "plastic_dark", 4, 45).warp(lambda x, y, z: (x, y, z * (1 + max(0, (.1 - y)) * 6.5) if z > .01 else z)); p.add(b)
    top = lambda y: .026 * (1 + (.1 - y) * 6.5)
    for i in range(4):
        for j in range(3): y = .078 - i * .019; p.add(stack([(.0155, .0125, .003, 0), (.0145, .0115, .003, .0035)], "plastic_grey", 2, 50).rot(x=9.5).at(.025 + j * .02, y, top(y) - .001))
    p.add(card(.062, .034, "phone_lcd").rot(x=90 - 9.5).at(.045, -.010, top(-.010) + .0014)); [p.add(box(.012, .006, .002, .0005, 1, "plastic_grey").rot(x=9.5).at(.02 + i * .017, -.056, top(-.056) - .0006)) for i in range(4)]
    h = group(stack([(.03, .2, .014, 0), (.034, .205, .014, .01), (.028, .2, .013, .02)], "plastic_dark", 4, 45).warp(lambda x, y, z: (x * (1 + 6 * (abs(y) - .06) if abs(y) > .06 else 1), y, z + .016 * (1 - (y / .1) ** 2))), *[stack([(.04, .042, .016, -.012), (.045, .047, .018, 0), (.04, .042, .016, .012)], "plastic_dark", 4, 60).at(0, s * .075, 0) for s in (-1, 1)])
    if on: p.add(h.rot(x=9.5).at(-.048, 0, .055)); e = (-.05, .1, .035); m = (-.12, .16, .006)
    else: p.add(h.rot(z=62, y=12).at(-.24, .06, .018)); [p.add(box(.05, .035, .004, .001, 1, "void").at(-.048, s * .062, top(s * .062) - .002)) for s in (-1, 1)]; e = (-.17, .09, .02); m = (-.13, .11, .006)
    c = spline([e, m, (-.095, .13, .006), (-.082, .07, .012)], 40); p.add(tube([Vector(q) + Vector((.0045 * math.cos(i * 1.05), .0045 * math.sin(i * 1.05) * .6, .0045 * abs(math.sin(i * 1.05)))) for i, q in enumerate(c)], .0012, 4, 0, "rubber_black"))
def garment(w, l, mat, depth=.09, folds=5, kind="shirt", seed=0, sleeve=.56, open_=False, nv=16, nu=40, tint=None, collar=True):
    """Clothes on a hanger: hook at the origin top (z=0 = rail centre line), shoulders 0.13 below."""
    rr = random.Random(seed); ph = [rr.uniform(0, 6.28) for _ in range(6)]; sl = .10 if kind != "trousers" else 0; top = -.115; g = Group()
    if kind == "trousers":
        f = lambda u, v: (lambda t, a: ((w * .5 * (1 - .12 * t)) * math.copysign(abs(math.cos(a)) ** .7, math.cos(a)), .022 * math.sin(a) * (1 + .4 * math.sin(3 * a + ph[0])) + .01 * math.sin(t * 3 + ph[1]) * t, top - .03 - t * l))(v, u * 6.2832); g.append(surf(f, 24, nv, mat, True))
    else:
        def body(u, v):
            a = u * 6.2832; t = v; ca, sa = math.cos(a), math.sin(a); sh = min(1, t / .16); hw = lerp(.075, w / 2, smooth(sh) ** .8) * (1 + .10 * smooth((t - .3) / .7) * (kind == "coat")); z = top + .035 - (abs(ca) ** 1.5 * sl * min(1, sh) + max(0, t - .02) * l * .985); d = lerp(.045, depth, min(1, t * 4)) * (1 - .25 * abs(ca) ** 4); fo = .016 * smooth((t - .12) / .5)
            y = d * math.copysign(abs(sa) ** .8, sa) + fo * (math.sin(folds * a + ph[0]) + .6 * math.sin((folds + 3) * a + ph[1])) + .02 * math.sin(t * 2.2 + ph[2]) * t
            if open_ and sa > 0: y += .02 * math.exp(-(ca / .1) ** 2) * (1 if t > .1 else 0)
            return (hw * ca + .006 * math.sin(7 * t + ph[3]), y, z)
        g.append(surf(body, nu, nv, mat, True)); r0 = .062 if kind != "coat" else .075
        for s in (-1, 1):
            def slv(u, v, s=s): a = u * 6.2832; t = v; r = lerp(r0 * 1.15, r0 * .72, t); cx = s * (w / 2 - .035 + .05 * smooth(t * 2) + .01 * math.sin(3 * t + ph[4])); cz = top - .072 - t * sleeve; k = 1 + .12 * math.sin(3 * a + 9 * t + ph[5]); return (cx + s * r * .5 * math.cos(a) * k * (1 - .3 * t), r * .95 * math.sin(a) * k + .012 * math.sin(t * 4 + ph[2] + s) * t, cz + .03 * math.cos(a) * -1 * (1 - t))
            g.append(surf(slv, max(8, nu // 3), max(5, nv // 2 + 1), mat, True))
        col_ = [(math.cos(a) * .073, math.sin(a) * .05, 0) for a in [i / 18 * 6.2832 for i in range(18)]]
        if collar: h, fall = (.034, .036) if kind == "shirt" else (.040, .062); g.append(surf(lambda u, v: (lambda a, r: (r * math.cos(a), r * .72 * math.sin(a) + .012 * max(0, math.sin(a)), top + .028 + h * min(1, v * 2.6) ** .8 - (fall * max(0, v - .38) / .62) - .055 * max(0, math.sin(a)) ** 3))(u * 6.2832, .068 + .030 * smooth((v - .25) * 1.6)), max(14, nu // 2), 6, mat, True))
        if kind in ("jacket", "coat"): [g.append(surf(lambda u, v, s=s: (s * (.006 + .046 * u * (1 - v) ** .55 + .022 * (1 - v)), depth * (.62 + .38 * min(1, v * 3)) + .016 - .008 * u, top - .008 - v * .34 - .03 * u * (1 - v)), 4, 8, mat, thick=.004)) for s in (-1, 1)]; g += [cyl(.009, .004, .001, 10, "plastic_black").rot(x=-90).at(.0, depth + .012, top - .40 - i * .11) for i in range(2)]
    if tint: g.tint(*tint)
    hk = [(0, 0, .0), (.018, 0, .014), (0, 0, .032), (-.018, 0, .014), (-.012, 0, -.002)]; hk = spline([(0, 0, -.07), (0, 0, -.03), (.019, 0, -.004), (.016, 0, .018), (0, 0, .026), (-.016, 0, .016), (-.019, 0, .003)], 3 if nu > 20 else 2)
    g.append(tube(hk, .0017, 6 if nu > 20 else 4, 0, "steel_polished")); ww = w - .07 if kind != "trousers" else w; g.append(bar(spline([(-ww / 2, 0, top - .055 if kind != "trousers" else top), (-.05, 0, -.078), (.05, 0, -.078), (ww / 2, 0, top - .055 if kind != "trousers" else top)], 6 if nu > 20 else 2), .02, .011, 0, "walnut", False, (0, 0, 1), .004)); return g
CL = [(.55, .55, .53), (.03, .032, .04), (.075, .10, .15), (.30, .27, .22), (.012, .012, .013), (.16, .055, .045), (.42, .40, .36), (.06, .075, .06), (.21, .20, .19)]
def rail(p, w, z, y, n, seed=0, kinds=("shirt", "shirt", "jacket", "shirt", "coat"), l0=.7):
    p.add(tube([(-w / 2, y, z), (w / 2, y, z)], .012, 12, 0, "metal_black")); rr = random.Random(seed); x = -w / 2 + .09
    for i in range(n):
        k = kinds[rr.randrange(len(kinds))]; l = {"shirt": .72, "jacket": .76, "coat": 1.08, "trousers": .56, "dress": 1.05}[k]; q = garment(.44 if k != "trousers" else .34, l, "tint_cloth", {"shirt": .035, "jacket": .05, "coat": .055, "trousers": .02, "dress": .04}[k], 4, k if k != "dress" else "shirt", seed * 31 + i, nv=7, nu=16, tint=rr.choice(CL)); p.add(q.rot(z=90 + rr.uniform(-9, 9)).at(x, y, z)); x += {"shirt": .062, "jacket": .085, "coat": .10, "trousers": .045, "dress": .07}[k] * rr.uniform(.85, 1.35)
        if x > w / 2 - .07: break
@prop("wardrobe_open", tags=T, surface="wood", desc="Wardrobe system 2.4 x 2.5 m, open: hanging clothes, folded knitwear, shoes, drawers, light strip")
def ward(p):
    W, H, Dp = 2.4, 2.5, .6; p.add(box(W, .012, H, 0, 1, "walnut_dark", "z").at(0, -Dp / 2 + .006, 0), box(W, Dp, .06, .001, 1, "walnut_dark").at(0, 0, 0), box(W, Dp, .02, .001, 1, "walnut", "x").at(0, 0, H - .02))
    for x in (-1.19, -.36, .36, 1.19): p.add(box(.02, Dp, H - .08, .001, 1, "walnut", "z").at(x, 0, .06))
    for x, w in ((-.775, .81), (.775, .81)): p.add(box(w, .54, .02, .001, 1, "walnut", "x").at(x, 0, 2.08))
    for z in (.06, .50, .85, 1.2, 1.55, 1.9): p.add(box(.7, .54, .02, .001, 1, "walnut", "x").at(0, 0, z + .0))
    for z in (.07, .29): p.add(box(.694, .02, .2, .0015, 1, "walnut", "x").at(0, .27, z), box(.12, .014, .01, .002, 1, "metal_black").at(0, .285, z + .17))
    for z in (.07, .28): p.add(box(.80, .02, .2, .0015, 1, "walnut", "x").at(-.775, .27, z), box(.12, .014, .01, .002, 1, "metal_black").at(-.775, .285, z + .17))
    p.add(box(.81, .54, .02, .001, 1, "walnut", "x").at(-.775, 0, .5)); p.node("Clothes", "dynamic"); 
    def folded(x, y, z, c, w=.27, d=.32, h=.035): return puffbox(w, d, h, .02, h * .45, "tint_cloth", 1, .006, 3).tint(*c).rot(z=rnd(-3, 3)).at(x, y, z)
    for z, xs in ((.87, (-.17, .17)), (1.22, (-.17, .17)), (1.57, (-.16,)), (.52, (-.17, .17))):
        for x in xs:
            q = z
            for i in range(R.randint(2, 5)): h = rnd(.03, .05); p.add(folded(x, .02, q, R.choice(CL), h=h)); q += h * .93
    p.add(slab(.3, .22, .16, .01, .003, 1, 2, "tint_paper").tint(.35, .32, .27).at(.17, 0, 1.57), slab(.31, .23, .03, .01, .002, 1, 2, "tint_paper").tint(.33, .30, .25).at(.17, 0, 1.705)); p.add([box(.5, .4, .2, .02, 2, "tint_cloth").tint(*CL[i * 3]).at(x, 0, 2.1) for i, x in enumerate((-.8, .7))])
    rail(p, .79, 1.98, 0, 9, 2, ("shirt", "shirt", "jacket", "shirt")); [q.at(-.775, 0, 0) for q in p.nodes["Clothes"][-1 - 0:]] if False else None; _shift(p, "Clothes", -.775, 9); rail(p, .79, 1.98, 0, 8, 5, ("coat", "dress", "jacket", "coat")); _shift(p, "Clothes", .775, 8)
    for x in (-.17, .0, .17): p.add(shoe(1).at(.775 + x - .05 - .02, .06, .06), shoe(-1).at(.775 + x + .05 - .02, .05, .06))
    p.node("Strip", "dynamic"); p.add(box(W - .1, .012, .008, 0, 1, "light_warm").at(0, .24, H - .028)); p.light("Light", 0, .2, H - .05, kind="area", kelvin=2900, lumens=500, range=3., size=[2.2, .04], down=True); p.solid(W, .02, H, 0, -.29).solid(W, Dp, .5).solid(.72, Dp, 2.0, 0, 0, .5).solid(W, Dp, .06, 0, 0, H - .06); [p.solid(.03, Dp, H, x) for x in (-1.19, 1.19)]
_mk = {}
def _shift(p, node, dx, n):
    l = p.nodes[node]; k = _mk.get(id(l), 0); start = next(i for i in range(len(l) - 1, -1, -1) if l[i].mats == ["metal_black"] and len(l[i].ln) < 30 and np.ptp(l[i].v[:, 0]) > .5)
    for q in l[start:]: q.at(dx, 0, 0)
def shoe(s, l=.29, w=.1, c=(.02, .016, .014)):
    """Derby shoe, toe at +y."""
    W = lambda t: w * (.64 + .36 * math.sin(math.pi * min(1, t * .88 + .12))) * (1 if t < .9 else 1 - (t - .9) * 3.4); bend = lambda t: s * .010 * math.sin(t * 3.1)
    def r(t): h = lerp(.074, .034, smooth((t - .30) / .34)) * (1 if t < .9 else 1 - (t - .9) * 4.2); return [(bend(t) + W(t) / 2 * math.cos(a) * (1 - .30 * max(0, math.sin(a)) * (1.2 if t < .4 else .8)), (t - .35) * l, .015 + h * max(0, .5 + .5 * math.sin(a))) for a in [6.2832 * i / 16 for i in range(16)]]
    ts = (.0, .03, .1, .22, .36, .5, .65, .8, .92, .985); g = group(loft([r(t) for t in ts][::-1], "tint_leather", angle=180).tint(*c)); out = [(bend(t) + W(t) * .505, (t - .35) * l) for t in ts] + [(bend(t) - W(t) * .505, (t - .35) * l) for t in ts[::-1]]
    g.append(plate(out, .015, (), .002, 1, "rubber_black")); g.append(lathe([(0, 0), (.026, 0), (.03, .004), (.027, .009), (.022, .004), (0, -.002)], 18, "tint_leather", 180).tint(.008, .007, .006).scale(1, 1.75, 1).rot(x=-7).at(0, -.05, .082)); g += [box(.036, .004, .003, .001, 1, "tint_cloth").tint(.015, .015, .015).rot(x=-22, z=s * 6).at(bend(.4), .012 + i * .013, .079 - i * .0072) for i in range(4)]; return g
@prop("wardrobe_closed", tags=T, surface="wood", desc="Wardrobe front 2.4 x 2.5 m, four tall walnut doors, one ajar")
def wardc(p):
    p.add(box(2.4, .58, 2.44, 0, 1, "walnut_dark", "z").at(0, -.01, .06), box(2.38, .5, .06, 0, 1, "metal_black").at(0, -.03, 0)); [p.add(box(.02, .6, 2.5, .001, 1, "walnut", "z").at(s * 1.21, 0, 0)) for s in (-1, 1)]; p.add(box(2.44, .6, .02, .001, 1, "walnut", "x").at(0, 0, 2.5))
    for i in range(4): x = -.9 + i * .6; g = group(box(.597, .02, 2.435, .0012, 1, "walnut", "z").at(x, .292, .062), box(.012, .025, 1.1, .002, 1, "metal_black").at(x + (.27 if i % 2 == 0 else -.27), .312, .75)); p.add(g if i != 2 else g.rot(z=-0))
    p.solid(2.44, .62, 2.52)
@prop("suitcase_half_packed", tags=T, surface="plastic", mass=8, desc="Hard-shell suitcase open on the bed or floor, half packed, a shirt hanging out", **{**S, "movable": False})
def case(p):
    w, d, h = .72, .48, .13; sh = lambda: group(stack([(w - .05, d - .05, .05, 0), (w - .012, d - .012, .06, .012), (w, d, .06, .035), (w, d, .06, h), (w - .008, d - .008, .056, h), (w - .008, d - .008, .056, .037), (w - .05, d - .05, .05, .006)], "plastic_dark", 6, 50, False), *[box(w * .93, .006, .004, .001, 1, "plastic_dark").at(0, y, -.001) for y in (-.16, -.08, 0, .08, .16)], stack([(w - .06, d - .06, .05, .008), (w - .02, d - .02, .055, .05), (w - .02, d - .02, .055, h - .01), (w - .03, d - .03, .05, h - .01), (w - .05, d - .05, .05, .02)], "fabric_black", 5, 60, False))
    p.add(sh().at(0, .02 + d / 2, .006)); p.add([q.at(0, -.02 - d / 2, .006) for q in sh()]); p.add(tube([(-w / 2, 0, .10), (w / 2, 0, .10)], .006, 8, 0, "metal_black"))
    for x, y, c, hh in ((-.2, .15, CL[0], .05), (-.2, .36, CL[2], .06), (.12, .16, CL[3], .07), (.13, .36, CL[1], .055), (-.2, .15, CL[6], .05)): p.add(puffbox(.28, .19, hh, .025, hh * .45, "tint_cloth", 3, .009, 3).tint(*c).rot(z=rnd(-6, 6)).at(x, y, .02 + (.05 if c == CL[6] else 0)))
    p.add(surf(lambda u, v: (.18 + (u - .5) * (.13 + .03 * math.sin(v * 5)) + .012 * math.sin(v * 8), .36 + v * .34, (.085 + .045 * smooth(v / .35) if v < .40 else .130 - .128 * smooth((v - .40) / .30)) + .010 * math.sin(u * 9 + v * 4) + .004), 14, 26, "tint_cloth", thick=.004).tint(.55, .56, .55)); p.add(bar([(-.3, -.42, .05), (-.05, -.2, .03), (.1, -.33, .06), (.3, -.14, .06)], .03, .003, .06, "fabric_black"), bar([(-.3, -.12, .06), (0, -.24, .03), (.3, -.38, .06)], .03, .003, .06, "fabric_black")); p.add(slab(.2, .13, .06, .03, .01, 2, 4, "leather_black").rot(z=12).at(-.14, -.27, .03)); p.solid(w, 1.0, .14)
@prop("coat_hooks_wet", tags=T, surface="fabric", mount="wall", desc="Wall rail with five hooks, two dripping wet coats, a scarf and a bag. Rail at the origin (hang at 1.7 m)", gi="dynamic")
def hooks(p):
    p.add(box(1.4, .02, .09, .003, 2, "walnut", "x").at(0, .01, -.045))
    for i in range(5): x = -.56 + i * .28; p.add(tube([(x, .02, .01), (x, .075, .01), (x, .085, .04)], .006, 10, .015, "metal_black"), tube([(x, .02, -.02), (x, .05, -.03), (x, .055, -.012)], .005, 8, .01, "metal_black"), cyl(.012, .006, .001, 14, "metal_black").rot(x=-90).at(x, .02, .0))
    def coat(x, c, l, sd): g = garment(.42, l, "coat_wet", .085, 6, "coat", sd); g = Group(q for q in g if q.mats[0] in ("coat_wet", "plastic_black")); return g.tint(*c).at(x, .125, .13)
    p.add(coat(-.42, (.035, .036, .04), 1.08, 3), coat(-.0, (.12, .10, .07), 1.0, 8)); [q.wet(1.) for q in p.nodes["Mesh"][-20:] if q.mats[0] == "coat_wet"]
    p.add(surf(lambda u, v: (.56 + (u - .5) * .15 * (1 + .2 * math.sin(v * 5)) + .02 * math.sin(v * 7), .06 + .02 * math.sin(u * 9 + v * 3) + .035 * (abs(v - .42) < .06), .02 - abs(v - .42) * 1.45 + .02 * math.cos(u * 6)), 12, 30, "wool_throw", thick=.006)); p.solid(1.4, .22, 1.25, 0, .12, -1.2, surface="fabric")
@prop("umbrella_stand", tags=T, surface="metal", desc="Black steel umbrella stand with two wet umbrellas, small puddle tray", gi="dynamic")
def umb(p):
    p.add(plate(rrect(.24, .24, .03), .012, (), .002, 1, "metal_black"), tube([(x, y, .55) for x, y in rrect(.22, .22, .03, 4)], .006, 8, 0, "metal_black", True), tube([(x, y, .3) for x, y in rrect(.22, .22, .03, 4)], .004, 8, 0, "metal_black", True), *[tube([(sx * .107, sy * .107, .01), (sx * .107, sy * .107, .55)], .005, 8, 0, "metal_black") for sx in (-1, 1) for sy in (-1, 1)])
    def um(c): return group(lathe([(0, .0), (.004, .0), (.004, .06), (.012, .08), (.034, .30), (.038, .50), (.030, .64), (.012, .66), (.006, .67)], 24, "coat_wet", 180).tint(.02, .022, .028).warp(lambda x, y, z: (lambda a, r: (r * (1 + .22 * math.sin(8 * a + z * 5)) * math.cos(a), r * (1 + .22 * math.sin(8 * a + z * 5)) * math.sin(a), z))(math.atan2(y, x), math.hypot(x, y)) if .07 < z < .655 else (x, y, z)).wet(1.), tube([(0, 0, .65), (0, 0, .78), (0, 0, .85), (.035, 0, .88), (.06, 0, .85), (.06, 0, .83)], .008, 10, .03, "walnut"))
    p.add(um(0).rot(x=8, y=5).at(-.045, .03, .015), um(1).rot(x=-7, y=-7).rot(z=40).at(.05, -.03, .015)); p.solid(.24, .24, .55)
@prop("mirror_standing", tags=T, surface="glass", desc="Full-length mirror 0.6 x 1.8 m leaning, black frame", gi="dynamic")
def mir(p): p.add([q.rot(x=7).at(0, -.1, .0) for q in group(frame(.62, 1.8, .018, .03, .002, "metal_black"), card(.59, 1.77, "mirror").at(0, .004, .015), box(.6, .01, 1.78, 0, 1, "walnut_dark").at(0, -.012, .01))])
@prop("shoes_pair", tags=T, surface="fabric", mass=.8, desc="Pair of black leather shoes, kicked off", **S)
def shoes(p): p.add(shoe(1).rot(z=12), shoe(-1).rot(z=-28).at(.17, .05, 0))
@prop("slippers_pair", tags=T, surface="fabric", mass=.3, desc="Grey felt slippers by the bed", **S)
def slip(p):
    for s, x, a in ((1, -.07, 5), (-1, .07, -12)): p.add(group(slab(.095, .27, .014, .045, .003, 1, 7, "rubber_black"), slab(.09, .262, .008, .044, .003, 1, 7, "fabric_grey").at(0, 0, .013), surf(lambda u, v: (.048 * math.cos(math.pi * u) * (1 - .25 * v), -.01 + .13 * v - .01, .014 + .055 * math.sin(math.pi * u) ** .7 * (1 - .75 * v ** 2)), 14, 6, "fabric_grey", thick=.006)).rot(z=a).at(x, .03 * s, 0))
if __name__ == "__main__": build()
