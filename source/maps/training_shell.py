"""TRAINING, shell: an old press shop with a boarded house inside. Plan and route: docs/maps/training_plan.md
x east, z south. The live house keeps the floor plan of the first test map (x -13..13, z -9..9, centre lines of the
walls at z +-1.1, x -4, 5, -2, 7), because tests of every system know those rooms and doors by position."""
from archparts import *

OSB, OSW, OSD, CP, CF, STL, TIM = "arch_osb", "arch_osb_white", "arch_osb_black", "concrete_panel", "concrete_floor_rough", "steel_black", "wood_oak_desk"
H, HH, TOP = 7.0, 2.9, 3.1          # hall, house, top of the boarded box


def rooms(k):
    R = k.room; hall = dict(gap=False, reverb="hall_hard", light=0.55)
    R("deck_w", -27.0, -9.2, -13.2, 22.4, 0, H, CF, "concrete_smooth", CP, walls={"E": OSB}, open={"E": [(-9.2, 9.2, TOP, H), (9.2, 22.4, 0, H)]}, texel=0.075, name="ROOM_TRAINING_HALL", floor_holes=[(-26.8, -9.0, -21.7, -4.9)], probe_at=[-15.0, 1.8, 12.0], **hall)
    R("deck_s", -13.2, 9.2, 17.2, 22.4, 0, H, CF, "concrete_smooth", CP, walls={"N": OSB}, open={"W": True, "N": [(-13.2, 13.2, TOP, H), (13.2, 17.2, 0, H)]}, texel=0.075, name="ROOM_TRAINING_RANGE", floor_holes=[(-10.8, 9.6, -3.4, 15.2)], probe_at=[-1.2, 2.6, 15.7], **hall)
    R("deck_e", 13.2, -9.2, 17.2, 9.2, 0, H, CF, "concrete_smooth", CP, walls={"W": OSB}, open={"S": True, "W": [(-9.2, 9.2, TOP, H)]}, texel=0.075, name="ROOM_TRAINING_HALL", **hall)
    R("over", -13.2, -9.2, 13.2, 9.2, TOP, H, OSB, "concrete_smooth", CP, open={"S": True, "W": True, "E": True}, texel=0.11, name="ROOM_TRAINING_HALL", probe=False, volume=False, **hall)
    # the house, room by room; every one has another finish so that nobody gets lost
    h = dict(gap=False, reverb="room_medium", light=0.6, name="ROOM_TRAINING_HOUSE", texel=0.05)
    R("hall_w", -12.92, -8.92, -4.08, -1.18, 0, HH, CF, OSB, OSB, walls={"N": OSW}, **h); R("hall_c", -3.92, -8.92, 4.92, -1.18, 0, HH, "concrete_floor", OSB, OSB, walls={"N": "plaster_old"}, **h); R("hall_e", 5.08, -8.92, 12.92, -1.18, 0, HH, CF, OSB, OSW, **h)
    R("corridor", -12.92, -1.02, 12.92, 1.02, 0, HH, CF, OSB, OSB, **h)
    R("south_w", -12.92, 1.18, -2.08, 8.92, 0, HH, CF, OSB, OSB, **h); R("south_c", -1.92, 1.18, 6.92, 8.92, 0, HH, "rubber_floor", OSB, OSB, walls={"S": "plaster_old"}, **h); R("south_e", 7.08, 1.18, 12.92, 8.92, 0, HH, CF, OSB, OSB, walls={"E": OSW, "S": OSW}, **h)
    # rooms that belong to the building
    R("lobby", -21.0, -13.4, -14.0, -9.6, 0, 3.0, "tile_dark", "ceiling_tile_old", "plaster_old", texel=0.055, name="ROOM_TRAINING_LOBBY", reverb="room_medium", light=0.55, probe_at=[-17.5, 1.6, -10.9])
    R("control", -26.8, -9.0, -21.7, -4.9, 0, 2.7, "rubber_floor", "ceiling_tile", "plaster_grey", texel=0.055, name="ROOM_TRAINING_CONTROL", reverb="room_soft", light=0.5, probe_at=[-24.2, 1.7, -7.9])
    R("dark", -10.8, 9.6, -3.4, 15.2, 0, 2.6, "rubber_floor", OSD, OSD, texel=0.07, gap=False, name="ROOM_TRAINING_DARK", reverb="room_dead", light=0.08, probe_at=[-9.4, 1.5, 11.0])


