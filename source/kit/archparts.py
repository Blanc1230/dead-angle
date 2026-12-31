"""Building parts made with archkit: doors, glazing, stairs, railings, lights, joinery, slats."""
import math
import numpy as np


WB = 3450.0        # the camera's white balance: practical lamps stay warm without turning orange
GAIN = {"bake": 2.4, "hero": 1.7, "live": 1.7}


def _body(t):
    """Linear RGB of a black body."""
    t = t / 100.0; r = 255 if t <= 66 else 329.698727446 * (t - 60) ** -0.1332047592
    g = 99.4708025861 * math.log(t) - 161.1195681661 if t <= 66 else 288.1221695283 * (t - 60) ** -0.0755148492
    b = 255 if t >= 66 else (0 if t <= 19 else 138.5177312231 * math.log(t - 10) - 305.0447927307)
    return [(min(255, max(0, v)) / 255.0) ** 2.2 for v in (r, g, b)]


def kelvin(t):
    """sRGB colour of a lamp as photographed at white balance WB, brightest channel 1."""
    c = [p / q for p, q in zip(_body(t), _body(WB))]; m = max(c); return [round((v / m) ** (1 / 2.2), 4) for v in c]


# ---------------------------------------------------------------- openings
def door(k, axis, at, c, y=0.0, w=0.95, h=2.1, depth=0.3, style="walnut", hinge_left=True, flip=False, locked=False, open_=0.0, rooms=("", ""), pad=(0.0, 0.0), **kw):
    """Structural opening and door entity; the Door scene brings its own lining and casing. w and h are clear sizes.
    -Z of the door is the side it opens towards, flip turns it round. pad = wall linings (below, above the plane)."""
    W, H = w + 0.05, h + 0.025; k.opening(axis, at, c, W, y, y + H, b=0.0, kind="door", rooms=list(rooms), leaf=w); m = at + (pad[1] - pad[0]) / 2
    k.ent("doors", pos=[c, y, m] if axis == "x" else [m, y, c], yaw=(0 if axis == "x" else 90) + (180 if flip else 0), w=W, h=H, style=style, hinge_left=hinge_left, locked=locked, open=open_, rooms=list(rooms), depth=depth + pad[0] + pad[1], **kw)


def passage(k, axis, at, c, w, y0, y1, rooms=("", ""), reveal=None, **kw): return k.opening(axis, at, c, w, y0, y1, reveal=reveal, kind="passage", rooms=list(rooms), **kw)


def glazing(k, group, axis, at, a0, a1, y0, y1, n=1, transoms=(), frame=0.05, depth=0.11, mat="steel_black", rain=0, breakable=True, rooms=("", ""), sill=True, thick=0.02, split=None):
    """Slim steel frame with n bays; every pane is an entity so the game can break it. rain = sign of the wet side (0 = dry)."""
    def bx(p, q, u, v, d=depth, skip=""):
        lo, hi = ((p, u, at - d / 2), (q, v, at + d / 2)) if axis == "x" else ((at - d / 2, u, p), (at + d / 2, v, q)); k.box(group, mat, lo, hi, b=0.002, skip=skip, texel=0.08)
    xs = split or [a0 + (a1 - a0) * i / n for i in range(n + 1)]; ys = [y0, *transoms, y1]; f = frame
    bx(a0, a0 + f, y0, y1); bx(a1 - f, a1, y0, y1); bx(a0 + f, a1 - f, y1 - f, y1)
    if sill: bx(a0 + f, a1 - f, y0, y0 + f * 0.6)
    for x in xs[1:-1]: bx(x - f / 2, x + f / 2, y0 + (f * 0.6 if sill else 0), y1 - f)
    for t in transoms: bx(a0 + f, a1 - f, t - f / 2, t + f / 2, depth * 0.9)
    for p, q in zip(xs, xs[1:]):
        for u, v in zip(ys, ys[1:]):
            p2, q2 = p + (f if p == a0 else f / 2), q - (f if q == a1 else f / 2); u2, v2 = u + (f * 0.6 * bool(sill) if u == y0 else f / 2), v - (f if v == y1 else f / 2); c = ((p2 + q2) / 2, (u2 + v2) / 2)
            k.ent("glass", pos=[c[0], c[1], at] if axis == "x" else [at, c[1], c[0]], yaw=0 if axis == "x" else 90, w=q2 - p2, h=v2 - u2, rain=rain, breakable=breakable, rooms=list(rooms), thick=thick)


