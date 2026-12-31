"""THE RESIDENCE, interior garden: tree, ferns, grasses, planters, stones. Leaves are alpha-tested cards with a wind shader
(_props/foliage.gdshader): vertex colour R = how far the wind moves the point, G = random phase, B = tint, A = occlusion."""
import sys, os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from propkit import *
T = "residence any"; L = "leaf_foliage"; FERN, BROAD, GRASS, TWIG = (.02, 0, .48, .495), (.6, .005, .9, .495), (.02, .505, .48, .998), (.52, .53, .98, .998)
def dye(q, k, v=1.): q.col = np.stack([k, np.full(len(q.v), R.random()), np.full(len(q.v), v)], 1).astype(np.float32); q.ao = False; return q
def bcard(l, w, uv, bend, a, tilt, at, n=4, m=2, cup_=.12, k0=.0, k1=1., v=1.):
    """Bent leaf card growing from `at` in compass direction a, raised by tilt degrees."""
    def f(u, t): b = bend * t; r = l / max(.02, bend); return ((u - .5) * w, r * math.sin(b), r * (math.cos(b) - 1) + ((u - .5) * 2) ** 2 * w * cup_)
    q = surf(f, m, n, L, uv=lambda u, t: (lerp(uv[0], uv[2], u), -lerp(uv[3], uv[1], t))); t = np.linalg.norm(q.v, axis=1) / l; return dye(q, k0 + (k1 - k0) * t ** 1.5, v).rot(x=tilt).rot(z=a).at(*at)
def fern(p, n, l, at=(0, 0, 0), seed=0):
    rr = random.Random(seed)
    for i in range(n): k = i / n; a = i * 137.5 + rr.uniform(-14, 14); s = l * rr.uniform(.7, 1.05); p.add(bcard(s, s * .62, FERN, lerp(.8, 1.75, k) + rr.uniform(-.2, .2), a, lerp(78, 34, k), (at[0] + .02 * math.cos(D(a)), at[1] + .02 * math.sin(D(a)), at[2]), 6, 2, .10, v=rr.uniform(.75, 1.05)))
def grass(p, n, h, at=(0, 0, 0), seed=0, spread=.12):
    rr = random.Random(seed)
    for i in range(n): a = rr.uniform(0, 360); r = spread * math.sqrt(rr.random()); s = h * rr.uniform(.6, 1.1); p.add(bcard(s, s * .8, GRASS, rr.uniform(.15, .7), a, rr.uniform(74, 92), (at[0] + r * math.cos(D(a)), at[1] + r * math.sin(D(a)), at[2]), 4, 1, .0, v=rr.uniform(.8, 1.15)))
def broad(p, n, l, at, seed=0, stem=.3):
    rr = random.Random(seed)
    for i in range(n):
        a = i * 137.5 + rr.uniform(-20, 20); s = l * rr.uniform(.65, 1.05); k = i / n; t = lerp(82, 40, k); q = Vector(at); e = q + Vector((-math.sin(D(a)) * math.cos(D(t)), math.cos(D(a)) * math.cos(D(t)), math.sin(D(t)))) * stem * rr.uniform(.7, 1.2); p.add(dye(tube(spline([q, q.lerp(e, .5) + Vector((0, 0, .03)), e], 3), .005, 5, 0, "leaf_stem"), np.full(9999, .1)[:0] if False else np.zeros(5 * 7)) if False else tube(spline([q, q.lerp(e, .5) + Vector((0, 0, .03)), e], 3), .0045, 5, 0, "stem")); p.add(bcard(s, s * .56, BROAD, rr.uniform(.7, 1.3), a, t - 28, e, 5, 2, .22, .1, 1., v=rr.uniform(.8, 1.05)))
