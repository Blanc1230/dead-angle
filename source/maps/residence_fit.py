"""THE RESIDENCE, fit-out: joinery, fireplace, kitchen, garden, courtyard, terrace and every light source."""
import math, random
from archparts import *
from residence_shell import U, B, CB, CS, CF, WP, WF, PW, PWH, MD, PV

LED = "arch_led_warm"


def trough(k, g, x0, z0, x1, z1, y0, y1, led, energy, temp=2700, mat=PWH):
    """Light trough above a ceiling slot (cut the slot with ceil_holes); led = side N/S/E/W carrying the hidden strip."""
    for ax, at, s, a, b in (("x", z0, 1, x0, x1), ("x", z1, -1, x0, x1), ("z", x0, 1, z0, z1), ("z", x1, -1, z0, z1)): k.face(g, mat, ax, at, s, a, b, y0, y1, solid=False)
    c = k.chart(g, x1 - x0, z1 - z0); P = [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)]; k.poly(g, mat, P, (0, -1, 0), [(p[0], p[2]) for p in P], c, [(p[0] - x0, p[2] - z0) for p in P])
    y = y0 + 0.07
    p0, p1, f = {"S": ((x0 + 0.05, y, z1 - 0.012), (x1 - 0.05, y, z1 - 0.012), (0, -0.55, -1)), "N": ((x0 + 0.05, y, z0 + 0.012), (x1 - 0.05, y, z0 + 0.012), (0, -0.55, 1)), "E": ((x1 - 0.012, y, z0 + 0.05), (x1 - 0.012, y, z1 - 0.05), (-1, -0.55, 0)), "W": ((x0 + 0.012, y, z0 + 0.05), (x0 + 0.012, y, z1 - 0.05), (1, -0.55, 0))}[led]
    strip(k, g, p0, p1, f, energy, temp, rng=4.5)


def hall(k):
    k.linings[("hall", "x", 1)] = 0.022
    panels(k, "hall", "x", 4.4, 1, 11.2, 20.8, 0, 2.7, 0.62, cuts=[(11.87, 12.93, 2.13), (14.67, 15.73, 2.13), (18.37, 19.43, 2.13)])
    trough(k, "hall", 11.2, 4.4, 20.8, 4.62, 2.7, 2.95, "S", 6.0)
    # stone bench under the garden glass and a floating console
    k.box("hall", MD, (13.4, 0.0, 9.5), (14.9, 0.4, 9.86), b=0.004, skip="-y", solid=True); k.box("hall", WP, (16.4, 0.72, 4.43), (18.1, 0.78, 4.78), b=0.003, grain="x", solid=True); k.box("hall", WP, (16.4, 0.58, 4.43), (18.1, 0.72, 4.76), b=0.002, grain="x")
    downlight(k, "hall", (12.0, 2.7, 6.2), 4.2, angle=46, mode="hero", switch="hall", name="entry"); downlight(k, "hall", (17.25, 2.7, 5.1), 1.6, angle=26); downlight(k, "hall", (13.8, 2.7, 5.05), 2.2, angle=40)
    # picture light on the large canvas, a second pool by the garden leaf and a line under the bench: whoever crosses the hall passes in front of a lit wall
    downlight(k, "hall", (12.05, 2.7, 8.75), 3.6, angle=34, dir=(-0.62, -1, 0)); downlight(k, "hall", (17.75, 2.7, 9.1), 2.6, angle=42); strip(k, "hall", (13.45, 0.035, 9.49), (14.85, 0.035, 9.49), (0, -0.25, -1), 0.7, temp=2600, rng=3)
    downlight(k, "hall", (20.05, 2.7, 8.2), 2.6, angle=40, dir=(0.55, -1, 0)); downlight(k, "c3", (28.05, 2.35, 7.25), 1.8, angle=40, dir=(0.45, -1, 0)); downlight(k, "c3", (22.2, 2.35, 7.25), 1.6, angle=44); downlight(k, "wardrobe", (21.95, 5.9, 12.7), 2.2, angle=44, dir=(-0.35, -1, 0))
    light(k, "omni", (2.0, 1.9, 9.6), 0.8, 2700, rng=4.5, mode="bake"); downlight(k, "c1", (12.07, 2.4, 12.4), 2.6, angle=44); downlight(k, "hall", (19.9, 2.7, 6.0), 3.0, angle=44, mode="hero", switch="hall", fade=0.6); downlight(k, "hall", (14.15, 2.7, 9.0), 2.8, angle=42, mode="hero", switch="hall", fade=0.6); downlight(k, "c2", (19.95, 2.4, 14.6), 1.7, angle=40)
    # both garden passages: a line in the skirting on the closed side and a light on each picture
    for z0, z1 in ((10.2, 12.8), (14.35, 15.9)): strip(k, "c2", (20.74, 0.05, z0), (20.74, 0.05, z1), (-0.55, 0.05, 0), 0.32 * (z1 - z0), temp=2500, rng=3)
    for z0, z1 in ((9.98, 10.72), (12.5, 13.15)): strip(k, "c1", (11.26, 0.05, z0), (11.26, 0.05, z1), (0.55, 0.05, 0), 0.42 * (z1 - z0), temp=2500, rng=3)
    downlight(k, "c1", (11.95, 2.4, 10.38), 2.4, angle=32, dir=(-0.55, -1, 0)); downlight(k, "c2", (20.05, 2.4, 11.71), 2.2, angle=48, dir=(0.5, -1, 0))