# ---------------------------------------------------------------- stairs and railings
def stair(k, group, axis, start, dirn, c0, c1, y0, n, rise=0.17, going=0.28, th=0.2, mat="concrete_smooth", tread=None, soffit=True, skip_caps=(), room=None):
    """Sawtooth flight with a real soffit, optional tread pads and a ramp collider through the nosings."""
    pts = [(start, y0)]
    for i in range(n): pts += [(start + dirn * going * i, y0 + rise * (i + 1)), (start + dirn * going * (i + 1), y0 + rise * (i + 1))]
    pts.pop(); end = start + dirn * going * (n - 1); top = y0 + rise * n; sl = rise / going; drop = th * math.sqrt(1 + sl * sl)
    pts += [(end, top - rise - drop + rise * 0.0)]; x = start + dirn * (drop / sl if drop / sl < going * 3 else going); pts += [(x, y0)]
    pts = [p for i, p in enumerate(pts) if i == 0 or p != pts[i - 1]]; pl = "xy" if axis == "x" else "zy"
    k.prism(group, mat, pts, pl, c0, c1, b=0.006, skip_caps=skip_caps)
    if tread:
        for i in range(n - 1):
            a, b_ = start + dirn * (going * i - 0.0), start + dirn * going * (i + 1); y = y0 + rise * (i + 1); e = 0.03
            lo, hi = ((a, y, c0 + e), (b_, y + 0.002, c1 - e)) if axis == "x" else ((c0 + e, y, a), (c1 - e, y + 0.002, b_)); k.box(group, tread, lo, hi, b=0.001, skip="-y", grain="z" if axis == "x" else "x")
    s0 = start - dirn * going; P = []
    for c in (c0, c1):
        for a, y in ((s0, y0), (end, top), (end, top - 0.25), (s0 + dirn * going * 1.4, y0 - 0.02)): P.append((a, y, c) if axis == "x" else (c, y, a))
    from archkit import surface_of
    k.hull(P, surface_of(tread or mat), "stair"); k.ent("stairs", axis=axis, start=start, end=end, c0=c0, c1=c1, y0=y0, y1=top, dir=dirn, n=n); return end, top


def bars(k, group, p0, p1, h=0.95, step=0.14, r=0.006, rail=0.02, mat="steel_black", rail_mat=None, solid=True):
    """Vertical bar balustrade between two floor points (may slope with a stair)."""
    p0, p1 = np.array(p0, float), np.array(p1, float); L = np.linalg.norm((p1 - p0)[[0, 2]]); n = max(1, round(L / step)); up = np.array([0, 1.0, 0])
    k.tube(group, rail_mat or mat, [p0 + up * h, p1 + up * h], rail, 12); k.tube(group, mat, [p0 + up * 0.07, p1 + up * 0.07], 0.009, 8)
    for i in range(n + 1): q = p0 + (p1 - p0) * i / n; k.tube(group, mat, [q + up * (0.0 if i in (0, n) else 0.07), q + up * h], r * (1.5 if i in (0, n) else 1), 6)
    if solid:
        d = (p1 - p0) / max(L, 1e-6); s = np.array([d[2], 0, -d[0]]) * 0.03; k.hull([p + s * a + up * y for p in (p0, p1) for a in (1, -1) for y in (0, h + 0.02)], "metal", "rail")


# ---------------------------------------------------------------- light
def light(k, kind, pos, energy, temp=2700, dir=(0, -1, 0), rng=6.0, angle=45.0, size=None, mode="bake", switch="", shadow=True, color=None, soft=0.05, fx="", up=None, spec=0.25, name="", fade=0.8, vol=0.0, indirect=1.0, split=0.0):
    """mode: bake = lightmap only, hero = live direct light with shadows plus baked bounce, live = no bake.
    split bakes that share of a hero light with soft shadows; the live rest still throws the shadows of people."""
    if switch: indirect *= 0.45                                       # the baked bounce stays when the switch is off, so keep it low
    if mode == "hero" and split > 0:
        light(k, kind, pos, energy * split * GAIN["hero"] / GAIN["bake"], temp, dir, rng, angle, size, "bake", "", True, color, max(soft, 0.12), "", up, spec, name, fade, 0.0, indirect); energy *= 1 - split
    k.ent("lights", type=kind, pos=k.world(pos), dir=k.world_dir(dir), energy=round(energy * GAIN[mode], 4), color=color or kelvin(temp), range=rng, angle=angle, size=size, mode=mode, switch=switch, shadow=shadow, soft=soft, fx=fx, up=k.world_dir(up) if up else None, spec=spec, name=name, fade=fade, vol=vol, indirect=indirect)


