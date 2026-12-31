"""WARD 17, fit-out: every light source, ceilings, pipework, built-in joinery, canopy, loading dock and the parked ambulance."""
import math, random
from ward17_shell import *

# rooms whose lamps hang on a wall switch, and whether they burn when the mission starts
SWITCHED = dict(exam1=True, exam2=True, admin=True, staff=True, records=True, wardB=True, medst=True, duty=True, linen=True, shop=True, wc=True, theatre=True)
LAMP = "light_panel_warm"


def ground_lights(k):
    T, H = troffer, 0.45
    # main corridor: cold and even in the west, bright at the hall, failing in the east, black before the last door
    for x, s, h in ((2.4, "dead", 0), (6.0, "lit", H), (9.6, "dead", 0), (13.2, "lit", H), (16.2, "dead", 0)): T(k, "mc1", x, 15.3, s, e=2.3, hero=h, name="mc")
    for x, s, h in ((21.6, "lit", 0), (25.2, "dead", 0), (28.8, "lit", H), (32.4, "dead", 0)): T(k, "mc2", x, 15.9, s, e=2.2, hero=h, name="mc")
    for x, s, h in ((36.6, "lit", H), (40.2, "flicker", 0), (47.4, "dead", 0), (51.0, "dead", 0)): T(k, "mc3", x, 15.3, s, e=2.1, hero=h, name="mc")
    T(k, "mc3", 54.6, 15.3, "lit", e=0.8, color=TUBE_OLD); emergency(k, 49.4, 2.1, 13.9, FS, e=1.5)
    for x, z, s, h in ((15.6, 4.5, "lit", 0), (18.0, 7.5, "dead", 0), (15.6, 10.5, "dead", 0), (18.0, 11.7, "lit", H)): T(k, "emerg", x, z, s, along="z", e=2.4, hero=h, name="emerg")
    # waiting hall: battens on rods between the concrete ribs, two of six alive
    for x, z, s, h in ((22.4, 4.2, "dead", 0), (27.2, 4.2, "lit", 0.5), (32.0, 4.2, "dead", 0), (22.4, 6.9, "lit", 0.0), (27.2, 6.9, "dead", 0), (32.0, 6.9, "fallen", 0)):
        batten(k, x, 3.3, z, s, e=2.6, hero=h, rng=9.0, name="hall"); [k.tube("hangers~", "steel_brushed", [(x + d, 3.3, z), (x + d, 4.2, z)], 0.004, 5) for d in (-0.5, 0.5)]
    for x, s in ((22.2, "dead"), (27.0, "dead"), (31.8, "lit")): T(k, "aisle", x, 11.7, s, e=2.0)
    T(k, "recept", 37.2, 5.7, "lit", e=1.3, color=TUBE_OLD); T(k, "recept", 38.4, 7.5, "dead")
    for x in (2.1, 5.1): T(k, "exam1", x, 11.1, "lit", along="z", e=2.1, switch="exam1")
    T(k, "exam2", 9.0, 11.1, "lit", along="z", e=2.0, switch="exam2"); T(k, "exam2", 12.0, 11.1, "dead", along="z")
    for x, s in ((36.6, "lit"), (39.6, "dead")): T(k, "admin", x, 11.1, s, along="z", e=2.0, switch="admin" if s == "lit" else "")
    T(k, "staff", 45.0, 11.7, "lit", e=1.8, switch="staff", color=TUBE_OLD); T(k, "staff", 48.0, 11.7, "dead"); T(k, "records", 52.2, 11.1, "dead", along="z"); T(k, "records", 55.8, 11.1, "lit", along="z", e=1.6, switch="records", color=TUBE_OLD)
    T(k, "lobby", 14.4, 18.3, "lit", e=2.0, hero=H, name="lobby"); T(k, "pharm", 22.2, 19.5, "lit", along="z", e=2.4, hero=0.4, name="pharm"); T(k, "pharm", 27.3, 19.5, "lit", along="z", e=0.9, color=TUBE_OLD)
    batten(k, 4.2, 2.7, 19.5, "dead", "z"); batten(k, 18.65, 2.5, 19.5, "dead", "z"); batten(k, 31.6, 2.5, 19.4, "lit", e=1.6, switch="wc", color=TUBE_OLD); batten(k, 43.7, 2.8, 19.5, "dead", "z")
    batten(k, 52.0, 2.7, 19.0, "lit", e=1.9, switch="linen"); batten(k, 55.8, 2.7, 19.0, "dead")
    for g, L in (("sc1", ((4.0, "dead"), (9.0, "lit"), (15.0, "dead"))), ("sc2", ((23.0, "dead"), (29.0, "lit"), (38.5, "dead"))), ("sc3", ((44.0, "dead"), (50.5, "lit"), (56.0, "dead")))):
        for x, s in L: batten(k, x, 2.35, 23.0, s, e=1.0, color=TUBE_OLD, rng=6.5, hero=0.45, name=g, fade=0.5)
    emergency(k, 34.6, 1.95, 19.5, FE, e=1.1, hero=False)


def upper_lights(k):
    T, H = troffer, 0.45
    for x, s in ((2.4, "dead"), (7.8, "flicker"), (13.2, "dead")): T(k, "uc1", x, 15.3, s, e=1.9)
    emergency(k, 0.3, U + 2.1, 15.2, FE, e=1.4)
    for x, s, h in ((20.4, "lit", H), (25.2, "dead", 0), (29.4, "lit", H)): T(k, "uc2", x, 15.3, s, e=2.1, hero=h, name="uc")
    for x, s, h in ((36.6, "lit", 0.0), (41.4, "dead", 0), (46.2, "dead", 0)): T(k, "uc3", x, 15.3, s, e=1.4, hero=h, color=TUBE_OLD)
    emergency(k, 43.4, U + 2.1, 16.5, FN, e=1.4)
    for x, s in ((3.4, "dead"), (9.0, "dead")): batten(k, x, U + 2.75, 12.4, s)
    for x, s in ((22.6, "lit"), (26.6, "dead"), (30.6, "dead")): batten(k, x, U + 2.75, 12.3, s, e=1.7, switch="wardB" if s == "lit" else "")
    for x, s in ((20.2, "dead"), (24.4, "dead")): batten(k, x, U + 2.75, 20.6, s)
    for x, s in ((36.4, "dead"), (40.4, "fallen"), (44.4, "dead")): batten(k, x, U + 2.75, 20.6, s)
    T(k, "nurse", 28.2, 19.5, "lit", along="z", e=2.6, hero=0.45, name="nurse"); T(k, "nurse", 31.8, 19.5, "lit", along="z", e=0.9, color=TUBE_OLD); T(k, "medst", 15.0, 11.1, "lit", along="z", e=1.7, switch="medst"); T(k, "medst", 18.0, 11.1, "dead", along="z"); T(k, "duty", 47.4, 11.7, "lit", e=1.6, switch="duty")
    batten(k, 35.9, U + 2.75, 11.4, "lit", e=1.3, hero=0.5, name="iso"); batten(k, 41.0, U + 2.5, 11.6, "lit", "z", e=1.2, color=TUBE_OLD); batten(k, 43.2, U + 2.5, 11.6, "dead", "z"); batten(k, 3.2, U + 2.5, 19.5, "lit", e=0.9, color=TUBE_OLD); batten(k, 6.2, U + 2.5, 19.5, "dead")
    batten(k, 52.2, U + 2.7, 11.4, "lit", e=1.9, hero=0.5, name="scrub"); batten(k, 55.6, U + 2.7, 11.4, "dead"); batten(k, 52.6, U + 2.6, 15.2, "lit", e=1.3, hero=0.0); batten(k, 56.0, U + 2.6, 15.2, "dead")
    T(k, "lobu", 14.4, 18.3, "lit", e=1.7, hero=H, color=TUBE_OLD, name="lobby")
    for x in (52.0, 55.5): batten(k, x, U + 3.0, 22.8, "dead")
    # theatre lamp left on over the empty table: one hard pool of light in a tiled room
    put(k, "surgical_lamp", 53.0, U + 3.0, 19.9, 0, switch="theatre")
    for x, y, z, e, d in ((54.14, U + 1.86, 19.88, 5.2, (-0.12, -1, 0.02)), (52.08, U + 1.74, 20.53, 2.6, (0.25, -1, -0.1))): light(k, "spot", (x, y, z), e, dir=d, rng=6.5, angle=38, mode="hero", color=kel(4500), soft=0.12, spec=0.35, switch="theatre", name="surgical", fade=0.9, vol=4.5)
    glow(k, 53.8, U + 1.25, 20.1, 1.0, kel(4500), 5.0); emergency(k, 50.6, U + 2.0, 24.2, FN, e=0.9, hero=False)
    for x in (6.0, 23.0, 45.0): batten(k, x, U + 2.6, 23.35, "dead")
    glow(k, 18.65, 1.7, 21.2, 0.16, DAWN, 4.5)                                      # what comes through the open door of the sluice
    # reading lamps over two beds that were still occupied
    for x, z, d in ((23.72, 17.02, 1), (43.92, 17.02, 1)): light(k, "spot", (x, U + 1.72, z), 1.7, dir=(0.1, -1, 0.42 * d), rng=4.0, angle=50, mode="hero", color=WARM, soft=0.05, name="bedlamp", spec=0.05); glow(k, x, U + 1.4, z + 0.3, 0.35, WARM, 3.0)