def fireplace(k):
    """Double-sided hearth block carrying the gallery: the library is seen through the fire."""
    x0, x1, z0, z1, a0, a1, y0, y1 = 4.9, 8.5, 12.32, 13.06, 5.7, 7.7, 0.36, 0.86
    k.box("snug", CS, (x0, 0, z0), (a0, 2.6, z1), b=0.006, skip="-y+y", solid=True, occlude=True); k.box("snug", CS, (a1, 0, z0), (x1, 2.6, z1), b=0.006, skip="-y+y", solid=True, occlude=True)
    k.box("snug", CS, (a0, 0, z0), (a1, y0, z1), b=0.006, skip="-y-x+x", solid=True); k.box("snug", CS, (a0, y1, z0), (a1, 2.6, z1), b=0.006, skip="+y-x+x", solid=True, occlude=True)
    t = 0.006
    for lo, hi, s in (((a0, y0, z0 + 0.03), (a0 + t, y1, z1 - 0.03), "-x"), ((a1 - t, y0, z0 + 0.03), (a1, y1, z1 - 0.03), "+x"), ((a0, y1 - t, z0 + 0.03), (a1, y1, z1 - 0.03), "+y"), ((a0, y0, z0 + 0.03), (a1, y0 + t, z1 - 0.03), "-y")): k.box("snug", "steel_black", lo, hi, b=0, skip=s)
    k.box("snug", "steel_black", (a0 + 0.15, y0, 12.58), (a1 - 0.15, y0 + 0.05, 12.8), b=0.002, skip="-y"); k.box("snug", "gravel", (a0 + 0.17, y0 + 0.05, 12.6), (a1 - 0.17, y0 + 0.062, 12.78), b=0, skip="-y")
    k.box("living", MD, (x0 - 0.3, 0, z1), (x1 + 0.3, 0.05, z1 + 0.62), b=0.004, skip="-y-z", solid=True)
    k.ent("fires", pos=[(a0 + a1) / 2, y0 + 0.06, 12.69], width=a1 - a0 - 0.4, height=0.24)
    light(k, "omni", ((a0 + a1) / 2, y0 + 0.24, 12.69), 1.5, color=[1.0, 0.56, 0.24], rng=6.5, mode="hero", fx="fire", name="fire", soft=0.12, spec=0.0, split=0.45)


def library(k):
    panels(k, "snug", "z", 0.4, 1, 8.6, 13.2, 0, 2.6, 0.77)
    b = shelves(k, "snug", "x", 8.6, 1, 0.42, 2.98, 0, 2.6, 0.36, 3, 6, back="steel_black"); b2 = shelves(k, "snug", "x", 8.6, 1, 8.22, 10.9, 0, 2.6, 0.36, 3, 6, back="steel_black")
    for q in b: k.ent("shelf_bays", room="snug", axis="x", at=8.6, sign=1, a0=q[0], a1=q[1], y=q[2], h=q[3], depth=0.36)
    for q in b2: k.ent("shelf_bays", room="snug", axis="x", at=8.6, sign=1, a0=q[0], a1=q[1], y=q[2], h=q[3], depth=0.36)
    k.box("snug", WP, (2.98, 0, 8.6), (8.22, 0.42, 9.2), b=0.004, skip="-y-z-x+x", grain="x", solid=True)       # long window seat under the slot window
    k.box("snug", "leather_brown", (3.02, 0.42, 8.63), (8.18, 0.52, 9.18), b=0.02, skip="-y")
    for q in (b[8], b2[6]): strip(k, "snug", (q[0] + 0.02, q[2] + q[3] - 0.012, 8.6 + 0.3), (q[1] - 0.02, q[2] + q[3] - 0.012, 8.6 + 0.3), (0, -1, -0.5), 0.32, width=0.012, rng=1.6)
    # gallery: book wall and a wall wash that reads from the living room as a warm band
    b = shelves(k, "gallery", "x", 8.6, 1, 0.42, 3.2, U, U + 2.55, 0.34, 3, 6, back=WP)
    for q in b: k.ent("shelf_bays", room="gallery", axis="x", at=8.6, sign=1, a0=q[0], a1=q[1], y=q[2], h=q[3], depth=0.34)
    k.box("gallery", WP, (3.4, U + 0.55, 8.6), (10.6, U + 0.6, 9.05), b=0.003, skip="-z", grain="x", solid=True); k.box("gallery", WP, (3.4, U + 0.33, 8.6), (10.6, U + 0.55, 9.03), b=0.002, skip="-z+y", grain="x")
    k.box("gallery", CS, (0.4, 6.18, 8.6), (12.94, 6.24, 8.92), b=0.004, skip="-z-x+x", solid=False)
    strip(k, "gallery", (0.5, 6.25, 8.7), (12.8, 6.25, 8.7), (0, 1, 0.25), 3.4, rng=6.0, area=0.12); strip(k, "gallery", (0.5, 6.17, 8.75), (12.8, 6.17, 8.75), (0, -1, -0.12), 2.6, rng=4.0, area=0.1)


def living(k):
    # recessed handrail light in the west wall, low light at the foot of the glass wall, two ceiling pins on the hearth
    for i in range(3, 20, 3): z = 18.52 - 0.28 * i + 0.14; k.box("living", "steel_black", (0.4, 0.17 * i + 0.22, z - 0.09), (0.404, 0.17 * i + 0.28, z + 0.09), b=0, skip="-x"); k.box("living", LED, (0.404, 0.17 * i + 0.235, z - 0.075), (0.4055, 0.17 * i + 0.265, z + 0.075), b=0, skip="-x"); light(k, "spot", (0.44, 0.17 * i + 0.25, z), 0.30, 2600, dir=(1, -0.85, 0), rng=2.4, angle=62)
    downlight(k, "living", (6.7, 6.6, 14.3), 5.0, angle=20, r=0.05, rng=9.0, dir=(0, -1, -0.12)); downlight(k, "living", (11.6, 6.6, 18.9), 5.5, angle=20, r=0.05, rng=9.0, dir=(0.32, -1, 0))


