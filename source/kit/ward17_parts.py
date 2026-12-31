"""Hospital building parts for WARD 17, made with archkit: lamps, glazed screens, windows, skirting, handrails, curtains, decals.
Only ward17*.py uses this module; the entity tables it adds (panes, curtains, decals, signs, flickers, tubes) are read by ward17_extra.gd."""
import math
from archparts import _body, glazing, light, door, passage
from archkit import rects_minus

FS, FN, FE, FW = 180, 0, -90, 90      # yaw of an object whose front looks south, north, east, west
WB = 4350.0                            # white balance of this map: tubes stay slightly cold, batteries and tungsten warm, dawn blue


def kel(t, green=0.0):
    """sRGB colour of a lamp photographed at white balance WB. green adds the cast of old halophosphate tubes."""
    c = [p / q for p, q in zip(_body(t), _body(WB))]; c[1] *= 1 + green; m = max(c); return [round((v / m) ** (1 / 2.2), 4) for v in c]


TUBE, TUBE_OLD, WARM, DAWN = kel(4700, 0.05), kel(4200, 0.09), kel(2900), [0.60, 0.76, 1.0]


# ---------------------------------------------------------------- rooms
def ceil_hole(k, room, x0, z0, x1, z1): k.rooms[room]["ch"].append((x0, z0, x1, z1))


def put(k, ids, x, y, z, yaw=0.0, **kw): return k.ent("props", id=ids, pos=[x, y, z], yaw=yaw, **kw)


def snap(v, n, g=0.6):
    """Centre of a fixture n cells long on the 0.6 m ceiling grid, nearest to v."""
    return round((v - n * g / 2) / g) * g + n * g / 2


# ---------------------------------------------------------------- lamps
def troffer(k, room, x, z, state="lit", along="x", e=2.4, hero=0.0, switch="", color=None, rng=7.5, fade=0.8, name="", grid=True, spread=72.0):
    """Recessed 1.2 x 0.6 fluorescent troffer cut into the ceiling grid. hero = share of the light that stays live and throws shadows."""
    r = k.rooms[room]; y = r["y1"]; nx, nz = (2, 1) if along == "x" else (1, 2)
    if grid: x, z = snap(x, nx), snap(z, nz)
    w, d = nx * 0.3, nz * 0.3; ceil_hole(k, room, x - w, z - d, x + w, z + d); yaw = 0 if along == "x" else 90
    pid = {"lit": "troffer_120_lit", "dead": "troffer_120_dead", "hang": "troffer_120_hanging", "flicker": "troffer_120_lit"}[state]
    p = put(k, pid, x, y, z, yaw, switch=switch)
    if state in ("dead", "hang"): return p
    c = color or TUBE; tube(k, (x, y - 0.03, z), e, hero, (1.14, 0.56), along, c, rng, switch, fade, name, spread, flicker=state == "flicker"); return p


def batten(k, x, y, z, state="lit", along="x", e=2.2, hero=0.0, switch="", color=None, rng=7.5, fade=0.8, name="", spread=74.0):
    """Surface-mounted twin batten under a solid ceiling (y = ceiling plane)."""
    yaw = 0 if along == "x" else 90; p = put(k, {"lit": "batten_125_lit", "dead": "batten_125_dead", "fallen": "batten_125_fallen", "flicker": "batten_125_lit"}[state], x, y, z, yaw, switch=switch)
    if state in ("lit", "flicker"): tube(k, (x, y - 0.13, z), e, hero, (1.2, 0.16), along, color or TUBE, rng, switch, fade, name, spread, flicker=state == "flicker")
    return p


def tube(k, pos, e, hero, size, along, color, rng, switch, fade, name, spread, flicker=False):
    """Area light for the bake plus a live spot. A flickering tube is only live: its bounce would otherwise stay on the walls."""
    x, y, z = pos; up = (0, 0, 1) if along == "x" else (1, 0, 0)
    if flicker:
        light(k, "spot", (x, y - 0.08, z), e * 1.6, rng=rng, angle=spread, mode="live", color=color, soft=0.25, spec=0.1, name=name or "flicker", fade=fade, switch=switch)
        k.ent("flickers", pos=[x, y - 0.08, z]); return
    if switch or hero >= 1.0: hero = 1.0
    if hero < 1.0: light(k, "area", (x, y - 0.02, z), e * (1 - hero), rng=rng, size=list(size), up=up, mode="bake", color=color)
    if hero > 0: light(k, "spot", (x, y - 0.08, z), e * hero * 1.5, rng=rng, angle=spread, mode="hero", color=color, soft=0.3, spec=0.12, name=name or "tube", fade=fade, switch=switch, indirect=1.7 if switch else 1.0)
    # the part of a tube's light that goes sideways and washes the upper walls
    light(k, "omni", (x, y - 0.32, z), e * 0.09, rng=min(rng, 5.0), mode="bake", color=color, soft=0.2)