def openings(k):
    D, P = door, passage; kw = dict(depth=0.16, style="office_wood")
    # the first seven are the doors of the house, in the order the tests expect
    D(k, "x", -1.1, -9.0, rooms=("corridor", "hall_w"), **kw); D(k, "x", -1.1, 8.5, rooms=("corridor", "hall_e"), **kw); D(k, "x", 1.1, -6.5, rooms=("corridor", "south_w"), **kw); D(k, "x", 1.1, 2.0, rooms=("corridor", "south_c"), **kw)
    D(k, "z", -4.0, -5.0, rooms=("hall_w", "hall_c"), **kw); D(k, "z", -2.0, 6.1, rooms=("south_w", "south_c"), depth=0.16, style="restroom"); D(k, "z", 7.0, 5.6, rooms=("south_c", "south_e"), **kw)
    P(k, "x", -1.1, 0.0, 1.6, 0, 2.1, ("corridor", "hall_c")); P(k, "x", 1.1, 10.0, 1.2, 0, 2.1, ("corridor", "south_e")); P(k, "z", 5.0, -6.5, 1.2, 0, 2.1, ("hall_c", "hall_e"))
    D(k, "z", 13.06, 0.0, rooms=("corridor", "deck_e"), depth=0.28, style="steel_fire", flip=True); D(k, "z", -13.06, 0.0, rooms=("corridor", "deck_w"), depth=0.28, style="steel_fire")
    # the building
    D(k, "x", -9.4, -17.5, w=1.05, rooms=("lobby", "deck_w"), depth=0.4, style="steel_fire", open_=0.0); D(k, "z", -21.6, -8.25, rooms=("control", "deck_w"), depth=0.2, style="office_wood", open_=0.55)
    k.opening("z", -21.6, -6.2, 1.9, 0.95, 2.25, reach=0.4, reveal=STL, kind="window", rooms=["control", "deck_w"]); glazing(k, "control", "z", -21.6, -7.15, -5.25, 0.95, 2.25, n=1, rooms=("control", "deck_w"), depth=0.09); k.opening("x", -4.8, -24.35, 4.3, 0.95, 2.25, reach=0.4, reveal=STL, kind="window", rooms=["control", "deck_w"]); glazing(k, "control", "x", -4.8, -26.5, -22.2, 0.95, 2.25, n=2, rooms=("control", "deck_w"), depth=0.09)
    D(k, "z", -10.9, 13.6, rooms=("dark", "deck_s"), depth=0.2, style="steel_fire", flip=True); D(k, "z", -3.3, 11.2, rooms=("dark", "deck_s"), depth=0.2, style="steel_fire", flip=True)
    # the two practice doors
    D(k, "z", -20.4, 5.9, rooms=("deck_w", "deck_w"), depth=0.12, style="office_wood"); D(k, "x", 9.2, -24.0, rooms=("deck_w", "deck_w"), depth=0.12, style="hospital")


