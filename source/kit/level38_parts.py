"""Building parts of a glass office tower: curtain wall, slim partitions, steel frame, luminaires, blinds.
Entities written here and read by game/maps/level38/level38_extra.gd: facade, panes, casters, clutter."""
import math
from archparts import light, kelvin

COOL = 4300
FROST = {"none": 0, "band": 1, "tall": 2, "lines": 3, "dots": 4}


def _box(k, g, axis, at, p, q, u, v, d0, d1, mat, **kw):
    """Box given along a wall: p..q along the wall, u..v height, d0..d1 across."""
    lo, hi = ((p, u, at + d0), (q, v, at + d1)) if axis == "x" else ((at + d0, u, p), (at + d1, v, q)); k.box(g, mat, lo, hi, **kw); return lo, hi


def caster(k, lo, hi): k.ent("casters", lo=[min(a, b) for a, b in zip(lo, hi)], hi=[max(a, b) for a, b in zip(lo, hi)])


# ---------------------------------------------------------------- outside wall
def curtain(k, g, axis, at, out, a0, a1, y0, y1, module=1.5, transoms=(), mat="bronze_dark", wide=(), head=0.10, sill=0.05):
    """Curtain wall on the room edge `at`; out = -1 or 1 is the outside. Mullions every `module` from 0, laminated panes that never fall."""
    o0, o1 = sorted((out * 0.03, out * 0.21)); n0 = math.ceil(a0 / module - 1e-6); xs = [n * module for n in range(n0, int(a1 / module + 1e-6) + 1)]
    _box(k, g, axis, at, a0, a1, y0 - 0.12, y0 + sill, *sorted((0.0, out * 0.22)), mat, b=0.002, texel=0.12); _box(k, g, axis, at, a0, a1, y1 - head, y1 + 0.02, *sorted((0.0, out * 0.22)), mat, b=0.002, texel=0.12)
    for t in transoms: lo, hi = _box(k, g, axis, at, a0, a1, t - 0.03, t + 0.03, o0, o1, mat, b=0.002, texel=0.12); caster(k, lo, hi)
    for x in xs:
        w = 0.055 if any(abs(x - q) < 0.02 for q in wide) else 0.028; p, q = max(a0, x - w), min(a1, x + w)
        if q - p < 0.01: continue
        lo, hi = _box(k, g, axis, at, p, q, y0 + sill, y1 - head, o0, o1, mat, b=0.002, skip="-y+y", texel=0.12); caster(k, lo, hi)
        # a slim fin on the room side catches the light
        _box(k, g, axis, at, x - 0.011, x + 0.011, y0 + sill, y1 - head, *sorted((out * 0.03, -out * 0.035)), mat, b=0.001, skip="-y+y", texel=0.15)
    ys = [y0 + sill, *transoms, y1 - head]
    k.ent("facade", axis=axis, at=at + out * 0.12, a0=a0, a1=a1, y0=y0, y1=y1, xs=xs, ys=ys, out=out)


def wall_end(k, g, axis, at, c, y0, y1, w, mat="bronze_dark", out=-1):
    """Closes the end of an inner wall against the curtain wall."""
    _box(k, g, axis, at, c - w / 2, c + w / 2, y0, y1, *sorted((out * 0.0005, out * 0.05)), mat, b=0.0, skip="-y+y", texel=0.12)


def blind(k, g, axis, at, inn, a0, a1, y1, drop, mat="l38_blind", cassette=True):
    """Roller blind 11 cm inside the glass. The shade it throws comes from its own caster just behind the cloth, so the cloth itself glows."""
    d = inn * 0.10; e = sorted((d - 0.0006, d + 0.0006)); _box(k, g, axis, at, a0 + 0.02, a1 - 0.02, y1 - drop, y1 - 0.04, *e, mat, b=0.0, texel=0.05)
    _box(k, g, axis, at, a0 + 0.02, a1 - 0.02, y1 - drop - 0.022, y1 - drop, d - 0.008, d + 0.008, "metal_painted_grey", b=0.002, texel=0.1)
    if cassette: _box(k, g, axis, at, a0, a1, y1 - 0.085, y1, *sorted((inn * 0.05, inn * 0.145)), "metal_painted_grey", b=0.004, texel=0.12)
    lo, hi = ((a0 + 0.02, y1 - drop, at + d + inn * 0.14), (a1 - 0.02, y1, at + d + inn * 0.145)) if axis == "x" else ((at + d + inn * 0.14, y1 - drop, a0 + 0.02), (at + d + inn * 0.145, y1, a1 - 0.02)); caster(k, lo, hi)