def emergency(k, x, y, z, yaw, e=1.7, hero=True, name="battery", rng=8.0):
    """Twin-head battery light on a wall, both beams warm. The prop is the common one; this map's batteries run low and yellow."""
    put(k, "emergency_light", x, y, z, yaw); a = math.radians(yaw); fx, fz = -math.sin(a), -math.cos(a); sx, sz = math.cos(a), -math.sin(a)
    for s in (-1, 1): light(k, "spot", (x + fx * 0.17 + sx * s * 0.09, y + 0.16, z + fz * 0.17 + sz * s * 0.09), e * (1.0 if s > 0 else 0.7), dir=(fx + sx * s * 0.75, -0.62, fz + sz * s * 0.75), rng=rng, angle=60, mode="hero" if hero and s > 0 else "bake", color=WARM, soft=0.04, spec=0.1, name=name, fade=0.6)


def exit_sign(k, x, y, z, yaw=0, kind="ceiling", e=0.10, rng=3.2):
    put(k, f"sign_exit_{kind}_lit" if kind else "sign_exit_lit", x, y, z, yaw, free=True); a = math.radians(yaw); o = 0.0 if "ceiling" in kind else 0.14
    light(k, "omni", (x - math.sin(a) * o, y - (0.34 if "ceiling" in kind else 0.12), z - math.cos(a) * o), e, rng=rng, mode="bake", color=[0.35, 0.95, 0.62], soft=0.12)


def glow(k, x, y, z, e, color=None, rng=4.0, mode="bake", name="", **kw): light(k, "omni", (x, y, z), e, rng=rng, mode=mode, color=color or TUBE, soft=0.12, spec=0.0, name=name, **kw)


# ---------------------------------------------------------------- glass
def panes(k, kind, *a, **kw):
    """glazing() whose panes are special glass: clear, dirty, wired or frosted (frosted blocks aimed sight as well)."""
    L = k.ents.setdefault("glass", []); n = len(L); glazing(k, *a, **kw)
    for g in L[n:]: g["kind"] = kind; k.ent("panes", **g)
    del L[n:]


def window(k, room, axis, at, c, w, y0, y1, n, out, sign, kind="dirty", transoms=(), dawn=0.0, frame="metal_painted_white", reveal=None, sill=True, reach=0.42, rng=6.0, depth=0.07):
    """Outer window: opening, painted steel frame, projecting stone sill inside, sky light for the bake. sign = +1 when outside lies on the + side."""
    k.opening(axis, at, c, w, y0, y1, reach=reach, reveal=reveal, kind="window", rooms=[room, out]); g = at + sign * 0.06
    panes(k, kind, room, axis, g, c - w / 2, c + w / 2, y0, y1, n=n, transoms=transoms, frame=0.045, depth=depth, mat=frame, rooms=(room, out), rain=0, breakable=True)
    if sill and y0 - k.rooms[room]["y0"] > 0.3:
        i0, i1 = sorted((at - sign * 0.14, at - sign * 0.24)); lo, hi = ((c - w / 2 - 0.05, y0 - 0.035, i0), (c + w / 2 + 0.05, y0 + 0.002, i1)) if axis == "x" else ((i0, y0 - 0.035, c - w / 2 - 0.05), (i1, y0 + 0.002, c + w / 2 + 0.05)); k.box(room, "w17_terrazzo", lo, hi, b=0.004)
    if dawn > 0:
        d = (0, -0.25, -sign) if axis == "x" else (-sign, -0.25, 0); m = max(1, round(w / 3.2))
        for i in range(m):
            q = c - w / 2 + w * (i + 0.5) / m; p = (q, (y0 + y1) / 2, at - sign * 0.16) if axis == "x" else (at - sign * 0.16, (y0 + y1) / 2, q)
            light(k, "area", p, 0.26 * dawn * w / m * (y1 - y0) / 3.0, dir=d, rng=rng, size=[w / m * 0.94, (y1 - y0) * 0.94], up=(0, 1, 0), mode="bake", color=DAWN)