def wall(k, g, axis, at, a0, a1, h=2.44, t=0.12, mat=OSB, stand=1, y0=0.0):
    """Free-standing board wall: two faces that openings can cut, timber caps, raking shores on one side (0 = none)."""
    k.face(g, mat, axis, at + t / 2, 1, a0, a1, y0, h, thick=t / 2); k.face(g, mat, axis, at - t / 2, -1, a0, a1, y0, h, thick=t / 2)
    def bx(p, q, u, v, e0, e1, m=TIM, sk="", s=False): lo, hi = ((p, u, at + e0), (q, v, at + e1)) if axis == "x" else ((at + e0, u, p), (at + e1, v, q)); k.box(g, m, lo, hi, b=0.003, skip=sk, texel=0.09, solid=s)
    bx(a0 - 0.02, a1 + 0.02, h, h + 0.045, -t / 2 - 0.012, t / 2 + 0.012); [bx(p, q, y0, h, -t / 2, t / 2, sk="-y+y") for p, q in ((a0 - 0.02, a0), (a1, a1 + 0.02))]
    if not stand: return
    n = max(1, round((a1 - a0) / 2.6)); s = 1 if stand > 0 else -1
    for i in range(n + 1):
        a = min(max(a0 + (a1 - a0) * i / n, a0 + 0.10), a1 - 0.10)
        if any(o["axis"] == axis and abs(o["at"] - at) < 0.2 and o["a0"] - 0.12 < a < o["a1"] + 0.12 for o in k.openings): continue
        o = at + s * t / 2; f = at + s * (t / 2 + 0.62); p0 = [(a, 1.72, o + s * 0.02), (a, 0.05, f)] if axis == "x" else [(o + s * 0.02, 1.72, a), (f, 0.05, a)]; k.tube(g + "~", TIM, p0, 0.024, 4)
        lo, hi = ((a - 0.024, 0, min(o, f)), (a + 0.024, 0.045, max(o, f))) if axis == "x" else ((min(o, f), 0, a - 0.024), (max(o, f), 0.045, a + 0.024)); k.box(g + "~", TIM, lo, hi, b=0.002, skip="-y")


def partitions(k):
    g = "deck_w"
    # practice course: down the lane, round the first corner, under or past the beam, round the second
    wall(k, g, "x", -3.2, -26.9, -19.6, stand=0); wall(k, g, "x", -3.2, -18.2, -16.4, stand=0); wall(k, g, "x", -0.3, -24.9, -16.46, stand=0); wall(k, g, "x", 2.7, -26.9, -18.4, stand=0); wall(k, g, "x", 2.7, -17.0, -16.4, stand=0)
    wall(k, g, "z", -16.4, -3.2, 9.2, stand=1); wall(k, g, "z", -20.4, 2.76, 9.14, stand=0); wall(k, g, "x", 9.2, -26.9, -16.4, stand=1)
    k.box(g, OSB, (-21.56, 1.28, 1.20), (-21.44, 2.44, 2.64), b=0.003, solid=True); k.box(g, TIM, (-21.55, 0, 1.11), (-21.45, 2.44, 1.20), b=0.003, solid=True); k.box(g, TIM, (-21.57, 1.235, 1.11), (-21.43, 1.28, 2.64), b=0.003)
    # outside of the control room and of the dark room, roofs included
    k.face(g, "metal_painted_grey", "x", -4.7, 1, -27.0, -21.5, 0, 2.9, thick=0.1); k.face(g, "metal_painted_grey", "z", -21.5, 1, -9.2, -4.7, 0, 2.9, thick=0.1); k.box(g, "metal_painted_grey", (-27.0, 2.9, -9.2), (-21.46, 2.99, -4.66), b=0.004, skip="-x-z", solid=True, occlude=True, texel=0.12)
    g = "deck_s"; k.face(g, OSB, "z", -11.0, -1, 9.2, 15.4, 0, 2.8, thick=0.1); k.face(g, OSB, "z", -3.2, 1, 9.2, 15.4, 0, 2.8, thick=0.1); k.face(g, OSB, "x", 15.4, 1, -11.0, -3.2, 0, 2.8, thick=0.1); k.box(g, OSB, (-11.02, 2.8, 9.2), (-3.18, 2.85, 15.42), b=0.003, skip="-z", solid=True, occlude=True, texel=0.12)
    wall(k, "dark", "z", -7.1, 9.62, 12.75, h=2.58, mat=OSD, stand=0); wall(k, "dark", "x", 12.9, -5.6, -3.42, h=2.58, mat=OSD, stand=0)
    # throwing bay: a front wall with a window and a doorway, open on top
    k.opening("z", 4.0, 13.2, 1.7, 1.0, 2.05, reach=0.3, only=["deck_s"], kind="hatch"); passage(k, "z", 4.0, 10.5, 1.15, 0, 2.1, ("deck_s", "deck_s"), only=["deck_s"]); passage(k, "z", 9.0, 14.7, 1.2, 0, 2.1, ("deck_s", "deck_s"), only=["deck_s"])
    wall(k, g, "z", 4.0, 9.26, 16.1, stand=0); wall(k, g, "z", 9.0, 9.26, 16.1, stand=0)
    # block wall that closes off the range
    k.face(g, "concrete_panel", "x", 16.4, 1, -12.4, 17.2, 0, 2.9, thick=0.1); k.face(g, "concrete_panel", "x", 16.2, -1, -12.4, 17.2, 0, 2.9, thick=0.1); k.box(g, "concrete_smooth", (-12.44, 2.9, 16.16), (17.2, 2.98, 16.44), b=0.006, texel=0.1); k.box(g, "concrete_smooth", (-12.44, 0, 16.2), (-12.4, 2.9, 16.4), b=0, skip="-y+y+x"); k.solid((-12.44, 0, 16.2), (17.2, 2.98, 16.4), "concrete", True)