def low_lights(k):
    for g, x, z, s in (("bc1", 11.0, 15.3, "lit"), ("bc1", 17.5, 15.3, "dead"), ("bc1", 27.2, 15.3, "lit"), ("bc2", 34.0, 15.3, "dead"), ("bc2", 45.6, 15.3, "lit")):
        put(k, f"ceiling_lamp_round_{s}", x, B + 2.4, z)
        if s == "lit": light(k, "spot", (x, B + 2.24, z), 2.0, rng=7, angle=76, mode="hero", color=kel(3600, 0.04), soft=0.15, name=g, fade=0.6); glow(k, x, B + 1.9, z, 0.5, kel(3600, 0.04), 5.0)
    batten(k, 39.4, B + 2.4, 15.3, "flicker", e=1.7)
    for x, s in ((23.4, "lit"), (28.8, "dead")): batten(k, x, B + 3.1, 20.4, s, "z", e=2.4, hero=0.5, rng=8.5, name="boiler")
    batten(k, 17.9, B + 2.9, 20.4, "lit", "z", e=0.8, color=TUBE_OLD, hero=0.5, name="store"); batten(k, 34.4, B + 2.9, 19.0, "lit", e=1.7, switch="shop"); batten(k, 43.4, B + 2.9, 20.4, "lit", "z", e=1.1, color=TUBE_OLD); batten(k, 24.2, B + 2.9, 11.5, "lit", e=1.5); batten(k, 30.0, B + 2.9, 11.5, "dead")
    light(k, "spot", (38.47, B + 1.6, 19.1), 4.2, dir=(-0.79, -0.28, 0.61), rng=11.0, angle=52, mode="hero", color=kel(4300), soft=0.1, spec=0.2, name="worklight", split=0.35, vol=2.0)
    # burner window of the boiler that nobody shut down
    light(k, "omni", (24.6, B + 0.7, 20.72), 0.9, rng=4.5, mode="hero", color=[1.0, 0.52, 0.22], soft=0.06, name="burner", fx="fire", spec=0.0, fade=0.6)
    # stairwells: a round lamp on every second landing, batteries on the others
    for s, (x0, x1), lit in (("sa", SA, (1, 0, 1)), ("sb", SB, (0, 1, 1))):
        m = (x0 + x1) / 2
        for j, y in ((0, B), (1, 0.0), (2, U)):
            yc = y + (3.2 if j < 2 else 2.9)
            if lit[j]: put(k, "ceiling_lamp_round_lit", m, yc, 17.45); light(k, "spot", (m, yc - 0.16, 17.45), 2.2, rng=7, angle=78, mode="hero", color=TUBE_OLD, soft=0.15, name=s, fade=0.6); glow(k, m, yc - 0.5, 17.45, 0.55, TUBE_OLD, 5.5)
            else: put(k, "ceiling_lamp_round_dead", m, yc, 17.45)
        for j, y in ((0, B), (1, 0.0)):
            if j == (0 if s == "sa" else 1): put(k, "emergency_light_dead", m, y + 3.05, 22.3, FN)
            else: emergency(k, m, y + 3.05, 22.3, FN, e=1.3, hero=False)


def outside_lights(k):
    for x, z, on in ((4.0, 4.4, True), (10.5, 4.4, True)): put(k, "ceiling_lamp_round_lit", x, 3.3, z); light(k, "spot", (x, 3.15, z), 3.0, rng=8, angle=74, mode="hero", color=kel(4000, 0.05), soft=0.12, name="canopy", vol=2.0); glow(k, x, 2.7, z, 0.6, kel(4000, 0.05), 6.0)
    light(k, "area", (9.0, 3.45, 0.05), 1.6, dir=(0, -0.3, -1), rng=7, size=[3.6, 0.5], up=(0, 1, 0), mode="bake", color=[1.0, 0.22, 0.16])
    # sodium lamp over the loading door
    k.box("yard~", "metal_painted_grey", (48.25, 3.0, 24.5), (48.55, 3.12, 24.86), b=0.01, skip="-z"); k.box("yard~", LAMP, (48.28, 2.995, 24.6), (48.52, 3.0, 24.84), b=0, skip="+y"); light(k, "spot", (48.4, 2.94, 24.78), 3.4, dir=(0, -1, 0.35), rng=10, angle=66, mode="hero", color=[1.0, 0.68, 0.36], soft=0.08, name="dock", vol=2.5); glow(k, 48.4, 2.3, 25.6, 0.5, [1.0, 0.68, 0.36], 6.0)
    glow(k, 30.0, 2.6, -11.0, 4.0, [1.0, 0.70, 0.40], 13.0)                        # street lamp beyond the wall