def screen(k, kind, room, axis, at, c, w, y0, y1, n, rooms, transoms=(), frame="paint_door_green", reveal=None, breakable=True, depth=0.09, split=None):
    """Glazed opening between two rooms."""
    k.opening(axis, at, c, w, y0, y1, reveal=reveal, kind="window", rooms=list(rooms)); panes(k, kind, room, axis, at, c - w / 2, c + w / 2, y0, y1, n=n, transoms=transoms, frame=0.045, depth=depth, mat=frame, rooms=rooms, breakable=breakable, split=split)


# ---------------------------------------------------------------- doors
def dr(k, axis, at, c, rooms, y=0.0, w=0.95, style="hospital", depth=0.2, **kw):
    """rooms = (the room the door belongs to and opens into, the other side)."""
    h = kw.pop("h", 2.1); q = k.rooms.get(rooms[0])
    if q and "flip" not in kw: kw["flip"] = ((q["z0"] + q["z1"]) if axis == "x" else (q["x0"] + q["x1"])) / 2 > at
    door(k, axis, at, c, y=y, w=w, h=h, depth=depth, style=style, rooms=rooms, **kw)


def dd(k, axis, at, c, rooms, y=0.0, w=1.6, depth=0.2, **kw): dr(k, axis, at, c, rooms, y, w, "hospital_double", depth, **kw)


# ---------------------------------------------------------------- trims, made after k.build() because they follow the finished openings
def _segments(k, f, y0, y1, pad=0.0):
    H = [(h[0] - pad, h[1] + pad, h[2], h[3]) for h in f["holes"]] + [(g[0] - pad, g[1] + pad, g[2], g[3]) for g in f["gaps"]]
    return [(r[0], r[1]) for r in rects_minus(f["a0"], f["a1"], f["y0"] + y0, f["y0"] + y1, H) if r[2] <= f["y0"] + y0 + 1e-4 and r[3] >= f["y0"] + y1 - 1e-4]


def _strip(k, g, mat, f, a0, a1, y0, y1, d0, d1, b, skip="", **kw):
    s, at = f["s"], f["at"]; e = sorted((at + s * d0, at + s * d1)); lo, hi = ((a0, y0, e[0]), (a1, y1, e[1])) if f["axis"] == "x" else ((e[0], y0, a0), (e[1], y1, a1)); k.box(g, mat, lo, hi, b=b, skip=skip, texel=0.08, **kw)


def back(f): return ("-" if f["s"] > 0 else "+") + ("z" if f["axis"] == "x" else "x")


def trims(k, skirted, railed, bumpered=()):
    """Coved vinyl skirting, corridor handrails and trolley bumpers along the free lengths of wall."""
    for f in list(k.faces):
        g = f["g"]
        if g in skirted and f["y0"] - k.rooms[g]["y0"] < 0.05:
            for a, b in _segments(k, f, 0.0, 0.1): _strip(k, g, "w17_skirting", f, a, b, f["y0"], f["y0"] + 0.1, 0.0, 0.009, 0.004, skip="-y" + back(f))
        if g in railed:
            for a, b in _segments(k, f, 0.8, 1.0, pad=0.13):
                a += 0.02; b -= 0.02
                if b - a < 0.55: continue
                y = f["y0"] + 0.84; _strip(k, g + "~", "w17_rail", f, a, b, y, y + 0.115, 0.034, 0.058, 0.010); _strip(k, g + "~", "w17_rail", f, a, b, y + 0.085, y + 0.125, 0.034, 0.082, 0.016)
                n = max(2, round((b - a) / 1.1) + 1)
                for i in range(n): q = a + 0.12 + (b - a - 0.24) * i / (n - 1); _strip(k, g + "~", "steel_scratched", f, q - 0.022, q + 0.022, y + 0.025, y + 0.09, 0.0, 0.036, 0.003, skip=back(f))
        if g in bumpered:
            for a, b in _segments(k, f, 0.25, 0.5, pad=0.06):
                if b - a > 0.4: _strip(k, g + "~", "w17_bumper", f, a + 0.02, b - 0.02, f["y0"] + 0.28, f["y0"] + 0.46, 0.0, 0.022, 0.007, skip=back(f))