def tree(p, h=3.6, seed=1, leaves=150, trunks=3, z0=0., r0=.045):
    rr = random.Random(seed); tips = []
    def br(a, d, l, r, dep):
        P = [Vector(a)]; v = Vector(d).normalized(); n = 6
        for i in range(n): v = (v + Vector((rr.uniform(-.16, .16), rr.uniform(-.16, .16), .07 + rr.uniform(-.03, .08)))).normalized(); P.append(P[-1] + v * l / n)
        p.add(tube(spline(P, 2), 1, 10 if dep > 1 else (6 if dep else 4), 0, "bark", scale=lambda t: r * (1 - .52 * t), caps=dep > 1)); p.nodes[p.cur][-1].angle = 180
        if dep <= 1: tips.extend((P[i], (P[i] - P[i - 1]).normalized(), dep) for i in range(2 if dep else 1, n + 1))
        if dep:
            m = 5 if dep == 2 else 4
            for i in range(m): k = 2 + i if dep == 2 else 1 + i; k = min(n, k); side = Vector((rr.uniform(-1, 1), rr.uniform(-1, 1), rr.uniform(.0, .5))); side = (side - v * side.dot(v) * .6).normalized(); br(P[k], side * 1.05 + v * .55, l * rr.uniform(.36, .52), r * (1 - .52 * k / n) * .58, dep - 1)
    for i in range(trunks): a = 6.28 * i / trunks + rr.uniform(-.4, .4); br((.06 * math.cos(a), .06 * math.sin(a), z0), (.24 * math.cos(a), .24 * math.sin(a), 1), h * rr.uniform(.60, .74), r0 * rr.uniform(.8, 1.1), 2)
    rr.shuffle(tips); p.node("Leaves", "dynamic")
    for i in range(leaves): q, v, dep = tips[i % len(tips)]; a = rr.uniform(0, 360); s = rr.uniform(.40, .62); k = min(1., max(.15, (q.z - 1.) / h)); p.add(bcard(s, s * .86, TWIG, rr.uniform(.2, .8), a, rr.uniform(-5, 55), q, 3, 2, .10, k * .35, k, v=rr.uniform(.72, 1.1)))
@prop("tree_garden", tags="residence level38 any", surface="wood", desc="Multi-stem tree for the interior garden, 3.6 m, light airy crown, alpha-tested leaves with wind", texel=.12)
def tg(p): tree(p, 3.6, 5, 330); p.solid(.24, .24, 1.8)
@prop("tree_garden_small", tags="residence level38 any", surface="wood", desc="Young tree 2.4 m, single stem", texel=.12)
def tg2(p): tree(p, 2.5, 9, 150, 2, 0, .026); p.solid(.14, .14, 1.4)
def _pl(id, desc, f, **k):
    @prop(id, tags="residence level38 any", surface="soil", desc=desc, gi="dynamic", collide=False, layer="soft", ao=0, **k)
    def g(p): f(p)
