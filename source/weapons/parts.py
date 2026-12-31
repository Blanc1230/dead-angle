"""House parts shared by all NORDKANT weapons: grip, trigger, selector, magazine, small controls."""
from hs import *
TRIG_PIVOT = (0, 58, 46)
def std_grip(top=50, mat="poly", w=30.5):
    """The common grip, one side outline with an oval section: beaver tail, palm swell, flared heel. Its centre is the scene origin."""
    p = P((-47, top), (-49.5, 45, 2.5), (-31, 34.5, 16), (-19.5, 17, 16), (-25.5, -8, 34), (-34.5, -36, 24), (-41.5, -56, 3), (-39.5, -61.5, 2.5), (9.5, -63.5, 3), (12.5, -57, 3), (13.4, -38, 22), (21.5, -8, 26), (29.0, 18, 5), (28, top), step=12)
    return facet(p, w, rounding(14.5, 12.5, 6, 2.25), mat=mat)
def grip_panel(tilt=17.0): t = math.tan(math.radians(tilt)); return P(*[(y + t * z, z, 3) for y, z in [(-14.5, -50), (14.5, -50), (15, 14), (4, 23), (-10, 8)]])
def trigger(x=0, y=0, z=0, mat="steel"):
    t = prism(P((53, 50), (63, 50), (62, 42, 2), (56.5, 34, 5), (57.5, 24.5, 1.2), (54.6, 23.4, 1), (50.8, 32, 6), (53, 42, 3)), 7.6, c=1.2, mat=mat, seg=2); return [move(t, x, y, z)]
def selector(x, y, z, l=17.0, mat="black"):
    out = []
    for s in (1, -1):
        out.append(lathe([(-2, 5.4), (1.6, 5.4), (2.2, 4.8)], 24, (s * x, y, z), (s, 0, 0), mat))
        a = prism(P((y - 3.6, z - 3.4, 2), (y + l - 3, z - 2.5, 2), (y + l, z + 2.4, 2), (y - 3.6, z + 3.4, 2)), 3.2, s * (x + 2.4), .9, mat); out.append(a)
    return out + [cyl((-x, y, z), (1, 0, 0), 2 * x, 3, 0, 12, mat)]
def fence(x, y, z, s): return cut(lathe([(-2, 8.2), (1.0, 8.2), (1.9, 7.4)], 28, (s * x, y, z), (s, 0, 0), "alu"), lathe([(-1.6, 5.6), (1.2, 5.6), (1.95, 6.2), (4, 6.2)], 28, (s * x, y, z), (s, 0, 0), "cavity"))
def mag_button(x, y, z): return [lathe([(-3, 4.9), (.9, 4.9), (1.5, 4.2)], 24, (s * x, y, z), (s, 0, 0), "steel") for s in (1, -1)]
def fire_marks(w, x, y, z, n):
    """Pictograms close around the selector: open square, one bar, three bars."""
    R = lambda cy, cz, a, b: P((cy - a, cz - b), (cy + a, cz - b), (cy + a, cz + b), (cy - a, cz + b))
    for sd in "LR":
        w.fillc("Body", sd, R(y + 8.2, z + 5.0, .9, .9), "white", .1); w.fillc("Body", sd, R(y, z + 7.4, .55, 1.15), "accent", .1)
        if n > 2:
            for i in range(3): w.fillc("Body", sd, R(y - 8.4 + 1.7 * (i - 1), z + 4.6, .45, 1.15), "accent", .1)