def kitchen(k):
    slats(k, "dining", "x", 13.2, 21.0, 16.9, 21.0, 2.9, pitch=0.11, w=0.04, h=0.09)
    # run of tall units: x 22.6..30.7 on the north wall, niche with worktop between
    g, z0, z1 = "kitchen", 16.06, 16.68; k.box(g, WP, (22.6, 0.1, z0), (23.25, 2.5, z1 - 0.022), b=0.003, skip="-z-y", solid=True); k.box(g, WP, (24.0, 0.1, z0), (25.3, 2.5, z1 - 0.022), b=0.003, skip="-z-y", solid=True); k.box(g, WP, (28.7, 0.1, z0), (30.7, 2.5, z1 - 0.022), b=0.003, skip="-z-y", solid=True); k.box(g, CS, (22.6, 2.5, z0), (30.7, 2.9, z1), b=0.003, skip="-z+y")
    [k.box(g, "steel_black", (p, 0, z0), (q, 0.1, z1 - 0.07), b=0, skip="-y-z+y") for p, q in ((22.6, 23.25), (24.0, 30.7))]; k.solid((25.3, 0, z0), (28.7, 0.92, z1), "stone")
    fronts(k, g, "x", z1 - 0.022, 1, [22.6, 23.25], [0.1, 0.9, 2.5]); fronts(k, g, "x", z1 - 0.022, 1, [24.0, 24.65, 25.3], [0.1, 2.5])
    fronts(k, g, "x", z1 - 0.022, 1, [28.7, 29.37, 30.03, 30.7], [0.1, 2.5]); fronts(k, g, "x", z1 - 0.022, 1, [25.3, 26.15, 27.0, 27.85, 28.7], [0.1, 0.36, 0.62, 0.88], pull={(1, 1): 0.36})
    k.box(g, WP, (25.3, 0.1, z0), (28.7, 0.88, z1 - 0.024), b=0, skip="-z-y-x+x", grain="x"); k.box(g, MD, (25.3, 0.88, z0), (28.7, 0.92, z1 + 0.01), b=0.003, skip="-z-x+x"); k.box(g, MD, (25.3, 0.92, z0), (28.7, 1.5, z0 + 0.012), b=0, skip="-z-y-x+x")
    k.box(g, WP, (25.3, 1.5, z0), (28.7, 2.5, z0 + 0.36), b=0.002, skip="-z-x+x+y", grain="x"); fronts(k, g, "x", z0 + 0.36, 1, [25.3, 26.15, 27.0, 27.85, 28.7], [1.5, 2.5])
    strip(k, g, (25.4, 1.488, z0 + 0.3), (28.6, 1.488, z0 + 0.3), (0, -1, -0.15), 1.8, 2900, rng=3.0, area=0.08)
    # drawer that was pulled out: a real box behind the front
    k.box(g, "oak_light", (26.17, 0.40, z1 - 0.02), (26.98, 0.415, z1 + 0.34), b=0.001); [k.box(g, "oak_light", (x, 0.40, z1 - 0.02), (x + 0.014, 0.56, z1 + 0.34), b=0.001) for x in (26.17, 26.966)]
    # refrigerator left standing open in its niche: the only neutral light in a warm house
    a, b = 23.25, 24.0; k.box(g, WP, (a, 2.03, z0), (b, 2.5, z1), b=0.002, skip="-z-x+x+y", grain="x"); [k.box(g, WP, (x, 0.0, z0), (x + 0.06, 2.03, z1), b=0.002, skip="-z-y+y", grain="y", solid=True) for x in (a, b - 0.06)]
    c = (a + b) / 2; k.ent("props", id="fridge_open", pos=[c, 0, z0 + 0.35], yaw=180)
    light(k, "spot", (c, 1.86, z1 + 0.0), 3.0, 4300, dir=(0.05, -0.62, 0.72), rng=6.0, angle=64, mode="hero", name="fridge", soft=0.14, spec=0.08); light(k, "area", (c, 1.25, z1 + 0.03), 1.2, 4300, dir=(0.1, -0.1, 1), rng=4.5, size=[0.5, 1.5], mode="bake")
    # island: waterfall slab in dark marble, sink and hob
    x0, x1, i0, i1 = 23.7, 27.5, 18.35, 19.45; k.box(g, MD, (x0, 0.88, i0), (x1, 0.92, i1), b=0.003, skip=""); k.box(g, MD, (x0, 0, i0), (x0 + 0.04, 0.88, i1), b=0.003, skip="-y+y"); k.box(g, MD, (x1 - 0.04, 0, i0), (x1, 0.88, i1), b=0.003, skip="-y+y")
    k.box(g, "steel_black", (x0 + 0.04, 0, i0 + 0.09), (x1 - 0.04, 0.1, i1 - 0.35), b=0, skip="-y+y-x+x"); k.box(g, WP, (x0 + 0.04, 0.1, i0 + 0.03), (x1 - 0.04, 0.88, i1 - 0.32), b=0, skip="+y-x+x", grain="y"); xs = [x0 + 0.04 + (x1 - x0 - 0.08) * i / 5 for i in range(6)]
    fronts(k, g, "x", i0 + 0.03, -1, xs, [0.1, 0.36, 0.62, 0.88], pull={(3, 2): 0.0}); fronts(k, g, "x", i1 - 0.32, 1, xs, [0.1, 0.88]); k.solid((x0, 0, i0), (x1, 0.92, i1), "stone", True)
    sink(k, g, 24.6, 18.86, 0.62, 0.42); k.box(g, "arch_hob", (25.9, 0.92, 18.6), (26.7, 0.926, 19.12), b=0.002, skip="-y")
    for i, (dx, dz) in enumerate(((0.2, 0.15), (0.6, 0.15), (0.2, 0.37), (0.6, 0.37))): k.lathe(g + "~", "plastic_grey", (25.9 + dx, 0.9262, 18.6 + dz), [(0.085, 0), (0.083, 0.0004), (0.081, 0)], 28)
    k.box(g, "steel_black", (25.5, 2.0, 18.62), (27.1, 2.06, 19.18), b=0.003, solid=False); [k.tube(g + "~", "steel_black", [(x, 2.06, 18.9), (x, 2.9, 18.9)], 0.006, 6) for x in (25.7, 26.9)]
    for x in (25.75, 26.85): k.lathe(g, LED, (x, 1.999, 18.9), [(0.03, 0), (0, 0)], 16); light(k, "spot", (x, 1.97, 18.9), 1.9, 2800, rng=5, angle=52, mode="hero" if x < 26 else "bake", switch="kitchen" if x < 26 else "", name="hood")
    # only the first of the two hood lamps hangs on the wall switch: its own disc lies over the baked one and goes dark with it. The second burns on;
    # its baked light does not reach the loose things below it, a live lamp for them alone does (see residence_extra)
    k.lathe("led_kitchen~", LED, (25.75, 1.998, 18.9), [(0, 0), (0.031, 0)], 16); light(k, "spot", (26.85, 1.97, 18.9), 1.9, 2800, rng=5, angle=52, mode="live", name="things_hood", shadow=False, spec=0.1)
    # pendant over the table: a 2.6 m black bar with a warm line that always burns, and two spots in it on the wall switch
    k.box("dining", "steel_black", (15.6, 1.62, 18.87), (18.2, 1.66, 18.93), b=0.004); k.box("dining", LED, (15.63, 1.6185, 18.882), (18.17, 1.62, 18.918), b=0, skip="+y"); [k.tube("dining~", "steel_black", [(x, 1.66, 18.9), (x, 2.82, 18.9)], 0.0025, 5) for x in (15.8, 18.0)]
    for x in (16.1, 17.7): light(k, "spot", (x, 1.6, 18.9), 2.2, 2700, rng=5.5, angle=70, mode="hero", switch="dining", name="pendant", soft=0.3, split=0.5, spec=0.04)
    for x in (16.1, 17.7): k.lathe("dining~", "steel_black", (x, 1.62, 18.9), [(0.023, -0.062), (0.023, 0.0)], 20, texel=0.1); k.lathe("led_dining~", LED, (x, 1.558, 18.9), [(0.0, -0.014), (0.017, -0.014), (0.021, -0.010), (0.021, 0.0)], 20, texel=0.05)
    for x in (16.3, 17.5): light(k, "spot", (x, 1.6, 18.9), 0.8, 2700, rng=3.0, angle=75, mode="live", name="things_line", shadow=False, spec=0.0)        # the light of the line for the loose things on the table
    light(k, "area", (16.9, 1.60, 18.9), 1.4, 2700, rng=6.0, size=[2.5, 0.05], mode="bake", up=[0, 0, 1]); light(k, "area", (16.9, 1.68, 18.9), 0.7, 2700, dir=(0, 1, 0), rng=3.0, size=[2.5, 0.05], mode="bake", up=[0, 0, 1])
    # low sideboard under the ribbon window
    k.box(g, WP, (21.9, 0.12, 21.3), (27.3, 0.8, 21.838), b=0.003, skip="+z+y", grain="x"); k.box(g, MD, (21.86, 0.8, 21.27), (27.34, 0.84, 21.86), b=0.003, skip="+z"); fronts(k, g, "x", 21.3, -1, [21.9 + 0.9 * i for i in range(7)], [0.12, 0.8]); k.box(g, "steel_black", (21.95, 0, 21.4), (27.25, 0.12, 21.86), b=0, skip="-y+y+z"); k.solid((21.86, 0, 21.27), (27.34, 0.84, 21.86), "wood")