# ---------------------------------------------------------------- glass partitions
def partition(k, g, axis, at, a0, a1, y0=0.0, h=3.0, module=1.5, doors=(), frost="band", rooms=("", ""), mat="steel_black", band=None, breakable=True, posts=True):
    """Slim framed glass wall. doors = [dict(c=, w=0.95, h=2.3, open=, flip=, left=)]. Every pane is one BreakableGlass."""
    D = 0.05; t = 0.026; base, head = 0.045, 0.05; g2 = g
    def bx(p, q, u, v, d=D, solid=True, skip="", b=0.0015): lo, hi = _box(k, g2, axis, at, p, q, u, v, -d / 2, d / 2, mat, b=b, skip=skip, texel=0.1, solid=solid); return lo, hi
    cuts = [];
    for d in doors:
        w, dh = d.get("w", 0.95) + 0.05, d.get("h", 2.3) + 0.025; c = d["c"]; cuts.append((c - w / 2, c + w / 2, dh))
        for s in (-1, 1): x = c + s * w / 2; lo, hi = bx(min(x, x + s * 0.06), max(x, x + s * 0.06), y0, y0 + h, 0.07); caster(k, lo, hi)
        lo, hi = bx(c - w / 2, c + w / 2, y0 + dh, y0 + dh + 0.05, 0.07); caster(k, lo, hi)
        k.ent("doors", pos=[c, y0, at] if axis == "x" else [at, y0, c], yaw=(0 if axis == "x" else 90) + (180 if d.get("flip") else 0), w=w, h=dh, style="glass_office", hinge_left=d.get("left", True), locked=False, open=d.get("open", 0.0), rooms=list(rooms), depth=0.07)
    cuts.sort(); runs, p = [], a0
    for c0, c1, dh in cuts: runs.append((p, c0 - 0.06)); p = c1 + 0.06
    runs.append((p, a1)); bx(a0, a1, y0 + h - head, y0 + h, skip="+y")
    for p, q in runs:
        if q - p < 0.02: continue
        bx(p, q, y0, y0 + base, skip="-y")
        if q - p < 0.12: bx(p, q, y0 + base, y0 + h - head); continue
        n = max(1, round((q - p) / module)); xs = [p + (q - p) * i / n for i in range(n + 1)]
        for i, x in enumerate(xs):
            if posts or i in (0, n): e0, e1 = max(p, x - t / 2), min(q, x + t / 2); lo, hi = bx(e0, e1, y0 + base, y0 + h - head, D, skip="-y+y"); caster(k, lo, hi)
        for u, v in zip(xs, xs[1:]): _pane(k, axis, at, u + t / 2, v - t / 2, y0 + base, y0 + h - head, frost, band, rooms, breakable)
    for c0, c1, dh in cuts:
        if h - head - dh - 0.05 > 0.12: _pane(k, axis, at, c0, c1, y0 + dh + 0.05, y0 + h - head, "none", None, rooms, breakable)


def _pane(k, axis, at, p, q, u, v, frost, band, rooms, breakable=True):
    c = [(p + q) / 2, (u + v) / 2]; b = band or {"band": (0.84, 1.52), "tall": (0.02, 2.06), "lines": (0.62, 1.98), "dots": (0.9, 1.6), "none": (0, 0)}[frost]
    k.ent("panes", pos=[c[0], c[1], at] if axis == "x" else [at, c[1], c[0]], yaw=0 if axis == "x" else 90, w=q - p, h=v - u, frost=FROST[frost], band=list(b), rooms=list(rooms), breakable=breakable)


def balustrade(k, g, axis, at, a0, a1, y, h=1.05, module=1.5, mat="steel_brushed"):
    """Glass balustrade with a steel shoe and a round handrail; its panes break like the others."""
    n = max(1, round((a1 - a0) / module)); xs = [a0 + (a1 - a0) * i / n for i in range(n + 1)]
    _box(k, g, axis, at, a0, a1, y - 0.02, y + 0.09, -0.03, 0.03, "steel_black", b=0.002, solid=True, texel=0.1); f = (lambda a, yy: (a, yy, at)) if axis == "x" else (lambda a, yy: (at, yy, a))
    k.tube(g + "~", mat, [f(a0, y + h), f(a1, y + h)], 0.021, 14)
    lo, hi = (((a0, y + h - 0.03, at - 0.021), (a1, y + h + 0.021, at + 0.021)) if axis == "x" else ((at - 0.021, y + h - 0.03, a0), (at + 0.021, y + h + 0.021, a1))); k.solid(lo, hi, "metal"); caster(k, lo, hi)
    for u, v in zip(xs, xs[1:]): _pane(k, axis, at, u + 0.006, v - 0.006, y + 0.09, y + h - 0.02, "none", None, ("", ""))