def rifle_mag(top, d, wd, length, radius, mat="poly", ribs=4, side_c=2.4):
    """Curved box magazine: sections swept along an arc that leaves the well straight and curves forward. Returns (parts, top round)."""
    y0, z0 = top; secs, st = [], [0, 14, 30, 48] + list(np.linspace(60, length, 9)); fr = []
    for s in st:
        a = 0 if s <= 48 else (s - 48) / radius; y = y0 + (0 if s <= 48 else radius * (1 - math.cos(a))); z = z0 + 14 - (s if s <= 48 else 48 + radius * math.sin(a)); fr.append((y, z, a))
    def ring(i, dw=0, dd=0):
        y, z, a = fr[i]; p = csec(d + dd, -wd / 2 - dw / 2, wd / 2 + dw / 2, side_c, side_c); return np.stack([p[:, 1], y + p[:, 0] * math.cos(a), z - 0 + p[:, 0] * math.sin(a)], 1)
    def ringat(s, dw, dd):
        a = 0 if s <= 48 else (s - 48) / radius; y = y0 + (0 if s <= 48 else radius * (1 - math.cos(a))); z = z0 + 14 - (s if s <= 48 else 48 + radius * math.sin(a))
        p = csec(d + dd, -wd / 2 - dw / 2, wd / 2 + dw / 2, side_c, side_c); return np.stack([p[:, 1], y + p[:, 0] * math.cos(a), z + p[:, 0] * math.sin(a)], 1)
    out = [rings([ringat(s, 0, 0) for s in st], mat)]
    for i in range(ribs): s0 = 70 + i * 19.0; out.append(rings([ringat(s0, .2, .2), ringat(s0 + 1.2, 2.4, 2.4), ringat(s0 + 6.8, 2.4, 2.4), ringat(s0 + 8, .2, .2)], mat))
    out.append(rings([ringat(length - 13, 0.4, .4), ringat(length - 11, 4.4, 5), ringat(length - 1.5, 4.4, 5.6), ringat(length, 1.6, 3)], mat))
    # feed lips and first cartridge
    lip = [ext(csec(3.2, z0 + 12, z0 + 21, 1, 0, sx * (wd / 2 - 2.6)), y0 - d / 2 + 3, y0 + d / 2 - 16, .8, "steel") for sx in (1, -1)]
    lip.append(ext(csec(wd - 7.0, z0 + 12, z0 + 15.4, 1.2, 0), y0 - d / 2 + 5, y0 + d / 2 - 7, .6, "poly2"))      # follower, seen once the last round has gone
    return out + lip, cartridge((0, y0 - d / 2 + 5, z0 + 17.5), 5.0, d - 12)
def cartridge(o, r, l, mat="brass"): return lathe([(0, r * .9), (.6, r), (1.6, r), (2.2, r * .84), (3.2, r * .84), (3.9, r), (l * .66, r * .95), (l * .74, r * .62), (l * .8, r * .6), (l * .9, r * .5), (l, r * .14)], 16, o, (0, 1, 0), mat)
def grip_markers(w, side="R", z=0.0, tilt=17.0):
    """Palm of the firing hand: on the right flank, fingers forward and slightly down along the grip normal."""
    t = math.radians(tilt); w.marker("GripR", (15, -4, 4 + z), (0, math.cos(t * .4), -math.sin(t * .4)), (1, 0, 0))
def support(w, at, kind):
    if kind == "under": w.marker("GripL", at, (.72, .69, 0), (0, 0, -1))
def stick_mag(top, d, wd, length, lean, mat="steel"):
    """Slim double-stack magazine: stamped steel body with witness holes and a polymer floor plate."""
    t = math.tan(math.radians(lean)); y0, z0 = top; c, s = math.cos(math.radians(lean)), math.sin(math.radians(lean))
    def r(h, dw=0, dd=0): p = csec(d + dd, -wd / 2 - dw / 2, wd / 2 + dw / 2, 3.2, 3.2); return np.stack([p[:, 1], y0 - h * s + p[:, 0] * c, z0 + h * c + p[:, 0] * s], 1)
    b = rings([r(12, -4, -8), r(8, -1, -2), r(4), r(-length + 16)], mat)
    m = Matrix(((0, 0, 1, 0), (c, -s, 0, y0), (s, c, 0, z0), (0, 0, 0, 1)))
    for sx in (1, -1):
        f = m @ Matrix.Translation((0, 0, sx * wd / 2)); f = f if sx > 0 else f @ Matrix.Diagonal((1, 1, -1, 1))
        cut(b, pocket(P((-d / 2 + 7, -length + 34, 2.5), (d / 2 - 7, -length + 34, 2.5), (d / 2 - 7, -8, 2.5), (-d / 2 + 7, -8, 2.5)), f, .8, .5, mat), *[pocket(np.stack([1.7 * np.cos(np.arange(12) * math.pi / 6) + 3, 1.7 * np.sin(np.arange(12) * math.pi / 6) - 26 - 18 * i], 1), f, 3, .3, "cavity") for i in range(6)])
    foot = rings([r(-length + 18, 2.2, 3), r(-length + 16.5, 4, 5), r(-length + 3, 4, 6), r(-length, .5, 3)], "poly")
    lip = [rings([r(16, -3.6, -14), r(10, -3.0, -10)], mat)]; ct = xf(cartridge((0, -d / 2 + 5, 14.5), 4.9, d - 9), m @ Matrix(((0, 1, 0, 0), (0, 0, 1, 0), (1, 0, 0, 0), (0, 0, 0, 1)))); fl = rings([r(15.2, -8, -13), r(12.0, -7, -11), r(9.0, -7, -11)], "poly2"); return [b, foot, fl, *lip], ct
def magazine(w, made, pivot):
    """Two nodes: the box, and the round on top of it that disappears with the last shot."""
    w.node("Magazine", made[0], pivot); w.node("Round", made[1], pivot, "Magazine")