def equipment_lights(k):
    """Glow of machines: light boxes, vending machine, monitors, refrigerators. Too weak for shadows, so all of it is baked."""
    A = lambda x, y, z, d, w, h, e, c, r=4.0: light(k, "area", (x, y, z), e, dir=d, rng=r, size=[w, h], up=(0, 1, 0), mode="bake", color=c); cold = kel(6500)
    A(36.72, 1.75, 19.0, (1, -0.1, 0), 0.86, 0.48, 1.6, cold, 5.5); A(3.2, 1.75, 22.18, (0, -0.1, -1), 0.86, 0.48, 0.9, cold); A(57.58, U + 1.75, 19.9, (-1, -0.1, 0), 0.86, 0.48, 1.0, cold); A(46.48, 1.75, 18.2, (-1, -0.1, 0), 0.86, 0.48, 1.9, cold, 6.5)
    A(20.95, 1.15, 12.75, (1, -0.05, 0), 0.6, 1.3, 2.3, kel(5600), 6.0); A(27.85, 1.1, 20.0, (-1, 0, 0), 0.4, 1.1, 0.35, kel(5200)); A(27.85, 1.1, 20.75, (-1, 0, 0), 0.4, 1.1, 0.35, kel(5200))
    for x, y, z in ((3.7, U + 1.02, 9.95), (31.2, U + 1.02, 17.8), (35.6, U + 1.02, 9.95)): glow(k, x, y, z, 0.10, [0.55, 1.0, 0.68], 2.2)


def signs_lit(k):
    for x, y, z, yaw, kind in ((19.0, 2.45, 15.3, 90, "ceiling"), (35.4, 2.45, 15.3, 90, "ceiling"), (57.0, 2.45, 15.3, 90, "ceiling"), (1.2, 2.45, 15.3, 90, "ceiling"), (27.2, 2.75, 9.4, 0, "ceiling"), (16.4, U + 2.45, 15.3, 90, "ceiling"), (34.6, U + 2.45, 15.3, 90, "ceiling"), (9.8, U + 2.45, 14.4, 0, "ceiling"), (48.2, U + 2.45, 15.3, 90, "ceiling"), (48.6, U + 2.6, 23.35, 90, "ceiling"), (16.6, U + 2.6, 23.35, 90, "ceiling"), (31.0, B + 2.4, 15.3, 90, "ceiling")): exit_sign(k, x, y, z, yaw, kind)
    for x, y, z, yaw in ((9.8, 2.28, 16.497, FN), (48.2, 2.28, 16.497, FN), (48.4, 2.25, 24.197, FN), (9.8, B + 2.24, 16.497, FN)): exit_sign(k, x, y, z, yaw, "")


# ---------------------------------------------------------------- ceilings that gave way
def damage(k):
    def hole(room, x, z, big, yaw=0):
        y = k.rooms[room]["y1"]; h = 0.6 if big else 0.3; x, z = snap(x, 2 if big else 1), snap(z, 2 if big else 1); ceil_hole(k, room, x - h, z - h, x + h, z + h); put(k, "ceiling_open_120" if big else "ceiling_open_60", x, y, z, yaw); return x, z
    hole("mc3", 45.0, 15.0, True); hole("mc3", 53.4, 14.7, False, 90); hole("mc1", 17.7, 14.7, False); hole("mc2", 24.0, 16.5, False, 90); hole("uc1", 12.0, 15.6, True, 90); hole("uc3", 40.0, 14.7, False); hole("uc2", 23.7, 14.7, False, 90); hole("aisle", 21.0, 9.9, False); hole("admin", 41.7, 10.5, False); hole("medst", 18.9, 13.0, False); hole("lobu", 12.6, 17.7, False)
    for room, x, z in (("mc3", 43.5, 14.7), ("mc3", 46.5, 15.3), ("uc1", 10.5, 14.7), ("mc1", 11.1, 14.7), ("uc3", 38.7, 15.3), ("records", 53.7, 10.5), ("mc2", 30.3, 16.5), ("exam2", 12.3, 12.9)): y = k.rooms[room]["y1"]; put(k, "ceiling_tile_stained", snap(x, 1), y - 0.002, snap(z, 1), 90 * (int(x) % 4))
    for room, x, z in (("mc3", 45.4, 15.6), ("uc1", 11.6, 14.6), ("aisle", 21.2, 10.2)): put(k, "ceiling_tile_broken_floor", x, k.rooms[room]["y0"], z, x * 50 % 360)


# ---------------------------------------------------------------- concrete, pipes, joinery
def structure(k):
    g = "hall"
    for x in (22.4, 24.8, 27.2, 29.6, 32.0): k.box(g, CC, (x - 0.09 - 1.2, 3.92, 2.6), (x + 0.09 - 1.2, 4.2, 8.8), b=0.006, skip="+y-z+z")
    for x in (23.4, 27.2, 31.0): k.box(g, CS, (x - 0.17, 0, 8.63), (x + 0.17, 2.75, 8.97), b=0.012, skip="-y+y", solid=True, occlude=True); k.box(g + "~", "steel_scratched", (x - 0.172, 0.1, 8.628), (x + 0.172, 1.2, 8.972), b=0.012, skip="-y+y")
    for x in (23.8, 28.2): k.box("boiler", CS, (x - 0.2, B, 18.5), (x + 0.2, B + 3.1, 18.9), b=0.012, skip="-y+y", solid=True, occlude=True)
    for x in (15.7,): k.box("store", CS, (x - 0.18, B, 20.2), (x + 0.18, B + 2.9, 20.56), b=0.012, skip="-y+y", solid=True)
    # heating mains under the basement ceiling, branching into the boiler room
    P, W = "metal_painted_white", "enamel_rusted"
    for z, r, y, m in ((14.42, 0.085, B + 2.18, P), (14.66, 0.085, B + 2.18, P), (14.86, 0.032, B + 2.24, "steel_galvanized"), (14.96, 0.024, B + 2.24, W)):
        pipe(k, m, [(8.4, y, z), (49.6, y, z)], r, 12)
        for x in range(10, 50, 3): g = f"pipes_{x // 3}_0_4~"; k.box(g, "steel_galvanized", (x - 0.015, y - r - 0.012, z - r - 0.004), (x + 0.015, B + 2.4, z - r + 0.004), b=0.0); k.box(g, "steel_galvanized", (x - 0.015, y - r - 0.012, z + r - 0.004), (x + 0.015, B + 2.4, z + r + 0.004), b=0.0); k.box(g, "steel_galvanized", (x - 0.015, y - r - 0.012, z - r), (x + 0.015, y - r - 0.006, z + r), b=0.0)
    # flow and return over the two boilers, each with a drop into the casing beside the flue
    G = "metal_painted_grey"; yy = B + 2.66
    for x, x2, z in ((26.95, 24.95, 21.72), (26.3, 24.25, 21.98)):
        pipe(k, G, [(x, yy, 16.68), (x, yy, 24.22)], 0.06); pipe(k, G, [(x, yy, z), (x2, yy, z), (x2, B + 1.36, z)], 0.045); pipe(k, G, [(x, yy, z), (x, B + 1.36, z)], 0.045)
        for h in (17.6, 20.2, 22.9): k.box(f"pipes_{int(x // 3)}_0_{int(h // 3)}~", "steel_galvanized", (x - 0.068, yy - 0.07, h - 0.014), (x + 0.068, B + 3.1, h + 0.014), b=0.0)
    for x in (12.0, 12.35):
        pipe(k, W, [(x, B + 2.6, 16.68), (x, B + 2.6, 24.22)], 0.05, 10)
        for h in (17.8, 20.4, 23.0): k.box(f"pipes_4_0_{int(h // 3)}~", "steel_galvanized", (x - 0.056, B + 2.54, h - 0.012), (x + 0.056, B + 2.9, h + 0.012), b=0.0)
    # soil pipe along the service corridor
    pipe(k, "metal_painted_white", [(0.3, 2.14, 22.68), (57.7, 2.14, 22.68)], 0.055, 10); pipe(k, W, [(0.3, 2.2, 22.84), (57.7, 2.2, 22.84)], 0.02, 8)