def sink(k, g, x, z, w, d, y=0.92, depth=0.2, mat="steel_brushed"):
    x0, x1, z0, z1 = x - w / 2, x + w / 2, z - d / 2, z + d / 2; e = 0.0008                       # drawn as a recessed look: black mouth and steel rim, 1 mm above the slab
    k.box(g, mat, (x0, y, z0), (x1, y + e * 2, z1), b=0.0004, skip="-y"); k.box(g, "arch_sink_well", (x0 + 0.012, y + e * 2, z0 + 0.012), (x1 - 0.012, y + e * 2.4, z1 - 0.012), b=0, skip="-y")
    p = [(x, y, z0 - 0.06), (x, y + 0.30, z0 - 0.06)] + [(x, y + 0.30 + 0.07 * math.sin(t), z0 - 0.06 + 0.07 - 0.07 * math.cos(t)) for t in (0.5, 1.0, 1.57, 2.1, 2.7)] + [(x, y + 0.27, z0 + 0.08)]; k.tube(g + "~", "steel_brushed", p, 0.011, 12); k.lathe(g + "~", "steel_brushed", (x, y, z0 - 0.06), [(0.024, 0), (0.024, 0.03), (0.02, 0.034), (0.011, 0.036)], 20); k.tube(g + "~", "steel_brushed", [(x + 0.02, y + 0.06, z0 - 0.06), (x + 0.09, y + 0.075, z0 - 0.06)], 0.006, 8)