# ---------------------------------------------------------------- steel frame
def column(k, g, x, z, y0, y1, s=0.36, turn=False, mat="l38_fireproof", jacket=1.25, solid=True):
    """H section with sprayed fire protection; a folded steel jacket protects the lower part."""
    f, w = 0.055, 0.05; r = s / 2; F = lambda a0, a1, b0, b1, u, v, m, **kw: k.box(g, m, (x + (b0 if turn else a0), u, z + (a0 if turn else b0)), (x + (b1 if turn else a1), v, z + (a1 if turn else b1)), **kw)
    for sd in (-1, 1): F(-r, r, *sorted((sd * r, sd * (r - f))), y0, y1, mat, b=0.012, skip="-y+y", texel=0.06)
    F(-w / 2, w / 2, -r + f, r - f, y0, y1, mat, b=0.0, skip="-y+y" + ("-z+z" if not turn else "-x+x"), texel=0.06)
    if jacket:
        for sd in (-1, 1): F(*sorted((sd * (r - 0.008), sd * (r + 0.004))), -r - 0.004, r + 0.004, y0, y0 + jacket, "steel_brushed", b=0.002, skip="-y", texel=0.08, grain="y")
        for sd in (-1, 1): F(-r, r, *sorted((sd * r, sd * (r + 0.004))), y0, y0 + jacket, "steel_brushed", b=0.0, skip="-y", texel=0.08, grain="y")
    F(-r - 0.03, r + 0.03, -r - 0.03, r + 0.03, y0, y0 + 0.012, "steel_black", b=0.002, skip="-y", texel=0.1)
    if solid: k.solid((x - r, y0, z - r), (x + r, y1, z + r), "concrete")
    caster(k, (x - r, y0, z - r), (x + r, y1, z + r))


def beam(k, g, axis, at, a0, a1, y1, h=0.42, w=0.22, mat="l38_fireproof"):
    """I beam under a slab."""
    f = 0.045; _box(k, g, axis, at, a0, a1, y1 - f, y1, -w / 2, w / 2, mat, b=0.008, skip="+y", texel=0.09); _box(k, g, axis, at, a0, a1, y1 - h, y1 - h + f, -w / 2, w / 2, mat, b=0.012, texel=0.09)
    _box(k, g, axis, at, a0, a1, y1 - h + f, y1 - f, -0.03, 0.03, mat, b=0.0, skip="-y+y", texel=0.09)


# ---------------------------------------------------------------- luminaires (geometry here, light baked)
def panels(k, room, pts, y, on=True, switch="", energy=1.0, size=(0.6, 0.6), rng=6.0, temp=COOL, each=1, mat="light_panel_cool"):
    """Recessed LED panels. Lit ones glow and get a baked area light; `each` = one light for so many panels."""
    a, b = size[0] / 2, size[1] / 2; g = f"led_{switch}~" if switch else room + "~"
    for i, (x, z) in enumerate(pts):
        k.box(room + "~", "metal_painted_white", (x - a, y - 0.006, z - b), (x + a, y + 0.0, z + b), b=0.002, skip="+y")
        k.box(g, mat if on else "light_panel_off", (x - a + 0.012, y - 0.0085, z - b + 0.012), (x + a - 0.012, y - 0.006, z + b - 0.012), b=0, skip="+y")
        if on and i % each == 0 and energy > 0: light(k, "area", (x, y - 0.02, z), energy * each, temp, rng=rng, size=[size[0], size[1]], up=(0, 0, 1), mode="bake")


def slot(k, room, p0, p1, y, energy=1.0, on=True, w=0.07, temp=COOL, rng=5.5, switch=""):
    """Continuous recessed light line in a ceiling."""
    (x0, z0), (x1, z1) = p0, p1; ax = abs(x1 - x0) > abs(z1 - z0); lo = (min(x0, x1) - (0 if ax else w / 2), z0 - w / 2 if ax else min(z0, z1)); hi = (max(x0, x1) + (0 if ax else w / 2), z0 + w / 2 if ax else max(z0, z1))
    k.box(room + "~", "steel_black", (lo[0] - 0.008, y - 0.003, lo[1] - 0.008), (hi[0] + 0.008, y, hi[1] + 0.008), b=0, skip="+y"); k.box(f"led_{switch}~" if switch else room + "~", "light_panel_cool" if on else "light_panel_off", (lo[0], y - 0.006, lo[1]), (hi[0], y - 0.003, hi[1]), b=0, skip="+y")
    if on and energy > 0:
        L = (hi[0] - lo[0]) if ax else (hi[1] - lo[1]); n = max(1, round(L / 3.0))
        for i in range(n):
            t = (i + 0.5) / n; c = (lo[0] + (hi[0] - lo[0]) * t, (lo[1] + hi[1]) / 2) if ax else ((lo[0] + hi[0]) / 2, lo[1] + (hi[1] - lo[1]) * t); light(k, "area", (c[0], y - 0.02, c[1]), energy * L / n / 3.0, temp, rng=rng, size=[L / n, 0.1], up=(0, 0, 1) if ax else (1, 0, 0), mode="bake")