_pl("fern_large", "Fern, 0.9 m across, wind", lambda p: fern(p, 17, .56, seed=3)); _pl("fern_small", "Fern, 0.5 m across, wind", lambda p: fern(p, 11, .32, seed=8)); _pl("grass_tuft", "Ornamental grass tuft 0.5 m, wind", lambda p: grass(p, 14, .52, seed=2)); _pl("grass_low", "Low sedge patch 0.6 m wide, wind", lambda p: grass(p, 26, .30, seed=5, spread=.27)); _pl("broadleaf_low", "Low broad-leaf plant 0.6 m, wind", lambda p: broad(p, 13, .34, (0, 0, 0), 4, .22))
def pot(r, h, mat="concrete_cast_p", t=.03, taper=.82): return lathe([(0, 0), (r * taper - .01, 0), (r * taper, .008), (r - .004, h * .985), (r, h - .004), (r - .003, h), (r - t + .004, h), (r - t, h - .005), (r - t - .01, h - .06), (0, h - .06)], 44, mat, 45)
def soil(r, z): return surf(lambda u, v: (u * r * math.cos(v * 6.2832), u * r * math.sin(v * 6.2832), z + .012 * nz(u * 4 * math.cos(v * 6.28), u * 4 * math.sin(v * 6.28), r)), 5, 24, "soil_garden", False, True).flip()
@prop("planter_round", tags="residence level38 any", surface="concrete", desc="Round fibre-concrete planter 0.6 m with a broad-leaf plant, 1.3 m tall", gi="dynamic")
def plr(p): p.add(pot(.3, .5), soil(.262, .45)); broad(p, 16, .46, (0, 0, .43), 12, .42); p.solid(.56, .56, .5)
@prop("planter_long", tags="residence level38 any", surface="metal", desc="Long black steel planter 1.6 x 0.4 m with ferns and grasses, a low room divider", gi="static")
def pll(p):
    p.add(plate(rrect(1.6, .4, .004, 1), .55, [rrect(1.57, .37, .003, 1)], .002, 1, "metal_black"), box(1.57, .37, .02, 0, 1, "soil_garden").at(0, 0, .48)); p.node("Leaves", "dynamic")
    for i in range(5): (fern if i % 2 == 0 else grass)(p, (11, 12)[i % 2], (.44, .62)[i % 2], (-.62 + i * .31, rnd(-.04, .04), .49), 30 + i)
    p.solid(1.6, .4, .55)
@prop("planter_tree", tags="residence level38 any", surface="concrete", desc="Square concrete planter 0.7 m with a 2.6 m indoor tree and ferns", gi="static")
def plt(p):
    p.add(plate(rrect(.7, .7, .012, 2), .6, [rrect(.62, .62, .008, 2)], .003, 2, "concrete_cast_p"), box(.62, .62, .02, 0, 1, "soil_garden").at(0, 0, .54)); tree(p, 2.3, 14, 150, 2, .55, .024); fern(p, 9, .32, (.16, .14, .55), 6); fern(p, 8, .28, (-.17, -.1, .55), 9); p.solid(.7, .7, .6).solid(.12, .12, 1.0, 0, 0, .6)
@prop("stones_garden", tags="residence any", surface="stone", desc="Group of three weathered garden boulders", texel=.1)
def st(p):
    for x, y, r, s in ((0, 0, .32, 1), (.42, .18, .2, 2), (-.30, .28, .15, 3)): q = surf(lambda u, v, r=r, s=s: (lambda n: tuple(c * r * (1 + .38 * nz(*[k * 1.3 for k in n], s) + .12 * nz(*[k * 3.5 for k in n], s + 3)) for c in (n[0] * 1.15, n[1] * .9, n[2] * .68)))((math.sin(math.pi * v) * math.cos(6.2832 * u), math.sin(math.pi * v) * math.sin(6.2832 * u), -math.cos(math.pi * v))), 28, 16, "granite_rough", True); p.add(q.at(x, y, r * .42)); p.solid(r * 1.8, r * 1.5, r * .95, x, y)
@prop("ivy_wall", tags="residence any", surface="plaster", mount="wall", desc="Loose climbing plant for a concrete wall, 1.6 x 2.4 m, wind. Origin at the foot", gi="dynamic", collide=False, ao=0)
def ivy(p):
    rr = random.Random(3)
    for k in range(5):
        x = -.5 + k * .25; P = [Vector((x, .012, 0))]
        for i in range(14): P.append(P[-1] + Vector((rr.uniform(-.13, .13), 0, rr.uniform(.10, .2)))); P[-1].y = .012 + rr.uniform(0, .008)
        p.add(tube(spline(P, 2), 1, 4, 0, "bark", scale=lambda t: .007 * (1 - .7 * t), caps=False))
        for i in range(2, 15):
            for _ in range(2): p.add(bcard(rr.uniform(.2, .32), .24, TWIG, rr.uniform(.2, .7), rr.choice((-1, 1)) * rr.uniform(20, 110), rr.uniform(0, 40), P[i], 3, 2, .1, .05, .4, v=rr.uniform(.7, 1.)))
if __name__ == "__main__": build()