def structure(k):
    """Steel frame, roof trusses, crane rail, high windows: what is left of the press shop."""
    g = "steel"; k.group_texel[g] = 0.12
    def i_beam(p, q, axis, h=0.36, w=0.18, t=0.016):
        (x0, y0, z0), (x1, y1, z1) = p, q
        if axis == "x": P = [((x0, y0, z0 - w / 2), (x1, y0 + t, z0 + w / 2)), ((x0, y0 + h - t, z0 - w / 2), (x1, y0 + h, z0 + w / 2)), ((x0, y0 + t, z0 - t / 2), (x1, y0 + h - t, z0 + t / 2))]
        elif axis == "z": P = [((x0 - w / 2, y0, z0), (x0 + w / 2, y0 + t, z1)), ((x0 - w / 2, y0 + h - t, z0), (x0 + w / 2, y0 + h, z1)), ((x0 - t / 2, y0 + t, z0), (x0 + t / 2, y0 + h - t, z1))]
        else: P = [((x0 - w / 2, y0, z0 - h / 2), (x0 + w / 2, y1, z0 - h / 2 + t)), ((x0 - w / 2, y0, z0 + h / 2 - t), (x0 + w / 2, y1, z0 + h / 2)), ((x0 - t / 2, y0, z0 - h / 2 + t), (x0 + t / 2, y1, z0 + h / 2 - t))]
        for lo, hi in P: k.box(g, "arch_steel_green", lo, hi, b=0.002)
    for z in (-6.4, -0.4, 5.6, 11.6, 17.6):                           # trusses across the hall
        x0, x1 = -27.0, 17.2; i_beam((x0, 5.35, z), (x1, 0, z), "x", h=0.16, w=0.16, t=0.02); i_beam((x0, 6.72, z), (x1, 0, z), "x", h=0.16, w=0.16, t=0.02); n = 18; L = (x1 - x0) / n
        for i in range(n): a, b = x0 + L * i, x0 + L * (i + 1); m = (a + b) / 2; k.tube(g + "~", "arch_steel_green", [(a, 5.5, z), (m, 6.74, z)], 0.032, 6); k.tube(g + "~", "arch_steel_green", [(m, 6.74, z), (b, 5.5, z)], 0.032, 6)
    for z in (-6.4, -0.4, 5.6, 11.6, 17.6):                           # columns stand along the long walls
        for x in (-26.86, 17.06):
            if x < 0 and z in (-6.4,): continue
            i_beam((x, 0, z), (0, 5.36, z), "y", h=0.28, w=0.24); k.solid((x - 0.13, 0, z - 0.15), (x + 0.13, 3.0, z + 0.15), "metal"); k.box(g, "concrete_smooth", (x - 0.22, 0, z - 0.24), (x + 0.22, 0.12, z + 0.24), b=0.01, skip="-y")
    for x in (-26.72, 16.92): i_beam((x, 4.6, -9.2), (0, 0, 22.4), "z", h=0.34, w=0.2); k.box(g, "steel_scratched", (x - 0.03, 4.94, -9.2), (x + 0.03, 4.99, 22.4), b=0.004)      # crane rails
    # crane bridge parked over the throwing bay
    for dz in (-0.55, 0.55): i_beam((-26.6, 5.0, 13.9 + dz), (16.8, 0, 0), "x", h=0.3, w=0.2)
    k.box(g, "arch_steel_yellow", (10.6, 4.62, 13.2), (11.7, 5.02, 14.6), b=0.02); k.tube(g + "~", "steel_scratched", [(11.15, 4.62, 13.9), (11.15, 3.55, 13.9)], 0.012, 8); k.box(g, "arch_steel_yellow", (11.05, 3.32, 13.8), (11.25, 3.56, 14.0), b=0.02); k.tube(g + "~", "steel_black", [(11.15, 3.32, 13.9), (11.15, 3.22, 13.9), (11.22, 3.14, 13.9), (11.22, 3.05, 13.9), (11.15, 3.0, 13.9), (11.08, 3.05, 13.9)], 0.016, 8)
    # ribbon of old wired glass under the roof on the south side; the town outside is only a glow
    for x0, x1 in ((-26.4, -20.6), (-20.2, -14.4), (-14.0, -8.2), (-7.8, -2.0), (-1.6, 4.2), (4.6, 10.4), (10.8, 16.6)):
        k.box("deck_s" if x0 > -13.5 else "deck_w", STL, (x0 - 0.06, 5.55, 22.34), (x1 + 0.06, 6.72, 22.4), b=0.003, skip="+z", texel=0.12); k.box("deck_s~" if x0 > -13.5 else "deck_w~", "arch_window_night", (x0, 5.61, 22.332), (x1, 6.66, 22.342), b=0, skip="+z")
        for i in range(1, 6): x = x0 + (x1 - x0) * i / 6; k.box(g + "~", STL, (x - 0.018, 5.61, 22.31), (x + 0.018, 6.66, 22.335), b=0.002, skip="+z")
        k.box(g + "~", STL, (x0, 6.12, 22.31), (x1, 6.15, 22.335), b=0.002, skip="+z"); light(k, "area", ((x0 + x1) / 2, 6.1, 22.25), 0.55, 8200, dir=(0, -0.35, -1), rng=16, size=[x1 - x0, 1.0], up=[0, 1, 0], mode="bake")
    # joists under the boarded ceiling of the house, seen from inside
    for rid in ("hall_w", "hall_c", "hall_e", "south_w", "south_c", "south_e", "corridor"):
        r = k.rooms[rid]; n = int((r["x1"] - r["x0"]) / 1.22)
        for i in range(1, n + 1): x = r["x0"] + (r["x1"] - r["x0"]) * i / (n + 1); k.box(rid, TIM, (x - 0.024, HH - 0.12, r["z0"]), (x + 0.024, HH, r["z1"]), b=0.002, skip="+y-z+z", texel=0.1)
    # doorway to the street in the lobby (shut) and the loading door in the east (shut)
    k.box("lobby", STL, (-18.75, 0, -13.4), (-16.25, 2.36, -13.32), b=0.004, skip="-z-y"); [k.box("lobby", "metal_painted_grey", (a, 0.015, -13.325), (b, 2.3, -13.295), b=0.004, skip="-z") for a, b in ((-18.69, -17.505), (-17.495, -16.31))]; [k.box("lobby~", "steel_brushed", (x - 0.4, 1.0, -13.27), (x + 0.4, 1.05, -13.24), b=0.006) for x in (-18.1, -16.9)]; k.solid((-18.75, 0, -13.4), (-16.25, 2.36, -13.28), "metal")
    for i in range(12): k.box("deck_e", "metal_painted_grey", (13.7, i * 0.30, -9.2), (16.7, (i + 1) * 0.30 - 0.008, -9.15), b=0.008, skip="-z")
    k.box("deck_e", STL, (13.6, 0, -9.2), (13.7, 3.7, -9.08), b=0.004, skip="-z-y"); k.box("deck_e", STL, (16.7, 0, -9.2), (16.8, 3.7, -9.08), b=0.004, skip="-z-y"); k.box("deck_e", "metal_painted_grey", (13.6, 3.6, -9.2), (16.8, 4.05, -8.8), b=0.01, skip="-z")