def linear(k, room, x, z, y, L=1.5, axis="x", on=True, drop=0.55, energy=1.0, rng=6.5, temp=COOL):
    """Black suspended line of light."""
    a, b = (L / 2, 0.03) if axis == "x" else (0.03, L / 2); t = y - drop; k.box(room + "~", "steel_black", (x - a, t, z - b), (x + a, t + 0.07, z + b), b=0.003); k.box(room + "~", "light_panel_cool" if on else "light_panel_off", (x - a + 0.01, t - 0.002, z - b + 0.008), (x + a - 0.01, t, z + b - 0.008), b=0, skip="+y")
    for s in (-0.8, 0.8): px, pz = (x + a * s, z) if axis == "x" else (x, z + b * s); k.tube(room + "~", "steel_black", [(px, t + 0.07, pz), (px, y, pz)], 0.0018, 4)
    if on: light(k, "area", (x, t - 0.03, z), energy, temp, rng=rng, size=[L, 0.12], up=(0, 0, 1) if axis == "x" else (1, 0, 0), mode="bake")


# ---------------------------------------------------------------- loose things
def put(k, ids, x, y, z, yaw=0.0, **kw): k.ent("props", id=ids, pos=[x, y, z], yaw=yaw, **kw)
def small(k, id, x, y, z, yaw=0.0, **kw): k.ent("clutter", id=id, pos=[x, y - (.0125 if id == "headphones" else 0), z], yaw=yaw, **kw)      # looks only: no body, no scene instance; the ear pads of the headphones begin above their origin
def loose(k, kind, x, y, z, yaw=0.0, **kw): k.ent("loose", kind=kind, pos=[x, y, z], yaw=yaw, **kw)  # rigid PhysicsProp


def loosen(k, few, near=(), n=40, shelves=()):
    """Takes n small things out of the dressing and hands them on as rigid bodies ("movables"). few = {id: at most so many}. Each one is the thing that
    lies farthest from those already chosen, so they end up all over the floor. What carries something else, stands in a shelf, in the swing of a door
    or on a spot of the list `near` stays where it is; shelves = boxes (x0, z0, x1, z1, y) of boards without a body."""
    E = [e for g in ("props", "clutter") for e in k.ents.get(g, []) if e["id"] in few and not e.get("free") and not e.get("roll")]; all_ = k.ents["props"] + k.ents["clutter"]; flat = lambda a, b: math.hypot(a[0] - b[0], a[2] - b[2])
    def ok(e):
        p = e["pos"]; low = p[1] % 4.25 < .1
        if any(o is not e and flat(o["pos"], p) < .22 and .05 < o["pos"][1] - p[1] < .5 for o in all_) or any(flat(b["pos"], p) < .4 and abs(b["pos"][1] - p[1]) < .4 for b in near): return False
        if any(b["z"] - .36 < (p[2] if b["room"] != "exec_office" else p[0]) < b["z"] + .02 and abs(b["y"] - p[1]) < .02 for b in k.ents.get("bays", [])): return False
        if any(x0 < p[0] < x1 and z0 < p[2] < z1 and abs(p[1] - y) < .03 for x0, z0, x1, z1, y in shelves): return False
        return not low or not any(abs(d["pos"][1] - p[1]) < 1 and flat(d["pos"], p) < d["w"] + .35 for d in k.ents["doors"])
    E = [e for e in E if ok(e)]; got = [e["pos"] for e in k.ents.get("loose", [])]; left = dict(few); out = []; far = lambda e: min((math.hypot(flat(e["pos"], q), 3 * (e["pos"][1] - q[1])) for q in got), default=99)
    while E and len(out) < n:
        e = max(E, key=far); E.remove(e); got.append(e["pos"]); out.append(e); left[e["id"]] -= 1; E = [q for q in E if left[q["id"]] > 0]
    for g in ("props", "clutter"): k.ents[g] = [e for e in k.ents[g] if not any(e is o for o in out)]
    k.ents["movables"] = [{q: e[q] for q in ("id", "pos", "yaw")} for e in out]