def corner_guards(k, h=1.25):
    """Steel angles on the jambs of open passages, where trolleys turn."""
    for o in k.openings:
        if o["meta"].get("kind") != "passage" or o["y1"] - o["y0"] < 1.9: continue
        for s, f in o["pair"].items():
            for a, d in ((o["a0"], -1), (o["a1"], 1)):
                lim = f["a0"] if d < 0 else f["a1"]
                if abs(lim - a) < 0.07: continue
                _strip(k, f["g"] + "~", "steel_scratched", f, *sorted((a - d * 0.0015, a + d * 0.05)), o["y0"] + 0.1, o["y0"] + h, 0.0, 0.0022, 0.0, skip=back(f))
                e = f["at"], f["at"] - f["s"] * 0.05; e = sorted(e); x = sorted((a, a - d * 0.0022)); lo, hi = ((x[0], o["y0"] + 0.1, e[0]), (x[1], o["y0"] + h, e[1])) if f["axis"] == "x" else ((e[0], o["y0"] + 0.1, x[0]), (e[1], o["y0"] + h, x[1])); k.box(f["g"] + "~", "steel_scratched", lo, hi, b=0.0)


def pipe(k, mat, pts, r, seg=12, piece=5.0):
    """Long pipe with a lightmap of its own: a mesh lit by probes takes one value for its whole length, so a run through
    several rooms would glow in the dark ones. Cut on straight lengths to keep the charts short, bends stay whole."""
    g = "pipes_b" if pts[0][1] < 0 else "pipes_g"; k.group_texel[g] = 0.05
    def emit(L): k.tube(g, mat, L, r, seg)
    cur = [pts[0]]
    for a, b in zip(pts, pts[1:]):
        n = max(1, round(math.dist(a, b) / piece))
        for i in range(1, n): q = tuple(a[j] + (b[j] - a[j]) * i / n for j in range(3)); emit([*cur, q]); cur = [q]
        cur.append(b)
    emit(cur)


# ---------------------------------------------------------------- soft and flat things
def curtain(k, x, y, z, yaw, w=2.0, gathered=0.0, side=-1, h=1.95, track=2.2, ceil=2.75, tint=None):
    """Reactive ward curtain (Curtain class). Its hangers to the ceiling are part of the room."""
    k.ent("curtains", pos=[x, y, z], yaw=yaw, w=w, h=h, track=track, gathered=gathered, side=side, tint=tint or [0.43, 0.50, 0.46]); a = math.radians(yaw)
    for s in (-1, 0, 1) if w > 2.6 else (-1, 1): dx = s * (w / 2 - 0.04); px, pz = x + math.cos(a) * dx, z - math.sin(a) * dx; k.tube("hangers~", "steel_brushed", [(px, y + track + 0.03, pz), (px, y + ceil, pz)], 0.004, 5); k.cyl("hangers~", "steel_brushed", (px, y + ceil - 0.006, pz), 0.022, 0.006, seg=10, b=0.001)


def decal(k, tex, x, y, z, w, h, axis="floor", yaw=0.0, tint=None, alpha=1.0):
    """axis: floor, ceil, or the yaw of a wall it lies on (FS, FN, FE, FW = direction the wall faces). w x h metres."""
    k.ent("stains", tex=tex, pos=[x, y, z], w=w, h=h, on=axis if isinstance(axis, str) else "wall", yaw=float(yaw if isinstance(axis, str) else axis), tint=tint or [1, 1, 1], a=alpha)


def sign(k, tex, x, y, z, yaw, w, h, glow_=0.0, depth=0.008, double=False): k.ent("signs", tex=tex, pos=[x, y, z], yaw=yaw, w=w, h=h, glow=glow_, d=depth, double=double)


def patch(k, room, x0, z0, x1, z1, mat="w17_patch", y=None):
    """Later repair sheet welded into the vinyl."""
    y = k.rooms[room]["y0"] if y is None else y; k.box(room, mat, (x0, y, z0), (x1, y + 0.0022, z1), b=0.0009, skip="-y", texel=0.08)


def lay(items, r, x0, z0, x1, z1):
    """Random places in a rectangle for flat scatter."""
    return [(i, r.uniform(x0, x1), r.uniform(z0, z1), r.uniform(0, 360)) for i in items]