def strip(k, group, p0, p1, face, energy, temp=2700, width=0.02, mat="arch_led_warm", rng=5.0, area=None, switch="", visible=True, push=0.03):
    """LED line: a thin emissive bar plus a baked area light in front of it, shining along `face`."""
    if switch: group = f"led_{switch}~"
    p0, p1, f = np.array(p0, float), np.array(p1, float), np.array(face, float); d = p1 - p0; L = float(np.linalg.norm(d)); d /= L; c = (p0 + p1) / 2; f = f / np.linalg.norm(f)
    if visible:
        o = np.cross(d, f); w = np.abs(o) * width / 2 + np.abs(f) * 0.002; k.box(group, mat, np.minimum(p0, p1) - w, np.maximum(p0, p1) + w, b=0, texel=0.05)
    light(k, "area", list(c + f * push), energy, temp, dir=list(f), rng=rng, size=[L, area or 0.06], up=list(np.cross(f, d)), mode="bake", switch=switch, shadow=True)


def downlight(k, group, pos, energy, temp=2700, angle=38.0, r=0.04, mode="bake", rng=7.0, mat="arch_led_warm", dir=(0, -1, 0), **kw):
    """Recessed spot: black baffle, lamp set back 35 mm. pos is on the ceiling plane."""
    x, y, z = pos; g2 = f"led_{kw['switch']}~" if kw.get("switch") else group; k.lathe(group, "steel_black", (x, y, z), [(r + 0.012, 0.0), (r + 0.010, -0.004), (r, -0.004), (r * 0.8, -0.0005)], 20, texel=0.1); k.lathe(g2, mat, (x, y, z), [(r * 0.8, -0.0012), (0, -0.0012)], 16, texel=0.05)
    light(k, "spot", (x, y - 0.02, z), energy, temp, dir=dir, rng=rng, angle=angle, mode=mode, **kw)


# ---------------------------------------------------------------- joinery
def fronts(k, group, axis, at, sign, xs, ys, mat="walnut_plain", th=0.02, gap=0.003, grain="y", solid=False, pull=None, rng=None, skip=()):
    """Grid of separate door or drawer fronts, each with its own bevel and texture offset."""
    for i, (a, b) in enumerate(zip(xs, xs[1:])):
        for j, (u, v) in enumerate(zip(ys, ys[1:])):
            if (i, j) in skip: continue
            p = (pull or {}).get((i, j), 0.0); d0, d1 = sorted((at, at + sign * th)); d0 += sign * p; d1 += sign * p; g = gap / 2; o = ((i * 0.37 + j * 0.61) % 1.0, (i * 0.53) % 1.0)
            lo, hi = ((a + g, u + g, d0), (b - g, v - g, d1)) if axis == "x" else ((d0, u + g, a + g), (d1, v - g, b - g)); k.box(group, mat, lo, hi, b=0.0015, grain=grain, off=o, solid=solid)


def panels(k, group, axis, at, sign, a0, a1, y0, y1, w=0.6, mat="walnut_plain", th=0.02, gap=0.004, cuts=(), back="steel_black"):
    """Full-height veneer panels on a wall, split around door openings (cuts: (a0, a1, y1))."""
    from archkit import rects_minus
    d0, d1 = sorted((at, at + sign * 0.002)); H = [(c[0], c[1], y0, c[2]) for c in cuts]
    for r in rects_minus(a0, a1, y0, y1, H):
        lo, hi = ((r[0], r[2], d0), (r[1], r[3], d1)) if axis == "x" else ((d0, r[2], r[0]), (d1, r[3], r[1])); k.box(group, back, lo, hi, b=0, texel=0.1)
        n = max(1, round((r[1] - r[0]) / w)); fronts(k, group, axis, at + sign * 0.002, sign, [r[0] + (r[1] - r[0]) * i / n for i in range(n + 1)], [r[2] + (0.02 if r[2] == y0 else 0), r[3] - (0.012 if r[3] == y1 else 0)], mat, th, gap)