def garden(k):
    k.group_texel["garden"] = 0.04; g = "garden"; x0, z0, x1, z1 = 13.06, 10.06, 18.94, 15.94; ch = k.chart(g, x1 - x0, z1 - z0); N = 28; rnd = random.Random(4)
    path = ((15.5, 10.55, 1.0, 0.72, 0), (14.95, 11.4, 0.95, 0.7, 6), (14.3, 12.25, 0.9, 0.75, -5), (14.0, 13.15, 0.95, 0.72, 4), (13.85, 14.05, 0.9, 0.72, -3), (13.6, 14.95, 0.98, 0.82, 2))
    def hgt(x, z):
        near = min(math.hypot(x - s[0], z - s[1]) for s in path); h = raw(x, z); return h + (min(h, -0.045) - h) * min(1.0, max(0.0, (1.25 - near) / 0.45))
    def raw(x, z):
        d = math.hypot(x - 15.6, z - 13.3); e = min(x - x0, x1 - x, z - z0, z1 - z); m = min(1, max(0, e / 0.7)); return -0.07 + m * (0.20 * math.exp(-(d / 1.5) ** 2) + 0.03 * math.sin(x * 2.3 + z) + 0.02 * math.sin(z * 4.1 - x * 1.7))
    def nrm(x, z): e = 0.05; n = [-(hgt(x + e, z) - hgt(x - e, z)) / (2 * e), 1, -(hgt(x, z + e) - hgt(x, z - e)) / (2 * e)]; l = math.sqrt(sum(v * v for v in n)); return [v / l for v in n]
    for i in range(N):
        for j in range(N):
            c = [(x0 + (x1 - x0) * a / N, z0 + (z1 - z0) * b / N) for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]; k.poly(g, "arch_garden_ground", [(x, hgt(x, z), z) for x, z in c], [nrm(x, z) for x, z in c], c, ch, [(x - x0, z - z0) for x, z in c])
    k.solid((x0, -0.25, z0), (x1, -0.03, z1), "soil", kind="floor"); k.hull([(15.6 + 0.9 * math.cos(t), y, 13.3 + 0.9 * math.sin(t)) for t in (0, 1.05, 2.1, 3.14, 4.2, 5.2) for y in (-0.03, 0.1)], "soil")
    # stepping stones joining the two open leaves (hall side x 15.5, living side z 15.1)
    for x, z, w, d, a in path:
        with k.at((x, 0, z), yaw=a): k.box(g, "paving_wet", (-w / 2, -0.12, -d / 2), (w / 2, 0.0, d / 2), b=0.008, skip="-y")
    k.solid((13.06, -0.2, 10.06), (15.2, -0.005, 15.5), "stone", kind="floor"); k.solid((15.0, -0.2, 10.06), (16.1, -0.005, 11.0), "stone", kind="floor")
    k.ent("trees", kind="maple", pos=[15.7, 0.1, 13.3], yaw=20, scale=1.0); k.hull([(15.7 + 0.13 * math.cos(t), y, 13.3 + 0.13 * math.sin(t)) for t in (0, 1.57, 3.14, 4.71) for y in (0, 2.4)], "wood")
    for i in range(34):
        x, z = rnd.uniform(x0 + 0.3, x1 - 0.3), rnd.uniform(z0 + 0.3, z1 - 0.3)
        if x < 15.3 + (0.8 if z < 11.2 else -0.35) and z < 15.5: continue
        k.ent("plants", kind=rnd.choice(["fern", "fern", "grass", "grass", "hosta"]), pos=[x, hgt(x, z), z], yaw=rnd.uniform(0, 360), scale=rnd.uniform(0.75, 1.25))
    for x, z, r in ((16.75, 12.1, 0.42), (17.25, 12.55, 0.30), (15.35, 14.75, 0.42), (18.1, 14.7, 0.40)): k.ent("boulders", pos=[x, hgt(x, z) - 0.06, z], r=r, yaw=x * 77 % 360); k.solid((x - r * 0.75, -0.1, z - r * 0.75), (x + r * 0.75, max(0.34, r * 0.9), z + r * 0.75), "stone")
    # low path lights that let the moss and the stones read
    for x, z, dx, dz in ((15.05, 10.95, 0.5, 0.5), (14.35, 13.15, 0.7, 0.1), (17.9, 15.3, -0.5, -0.5), (18.35, 11.2, -0.6, 0.35)):
        k.box(g, "steel_black", (x - 0.03, -0.1, z - 0.03), (x + 0.03, 0.42, z + 0.03), b=0.003, skip="-y"); k.box(g, "steel_black", (x - 0.06, 0.42, z - 0.06), (x + 0.06, 0.445, z + 0.06), b=0.003); k.box(g, LED, (x - 0.045, 0.418, z - 0.045), (x + 0.045, 0.42, z + 0.045), b=0, skip="+y"); light(k, "spot", (x + dx * 0.07, 0.41, z + dz * 0.07), 0.8, 2700, dir=(dx * 0.75, -1, dz * 0.75), rng=3.2, angle=72)
    # uplights: the tree is the lantern of the house
    for x, z, e, dx, dz in ((14.85, 12.55, 9.0, 0.32, 0.30), (16.65, 14.2, 7.5, -0.34, -0.3)): k.lathe(g, "steel_black", (x, hgt(x, z), z), [(0.05, 0), (0.05, 0.09), (0.04, 0.095)], 16); k.lathe(g, LED, (x, hgt(x, z) + 0.093, z), [(0.04, 0), (0, 0)], 14); light(k, "spot", (x, hgt(x, z) + 0.14, z), e, 2900, dir=(dx, 1, dz), rng=9, angle=42, mode="hero" if e > 4.5 else "bake", name="tree", vol=1.0)


