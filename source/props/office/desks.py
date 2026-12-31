"""LEVEL 38, workstations: benches, task chair, screens and everything that lies on a desk."""
import sys, os; sys.path += [os.path.dirname(os.path.abspath(__file__)), os.path.join(os.path.dirname(os.path.abspath(__file__)), "../villa"), os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")]
from propkit import *
from library import photo, paper_sheet
from bedroom import garment, _phone
from jacket import hang
T = "level38 any"; S = dict(mount="table", gi="dynamic", movable=True)
# --- chair --------------------------------------------------------------------------------------------------------
def caster(m="plastic_dark"): return group(*[lathe([(.006, -.011), (.024, -.011), (.0275, -.007), (.0275, .007), (.024, .011), (.006, .011)], 20, m, 40, True).rot(y=90).at(s * .0145, 0, .0275) for s in (-1, 1)], stack([(.02, .03, .008, .030), (.024, .046, .010, .044), (.02, .03, .009, .060)], m, 3, 50).at(0, .006, 0), cyl(.0055, .03, .001, 10, "steel_polished").at(0, .012, .055))
def star(m="alu_cast", r=.325, z0=.062):
    """Five-star base with arched, tapering spokes and twin-wheel casters."""
    g = group(lathe([(.0, z0 + .012), (.034, z0 + .006), (.045, z0 + .016), (.047, z0 + .05), (.041, z0 + .085), (.034, z0 + .095), (0, z0 + .095)], 30, m, 50))
    for i in range(5):
        rs = []
        for k in range(9): t = k / 8; y = lerp(.028, r, t); w = lerp(.052, .030, t ** .8); h = lerp(.050, .020, t ** .7); z = z0 + lerp(.046, .008, t ** 1.6) + .012 * math.sin(math.pi * t); rs.append([(x, y, z + zz * 1.) for x, zz in ((-w * .5, -h * .32), (-w * .30, -h * .5), (w * .30, -h * .5), (w * .5, -h * .32), (w * .42, h * .34), (w * .24, h * .5), (-w * .24, h * .5), (-w * .42, h * .34))])
        g.append(loft(rs[::-1], m, angle=50).rot(z=72 * i)); g.append(cyl(.017, .022, .004, 14, m).at(0, r, z0 + .0).rot(z=72 * i)); g.extend(caster().rot(z=rnd(0, 360)).at(0, r, .0).rot(z=72 * i))
    return g
def _back(w0=.46, w1=.40, h=.56, z=.60, y0=-.225, tilt=.16, wrap=.055, lumbar=.035):
    def f(u, v): t = v; W = lerp(w0, w1, t) * (1 - .10 * (2 * t - 1) ** 6); a = (u - .5) * 2; return (a * W / 2, y0 - tilt * h * t * (.35 + .65 * t) - wrap * (1 - a * a) + lumbar * math.exp(-((t - .22) / .16) ** 2) * (1 - a * a * .5), z + t * h - .012 * a * a)
    return f
def task_chair(p, jacket=None, arms=True, fab="fabric_charcoal", frame_m="plastic_dark", base="alu_cast", spin=0):
    g = star(base); g.extend([cyl(.026, .13, .002, 20, "plastic_dark").at(0, 0, .15), cyl(.014, .13, .001, 16, "steel_polished").at(0, 0, .26)]); g += [q.rot(z=spin) for q in []]
    g.append(stack([(.10, .16, .02, .375), (.17, .24, .03, .385), (.19, .27, .03, .41), (.17, .25, .03, .428)], frame_m, 4, 45).at(0, -.02, 0)); g += [tube([(.08, .03, .40), (.20, .04, .395), (.235, .04, .393)], .005, 8, .02, "plastic_dark"), slab(.045, .028, .01, .008, .002, 1, 3, "plastic_dark").at(.245, .04, .388), tube([(-.08, -.03, .40), (-.215, -.03, .394)], .005, 8, 0, "plastic_dark"), cyl(.012, .03, .002, 12, "plastic_dark").rot(y=-90).at(-.205, -.03, .394)]
    def seat(top):
        def f(u, v):
            a = (u - .5) * 2; b = (v - .5) * 2; k = (1 - abs(a) ** 5 * .0); W = .485 * (1 - .10 * max(0, -b) ** 2 - .06 * max(0, b) ** 3); L = .46; r = (1 - abs(a * b) ** 3 * .10); x, y = a * W / 2 * r, b * L / 2 * r; e = max(abs(a), abs(b)); z = .046 * (1 - e ** 7) ** .5 + .012 * a * a - .035 * max(0, b) ** 2.6 - .012 * math.exp(-(a / .5) ** 2 - ((b + .15) / .5) ** 2) + .002 * nz(a * 4, b * 4, 3); return (x, y, z)
        return f
    s = surf(seat(1), 26, 24, fab); g.append(s.at(0, .005, .452)); bot = surf(lambda u, v: (lambda q: (q[0] * .985, q[1] * .985, .452 - .034 * (1 - max(abs(2 * u - 1), abs(2 * v - 1)) ** 4) ** .6 + min(0, q[2] - .012 * (2 * u - 1) ** 2 - .046) * .55 * 0 + (.012 * (2 * u - 1) ** 2 - .035 * max(0, 2 * v - 1) ** 2.6)))(seat(1)(u, v)), 18, 16, frame_m).flip(); g.append(bot.at(0, .005, 0))
    f = _back(); n = 40; rim = [f(*q) for q in [(lerp(.0, 1., i / 14), 0.) for i in range(14)] + [(1., i / 18) for i in range(18)] + [(1 - i / 14, 1.) for i in range(14)] + [(0., 1 - i / 18) for i in range(18)]]; rim = [Vector(q) for q in rim]
    for _ in range(3): rim = [(rim[i - 1] + rim[i] * 2 + rim[(i + 1) % len(rim)]) / 4 for i in range(len(rim))]
    g.append(tube(rim, 1, 10, 0, frame_m, True, scale=lambda t: (.0115, .0115))); msh = surf(lambda u, v: f(lerp(.018, .982, u), lerp(.02, .98, v)), 16, 20, "mesh_black", uv=lambda u, v: (u * .44, v * .56)); g.append(msh)
    g.append(loft([[(x * w, -.02 + y, z) for x, y in ((-1, -.014), (1, -.014), (1, .012), (-1, .012))] for w, y, z in ()] or [[(sx * w, y + sy * .010, z) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for w, y, z in ((.045, -.10, .405), (.042, -.24, .405), (.034, -.312, .47), (.030, -.315, .60), (.026, -.318, .74), (.018, -.335, .86))], frame_m, angle=50)); g.append(bar([(-.17, -.262, .745), (0, -.315, .745), (.17, -.262, .745)], .012, .045, .1, frame_m, False, (0, 0, 1), .004))
    g.append(surf(lambda u, v: (lambda q: (q[0], q[1] - .014, q[2]))(f(lerp(.12, .88, u), lerp(.13, .30, v))), 14, 4, frame_m, thick=.007))
    if arms:
        for s in (-1, 1): g.append(bar([(s * .10, -.02, .405), (s * .275, -.02, .41), (s * .285, -.025, .50), (s * .285, -.025, .635)], .045, .016, .045, frame_m, False, (0, 1, 0), .004)); g.append(stack([(.075, .235, .03, 0), (.09, .25, .036, .008), (.09, .25, .036, .018), (.078, .238, .032, .026)], "rubber_black", 5, 60).rot(z=s * 4).at(s * .278, .02, .634))
    p.add(g)
    if jacket is not None: # a suit jacket that somebody left behind: draped over the finished chair, so nothing can pierce it
        def rest(x, z): t = min(1., max(0., (z - .60) / .56)); return f(min(1., max(0., .5 + x / (lerp(.46, .40, t) * (1 - .10 * (2 * t - 1) ** 6)))), t)[1]
        p.add(hang([q for q in g if q.v[:, 2].max() > .40], rest, lambda x: 1.1715 - .012 * min(1., abs(x) / .18) ** 2, **jacket))
    p.solid(.5, .48, .1, 0, 0, .41).solid(.46, .08, .56, 0, -.29, .6, rx=0).solid(.12, .12, .4).solid(.6, .6, .09); p.size = (.70, .70, 1.16)
@prop("task_chair", tags=T + " ward17", surface="fabric", desc="Mesh-back task chair: five-star aluminium base, twin casters, upholstered seat, lumbar pad, arms. HERO", gi="dynamic", ao_reach=.12)
def tc(p): task_chair(p)
@prop("task_chair_jacket", tags=T, surface="fabric", desc="Task chair with a charcoal suit jacket over the back", gi="dynamic", ao_reach=.12)
def tcj(p): task_chair(p, dict(seed=3))
@prop("task_chair_jacket_navy", tags=T, surface="fabric", desc="Task chair with a navy suit jacket over the back, other folds", gi="dynamic", ao_reach=.12)
def tcjn(p): task_chair(p, dict(seed=8, mat="suit_navy"))
@prop("task_chair_noarms", tags=T + " ward17", surface="fabric", desc="Task chair without arms, blue-grey seat, black base", gi="dynamic", ao_reach=.12)
def tcn(p): task_chair(p, None, False, "fabric_blue", "plastic_dark", "plastic_dark")
# --- benches ------------------------------------------------------------------------------------------------------
def desk_top(p, w, d, x, y, m="oak_office"): p.add(stack([(w - .012, d - .012, .004, 0), (w, d, .006, .004), (w, d, .006, .022), (w - .003, d - .003, .005, .025)], m, 3, 35, True, "x").at(x, y, .705))
def cableset(p, x, y, z0=.70, s=1, k=0): p.add(tube(spline([(x, y, z0), (x + .02 * s, y - .02 * s, z0 - .18), (x - .03, y, .28), (x + .05, y + .02, .06), (x + .02, y + .10 * s, .006)], 6), .0035, 5, 0, "rubber_black"))
def bench(p, n, w=1.6, d=.8):
    W = n * w; g = .04; [desk_top(p, w - .006, d - .02, -W / 2 + w * (i + .5), s * (d / 2 + g / 2)) for i in range(n) for s in (-1, 1)]
    for i in range(n + 1):
        x = -W / 2 + .06 + (W - .12) * i / n
        for s in (-1, 1): p.add(box(.05, .05, .67, .003, 1, "metal_white").at(x, s * (d - .05), .015), cyl(.02, .015, .002, 14, "plastic_dark").at(x, s * (d - .05), 0))
        p.add(box(.05, 2 * d - .05, .035, .003, 1, "metal_white").at(x, 0, .67))
    for s in (-1, 1): p.add(box(W - .17, .035, .035, .002, 1, "metal_white").at(0, s * .28, .668))
    for i in range(n): p.add(plate(rrect(w - .35, .22, .01, 2), .002, (), 0, 1, "metal_white").at(-W / 2 + w * (i + .5), 0, .56), *[box(w - .35, .002, .07, 0, 1, "metal_white").at(-W / 2 + w * (i + .5), s * .11, .56) for s in (-1, 1)], box(.32, .05, .045, .004, 1, "plastic_white").at(-W / 2 + w * (i + .5), 0, .563)); cableset(p, -W / 2 + w * (i + .5) + .2, .05); cableset(p, -W / 2 + w * (i + .5) - .3, -.05, s=-1)
    for i in range(n): p.add(slab(w - .06, .022, .38, .004, .004, 1, 2, "fabric_blue").at(-W / 2 + w * (i + .5), 0, .745), box(w - .05, .026, .012, .002, 1, "alu_brushed").at(-W / 2 + w * (i + .5), 0, 1.122))
    p.solid(W, 2 * d + .02, .05, 0, 0, .685).solid(W - .06, .03, .40, 0, 0, .735); [p.solid(.06, 2 * d - .1, .68, -W / 2 + .06 + (W - .12) * i / n) for i in range(n + 1)]
@prop("desk_bench_2", tags=T, surface="wood", desc="Double workstation, two 1.6 m desks face to face, fabric screen, cable tray")
def b2(p): bench(p, 1)
@prop("desk_bench_4", tags=T, surface="wood", desc="Four-person bench 3.2 x 1.6 m, face to face, fabric screens")
def b4(p): bench(p, 2)
@prop("desk_bench_6", tags=T, surface="wood", desc="Six-person bench 4.8 x 1.6 m")
def b6(p): bench(p, 3)
@prop("desk_single", tags=T + " ward17", surface="wood", desc="Single desk 1.6 x 0.8 m, white steel legs, modesty panel")
def ds(p):
    desk_top(p, 1.6, .8, 0, 0); [p.add(box(.05, .05, .67, .003, 1, "metal_white").at(sx * .74, sy * .34, .015), cyl(.02, .015, .002, 14, "plastic_dark").at(sx * .74, sy * .34, 0)) for sx in (-1, 1) for sy in (-1, 1)]; [p.add(box(.05, .73, .035, .003, 1, "metal_white").at(s * .74, 0, .67)) for s in (-1, 1)]; p.add(box(1.43, .035, .035, .002, 1, "metal_white").at(0, -.3, .668), box(1.3, .012, .32, .002, 1, "metal_white").at(0, -.33, .36)); cableset(p, .3, -.25); p.solid(1.6, .8, .05, 0, 0, .685).solid(.06, .74, .68, -.74).solid(.06, .74, .68, .74).solid(1.3, .02, .32, 0, -.33, .36)
@prop("pedestal_drawers", tags=T + " ward17", surface="metal", desc="Mobile pedestal, three drawers, lock, cushion-free top")
def ped(p):
    p.add(box(.42, .56, .52, .006, 2, "metal_white").at(0, 0, .055)); [p.add(caster().at(sx * .16, sy * .22, 0)) for sx in (-1, 1) for sy in (-1, 1)]; z = .065
    for h, o in ((.24, .0), (.115, .0), (.115, .012)): p.add(box(.41, .018, h, .003, 1, "metal_white").at(0, .287 + o, z), box(.41, .014, .012, .002, 1, "void").at(0, .284, z + h - .004)); z += h + .006
    p.add(cyl(.008, .003, .001, 12, "steel_polished").rot(x=-90).at(.17, .297, .53))
# --- screens ------------------------------------------------------------------------------------------------------
SCR = 8
def scr_uv(k): return ((k % 2) / 2, (k // 2) / 4, (k % 2 + 1) / 2, (k // 2 + 1) / 4)
def panel(k, w=.614, h=.366):
    """Bare 27 inch panel, centre at the origin, facing +y. k < 0 = asleep."""
    g = group(stack([(w - .14, h - .14, .02, -.034), (w - .10, h - .10, .02, -.030), (w - .012, h - .012, .008, -.012), (w, h, .006, -.008), (w, h, .006, 0), (w - .003, h - .003, .005, .0008)], "plastic_dark", 4, 40).rot(x=-90)); sw, sh = w - .014, h - .026; c = card(sw, sh, "screens" if k >= 0 else "screen_off", scr_uv(k % 8) if k >= 0 else (0, 0, 1, 1)).at(0, .00125, -h / 2 + .019); g.append(c); g.append(cyl(.0016, .0006, 0, 6, "led_blue" if k >= 0 else "led_amber").rot(x=-90).at(w / 2 - .02, .001, -h / 2 + .009)); [g.append(box(.24, .002, .003, 0, 1, "void").at(0, -.0345, .05 + i * .012)) for i in range(5)]; return g
def stand(): return group(slab(.22, .19, .007, .02, .002, 1, 4, "alu_cast"), stack([(.05, .018, .006, 0), (.045, .016, .006, .36)], "alu_cast", 3, 40).at(0, -.055, .005), box(.09, .035, .09, .006, 1, "plastic_dark").at(0, -.045, .29))
def monitor(p, k, x=0, y=0, rz=0, tilt=4): p.add([q.rot(x=tilt).at(0, .0, .335) for q in panel(k)] if False else group(*[q.rot(x=tilt).at(0, 0, .335) for q in panel(k)], *stand()).rot(z=rz).at(x, y, 0))
NAMES = ("trading dashboard", "spreadsheet", "report document", "mail", "line charts", "slides", "terminal and logs", "login screen, locked")
for _k in range(-1, 8):
    def _mk(k):
        @prop("monitor_27_off" if k < 0 else f"monitor_27_{'abcdefgh'[k]}", tags=T + " ward17", surface="plastic", mount="table", desc="27-inch monitor on a stand, " + ("asleep, amber LED" if k < 0 else NAMES[k]), gi="dynamic", movable=True, mass=5, ao_reach=.08)
        def m(p): monitor(p, k)
    _mk(_k)
def arm(z=.40, x=.31):
    g = group(box(.09, .07, .012, .003, 1, "alu_cast").at(0, -.02, 0), box(.05, .012, .06, .002, 1, "alu_cast").at(0, -.06, -.05), cyl(.018, .43, .002, 20, "alu_cast"), cyl(.026, .06, .004, 20, "alu_cast").at(0, 0, .30))
    for s in (-1, 1): e = (s * x * .55, -.05, .335); q = (s * x, .035, .345); g += [bar([(0, 0, .33), e], .034, .026, 0, "alu_cast", False, (0, 0, 1), .006), cyl(.02, .06, .004, 18, "alu_cast").at(*e[:2], .312), bar([e, q], .030, .024, 0, "alu_cast", False, (0, 0, 1), .006), cyl(.018, .05, .003, 18, "alu_cast").at(q[0], q[1], z - .08), box(.10, .012, .10, .003, 1, "plastic_dark").at(q[0], q[1] + .02, z - .05)]
    return g
def dual(id, a, b, d):
    @prop(id, tags=T, surface="plastic", mount="table", desc=d, gi="dynamic", ao_reach=.08)
    def m(p): p.add(arm()); [p.add([q.rot(x=3).rot(z=-s * 11).at(s * .31, .085, .40) for q in panel(k)]) for s, k in ((-1, a), (1, b))]; p.solid(1.24, .12, .37, 0, .06, .215).solid(.1, .1, .4)
dual("monitors_dual_a", 0, 4, "Two 27-inch monitors on a dual arm: trading and charts. Clamps to the rear desk edge"); dual("monitors_dual_b", 1, 3, "Two monitors on a dual arm: spreadsheet and mail"); dual("monitors_dual_off", -1, -1, "Two monitors on a dual arm, asleep"); dual("monitors_dual_c", 6, -1, "Two monitors on a dual arm: terminal, second asleep")
@prop("monitor_ultrawide", tags=T, surface="plastic", mount="table", desc="34-inch curved monitor, charts", gi="dynamic", ao_reach=.08)
def uw(p):
    W, H = .82, .36; cv = lambda q: q.warp(lambda x, y, z: (x, y + .32 * x * x, z)); b = subslab(W, H); p.add(cv(b).at(0, 0, .32)); u = scr_uv(0); s = surf(lambda a, v: ((.5 - a) * (W - .016), .0018, (v - .5) * (H - .026) + .005), 14, 1, "screens", uv=lambda a, v: (lerp(u[0], u[2], a), -lerp(u[3], u[1], v))); p.add(cv(s).at(0, 0, .32), *stand())
def subslab(W, H): return loft([[(lerp(-W / 2, W / 2, i / 14), y, z) for y, z in ((-.03, -H / 2 + .02), (-.008, -H / 2), (0, -H / 2), (.0008, -H / 2 + .002), (.0008, H / 2 - .002), (0, H / 2), (-.008, H / 2), (-.03, H / 2 - .02))] for i in range(15)][::-1], "plastic_dark", angle=40)
# --- input devices ------------------------------------------------------------------------------------------------
def keyboard():
    """Full-size board, every key modelled, legends from one planar picture."""
    U = .01905; g = group(stack([(.436, .128, .008, 0), (.44, .132, .009, .004), (.44, .132, .009, .010), (.436, .128, .008, .013)], "plastic_dark", 3, 40)); X0, Y0 = -.213, .035; rows = [(3.2, [(0, 1), *[(2 + i + .5 * (i // 4), 1) for i in range(12)], (15.25, 1), (16.25, 1), (17.25, 1)]), (2., [*[(i, 1) for i in range(13)], (13, 2), (15.25, 1), (16.25, 1), (17.25, 1), *[(18.5 + i, 1) for i in range(4)]]), (1., [(0, 1.5), *[(1.5 + i, 1) for i in range(12)], (13.5, 1.5), (15.25, 1), (16.25, 1), (17.25, 1), *[(18.5 + i, 1) for i in range(4)]]), (0., [(0, 1.75), *[(1.75 + i, 1) for i in range(11)], (12.75, 2.25), *[(18.5 + i, 1) for i in range(3)]]), (-1., [(0, 2.25), *[(2.25 + i, 1) for i in range(10)], (12.25, 2.75), (16.25, 1), *[(18.5 + i, 1) for i in range(4)]]), (-2., [(0, 1.25), (1.25, 1.25), (2.5, 1.25), (3.75, 6.25), (10, 1.25), (11.25, 1.25), (12.5, 1.25), (13.75, 1.25), (15.25, 1), (16.25, 1), (17.25, 1), (18.5, 2), (20.5, 1)])]
    s = .436 / 22.6
    for r, ks in rows:
        for x, w in ks:
            cx, cy = X0 + (x + w / 2) * s, Y0 - .040 + r * .0188; k = stack([(w * s - .0016, .0172, .0015, 0), (w * s - .0040, .0145, .0020, .0052), (w * s - .0046, .0139, .0020, .0056)], "keys", 1, 30).at(cx, cy, .0125); g.append(k)
    lo, hi = -.22, .22
    for q in g[1:]: P = q.v[q.lv]; q.uv = np.stack([(P[:, 0] + .22) / .44, -(.066 - P[:, 1]) / .132], 1)
    return Group(q.rot(x=2.5).at(0, 0, .003) for q in g)
def mouse():
    """Low shell lofted along its length, thumb side slightly pinched, wheel, seam between the buttons."""
    prof = ((-.054, .30, .010), (-.0525, .55, .017), (-.048, .76, .0255), (-.038, .92, .0335), (-.022, 1., .0385), (-.004, .985, .0390), (.014, .95, .0355), (.030, .93, .0300), (.043, .88, .0235), (.0505, .74, .0175), (.0535, .50, .011)); n = 18
    def ring(y, w, h): return [(.031 * w * math.copysign(abs(math.cos(a)) ** .72, math.cos(a)) * (1 - .10 * max(0, math.sin(a)) * (y > -.03)), y, .0025 + (h - .0025) * max(0, math.sin(a)) ** .72) for a in [math.pi * i / (n - 1) for i in range(n)]]
    s = loft([ring(*q) for q in prof], "plastic_dark", True, False, 180); f = s.normals(); c = np.add.reduceat(s.v[s.lv], np.cumsum(s.ln) - s.ln, 0) / s.ln[:, None]; s.flip() if (f[:, 2] * (c[:, 2] > .02)).sum() < 0 else None
    return group(s, slab(.056, .102, .003, .026, .001, 1, 6, "plastic_dark"), cyl(.0085, .0055, .001, 16, "rubber_black").rot(y=90).at(-.00275, .030, .0262), *[box(.0007, .009, .0009, 0, 1, "void").at(0, .0205 - i * .0, .0335) for i in range(1)])
def small(id, desc, f, surface="plastic", mass=.5, turned=False, **k):
    @prop(id, tags=k.pop("tags", T + " ward17"), surface=surface, desc=desc, mass=mass, ao_reach=.05, **{**S, **k})
    def g(p): q = f(); p.add([x.rot(z=180) for x in group(q)] if turned else q)        # turned: the reader's side becomes the front
small("keyboard", "Full-size keyboard with legends. Front = the user's side", keyboard, turned=True); small("mouse", "Black wireless mouse", mouse, mass=.1, turned=True)
def laptop(k, ang=108, closed=False):
    m = "alu_brushed"; g = group(slab(.325, .225, .0155, .012, .003, 2, 4, m)); 
    if not closed:
        g += [flat(.27, .105, "laptop_keys").at(0, -.0205 + .0, .0157) if False else flat(.275, .108, "laptop_keys").rot(z=0).at(0, .012, .0157), flat(.105, .066, "touchpad").at(0, -.071, .0157)]; l = group(slab(.325, .215, .006, .012, .002, 1, 4, m).at(0, .1075, 0), flat(.311, .195, "screens" if k >= 0 else "screen_off", scr_uv(k % 8)).rot(x=180).rot(z=180).at(0, .110, -.0003)); l = l.rot(x=180 - ang).at(0, .106, .017) if False else l
        s = group(slab(.325, .215, .006, .012, .002, 1, 4, m).rot(x=90).at(0, .006, .1075), card(.311, .195, "screens" if k >= 0 else "screen_off", scr_uv(k % 8)).rot(z=180).at(0, -.0004, .011)); s = s.rot(x=-(ang - 90)).at(0, .108, .0135); g += s; g.append(cyl(.005, .22, .001, 10, "plastic_dark").rot(y=90).at(-.11, .109, .0135)); return Group(q.rot(z=180) for q in g)
    g.append(slab(.325, .225, .006, .012, .002, 1, 4, m).at(0, 0, .0165)); return g
small("laptop_open", "Open laptop, report on screen", lambda: laptop(2), "metal", 1.5, tags=T + " residence ward17"); small("laptop_sleep", "Open laptop, asleep", lambda: laptop(-1, 100), "metal", 1.5, tags=T + " residence ward17"); small("laptop_closed", "Closed laptop", lambda: laptop(0, closed=True), "metal", 1.5, tags=T + " residence ward17")
small("docking_station", "Docking station with cables", lambda: group(slab(.2, .075, .03, .008, .003, 1, 3, "plastic_dark"), *[box(.012, .002, .005, 0, 1, "void").at(-.06 + i * .025, .0375, .013) for i in range(4)], cyl(.0025, .001, 0, 8, "led_blue").rot(x=-90).at(.07, .0378, .015), *[tube(spline([(-.06 + i * .04, -.035, .015), (-.06 + i * .05, -.09, .012), (-.03 + i * .02, -.16, .004), (-.05 + i * .05, -.24, .004)], 5), .0028, 5, 0, "rubber_black") for i in range(3)]), mass=.4, movable=False)
def mug(c=(.75, .74, .70), full=False, r=.041, h=.095): g = group(*[q.tint(*c) for q in (cup(r, h, .004, 28, "tint_gloss", r * .92), tube(spline([(r - .003, 0, h * .84), (r + .025, 0, h * .80), (r + .028, 0, h * .42), (r - .002, 0, h * .20)], 6), .0055, 8, 0, "tint_gloss"))]); return g + ([cyl(r - .0045, .001, 0, 24, "liquid_coffee").at(0, 0, h * .7)] if full else [cyl(r - .006, .001, 0, 24, "liquid_coffee").at(0, 0, h * .08)])
small("mug_white", "Ceramic mug, coffee two thirds full", lambda: Group(mug(full=True)), "tile", .4, tags="residence level38 ward17 any"); small("mug_dark", "Dark mug, empty with a dried ring", lambda: Group(mug((.03, .045, .06))), "tile", .35, tags="residence level38 ward17 any"); small("mug_red", "Rust-red mug", lambda: Group(mug((.30, .06, .03))), "tile", .35, tags="residence level38 ward17 any")
def papercup(lid=True): g = group(cup(.041, .108, .0015, 26, "tint_paper", .029).tint(.78, .75, .69), lathe([(.0345, .035), (.0395, .080)], 26, "tint_paper").tint(.22, .13, .075)); return g + [lathe([(.0425, .104), (.0435, .108), (.041, .112), (.037, .117), (.030, .1165), (0, .1155)], 26, "tint_plastic", 50).tint(.03, .03, .03)] if lid else g
small("paper_cup_lid", "Takeaway coffee cup with lid", lambda: Group(papercup()), "paper", .1); small("paper_cup_crushed", "Crushed paper cup", lambda: Group(papercup(False)).warp(lambda x, y, z: (x * (1 - 5 * z), y * (1.0 + 2 * z) + .012 * math.sin(z * 90), z * .72 + .06 * x)), "paper", .05)
def notebook(open_=False): return group(box(.148, .21, .013, .002, 1, "paper_edge").at(0, 0, .0015), slab(.152, .214, .0018, .006, .0005, 1, 3, "leather_black"), slab(.152, .214, .0018, .006, .0005, 1, 3, "leather_black").at(0, 0, .0145), box(.004, .214, .0006, 0, 1, "tint_cloth").tint(.02, .02, .02).at(.058, 0, .0163)) if not open_ else group(slab(.302, .214, .0018, .006, .0005, 1, 3, "leather_black"), *[box(.146, .208, .006, .001, 1, "paper_edge").at(s * .074, 0, .0018) for s in (-1, 1)], flat(.292, .206, "notebook_page").at(0, 0, .0081))
def pen(c=(.02, .02, .025)): return group(cyl(.0042, .118, .0008, 10, "tint_plastic").tint(*c), lathe([(0, -.014), (.0009, -.013), (.0042, 0)], 10, "steel_polished"), cyl(.0046, .022, .001, 10, "steel_polished").at(0, 0, .098), box(.0016, .004, .034, .0005, 1, "steel_polished").at(0, .0058, .085)).rot(y=90).at(-.05, 0, .0046)
small("notebook_closed", "Black notebook with a pen on top", lambda: group(notebook(), pen().rot(z=62).at(.0, .0, .0168)), "paper", .3, turned=True); small("notebook_open", "Open notebook with handwritten notes and a pen", lambda: group(notebook(True), pen((.05, .02, .02)).rot(z=-50).at(.06, -.02, .0085)), "paper", .3, tags="residence level38 ward17 any", turned=True)
small("sticky_pad", "Pad of sticky notes, written on", lambda: group(box(.076, .076, .011, 0, 1, "tint_paper").tint(.78, .66, .20), flat(.0758, .0758, "sticky", (0, 0, .25, 1)).at(0, 0, .0113)), "paper", .05, turned=True)
def pencup():
    g = group(lathe([(0, 0), (.036, 0), (.037, .002), (.037, .1), (.0355, .1), (.0355, .004), (0, .004)], 24, "metal_black", 45))
    for i, (c, a, b) in enumerate((((.02, .02, .025), 9, 0), ((.45, .05, .03), -8, 9), ((.03, .07, .22), 4, -11), ((.6, .42, .05), -10, -5), ((.02, .02, .025), 11, 7))): g.extend(Group(pen(c)).at(.05, 0, -.0046).rot(y=-90).rot(x=a, y=b).at(-b * .0011, a * .0011, .022))
    g += [tube([(.0, -.01, .02), (.012, -.018, .125)], .004, 6, 0, "steel_brushed"), *[tube([(.012 + .014 * math.cos(t) + s * .013, -.018, .143 + .016 * math.sin(t)) for t in [i / 12 * 6.28 for i in range(12)]], .0032, 6, 0, "tint_plastic", True).tint(.4, .04, .03) for s in (-1, 1)]]; return g
small("pen_cup", "Steel pen cup with pens and scissors", pencup, "metal", .3)
def tray():
    g = Group()
    for k in range(2):
        z = k * .072; g += [plate(rrect(.255, .335, .012, 3), .002, (), 0, 1, "metal_black").at(0, 0, z + .004), *[box(.002, .33, .045, 0, 1, "metal_black").at(s * .1275, 0, z + .004) for s in (-1, 1)], box(.25, .002, .045, 0, 1, "metal_black").at(0, -.167, z + .004), box(.215, .3, (.026, .012)[k], .001, 1, "paper_edge").rot(z=rnd(-2, 2)).at(0, 0, z + .0065), paper_sheet(.21, .297, 1 + k, .002, k).rot(z=rnd(-3, 3)).at(0, .004, z + (.0335, .0195)[k])]
    return g + [box(.006, .006, .075, .001, 1, "metal_black").at(sx * .124, sy * .16, .002) for sx in (-1, 1) for sy in (-1, 1)]
small("paper_tray", "Two-tier paper tray with documents", tray, "metal", 2., turned=True)
def pstack(n=5, h=.03, seed=0): rr = random.Random(seed); return group(*[box(.21, .297, h / n - .0002, 0, 1, "paper_edge").rot(z=rr.gauss(0, 1.6)).at(rr.gauss(0, .002), rr.gauss(0, .002), i * h / n) for i in range(n)], paper_sheet(.21, .297, rr.randint(0, 7), .0025, seed).rot(z=rr.gauss(0, 2)).at(0, 0, h + .0002))
small("papers_stack_low", "Loose stack of printouts, 3 cm", lambda: pstack(5, .03, 1), "paper", 1.5, turned=True); small("papers_stack_high", "Untidy tall stack of files, 16 cm", lambda: group(*[q for i in range(4) for q in group(box(.235, .315, .004, .001, 1, "tint_paper").tint(*((.35, .24, .12), (.10, .16, .22), (.35, .24, .12), (.30, .30, .28))[i]).at(0, 0, 0), *pstack(3, .034, i).at(0, 0, .004)).rot(z=rnd(-5, 5)).at(rnd(-.008, .008), rnd(-.008, .008), i * .039)]), "paper", 6., turned=True)
def scatter():
    g = Group()
    for i, k in enumerate((0, 3, 5, 1, 6)): g.append(paper_sheet(.21, .297, k, .004, i).rot(z=(8, -24, 41, -6, 77)[i]).at((-.08, .1, .02, -.05, .12)[i], (.03, .05, -.06, -.09, -.12)[i], .0005 + i * .0012))
    return g
small("papers_scattered", "Five printed pages spread out: charts, memo, table", scatter, "paper", .1, movable=False, turned=True)
small("headphones", "Black over-ear headphones", lambda: group(tube([(.075 * math.cos(a) * 1.0, .008 * math.sin(a * 2), .085 + .078 * math.sin(a)) for a in [math.pi * i / 16 for i in range(17)]], 1, 8, 0, "plastic_dark", scale=lambda t: (.006, .010)), *[group(stack([(.05, .06, .024, 0), (.062, .078, .03, .006), (.062, .078, .03, .016)], "plastic_dark", 6, 50), stack([(.06, .076, .03, .016), (.064, .080, .031, .022), (.056, .070, .028, .032), (.03, .04, .015, .026)], "leather_black", 6, 180)).rot(y=-s * 90).at(s * .082, 0, .045) for s in (-1, 1)], *[tube([(s * .0755, 0, .092), (s * .090, 0, .075), (s * .090, 0, .045)], .004, 6, .01, "plastic_dark") for s in (-1, 1)]), mass=.3)
def bag(p, k):
    if k == 0:   # leather briefcase bag
        m = "leather_cognac"; b = subdiv(box(.40, .10, .29, .02, 1, m), 2).warp(lambda x, y, z: (x * (1 + .05 * math.sin(z * 9)), y * (1.25 - z * 1.6) + .004 * nz(x * 9, z * 9, 2), z)).lump(.006, .09, 3); p.add(b); p.add(surf(lambda u, v: ((u - .5) * .40 * (1 - .06 * v), .036 + .032 * math.sin(math.pi * min(1, v + .35)) + .004 * nz(u * 5, v * 3, 7), .292 - v * .17 + .02 * (1 - v) ** 4), 14, 8, m, thick=.004), *[box(.03, .008, .045, .003, 1, "brass").at(s * .11, .073, .115) for s in (-1, 1)]); p.add(tube(spline([(-.09, 0, .285), (-.085, .0, .34), (-.04, .02, .372), (.04, .02, .372), (.085, 0, .34), (.09, 0, .285)], 5), .0075, 8, 0, m)); p.add(bar(spline([(-.2, 0, .25), (-.24, .06, .10), (-.26, .16, .006), (-.10, .24, .004), (.12, .20, .004), (.25, .10, .02), (.21, 0, .24)], 6), .026, .003, 0, m, False, (0, 0, 1), .001)); p.solid(.40, .13, .30)
    else:        # backpack
        m = "fabric_black"; b = subdiv(box(.30, .16, .44, .04, 1, m), 2).warp(lambda x, y, z: (x * (1 - .25 * max(0, z - .3) / .15), y * (1.15 - z * .7), z * 1.0)).lump(.012, .10, 5); p.add(b); f = subdiv(box(.23, .06, .20, .02, 1, m), 2).lump(.006, .08, 6).at(0, .085, .05); p.add(f, tube([(-.10, .118, .21), (.10, .118, .21)], .002, 5, 0, "metal_black"), tube(spline([(-.03, -.03, .43), (-.02, -.035, .47), (.02, -.035, .47), (.03, -.03, .43)], 5), .006, 8, 0, m)); [p.add(bar(spline([(s * .07, -.06, .42), (s * .10, -.13, .36), (s * .12, -.12, .16), (s * .12, -.07, .04)], 6), .055, .010, 0, m, False, (0, 1, 0), .003)) for s in (-1, 1)]; p.solid(.30, .22, .44)
@prop("bag_leather", tags="residence level38 any", surface="fabric", mass=3, desc="Cognac leather briefcase standing on the floor, strap on the ground", gi="dynamic", movable=True)
def bg(p): bag(p, 0)
@prop("backpack", tags="level38 any", surface="fabric", mass=4, desc="Black backpack leaning upright", gi="dynamic", movable=True)
def bg2(p): bag(p, 1)
@prop("waste_bin", tags=T + " ward17 residence", surface="metal", mass=1, desc="Round office bin with crumpled paper", gi="dynamic", movable=True)
def bin_(p): p.add(lathe([(0, 0), (.115, 0), (.118, .003), (.138, .32), (.141, .322), (.138, .326), (.135, .322), (.114, .008), (0, .006)], 32, "metal_black", 45)); [p.add(ball(rnd(.03, .045), 9, "tint_paper").tint(.70, .69, .66).lump(.02, .025, i).soft(30).at(.055 * math.cos(i * 2.2) * (i > 0), .055 * math.sin(i * 2.2) * (i > 0), .11 + .035 * (i // 3))) for i in range(7)]
@prop("paper_ball", tags="any level38 residence", surface="paper", mass=.02, desc="Crumpled sheet of paper", gi="dynamic", movable=True)
def pb(p): p.add(ball(.04, 14, "tint_paper").tint(.72, .71, .68).lump(.020, .02, 3).soft(28)); lo = p.nodes["Mesh"][0].v[:, 2].min(); p.nodes["Mesh"][0].at(0, 0, -lo)
@prop("desk_plant", tags="residence level38 any", surface="tile", mass=.8, desc="Small potted succulent", **S)
def dpl(p):
    p.add(lathe([(0, 0), (.036, 0), (.045, .06), (.043, .063), (.040, .055), (0, .052)], 26, "ceramic_white", 50))
    for i in range(26): a = i * 137.5; k = i / 26; p.add(loft([[(w * math.cos(t), y, z + w * .32 * math.sin(t)) for t in [-6.2832 * j / 6 for j in range(6)]] for w, y, z in ((.004, 0, 0), (.0085, .018, .001), (.007, .032, .003), (.001, .042, .006))][::-1], "succulent", angle=180).rot(x=lerp(72, 14, k)).rot(z=a).at(0, 0, .058))
@prop("coat_stand", tags="level38 residence any", surface="metal", desc="Black coat stand with a raincoat and a scarf", gi="dynamic")
def cos_(p):
    p.add(cyl(.17, .018, .004, 40, "metal_black"), tube([(0, 0, .01), (0, 0, 1.75)], .014, 12, 0, "metal_black")); [p.add(tube([(0, 0, 1.60 + (i % 2) * .08), (.09 * math.cos(i * 1.047), .09 * math.sin(i * 1.047), 1.64 + (i % 2) * .08), (.12 * math.cos(i * 1.047), .12 * math.sin(i * 1.047), 1.71 + (i % 2) * .08)], .007, 8, .02, "metal_black")) for i in range(6)]
    j = garment(.40, 1.02, "tint_cloth", .09, 6, "coat", 4, tint=(.30, .25, .17)); p.add(Group(q for q in j if q.mats[0] in ("tint_cloth", "plastic_black")).at(0, .155, 1.80)); p.add(surf(lambda u, v: (-.09 + .03 * math.sin(v * 6), -.10 + (u - .5) * .12, 1.70 - abs(v - .4) * 1.2 + .015 * math.cos(u * 6)), 8, 26, "wool_throw", thick=.006)); p.solid(.34, .34, .02).solid(.1, .1, 1.75).solid(.42, .22, 1.0, 0, .1, .65, surface="fabric")
if __name__ == "__main__": build()