def pipe_ends(k):
    """Boilers, pumps, valve sets and pipe runs are props and stop somewhere in the air. Here their pipes go on into walls, ceiling and each other.
    Groups without a lightmap, so the bake stays as it is."""
    P, I, Z = "metal_painted_grey", "steel_black", "steel_galvanized"; top = B + 3.1
    def pipe_(g, pts, r, mat=P, q=0.06):          # elbows as short arcs
        V = [[float(v) for v in p] for p in pts]; out = [V[0]]
        for a, b, c in zip(V, V[1:], V[2:]):
            la, lc = math.dist(a, b), math.dist(b, c)
            for i in range(6): t = i / 5; out.append([b[j] + (a[j] - b[j]) / la * q * (1 - t) ** 2 + (c[j] - b[j]) / lc * q * t ** 2 for j in range(3)])
        k.tube(g, mat, [*out, V[-1]], r, 12)
    def collar(g, c, axis, s, r, mat=Z): f = [(r + 0.028, 0.0), (r + 0.028, 0.006), (r - 0.001, 0.018)]; k.lathe(g, mat, c, f if s > 0 else [(a, -h) for a, h in reversed(f)], 18, axis=axis)          # rosette, s = side it looks at
    def sleeve(g, c, axis, r, l=0.055): k.lathe(g, I, c, [(r + 0.001, -l), (r + 0.012, -l + 0.008), (r + 0.012, l - 0.008), (r + 0.001, l)], 18, axis=axis)
    def cap(g, c, axis, s, r): f = [(r + 0.001, -0.040), (r + 0.010, -0.036), (r + 0.010, 0.006), (r + 0.004, 0.012), (0.0, 0.012)]; k.lathe(g, I, c, f if s > 0 else [(a, -h) for a, h in reversed(f)], 18, axis=axis)
    # boilers: the flue slopes on into the wall, the lagged pipes rise bare to the ceiling or into the mains above
    for x in (24.6, 26.6):
        g = f"ends_{int(x)}~"
        with k.at((x, B + 2.33, 23.40), 0, -16.62): k.tube(g, Z, [(0, 0, -0.06), (0, 0, 0.87)], 0.1285, 24); k.lathe(g, Z, (0, 0, -0.06), [(0.1285, -0.030), (0.137, -0.024), (0.137, 0.024), (0.1285, 0.030)], 24, axis="z")
        k.box(g, Z, (x - 0.20, B + 2.37, 24.188), (x + 0.20, B + 2.77, 24.2), b=0.003, skip="+z")
        for s in (-1, 1):
            a = x + s * 0.30
            if x < 25: pipe_(g, [(a, B + 1.77, 23.25), (a, B + 1.77, 23.345), (a, top + 0.01, 23.345)], 0.034, I, 0.05); collar(g, (a, top, 23.345), "y", -1, 0.034)
            else: m = 26.3 if s < 0 else 26.95; pipe_(g, [(a, B + 1.77, 23.25), (a, B + 1.77, 23.345), (a, B + 2.18, 23.345), (m, B + 2.32, 23.345), (m, B + 2.66, 23.345)], 0.034, I, 0.05); sleeve(g, (m, B + 2.66, 23.345), "z", 0.06, 0.075)
    # the run behind the boilers: west into the corner wall, east up to the ceiling
    g = "ends_run~"
    for y, r, m, e in ((B + 1.82, 0.033, P, 22.52), (B + 1.66, 0.033, P, 22.66)): pipe_(g, [(20.45, y, 24.07), (20.19, y, 24.07)], r, m); collar(g, (20.2, y, 24.07), "x", 1, r); pipe_(g, [(22.35, y, 24.07), (e, y, 24.07), (e, top + 0.01, 24.07)], r, m); collar(g, (e, top, 24.07), "y", -1, r)
    pipe_(g, [(20.45, B + 1.52, 24.1), (20.19, B + 1.52, 24.1)], 0.0205, "w17_red"); collar(g, (20.2, B + 1.52, 24.1), "x", 1, 0.0205); pipe_(g, [(22.35, B + 1.52, 24.1), (22.49, B + 1.52, 24.1), (22.49, B + 1.52, 24.21)], 0.0205, "w17_red", 0.04); collar(g, (22.49, B + 1.52, 24.2), "z", -1, 0.0205)
    # riser pair beside the door is 0.3 m shorter than this room is high
    g = "ends_riser~"; k.tube(g, P, [(20.99, B + 2.76, 16.77), (20.99, top + 0.01, 16.77)], 0.036, 12); collar(g, (20.99, top, 16.77), "y", -1, 0.036); k.tube(g, "metal_painted_white", [(20.81, B + 2.76, 16.77), (20.81, top + 0.01, 16.77)], 0.0345, 12); collar(g, (20.81, top, 16.77), "y", -1, 0.0345)
    # two pumps feed the valve set beside them and draw from the wall; what leaves the valves goes up
    g = "ends_pumps~"; y0, y1 = B + 1.15, B + 1.55
    for x in (29.6415, 30.9415): pipe_(g, [(x, B + 0.465, 23.4985), (x, y0, 23.4985), (x, y0, 24.06)], 0.030, Z); sleeve(g, (x, y0, 24.06), "x", 0.030); s = x + (0.30 if x < 30 else 0.255); pipe_(g, [(x + 0.18, B + 0.215, 23.568), (s, B + 0.215, 23.568), (s, B + 0.215, 24.21)], 0.036, Z, 0.05); collar(g, (s, B + 0.215, 24.2), "z", -1, 0.036)
    for x, s in ((29.4, -1), (31.0, 1)): cap(g, (x, y0, 24.06), "x", s, 0.030); pipe_(g, [(x - s * 0.02, y1, 24.06), (x + s * 0.11, y1, 24.06), (x + s * 0.11, top + 0.01, 24.06)], 0.030, Z); sleeve(g, (x, y1, 24.06), "x", 0.030, 0.03); collar(g, (x + s * 0.11, top, 24.06), "y", -1, 0.030)
    # valve sets on the west walls of boiler room and air plant; the pump of the plant feeds its set over head height
    def into_wall(g, x, y, z, s): pipe_(g, [(x + 0.14, y, z - s * 0.02), (x + 0.14, y, z + s * 0.12), (x - 0.01, y, z + s * 0.12)], 0.030, q=0.055); sleeve(g, (x + 0.14, y, z), "z", 0.030, 0.03); collar(g, (x, y, z + s * 0.12), "x", 1, 0.030)
    g = "ends_valves~"; into_wall(g, 20.2, B + 1.10, 21.4, -1); into_wall(g, 20.2, B + 1.10, 23.0, 1); into_wall(g, 20.2, B + 1.50, 23.0, 1); pipe_(g, [(20.34, B + 1.50, 21.42), (20.34, B + 1.50, 21.28), (20.34, top + 0.01, 21.28)], 0.030); sleeve(g, (20.34, B + 1.50, 21.4), "z", 0.030, 0.03); collar(g, (20.34, top, 21.28), "y", -1, 0.030)
    g = "ends_tank~"; into_wall(g, 21.0, B + 1.10, 10.6, -1); into_wall(g, 21.0, B + 1.10, 12.2, 1); into_wall(g, 21.0, B + 1.50, 12.2, 1); sleeve(g, (21.14, B + 1.50, 10.6), "z", 0.030, 0.03)
    pipe_(g, [(21.9985, B + 0.465, 9.6585), (21.9985, B + 2.34, 9.6585), (21.14, B + 2.34, 9.6585), (21.14, B + 2.34, 10.46), (21.14, B + 1.50, 10.46), (21.14, B + 1.50, 10.62)], 0.030); pipe_(g, [(22.068, B + 0.215, 9.49), (22.068, B + 0.215, 9.19)], 0.036); collar(g, (22.068, B + 0.215, 9.2), "z", 1, 0.036)