def slats(k, group, axis, a0, a1, c0, c1, y, pitch=0.09, w=0.032, h=0.07, mat="walnut_plain"):
    """Ceiling slats hanging below y, running along `axis`."""
    n = int((c1 - c0) / pitch); s = c0 + ((c1 - c0) - (n - 1) * pitch) / 2
    for i in range(n):
        q = s + i * pitch; lo, hi = ((a0, y - h, q - w / 2), (a1, y, q + w / 2)) if axis == "x" else ((q - w / 2, y - h, a0), (q + w / 2, y, a1)); k.box(group, mat, lo, hi, b=0.002, skip="+y", grain=axis, off=((i * 0.37) % 1, (i * 0.71) % 1), texel=0.09)


def shelves(k, group, axis, at, sign, a0, a1, y0, y1, depth=0.34, cols=4, rows=5, mat="walnut_plain", th=0.03, back=None):
    """Open built-in shelving; returns the bays as (a0, a1, y, height) for dressing."""
    def bx(p, q, u, v, d=depth, m=mat, gr=None, off=(0, 0)): e = sorted((at, at + sign * d)); lo, hi = ((p, u, e[0]), (q, v, e[1])) if axis == "x" else ((e[0], u, p), (e[1], v, q)); k.box(group, m, lo, hi, b=0.0015, grain=gr, off=off)
    if back: e = sorted((at, at + sign * 0.012)); lo, hi = ((a0, y0, e[0]), (a1, y1, e[1])) if axis == "x" else ((e[0], y0, a0), (e[1], y1, a1)); k.box(group, back, lo, hi, b=0)
    xs = [a0 + (a1 - a0) * i / cols for i in range(cols + 1)]; ys = [y0 + (y1 - y0) * j / rows for j in range(rows + 1)]; bays = []
    for i, x in enumerate(xs): p = min(max(x - th / 2, a0), a1 - th); bx(p, p + th, y0, y1, depth, mat, "y", (i * 0.3, 0))
    for i in range(cols):
        for j, u in enumerate(ys):
            v = min(max(u - th / 2, y0), y1 - th); bx(xs[i] + th / 2, xs[i + 1] - th / 2, v, v + th, depth - 0.008, mat, "x" if axis == "x" else "z", (0.2 * j, 0.17 * i))
            if j < rows: bays.append((xs[i] + th / 2, xs[i + 1] - th / 2, v + th, ys[j + 1] - th / 2 - v - th))
    e = sorted((at, at + sign * depth)); k.solid(*(((a0, y0, e[0]), (a1, y1, e[1])) if axis == "x" else ((e[0], y0, a0), (e[1], y1, a1))), surface="wood", occlude=bool(back)); return bays


def switches(k, rooms):
    """Wall switches beside the doors of every room that has switchable lights. Call between build() and export().
    rooms = {room: starts on}."""
    seen = {}
    for o in k.openings:
        if o["meta"].get("kind") not in ("door", "passage") or o["y1"] - o["y0"] < 1.9: continue
        for s, f in o["pair"].items():
            g = f["g"]; y = o["y0"] + 1.08
            if g not in rooms or seen.get(g, 0) >= 2: continue
            for a in (o["a1"] + 0.17, o["a0"] - 0.17):
                if f["a0"] + 0.08 < a < f["a1"] - 0.08 and not any(h[0] - 0.1 < a < h[1] + 0.1 and h[2] < y < h[3] for h in f["holes"]) and not any(q[0] - 0.05 < a < q[1] + 0.05 and q[2] < y < q[3] for q in f["gaps"]):
                    at = f["at"] + s * k.linings.get((g, f["axis"], s), 0.0); k.ent("switches", pos=[a, y, at] if f["axis"] == "x" else [at, y, a], yaw=(0 if s > 0 else 180) if f["axis"] == "x" else 90 * s, room=g, on=rooms[g]); seen[g] = seen.get(g, 0) + 1; break


def decal(k, name, x, y, z, on="floor", yaw=0.0, scale=1.0, tint=None, alpha=1.0, depth=0.12):
    """Projected mark from the material catalogue. on = floor | wall | ceiling; for a wall, yaw is that of a wall prop
    (N 180, S 0, E -90, W 90) and the point lies on the wall. scale may be a pair (along x, along the length)."""
    kw = dict(name=name, pos=k.world((x, y, z)), on=on, yaw=yaw, scale=scale, alpha=alpha, depth=depth)
    if tint: kw["tint"] = list(tint)
    k.ent("decals", **kw)