def court(k):
    g = "court"; k.group_texel[g] = 0.06
    k.box(g, CS, (8.3, 2.78, 0.4), (10.8, 3.05, 8.2), b=0.006, skip="+x-z+z", solid=True, occlude=True)                     # low canopy that compresses the arrival
    k.box(g, CS, (8.45, -0.03, 3.3), (8.75, 2.78, 3.6), b=0.006, skip="-y+y", solid=True)
    k.box(g, CB, (3.0, -0.03, 4.9), (7.2, 0.42, 5.2), b=0.006, skip="-y", solid=True); k.box(g, CB, (3.0, -0.03, 7.6), (7.2, 0.42, 7.9), b=0.006, skip="-y", solid=True); k.box(g, CB, (3.0, -0.03, 5.2), (3.3, 0.42, 7.6), b=0.006, skip="-y-z+z", solid=True); k.box(g, CB, (6.9, -0.03, 5.2), (7.2, 0.42, 7.6), b=0.006, skip="-y-z+z", solid=True)
    P = [(3.3, 0.34, 5.2), (6.9, 0.34, 5.2), (6.9, 0.34, 7.6), (3.3, 0.34, 7.6)]; k.poly(g + "~", "arch_pool", P, (0, 1, 0), [(p[0], p[2]) for p in P], -1, [(0, 0)] * 4); k.solid((3.3, -0.03, 5.2), (6.9, 0.3, 7.6), "wet")
    k.box(g, CS, (9.2, -0.03, 5.2), (10.8, 0.0, 7.2), b=0.004, skip="-y+x", solid=True)
    k.opening("x", 0.2, 2.2, 1.5, -0.05, 2.25, reach=0.4, reveal=CS, kind="gate", rooms=["court", "road"])
    downlight(k, g, (10.0, 2.78, 6.2), 3.6, angle=46, mode="hero", name="porch", vol=2.5); downlight(k, g, (10.0, 2.78, 2.0), 1.2, angle=44)
    strip(k, g, (3.05, 0.02, 4.885), (7.15, 0.02, 4.885), (0, -0.25, -1), 1.3, temp=2600, rng=3.5)
    for z in (1.6, 4.4): k.box(g, "steel_black", (0.4, 1.9, z - 0.05), (0.47, 2.12, z + 0.05), b=0.003, skip="-x"); k.box(g, LED, (0.41, 1.898, z - 0.035), (0.46, 1.9, z + 0.035), b=0, skip="+y"); light(k, "spot", (0.46, 1.88, z), 2.4, 2700, dir=(0.12, -1, 0), rng=4.5, angle=48)


def terrace(k):
    g = "terrace"; k.group_texel[g] = 0.08; y = -0.02
    k.rooms[g] = dict(id=g, x0=0.0, z0=22.26, x1=34.0, z1=27.0, y0=y, y1=6.0, floor=PV, ceil=None, ext=True, fh=[(1.6, 23.7, 12.2, 26.2)], ch=[], meta=dict(reverb="exterior", name="ROOM_RESIDENCE_TERRACE", light=0.22))
    P = [(1.6, y - 0.06, 23.7), (12.2, y - 0.06, 23.7), (12.2, y - 0.06, 26.2), (1.6, y - 0.06, 26.2)]; k.poly(g + "~", "arch_pool", P, (0, 1, 0), [(p[0], p[2]) for p in P], -1, [(0, 0)] * 4); k.solid((1.6, -0.5, 23.7), (12.2, y - 0.09, 26.2), "wet", kind="floor")
    for ax, at, s, a, b in (("x", 23.7, 1, 1.6, 12.2), ("x", 26.2, -1, 1.6, 12.2), ("z", 1.6, 1, 23.7, 26.2), ("z", 12.2, -1, 23.7, 26.2)): k.face(g, CS, ax, at, s, a, b, -0.4, y, solid=False)
    strip(k, g, (1.8, y - 0.03, 23.704), (12.0, y - 0.03, 23.704), (0, -0.35, 1), 2.2, temp=3000, rng=4.0, width=0.014, area=0.05, push=0.02)
    k.box(g, CB, (0, B - 2.0, 26.7), (30.6, 0.5, 27.0), b=0.008, skip="-y", solid=True); k.box(g, CB, (33.7, B - 0.2, 22.26), (34.0, y - 0.004, 27.0), b=0, skip="-y+y-x", solid=True); k.box(g, CB, (-0.3, -0.4, 22.26), (0.0, 2.6, 27.0), b=0.008, skip="-y-z", solid=True)
    k.box(g, CS, (13.0, y, 24.2), (16.4, 0.42, 24.9), b=0.008, skip="-y", solid=True); strip(k, g, (13.1, 0.03, 24.185), (16.3, 0.03, 24.185), (0, -0.3, -1), 0.5, temp=2600, rng=3)
    # steps from the terrace down to the forecourt, along +x
    stair(k, g, "x", 34.0 + 0.28 * 19, -1, 24.0, 26.4, B, 20, mat=CS)
    k.box(g, CB, (34.0, B, 26.4), (39.6, 0.5, 26.7), b=0.008, skip="-y", solid=True); k.box(g, CB, (34.0, B, 23.7), (39.6, 0.5, 24.0), b=0.008, skip="-y", solid=True); k.box(g, CB, (30.6, -0.4, 26.4), (34.0, 0.5, 27.0), b=0.008, skip="-y+x", solid=True); k.box(g, CB, (33.7, -0.4, 22.26), (34.0, 0.5, 23.7), b=0.008, skip="-y-z", solid=True)