def joinery(k):
    # reception: terrazzo sill, glass with a speaking gap, desk run behind
    k.box("recept", TZ, (34.28, 1.045, 4.8), (34.98, 1.085, 8.2), b=0.006, solid=True); panes(k, "clear", "hall", "z", 34.5, 4.8, 8.2, 1.24, 2.35, n=3, frame=0.03, depth=0.04, mat="steel_brushed", rooms=("hall", "recept"), sill=False)
    k.box("recept", "wood_oak_desk", (34.98, 0.72, 4.75), (35.55, 0.75, 8.25), b=0.003, solid=False); [k.box("recept", "wood_oak_desk", (35.0, 0, z), (35.52, 0.72, z + 0.03), b=0.002, skip="-y+y") for z in (4.75, 6.4, 8.22)]; k.solid((34.98, 0, 4.75), (35.55, 0.75, 8.25), "wood")
    # pharmacy hatch with a roller shutter stopped half way
    k.box("pharm", "steel_scratched", (21.45, 1.015, 16.9), (24.95, 1.055, 17.62), b=0.004, solid=True); n = 9
    for i in range(n): k.box("pharm", "metal_painted_grey", (21.5, 2.25 - 0.07 * (i + 1), 17.21), (24.9, 2.25 - 0.07 * i - 0.004, 17.225), b=0.002, skip="-x+x")
    k.solid((21.5, 2.25 - 0.07 * n, 17.2), (24.9, 2.25, 17.24), "metal"); k.box("pharm", "metal_painted_grey", (21.45, 2.25, 17.3), (24.95, 2.5, 17.52), b=0.01, skip="-z", solid=False)
    # radiators under the ribbon windows
    for i, xs, z, y, yaw in (("a", (2.0, 5.2, 8.8, 12.0), 8.9, 0, FS), ("b", (45.2, 48.2), 8.9, 0, FS), ("c", (3.0, 5.8, 8.6, 11.6), 8.9, U, FS), ("d", (23.05, 25.95, 28.85, 31.8), 8.9, U, FS)):
        for x in xs: put(k, "radiator_140" if int(x) % 2 else "radiator_100", x, y, z, yaw)


def exam_lamp(k, g, x, z, yaw, target):
    """Gooseneck examination lamp on a castor base, left burning over the couch."""
    d = g + "~"; M, D_ = "metal_painted_white", "steel_brushed"
    with k.at((x, 0, z), yaw):
        for i in range(5): a = i * 2 * math.pi / 5; k.tube(d, D_, [(0, 0.09, 0), (0.25 * math.cos(a), 0.065, 0.25 * math.sin(a))], 0.011, 8); k.lathe(d, "rubber_black", (0.25 * math.cos(a) - 0.0, 0.0, 0.25 * math.sin(a)), [(0, 0), (0.022, 0.004), (0.026, 0.026), (0.022, 0.05), (0, 0.054)], 10)
        k.tube(d, D_, [(0, 0.06, 0), (0, 1.35, 0)], 0.013, 12); k.lathe(d, M, (0, 1.33, 0), [(0.018, 0), (0.022, 0.01), (0.022, 0.05), (0.012, 0.06)], 14)
        p = [(0, 1.35 + 0.42 * math.sin(t), -0.36 * (1 - math.cos(t))) for t in (0.0, 0.35, 0.7, 1.05, 1.4, 1.75, 2.1, 2.35)]; k.tube(d, D_, p, 0.009, 10); e = p[-1]
        with k.at(e, 0, -28): k.lathe(d, M, (0, 0, 0), [(0.02, 0.06), (0.032, 0.05), (0.045, 0.0), (0.095, -0.09), (0.098, -0.096), (0.09, -0.094), (0.04, -0.005)], 24); k.lathe(d, "light_panel_warm", (0, -0.062, 0), [(0.0, 0.0), (0.072, 0.0)], 20); pos = k.world((0, -0.10, 0))
    dv = [t - p for t, p in zip(target, pos)]; light(k, "spot", pos, 3.4, dir=dv, rng=5.0, angle=44, mode="hero", color=kel(3300), soft=0.06, spec=0.2, name="examlamp", split=0.2, fade=0.9, vol=4.5); glow(k, target[0], target[1] + 0.35, target[2], 0.5, kel(3300), 4.0); k.solid((x - 0.05, 0, z - 0.05), (x + 0.05, 1.4, z + 0.05), "metal")


def radio(k, g, x, y, z, yaw):
    """Table radio of the seventies: grille, tuning window that still glows, telescopic aerial."""
    d = g + "~"
    with k.at((x, y, z), yaw):
        k.box(d, "walnut_plain", (-0.16, 0, -0.045), (0.16, 0.17, 0.05), b=0.006); k.box(d, "plastic_black", (-0.15, 0.012, -0.05), (0.15, 0.158, -0.043), b=0.002); k.box(d, "metal_perforated", (-0.142, 0.02, -0.0515), (0.03, 0.15, -0.0495), b=0); k.box(d, "light_panel_warm", (0.045, 0.105, -0.0515), (0.14, 0.145, -0.0495), b=0)
        for a in (0.065, 0.118): k.cyl(d, "steel_brushed", (a, 0.055, -0.066), 0.017, 0.017, axis="z", seg=18, b=0.002)
        k.tube(d, "steel_brushed", [(-0.13, 0.17, 0.03), (0.12, 0.44, 0.045)], 0.0025, 6); q = k.world((0.09, 0.13, -0.12))
    light(k, "omni", q, 0.12, rng=1.2, mode="bake", color=WARM)


def box_wall(k, room, axis, at, sign_, a0, a1, y0, rows=6, seed=3):
    """Steel shelving filled with labelled patient-record boxes: one mesh. Labels come from the 8 x 4 atlas w17_labels."""
    r = random.Random(seed); g = room; w, h, d = 0.335, 0.30, 0.40; n = int((a1 - a0 - 0.06) / (w + 0.012)); base = k.rooms[room]["y0"]
    def bx(mat, p, q, u, v, e0, e1, b=0.002, skip="", **kw): e = sorted((at + sign_ * e0, at + sign_ * e1)); lo, hi = ((p, u, e[0]), (q, v, e[1])) if axis == "x" else ((e[0], u, p), (e[1], v, q)); k.box(g, mat, lo, hi, b=b, skip=skip, texel=0.09, **kw)
    top = y0 + rows * (h + 0.07); hide = "-y" + (("-" if sign_ > 0 else "+") + "z-x+x" if axis == "x" else ("-" if sign_ > 0 else "+") + "x-z+z")
    for a in [a0 + i * (a1 - a0 - 0.035) / max(1, round((a1 - a0) / 1.2)) for i in range(round((a1 - a0) / 1.2) + 1)]: bx("metal_painted_grey", a, a + 0.035, base, top + 0.05, 0.02, 0.05); bx("metal_painted_grey", a, a + 0.035, base, top + 0.05, d + 0.03, d + 0.06)
    for j in range(rows + 1): y = y0 + j * (h + 0.07); bx("metal_painted_grey", a0, a1, y - 0.03, y, 0.02, d + 0.06)
    for j in range(rows):
        y = y0 + j * (h + 0.07)
        for i in range(n):                                  # only fronts and tops are ever seen
            if r.random() < 0.07: continue
            p = a0 + 0.04 + i * (w + 0.012); o = r.uniform(-0.03, 0.05) if r.random() < 0.85 else 0.12; bx("cardboard", p, p + w, y, y + h - 0.03, 0.05, d - 0.02 + o, b=0.003, skip=hide, off=(r.random(), r.random())); bx("cardboard", p - 0.003, p + w + 0.003, y + h - 0.075, y + h - 0.02, 0.05, d - 0.012 + o, b=0.003, skip=hide, off=(r.random(), 0))
            c = r.randrange(32); u0, v0 = (c % 8) / 8, (c // 8) / 4; f = at + sign_ * (d - 0.0185 + o); s0, s1 = (p + 0.05, p + w - 0.05); y2, y3 = y + 0.055, y + 0.19; Q = [(s0, y2), (s1, y2), (s1, y3), (s0, y3)]; P = [(a, b, f) if axis == "x" else (f, b, a) for a, b in Q]; flip = (sign_ > 0) == (axis == "x")
            T = [(u0, v0 + 0.25), (u0 + 0.125, v0 + 0.25), (u0 + 0.125, v0), (u0, v0)]; T = T if flip else [(2 * u0 + 0.125 - u, v) for u, v in T]; ch = k.chart(g, s1 - s0, y3 - y2, 0.09); k.poly(g, "w17_labels", P, (0, 0, sign_) if axis == "x" else (sign_, 0, 0), T, ch, [(a - s0, b - y2) for a, b in Q])
    e = sorted((at, at + sign_ * (d + 0.08))); k.solid(*(((a0, base, e[0]), (a1, top + 0.05, e[1])) if axis == "x" else ((e[0], base, a0), (e[1], top + 0.05, a1))), surface="paper", occlude=True)


# ---------------------------------------------------------------- outdoors
def canopy(k):
    g = "fore1"; k.box(g, CC, (0.8, 3.3, 0.0), (13.7, 3.62, 8.6), b=0.012, skip="+x+z", solid=True, occlude=True); k.box(g, "w17_red", (0.79, 3.36, -0.004), (13.7, 3.56, 0.0), b=0, skip="+z+x-x+y-y")
    for x, z in ((1.6, 0.8), (1.6, 7.8), (8.2, 0.8)): k.box(g, CS, (x - 0.17, -0.1, z - 0.17), (x + 0.17, 3.3, z + 0.17), b=0.014, skip="-y+y", solid=True); k.box(g + "~", "w17_hazard", (x - 0.172, 0.0, z - 0.172), (x + 0.172, 0.9, z + 0.172), b=0.014, skip="-y+y")
    k.box(g, CS, (12.2, -0.1, 3.6), (13.7, 0.0, 7.6), b=0.006, skip="-y+x", solid=True)
    k.box("fore2", CC, (24.2, 2.95, 0.3), (30.2, 3.02, 2.3), b=0.006, skip="+z", solid=True); [k.tube("fore2~", "steel_black", [(x, 3.02, 0.6), (x, 4.2, 2.28)], 0.012, 8) for x in (24.6, 29.8)]
    # low walls, bollards and a kerb that give the forecourt cover
    for x0, z0, x1, z1 in ((15.2, -2.2, 21.8, -1.85), (31.6, -2.2, 34.4, -1.85)): k.box("fore2", CS, (x0, -0.1, z0), (x1, 0.62, z1), b=0.012, skip="-y", solid=True); k.box("fore2", "soil_garden", (x0 + 0.05, -0.05, z1), (x1 - 0.05, 0.05, z1 + 0.9), b=0.004, skip="-y"); k.box("fore2", CS, (x0, -0.1, z1 + 0.9), (x1, 0.03, z1 + 1.0), b=0.006, skip="-y")
    for x in (10.6, 12.0, 13.4): k.cyl("fore1~", "steel_galvanized", (x, -0.02, -0.9), 0.06, 0.95, seg=16, b=0.01); k.solid((x - 0.06, 0, -0.96), (x + 0.06, 0.93, -0.84), "metal")


def dock(k):
    g = "yard"; k.box(g, CC, (45.6, 3.2, 24.5), (51.4, 3.42, 27.0), b=0.01, skip="-z", solid=True, occlude=True); k.box(g, CS, (46.6, -0.1, 24.5), (50.2, 0.0, 26.0), b=0.006, skip="-y-z", solid=True)
    k.box(g, "w17_hazard", (46.6, -0.06, 26.0), (50.2, 0.0, 26.004), b=0, skip="-z-y")
    for x0, z0, x1, z1 in ((53.6, 26.6, 56.8, 26.9), (56.5, 26.9, 56.8, 29.0)): k.box(g, CS, (x0, -0.1, z0), (x1, 1.15, z1), b=0.012, skip="-y", solid=True)


def road_wheel(k, d, s, x, y, z, r=0.33):
    """Grooved tyre on a painted steel rim with a hub cap. s = side of the car the rim looks at."""
    def turn(mat, prof, seg): k.lathe(d, mat, (s * x, y, z), prof if s > 0 else [(q, -h) for q, h in reversed(prof)], seg, axis="x")
    groove = [p for h in (-0.036, 0.0, 0.036) for p in ((r, h - 0.006), (r - 0.008, h - 0.004), (r - 0.008, h + 0.004), (r, h + 0.006))]
    turn("rubber_black", [(0.0, -0.08), (0.20, -0.08), (0.215, -0.092), (0.285, -0.096), (0.317, -0.085), (r - 0.003, -0.064), *groove, (r - 0.003, 0.064), (0.317, 0.085), (0.285, 0.096), (0.222, 0.091), (0.208, 0.076)], 36)
    turn("metal_painted_grey", [(0.214, 0.082), (0.207, 0.094), (0.197, 0.091), (0.187, 0.048), (0.150, 0.028), (0.124, 0.044), (0.060, 0.050)], 30); turn("steel_brushed", [(0.068, 0.048), (0.066, 0.070), (0.056, 0.082), (0.034, 0.088), (0.0, 0.090)], 20)
    for i in range(8): a = (i + 0.5) * math.pi / 4; k.lathe(d, "steel_black", (s * (x + 0.0485), y + 0.098 * math.sin(a), z + 0.098 * math.cos(a)), [(0.014, 0.0), (0.0, 0.0)][::s], 10, axis="x")


def ambulance_fittings(k, d, W):
    """All of the van that is no sheet metal: wheels and their housings, glass in rubber, lamps, trims, chassis. Lit by the probes, so none of it touches the bake."""
    B, R, C, G = "steel_black", "rubber_black", "steel_brushed", "lens_dark"; seal = lambda pts, r=0.011: k.tube(d, R, pts, r, 6, closed=True)
    for s in (-1, 1):
        X = lambda a, b: sorted((s * a, s * b)); out = "+x" if s > 0 else "-x"; box = lambda m, a, b, y0, y1, z0, z1, e=0.003, **kw: k.box(d, m, (s * a, y0, z0), (s * b, y1, z1), b=e, **kw)
        for zz in (-1.78, 1.78):
            road_wheel(k, d, s, 0.845, 0.33, zz); T = [0.19 + (math.pi - 0.38) * i / 22 for i in range(23)]; arc = lambda q, L: [(zz + q * math.cos(t), 0.33 + q * math.sin(t)) for t in L]
            k.prism(d, R, arc(0.568, T) + arc(0.470, T[::-1]), "zy", *X(W - 0.006, W + 0.014), b=0.004); k.prism(d, B, arc(0.486, T) + arc(0.466, T[::-1]), "zy", *X(0.70 if zz < 0 else W - 0.048, W - 0.004), b=0.0)          # flare over the cut sheet, liner behind it
        box(B, 0.68, 0.70, 0.26, 0.84, -2.27, -1.29, 0.0); box("metal_painted_white", 0.70, W - 0.048, 0.555, 0.80, 1.28, 2.28, 0.008, skip="-y", mats={out: B})                                 # inner wall in front, wheel box in the back
        for z0, z1 in ((1.28, 1.55), (2.01, 2.28)): box(B, W - 0.0495, W - 0.043, 0.42, 0.57, z0, z1, 0.0)                                                                                  # the edge of the floor plate would run across the arch
        for z0, z1 in ((-2.50, -2.315), (-1.245, 1.245), (2.315, 2.52)): box("plastic_black", W - 0.004, W + 0.008, 0.405, 0.47, z0, z1)
        box(B, 0.74, 0.94, 0.13, 0.42, 2.292, 2.302); box(B, 0.38, 0.46, 0.30, 0.42, -2.40, 2.45, 0.004)
        # side glass follows the slope of the pillar; quarter light, door joint, mirror on two arms
        Q = [(-1.50, 1.32), (-0.72, 1.32), (-0.72, 1.86), (-1.135, 1.86)]; k.prism(d, G, Q, "zy", *X(W - 0.004, W + 0.003), b=0.0); seal([(s * W, y, z) for z, y in Q]); k.tube(d, R, [(s * (W + 0.002), 1.32, -1.24), (s * (W + 0.002), 1.705, -1.24)], 0.008, 6)
        seal([(s * W, y, z) for z, y in ((0.10, 1.36), (1.60, 1.36), (1.60, 1.86), (0.10, 1.86))]); k.tube(d, B, [(s * W, 1.30, -1.53), (s * W, 0.98, -1.50), (s * W, 0.76, -1.42)], 0.004, 5); k.tube(d, B, [(s * W, 1.985, -0.55), (s * W, 1.985, -1.06)], 0.004, 5); box(R, W - 0.004, W + 0.003, 0.47, 2.11, -0.559, -0.541, 0.0)
        for y in (1.335, 1.465): k.tube(d, B, [(s * (W - 0.01), y - 0.02, -1.42), (s * (W + 0.05), y, -1.475)], 0.007, 6)
        box("mirror", W + 0.034, W + 0.146, 1.316, 1.484, -1.4405, -1.4375, 0.0)
        # round lamps in a black bezel, indicator beside them
        c = (s * 0.755, 0.775, -2.637); box("plastic_black", 0.62, 0.89, 0.66, 0.90, -2.602, -2.55, 0.012); box("w17_amber", 0.895, W + 0.004, 0.70, 0.86, -2.592, -2.50, 0.012)
        k.lathe(d, C, c, [(0.080, -0.004), (0.088, -0.018), (0.100, -0.014), (0.104, 0.004), (0.104, 0.036)], 28, axis="z"); k.lathe(d, "mirror", c, [(0.0, 0.034), (0.022, 0.030), (0.050, 0.020), (0.081, -0.003)], 28, axis="z"); k.lathe(d, "plastic_white", c, [(0.0, -0.002), (0.011, 0.004), (0.012, 0.030)], 12, axis="z"); k.lathe(d, "glass_tinted", c, [(0.0, -0.016), (0.045, -0.013), (0.082, -0.005)], 28, axis="z")
        k.solid((s * 0.75, 0.0, -2.11), (s * 0.94, 0.66, -1.45), "plastic")
    for i in range(5): k.box(d, C, (-0.60, 0.696 + 0.040 * i, -2.614), (0.60, 0.708 + 0.040 * i, -2.598), b=0.003)
    k.tube(d, B, [(-0.80, 1.100, -2.42), (-0.80, 1.237, -1.64), (0.80, 1.237, -1.64), (0.80, 1.100, -2.42)], 0.004, 5)
    with k.at((0, 1.61, -1.37), 0, 34.05):          # leans back with the pillars
        k.box(d, G, (-0.83, -0.37, -0.008), (0.83, 0.37, 0.002), b=0.0, skip="+z")
        for x0, y0, x1, y1 in ((-0.865, 0.365, 0.865, 0.405), (-0.865, -0.405, 0.865, -0.365), (-0.865, -0.405, -0.825, 0.405), (0.825, -0.405, 0.865, 0.405)): k.box(d, R, (x0, y0, -0.018), (x1, y1, 0.004), b=0.006)
        for a in (-0.60, 0.06): k.tube(d, B, [(a, -0.415, -0.010), (a + 0.03, -0.375, -0.034), (a + 0.30, -0.318, -0.030)], 0.006, 6); k.tube(d, R, [(a + 0.08, -0.348, -0.020), (a + 0.54, -0.292, -0.020)], 0.006, 5)
    # chassis: axles, differential, exhaust; seen when somebody lies down or looks from the wall
    for z, r in ((-1.78, 0.035), (1.78, 0.05)): k.tube(d, B, [(-0.78, 0.33, z), (0.78, 0.33, z)], r, 10)
    k.lathe(d, B, (-0.12, 0.33, 1.78), [(0.05, -0.02), (0.11, 0.03), (0.13, 0.12), (0.11, 0.21), (0.05, 0.26)], 16, axis="x"); k.tube(d, B, [(0, 0.36, -1.0), (0, 0.34, 1.70)], 0.035, 8); k.box(d, B, (-0.24, 0.27, -2.2), (0.24, 0.46, -1.0), b=0.03)
    k.tube(d, "bronze_dark", [(0.20, 0.33, -1.1), (0.27, 0.27, -0.6), (0.27, 0.27, 0.55)], 0.022, 8); k.cyl(d, "bronze_dark", (0.27, 0.27, 0.5), 0.075, 0.55, axis="z", seg=16, b=0.012); k.tube(d, "bronze_dark", [(0.27, 0.27, 1.0), (0.30, 0.27, 1.30), (0.56, 0.36, 1.50), (0.58, 0.36, 2.05), (0.58, 0.28, 2.30), (0.58, 0.27, 2.70)], 0.022, 8)


def ambulance(k, g, x, z, yaw):
    """Boxy ward ambulance of the seventies, 5.2 m, rear doors standing open. Local -Z is the front."""
    P, D_ = "w17_van", g + "~"; W = 0.96; k.group_texel[g] = 0.05
    with k.at((x, -0.02, z), yaw):
        prof = [(-2.55, 0.42), (-2.58, 0.86), (-2.42, 1.10), (-1.62, 1.24), (-1.12, 1.98), (-0.95, 2.12), (2.5, 2.16), (2.56, 2.05), (2.58, 0.42), (2.26, 0.42), (2.16, 0.70), (1.94, 0.82), (1.62, 0.82), (1.40, 0.70), (1.30, 0.42), (-1.30, 0.42), (-1.40, 0.70), (-1.62, 0.82), (-1.94, 0.82), (-2.16, 0.70), (-2.26, 0.42)]
        # the back is open: side panels, roof and floor instead of a solid block behind the cab
        cab = [p for p in prof if p[0] <= -0.6 or False]; cab = [(-2.55, 0.42), (-2.58, 0.86), (-2.42, 1.10), (-1.62, 1.24), (-1.12, 1.98), (-0.95, 2.12), (-0.55, 2.13), (-0.55, 0.42), (-1.30, 0.42), (-1.40, 0.70), (-1.62, 0.82), (-1.94, 0.82), (-2.16, 0.70), (-2.26, 0.42)]
        k.prism(g, P, cab, "zy", -W, W, b=0.02)
        side = [(-0.55, 0.42), (-0.55, 2.13), (2.5, 2.16), (2.56, 2.05), (2.58, 0.42), (2.26, 0.42), (2.16, 0.70), (1.94, 0.82), (1.62, 0.82), (1.40, 0.70), (1.30, 0.42)]
        for s in (-1, 1): k.prism(g, P, side, "zy", *sorted((s * W, s * (W - 0.05))), b=0.012)
        k.box(g, P, (-W + 0.02, 2.08, -0.56), (W - 0.02, 2.17, 2.52), b=0.015); k.box(g, "steel_scratched", (-W + 0.05, 0.50, -0.56), (W - 0.05, 0.56, 2.56), b=0.003); k.box(g, "metal_painted_white", (-W + 0.05, 0.56, -0.57), (W - 0.05, 2.08, -0.545), b=0)
        for s in (-1, 1): k.box(g, "w17_red", (s * W - 0.0035, 1.02, -1.55), (s * W + 0.0035, 1.17, 2.5), b=0.0); k.box(D_, "w17_frost", (s * W - 0.004, 1.36, 0.1), (s * W + 0.004, 1.86, 1.6), b=0.002); k.box(D_, "plastic_black", (s * (W + 0.02), 1.30, -1.52), (s * (W + 0.16), 1.50, -1.44), b=0.02); k.box(D_, "steel_brushed", (s * W - 0.012, 1.12, -0.9), (s * W + 0.012, 1.14, -0.76), b=0.004)
        k.box(D_, "plastic_black", (-W - 0.02, 0.40, -2.66), (W + 0.02, 0.58, -2.5), b=0.03); k.box(D_, "plastic_black", (-W - 0.02, 0.38, 2.5), (W + 0.02, 0.52, 2.68), b=0.03); k.box(D_, "plastic_black", (-0.62, 0.66, -2.60), (0.62, 0.90, -2.57), b=0.01)
        for s in (-1, 1): k.box(D_, "w17_red", (s * 0.82 - 0.05, 0.75, 2.57), (s * 0.82 + 0.05, 1.05, 2.595), b=0.006)
        k.box(D_, "plastic_black", (-0.62, 2.13, -0.82), (0.62, 2.17, -0.58), b=0.01); [k.box(D_, "w17_beacon", (s * 0.40 - 0.2, 2.17, -0.80), (s * 0.40 + 0.2, 2.30, -0.60), b=0.03) for s in (-1, 1)]; k.box(D_, "plastic_white", (-0.18, 2.17, -0.78), (0.18, 2.27, -0.62), b=0.015)
        for s in (-1, 1):
            with k.at((s * W, 0, 2.57), s * 108): k.box(g, P, (min(0, -s * 0.94), 0.52, -0.045), (max(0, -s * 0.94), 2.08, 0.0), b=0.012); k.box(D_, "w17_frost", (min(-s * 0.16, -s * 0.78), 1.36, -0.049), (max(-s * 0.16, -s * 0.78), 1.86, 0.004), b=0.002); [k.tube(D_, "rubber_black", [(-s * a, y, zz) for a, y in ((0.16, 1.36), (0.78, 1.36), (0.78, 1.86), (0.16, 1.86))], 0.011, 6, closed=True) for zz in (-0.046, 0.001)]; k.box(D_, "steel_brushed", (min(-s * 0.90, -s * 0.76), 1.08, 0.0), (max(-s * 0.90, -s * 0.76), 1.105, 0.03), b=0.006)
        ambulance_fittings(k, D_, W); k.box(D_, "leather_black", (0.48, 0.56, -0.4), (0.88, 0.98, 1.5), b=0.03); k.box(D_, "metal_painted_white", (-0.90, 0.56, -0.4), (-0.52, 1.5, 0.5), b=0.01); k.tube(D_, "steel_black", [(-0.519, 0.60, 0.05), (-0.519, 1.46, 0.05)], 0.003, 5); k.tube(D_, "steel_black", [(-0.519, 1.02, -0.38), (-0.519, 1.02, 0.48)], 0.003, 5)
        for xx in (-0.42, 0.42): k.tube(D_, "steel_brushed", [(xx, 2.08, -0.35), (xx, 2.02, -0.33), (xx, 2.02, 2.20), (xx, 2.08, 2.22)], 0.012, 8)
        k.solid((-W, 0.35, -2.58), (W, 1.24, -0.55), "metal"); k.solid((-W, 1.24, -1.62), (W, 2.13, -0.55), "metal", True); k.solid((-W, 0.35, -0.55), (-W + 0.05, 2.16, 2.55), "metal", True); k.solid((W - 0.05, 0.35, -0.55), (W, 2.16, 2.55), "metal", True); k.solid((-W, 2.08, -0.55), (W, 2.17, 2.52), "metal"); k.solid((-W, 0.0, -0.55), (W, 0.56, 2.55), "metal")
        for s in (-1, 1): sign(k, "van_side", *k.world((s * W, 0.755, 0.36)), yaw - 90 * s, 1.56, 0.39, depth=0.0); sign(k, "van_plate", *k.world((0, 0.485, s * 2.665 if s < 0 else 2.682)), yaw + 90 + 90 * s, 0.32, 0.16, depth=0.006)
    k.group_texel[g + "~"] = 0.1


def build(k):
    for f in (ground_lights, upper_lights, low_lights, outside_lights, equipment_lights, signs_lit, damage, structure, pipe_ends, joinery, canopy, dock): f(k)
    exam_lamp(k, "exam3", 5.15, 18.5, 60, (3.6, 0.9, 19.2)); radio(k, "staff", 49.72, 0.92, 11.0, FW)
    box_wall(k, "records", "x", 13.7, -1, 52.8, 57.2, 0.12, 6, 3); box_wall(k, "records", "z", 57.7, -1, 8.95, 12.6, 0.12, 6, 8); box_wall(k, "store", "z", 11.4, 1, 17.2, 23.6, B + 0.12, 6, 5)
    ambulance(k, "ambulance", 5.2, 3.9, 96)