def yard(k):
    """Service yard, road strip, drive and forecourt."""
    k.group_texel.update(yard=0.12, road=0.15, forecourt=0.12)
    def zone(i, x0, z0, x1, z1, y, mat, nm, **m): k.rooms[i] = dict(id=i, x0=x0, z0=z0, x1=x1, z1=z1, y0=y, y1=y + 5, floor=mat, ceil=None, ext=True, fh=m.pop("fh", []), ch=[], meta=dict(reverb="exterior", name=nm, light=0.2, **m))
    zone("yard", 29.0, 0.0, 36.0, 7.9, -0.03, PV, "ROOM_RESIDENCE_SERVICE_YARD"); zone("road", -3.0, -6.0, 36.0, 0.0, -0.05, "asphalt_wet", "ROOM_RESIDENCE_ACCESS_ROAD"); zone("forecourt", 34.0, 13.5, 44.0, 27.0, B - 0.02, "asphalt_wet", "ROOM_RESIDENCE_FORECOURT")
    stair(k, "yard", "z", 13.22, -1, 34.3, 35.7, B, 20, mat=CS); k.box("yard", CB, (35.7, B, 7.9), (36.0, 0.95, 13.6), b=0.008, skip="-y", solid=True); k.box("yard", CB, (35.7, -0.4, 0.0), (36.0, 0.95, 7.9), b=0.008, skip="-y+z", solid=True); k.box("yard", CS, (34.0, B, 7.9), (34.3, 0.0, 13.3), b=0.006, skip="-y-x", solid=True)
    k.box("yard", CB, (-3.0, -0.4, -6.4), (36.0, 1.9, -6.0), b=0.008, skip="-y", solid=True); k.box("yard", CB, (-3.4, -0.4, -6.4), (-3.0, 1.9, 0.4), b=0.008, skip="-y", solid=True); k.box("yard", CB, (-3.0, -0.4, 0.0), (0.0, 1.9, 0.4), b=0.008, skip="-y-x+x", solid=True); k.box("yard", CB, (36.0, -0.4, -6.4), (36.4, 1.9, 0.3), b=0.008, skip="-y", solid=True)
    k.box("yard", CB, (36.0, B - 0.2, 13.2), (44.4, 0.4, 13.5), b=0.008, skip="-y-x", solid=True)
    k.box("yard", CB, (44.0, B - 0.2, 13.5), (44.4, 0.0, 27.4), b=0.008, skip="-y", solid=True); k.box("yard", CB, (34.0, B - 0.2, 27.0), (44.0, -1.0, 27.4), b=0.008, skip="-y-x+x", solid=True)
    for x, z, e in ((29.06, 7.25, 1.4),): k.box("yard", "steel_black", (29.0, 2.3, z - 0.12), (29.09, 2.38, z + 0.12), b=0.003, skip="-x"); k.box("yard", LED, (29.01, 2.298, z - 0.1), (29.08, 2.3, z + 0.1), b=0, skip="+y"); light(k, "spot", (29.12, 2.26, z), e, 2800, dir=(0.15, -1, 0), rng=5, angle=58)
    k.box("forecourt", "steel_black", (34.0, B + 2.55, 16.6), (34.09, B + 2.63, 16.9), b=0.003, skip="-x"); k.box("forecourt", LED, (34.01, B + 2.548, 16.62), (34.08, B + 2.55, 16.88), b=0, skip="+y"); light(k, "spot", (34.14, B + 2.5, 16.75), 2.2, 2800, dir=(0.3, -1, 0), rng=7, angle=62)


# rooms with a wall switch, and whether the light is burning when the mission starts
SWITCHED = dict(hall=True, dining=True, kitchen=True, wc=True, cloak=False, archive=False, laundry=True, scullery=False, c3=True, u_e=True, u_s=True, u_n=True, gbath=False, mbath=True, wardrobe=True, guest2=False, b_hall=True, utility=True, storage=False, garage=True)


def media(k):
    """The film was stopped, not finished: the picture stands still and lights the room from in front."""
    g = "media~"; x, y, z, w, h = 26.915, 1.285, 13.35, 0.806, 0.4535; P = [(x, y - h, z - w), (x, y - h, z + w), (x, y + h, z + w), (x, y + h, z - w)]; k.poly(g, "arch_screen_paused", P, (-1, 0, 0), [(0, 1), (1, 1), (1, 0), (0, 0)], -1, [(0, 0)] * 4)
    light(k, "area", (26.88, 1.28, 13.35), 1.5, 6200, dir=(-1, -0.12, 0), rng=7.0, size=[1.5, 0.8], mode="bake", up=[0, 1, 0])
    for zz in (11.2, 15.76):                                          # one dimmed bracket on each long wall, washing the cloth up and down
        s = 1 if zz < 13 else -1; c = 24.2; k.box("media", "steel_black", (c - 0.06, 1.55, min(zz, zz + s * 0.07)), (c + 0.06, 1.85, max(zz, zz + s * 0.07)), b=0.004, skip="-z" if s > 0 else "+z")
        for yy, d in ((1.849, 1), (1.551, -1)): k.box("media", LED, (c - 0.045, yy, min(zz + s * 0.012, zz + s * 0.06)), (c + 0.045, yy + 0.002 * d, max(zz + s * 0.012, zz + s * 0.06)), b=0, skip="-y" if d > 0 else "+y"); light(k, "spot", (c, yy + d * 0.02, zz + s * 0.075), 1.5, 2600, dir=(0, d, -s * 0.06), rng=3.4, angle=58)


def upstairs(k):
    """Calmer finish for the rooms that follow the slice: one or two believable sources each, all on wall switches."""
    y = U
    for g, x, z, h, e in (("u_n", 15.0, 9.2, 5.9, 1.0), ("u_e", 19.95, 13.0, 5.9, 0.9), ("u_s", 21.8, 16.7, 5.9, 1.3), ("gbath", 18.6, 5.2, 6.0, 2.6), ("wardrobe", 24.0, 12.8, 5.9, 3.4), ("mbath", 20.4, 19.0, 6.0, 2.2), ("guest2", 13.4, 5.9, 6.0, 1.6), ("wc", 12.3, 1.6, 2.5, 2.0), ("cloak", 15.2, 2.4, 2.5, 1.4), ("archive", 18.8, 2.0, 2.5, 1.4), ("laundry", 30.0, 9.6, 2.6, 2.0), ("scullery", 30.4, 13.4, 2.6, 1.6), ("c3", 25.0, 7.25, 2.35, 2.0)): downlight(k, g, (x, h, z), e, angle=56, switch=g, mode="hero" if SWITCHED[g] else "live", fade=0.45)
    for g, x, z, h, e in (("b_hall", 16.0, 9.15, B + 2.5, 1.1), ("utility", 17.0, 6.0, B + 2.6, 1.5), ("storage", 16.0, 13.2, B + 2.35, 1.3), ("garage", 24.5, 16.5, B + 2.9, 1.8), ("garage", 30.6, 16.5, B + 2.9, 1.8)):
        k.box(g, "steel_black", (x - 0.6, h - 0.06, z - 0.05), (x + 0.6, h, z + 0.05), b=0.002, skip="+y"); k.box(f"led_{g}~", "arch_led_neutral", (x - 0.58, h - 0.064, z - 0.035), (x + 0.58, h - 0.06, z + 0.035), b=0, skip="+y"); light(k, "omni", (x, h - 0.2, z), e, 3700, rng=9, switch=g, mode="hero" if SWITCHED[g] else "live", soft=0.03, fade=0.6)
    for yy in (0.0, U, B): k.box("stairb", "steel_black", (21.1, yy + 2.0, 10.3), (21.17, yy + 2.3, 10.4), b=0.003, skip="-x"); k.box("stairb", LED, (21.115, yy + 1.998, 10.31), (21.165, yy + 2.0, 10.39), b=0, skip="+y"); light(k, "spot", (21.2, yy + 1.98, 10.35), 1.7, 2700, dir=(0.45, -1, 0), rng=5, angle=72)
    # the half landings of the service stair carry a bracket of their own
    for yy in (1.7, -1.7): k.box("stairb", "steel_black", (26.23, yy + 1.9, 9.5), (26.3, yy + 2.2, 9.7), b=0.003, skip="+x"); k.box("stairb", LED, (26.235, yy + 1.898, 9.52), (26.285, yy + 1.9, 9.68), b=0, skip="+y"); light(k, "spot", (26.2, yy + 1.88, 9.6), 1.5, 2700, dir=(-0.5, -1, 0), rng=5.5, angle=74)
    # facade brackets beside the terrace doors
    for x in (13.5, 21.2, 28.1): k.box("terrace", "steel_black", (x - 0.05, 2.15, 22.26), (x + 0.05, 2.4, 22.34), b=0.003, skip="-z"); k.box("terrace", LED, (x - 0.035, 2.148, 22.275), (x + 0.035, 2.15, 22.33), b=0, skip="+y"); light(k, "spot", (x, 2.12, 22.38), 1.9, 2700, dir=(0, -1, 0.22), rng=5, angle=60)


def glimmer(k):
    """One weak source of its own in the rooms that are black until somebody finds the switch. Live and never baked."""
    def line(g, p0, p1, e, rng, out=0.0):
        lo, hi = [min(a, b) for a, b in zip(p0, p1)], [max(a, b) for a, b in zip(p0, p1)]; k.box(g + "~", "steel_black", [lo[0] - 0.004, lo[1], lo[2] - 0.006], [hi[0] + 0.004, hi[1] + 0.01, hi[2] + 0.006], b=0.001); k.box(g + "~", "arch_led_dim", [lo[0], lo[1] - 0.002, lo[2] - 0.004], [hi[0], hi[1], hi[2] + 0.004], b=0, skip="+y")
        for t in (0.25, 0.75): light(k, "omni", [p0[0] + (p1[0] - p0[0]) * t, p0[1] - 0.05, p0[2] + out], e / 2, 2700, rng=rng, mode="live", soft=0.08, spec=0.1, fade=0.4, name="glimmer")
    line("cloak", (14.3, 1.92, 0.412), (15.7, 1.92, 0.412), 0.12, 3.5, 0.3)                                     # over the coat rail
    light(k, "spot", (16.45, B + 2.08, 10.32), 0.35, 4300, dir=(0.12, -0.5, 1), rng=8.0, angle=62, mode="live", soft=0.05, spec=0.1, fade=0.5, name="glimmer")        # battery lamp in the store, see residence_life
    line("scullery", (27.55, 1.719, 15.09), (28.65, 1.719, 15.09), 0.12, 3.5)                               # under a board of the shelf


def base(k):
    """Basement box walls that no room emits: garage columns and the roller door."""
    for x, z in ((25.4, 14.6), (25.4, 18.6), (29.6, 14.6), (29.6, 18.6)): k.box("garage", CS, (x - 0.2, B, z - 0.2), (x + 0.2, B + 2.9, z + 0.2), b=0.012, skip="-y+y", solid=True)
    n = 10; h = 1.15
    for i in range(6): k.box("garage", "steel_black", (33.72, B + h + i * 0.22, 14.02), (33.76, B + h + (i + 1) * 0.22 - 0.006, 19.48), b=0.004)
    k.solid((33.72, B + h, 14.0), (33.76, B + 2.45, 19.5), "metal")


def build(k):
    for f in (hall, fireplace, library, living, kitchen, garden, court, terrace, yard, media, upstairs, glimmer, base): f(k)
