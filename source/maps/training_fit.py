"""TRAINING, fit-out: light sources, stations of the practice route, furniture dummies in the house, marks and tape."""
import math
from archparts import *
from training_shell import OSB, OSD, CP, STL, TIM, HH, TOP, wall

N, S, E, W = 180, 0, -90, 90
T = "res://maps/training/tex/"
SWITCHED = dict(hall_w=True, hall_c=True, hall_e=True, corridor=True, south_w=True, south_c=True, south_e=True, lobby=True, control=True, dark=False)


def put(k, ids, x, y, z, yaw=0.0, **kw): k.ent("props", id=ids, pos=[x, y, z], yaw=yaw, **kw)
def paint(k, name, x, y, z, w, h, on="floor", yaw=0.0, alpha=1.0, tint=None, depth=0.08): decal(k, T + name, x, y, z, on=on, yaw=yaw, alpha=alpha, tint=tint, depth=depth); k.ents["decals"][-1]["size"] = [w, h]


def zone(x, z):
    """Lightmapped mesh that owns this piece of floor: tape and boards take the light of the place they stick to."""
    if -10.8 < x < -3.4 and 9.6 < z < 15.2: return "dark"
    return "deck_w" if x < -13.2 else ("deck_e" if z < 9.2 else "deck_s")


def strip_on_floor(k, a, b, w, mat):
    L = math.hypot(b[0] - a[0], b[1] - a[1]); ux, uz = (b[0] - a[0]) / L, (b[1] - a[1]) / L; q = w / 2; n = (-uz * q, ux * q); g = zone((a[0] + b[0]) / 2, (a[1] + b[1]) / 2); c = k.chart(g, L, w, 0.12); y = 0.0016
    k.poly(g, mat, [(a[0] + n[0], y, a[1] + n[1]), (b[0] + n[0], y, b[1] + n[1]), (b[0] - n[0], y, b[1] - n[1]), (a[0] - n[0], y, a[1] - n[1])], (0, 1, 0), [(0, 0), (L, 0), (L, w), (0, w)], c, [(0, 0), (L, 0), (L, w), (0, w)])


def tape(k, pts, w=0.05, mat="arch_tape_yellow", dash=0.0):
    """Adhesive tape on the floor along a polyline; dash = length of a strip, with gaps of 0.8 of it."""
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        L = math.hypot(x1 - x0, z1 - z0); ux, uz = (x1 - x0) / L, (z1 - z0) / L; s = 0.0
        while s < L - 0.02:
            e = min(L, s + (dash or L)); strip_on_floor(k, (x0 + ux * s, z0 + uz * s), (x0 + ux * e, z0 + uz * e), w, mat); s = e + dash * 0.8
            if not dash: break


def arrow(k, x, z, yaw, s=0.55):
    """Tape arrow on the floor pointing along yaw (0 = north)."""
    a = math.radians(yaw); f = (-math.sin(a), -math.cos(a)); r = (-f[1], f[0]); p = lambda u, v: (x + f[0] * u + r[0] * v, z + f[1] * u + r[1] * v)
    tape(k, [p(-s, 0), p(s * 0.9, 0)]); tape(k, [p(s, 0), p(s * 0.45, s * 0.42)]); tape(k, [p(s, 0), p(s * 0.45, -s * 0.42)])


# ---------------------------------------------------------------- light
def highbay(k, x, z, e, lit=True, temp=4000, y=5.0, mode="bake"):
    g = "steel"; k.lathe(g, "metal_painted_grey", (x, y, z), [(0.0, 0.30), (0.06, 0.30), (0.075, 0.14), (0.23, 0.02), (0.235, 0.0), (0.21, 0.0), (0.065, 0.12)], 20, texel=0.1); k.tube("steel~", STL, [(x, y + 0.3, z), (x, 7.0, z)], 0.008, 6)
    k.lathe("led_hall~" if lit else "steel~", "arch_led_neutral" if lit else "light_panel_off", (x, y + 0.012, z), [(0.20, 0), (0, 0)], 20)
    if lit: light(k, "spot", (x, y - 0.03, z), e, temp, rng=13.0, angle=66, mode=mode, soft=0.2, fade=1.1, split=0.55, vol=0.0)


def worklight(k, x, z, yaw, e, target, temp=3300, mode="hero"):
    """Tripod lamp and the light that belongs to it."""
    put(k, "work_light_on", x, 0, z, yaw); a = math.radians(yaw); p = (x - math.sin(a) * 0.24, 1.56, z - math.cos(a) * 0.24); d = [target[i] - p[i] for i in range(3)]; light(k, "spot", p, e, temp, dir=d, rng=11.0, angle=52, mode=mode, soft=0.12, name="work", split=0.4, fade=0.8, spec=0.15)


def bulb(k, rid, x, z, e=1.9, drop=0.55, temp=2900):
    """Bulb under a small enamel shade: the lamp of a boarded room."""
    y = HH - drop; k.tube(rid + "~", STL, [(x, HH - 0.004, z), (x, y + 0.10, z)], 0.006, 6); k.lathe(rid + "~", STL, (x, y, z), [(0.0, 0.12), (0.026, 0.12), (0.03, 0.05), (0.024, 0.04)], 12); k.lathe(f"led_{rid}~", "arch_led_warm", (x, y - 0.05, z), [(0.0, 0.0), (0.022, 0.006), (0.036, 0.034), (0.028, 0.066), (0.014, 0.09)], 12, smooth=70)
    k.lathe(rid + "~", "metal_painted_white", (x, y, z), [(0.03, 0.115), (0.075, 0.105), (0.13, 0.075), (0.128, 0.07), (0.07, 0.098), (0.03, 0.108)], 24)
    light(k, "omni", (x, y - 0.03, z), e, temp, rng=9.0, mode="hero", switch=rid, soft=0.05, name="bulb", fade=0.75, spec=0.2)


def tube(k, rid, x, z, e=1.55, temp=3900):
    """Fluorescent batten screwed under the joists: the cooler rooms."""
    y = HH - 0.12; k.box(rid + "~", "metal_painted_white", (x - 0.62, y - 0.05, z - 0.045), (x + 0.62, y, z + 0.045), b=0.004); k.box(f"led_{rid}~", "arch_led_neutral", (x - 0.59, y - 0.078, z - 0.014), (x + 0.59, y - 0.052, z + 0.014), b=0.008); light(k, "omni", (x, y - 0.17, z), e, temp, rng=9.0, mode="hero", switch=rid, soft=0.12, name="tube", fade=0.75, spec=0.2)


def lights(k):
    for x, z, e, lit in ((-20.0, -1.2, 10.0, True), (-24.0, 6.0, 10.0, True), (-15.0, 4.4, 9.0, True), (-17.0, -6.6, 11.0, True), (-22.5, 13.6, 10.0, True), (-22.0, 19.6, 7.0, True), (-13.6, 12.6, 7.0, True), (6.6, 12.6, 9.0, True), (13.2, 12.6, 8.0, True), (-0.4, 12.6, 8.0, True), (15.2, 1.0, 8.5, True), (15.2, -5.4, 5.0, True)): highbay(k, x, z, e, lit)
    light(k, "omni", (0, 5.0, 0), 0.8, 4200, rng=16, mode="bake")                                                             # spill between the trusses
    # range: tubes across the lanes, bright over the shooters and at the wall behind the targets
    for x, e in ((-14.6, 4.2), (-8.0, 2.4), (-0.6, 2.4), (6.8, 2.8), (12.4, 5.0)):
        k.box("steel", "metal_painted_grey", (x - 0.09, 3.62, 16.9), (x + 0.09, 3.72, 21.9), b=0.004, texel=0.12); k.box("led_hall~", "arch_led_neutral", (x - 0.03, 3.605, 17.0), (x + 0.03, 3.62, 21.8), b=0, skip="+y"); [k.tube("steel~", STL, [(x, 3.72, z), (x, 6.9, z)], 0.005, 5) for z in (17.6, 21.2)]
        light(k, "area", (x, 3.59, 19.4), e, 4100, rng=8.0, size=[4.8, 0.08], mode="bake", up=[1, 0, 0])
    light(k, "spot", (-14.6, 3.55, 19.4), 3.2, 4100, rng=8.0, angle=70, mode="hero", name="line", soft=0.3, split=0.0, fade=0.9)
    worklight(k, -25.6, 1.9, -78, 5.5, (-18.5, 0.9, 0.9)); worklight(k, -26.2, 8.5, -40, 5.0, (-22.4, 0.9, 4.4)); worklight(k, 8.3, 9.9, 118, 5.0, (5.2, 0.9, 14.0)); worklight(k, 16.3, 15.6, 40, 5.0, (12.0, 1.2, 12.0)); worklight(k, 16.5, -3.6, 140, 4.5, (13.6, 1.1, 0.6))
    tube(k, "hall_c", -1.4, -5.0)
    for rid, x, z in (("hall_w", -8.5, -4.4), ("hall_e", 9.0, -6.2), ("south_w", -7.5, 5.05), ("south_e", 10.0, 3.9)): bulb(k, rid, x, z)
    tube(k, "south_c", 2.4, 4.3)
    for x in (-8.0, 0.0, 8.0): bulb(k, "corridor", x, 0.0, 1.35, 0.42)
    for x in (-19.4, -15.6): k.box("lobby", STL, (x - 0.62, 2.95, -11.6), (x + 0.62, 3.0, -11.46), b=0.002, skip="+y"); k.box("led_lobby~", "arch_led_neutral", (x - 0.6, 2.944, -11.58), (x + 0.6, 2.95, -11.48), b=0, skip="+y"); light(k, "omni", (x, 2.72, -11.53), 1.0, 3700, rng=8.0, switch="lobby", mode="hero", soft=0.05, name="lobby", fade=0.6)
    k.box("control", STL, (-25.0, 2.66, -7.0), (-23.5, 2.7, -6.9), b=0.002, skip="+y"); k.box("led_control~", "arch_led_dim", (-24.98, 2.655, -6.98), (-23.52, 2.66, -6.92), b=0, skip="+y"); light(k, "omni", (-24.25, 2.45, -6.95), 0.85, 3400, rng=6.0, switch="control", mode="hero", soft=0.05, name="control", fade=0.6); light(k, "area", (-22.65, 1.35, -6.15), 0.7, 6500, dir=(-1, 0.1, 0), rng=3.5, size=[1.8, 0.7], up=[0, 1, 0], mode="bake")
    downlight(k, "dark", (-7.2, 2.6, 11.2), 1.4, angle=62, mode="live", switch="dark", fade=0.4)
    for x, z, y in ((-17.5, -9.18, 180), (16.98, 4.4, 90)): light(k, "spot", (x, 2.45, z + 0.2) if y == 180 else (x - 0.2, 2.45, z), 0.10, 5200, color=[0.45, 1.0, 0.66], dir=(0, -1, 0.4) if y == 180 else (-0.4, -1, 0), rng=4.0, angle=60)


# ---------------------------------------------------------------- stations
def entrance(k):
    P = put
    P(k, "lockers_4", -20.72, 0, -11.9, E); P(k, "lockers_4_open", -20.72, 0, -10.55, E); P(k, "ward_bench", -19.75, 0, -11.3, 90); P(k, "coat_hooks_wet", -14.0, 1.72, -11.0, W, free=True); P(k, "ward_bench", -14.35, 0, -11.1, 90); P(k, "notice_board", -14.003, 1.5, -12.5, W, free=True); P(k, "backpack", -14.4, 0.45, -10.75, 70, free=True); P(k, "shoes_pair", -14.75, 0, -11.75, 100); P(k, "waste_bin", -20.6, 0, -13.0); P(k, "fire_extinguisher_wall", -16.0, 0.85, -13.4, N, free=True); P(k, "sign_exit_lit", -17.5, 2.5, -13.4, N, free=True); P(k, "wall_clock_office", -19.8, 2.2, -13.4, N, free=True); P(k, "radiator_140", -15.0, 0.12, -13.39, N, free=True); P(k, "cable_coil", -18.9, 0, -9.95, 40)
    board(k, "lobby", "x", -15.55, 1.0, -9.6, -1, 0.95, 1.345, "arch_board_rules"); decal(k, "footprints_dusty", -17.6, 0, -10.6, yaw=182, alpha=0.8); decal(k, "scuff_heels", -18.9, 0, -11.9, alpha=0.8); decal(k, "leak_a", -20.0, 2.1, -13.4, on="wall", yaw=N, alpha=0.8)
    # control room: one desk, one window, everything in view
    P(k, "security_desk", -22.35, 0, -6.15, -90); P(k, "task_chair", -23.45, 0, -6.4, -70); P(k, "task_chair_noarms", -24.6, 0, -5.7, 150); P(k, "whiteboard_wall", -24.4, 1.35, -8.997, N, free=True); P(k, "filing_cabinet", -26.5, 0, -8.6, E); P(k, "patch_cabinet", -26.797, 1.4, -7.0, E, free=True); P(k, "coat_stand", -26.4, 0, -5.4); P(k, "credenza", -23.75, 0, -8.7, N); P(k, "coffee_machine", -24.3, 0.66, -8.72, N, free=True); P(k, "mug_dark", -23.7, 0.66, -8.6, 40, free=True); P(k, "mug_red", -23.5, 0.66, -8.75, 100, free=True); P(k, "headphones", -22.45, 0.73, -7.05, 100, free=True); P(k, "ph_clipboard", -22.5, 0.73, -5.3, 80, free=True); P(k, "ph_cleaner_bottle", -23.0, 0.66, -8.75, free=True)
    P(k, "ph_camera_housing", -13.21, 3.6, 1.8, W, free=True); P(k, "ph_camera_small", -27.0, 3.4, 15.0, E, free=True)
    # outside it: briefing corner
    easel(k, "deck_w", -20.4, -5.6, -62, "arch_board_plan", 1.5, 1.074); P(k, "ph_chair_plastic", -18.3, 0, -5.6, 72); P(k, "ph_chair_plastic", -18.5, 0, -6.6, 84); P(k, "ph_chair_plastic", -17.6, 0, -5.9, 60); P(k, "cable_drum", -21.0, 0, -4.0) ; P(k, "sign_exit_lit", -17.5, 2.45, -9.2, N, free=True); P(k, "fire_hose_cabinet", -14.6, 1.1, -9.2, N, free=True); P(k, "pallets_stack", -13.95, 0, 7.8, 90); P(k, "training_barrel", -14.0, 0, 3.0); P(k, "training_barrel", -13.75, 0, 3.7, 40)
    tape(k, [(-17.5, -8.9), (-17.5, -4.4), (-18.9, -3.6)], dash=0.32); arrow(k, -18.9, -2.75, 180); tape(k, [(-19.55, -3.42), (-18.25, -3.42)], 0.08); paint(k, "stencil_1.png", -17.4, 1.55, -3.26, 0.75, 0.75, "wall", N); paint(k, "spray_arrow.png", -16.9, 0.9, -3.26, 0.7, 0.7, "wall", N)


def board(k, g, axis, c, y, at, s, w, h, mat):
    """Printed board on a wall; the picture fills it exactly. s = side of the room normal."""
    e = 0.018; f = at + s * e; a0, a1 = c - w / 2, c + w / 2
    lo, hi = ((a0 - 0.012, y - 0.012, min(at, f)), (a1 + 0.012, y + h + 0.012, max(at, f) - (0.001 if s > 0 else 0))) if axis == "x" else ((min(at, f), y - 0.012, a0 - 0.012), (max(at, f), y + h + 0.012, a1 + 0.012)); k.box(g, STL, lo, hi, b=0.002)
    f += s * 0.0012; right = (1 if s > 0 else -1) if axis == "x" else (-1 if s > 0 else 1); q = [(a0, y), (a1, y), (a1, y + h), (a0, y + h)]; P = [((a, v, f) if axis == "x" else (f, v, a)) for a, v in q]; U = [(((a - a0) / w) if right > 0 else ((a1 - a) / w), 1 - (v - y) / h) for a, v in q]
    k.poly(g, mat, P, (0, 0, s) if axis == "x" else (s, 0, 0), U, k.chart(g, w, h, 0.05), [(0, 0), (w, 0), (w, h), (0, h)])


def easel(k, g, x, z, yaw, mat, w, h, y=0.86):
    """Printed board on two timber legs; faces -Z of its own frame."""
    with k.at((x, 0, z), yaw):
        [k.box(g, TIM, (s * (w / 2 - 0.12) - 0.022, 0, 0.012), (s * (w / 2 - 0.12) + 0.022, y + h + 0.05, 0.056), b=0.003, skip="-y") for s in (-1, 1)]; [k.tube(g, TIM, [(s * (w / 2 - 0.12), y + 0.55, 0.05), (s * (w / 2 - 0.12), 0.02, 0.62)], 0.02, 4) for s in (-1, 1)]; k.box(g, OSB, (-w / 2 - 0.02, y - 0.02, -0.006), (w / 2 + 0.02, y + h + 0.02, 0.012), b=0.002)
        k.poly(g, mat, [(w / 2, y, -0.0075), (-w / 2, y, -0.0075), (-w / 2, y + h, -0.0075), (w / 2, y + h, -0.0075)], (0, 0, -1), [(0, 1), (1, 1), (1, 0), (0, 0)], k.chart(g, w, h, 0.05), [(0, 0), (w, 0), (w, h), (0, h)]); k.solid((-w / 2, 0, -0.01), (w / 2, y + h, 0.30), "wood")


def course(k):
    """Lesson 1 and 2: walk the lane, look round two corners, duck under the beam."""
    P = put; g = "deck_w"
    P(k, "training_tape_marker", -21.5, 0, 0.45, 45, free=True); P(k, "training_sandbags", -23.4, 0, -2.75, 4)
    P(k, "target_steel_torso", -17.15, 0, -1.8, W); P(k, "ammo_box", -26.55, 0, -2.8, 30); P(k, "tarp_floor", -25.6, 0, -2.1, 30)
    arrow(k, -21.0, -1.75, 90); arrow(k, -25.9, -0.6, 180); arrow(k, -24.6, 0.7, -120); arrow(k, -22.4, 1.9, -90); arrow(k, -17.7, 1.9, 180); tape(k, [(-25.0, -0.62), (-26.85, -0.62)], 0.08, "arch_tape_red"); tape(k, [(-18.35, 2.5), (-17.05, 2.5)], 0.08, "arch_tape_red")
    for x, z, y0 in ((-24.95, -0.36, N), (-18.5, 2.64, N)): decal(k, "hazard_strip", x + 0.15, 1.2, z, on="wall", yaw=y0, scale=(0.35, 1.4))
    decal(k, "hazard_strip", -21.56, 1.36, 1.92, on="wall", yaw=W, scale=(0.72, 1.0)); paint(k, "spray_arrow.png", -21.56, 1.95, 1.92, 0.7, 0.7, "wall", W); paint(k, "stencil_2.png", -26.94, 1.6, -1.8, 0.8, 0.8, "wall", E); paint(k, "spray_o.png", -19.6, 1.45, -0.36, 0.55, 0.55, "wall", N); paint(k, "spray_bars.png", -22.8, 1.35, -0.24, 0.6, 0.6, "wall", S)
    for x, z, w in ((-20.0, -0.36, 1.1), (-23.4, 2.64, 0.9)): paint(k, "holes_b.png", x, 1.3, z, w, w, "wall", N)
    for x, z, y in ((-22.5, -1.8, 80), (-20.2, 0.9, -96), (-17.9, 0.4, 200)): decal(k, "footprints_dusty", x, 0, z, yaw=y, alpha=0.8)


def doors(k):
    """Lesson 3: one door to open, one to ease open and look through."""
    P = put
    P(k, "target_paper_threat", -26.1, 0, 7.7, -60); P(k, "target_paper_civilian", -21.3, 0, 8.4, 40); P(k, "desk_single", -26.4, 0, 4.4, E); P(k, "ph_chair_plastic", -25.6, 0, 4.7, 70); P(k, "computer_old", -26.45, 0.73, 4.3, E, free=True); P(k, "sofa_waiting_2", -21.6, 0, 3.35, N); P(k, "training_barrel", -16.95, 0, 8.6); P(k, "wood_crate", -19.8, 0, 3.4, 6); P(k, "wood_crate_small", -19.75, 0.57, 3.4, 30, free=True)
    arrow(k, -18.4, 5.9, 90); arrow(k, -24.0, 7.7, 180); tape(k, [(-19.55, 5.3), (-19.55, 6.5)], 0.08); paint(k, "stencil_3.png", -20.34, 1.6, 4.4, 0.8, 0.8, "wall", E); paint(k, "text_in.png", -20.34, 2.24, 5.9, 0.9, 0.22, "wall", E); paint(k, "spray_o.png", -26.94, 1.5, 6.6, 0.6, 0.6, "wall", E); paint(k, "holes_a.png", -26.95, 1.35, 8.2, 0.9, 0.9, "wall", E); paint(k, "spray_tick.png", -22.6, 1.6, 9.14, 0.5, 0.5, "wall", S)


def firing_range(k):
    """Lesson 4 and 5: handling table, four lanes, paper in front, steel behind, a wall that stops everything."""
    P = put; g = "deck_s"; x0, x1 = -12.95, -11.75
    for z in (17.85, 19.35, 20.85): k.box(g, "rubber_black", (x0, 0, z - 0.04), (x1, 2.05, z + 0.04), b=0.006, solid=True, occlude=True); k.box(g, STL, (x0 - 0.02, 0, z - 0.045), (x0, 2.09, z + 0.045), b=0.002); k.box(g, STL, (x0 - 0.02, 2.05, z - 0.045), (x1, 2.09, z + 0.045), b=0.002)
    for a, b in ((17.89, 19.31), (19.39, 20.81), (20.89, 22.4)): k.box(g, TIM, (-12.42, 0.96, a), (-11.98, 1.0, b), b=0.004, solid=True, grain="z"); k.box(g, STL, (-12.0, 0.90, a), (-11.97, 0.96, b), b=0); k.solid((-12.3, 0, a), (-12.1, 0.96, b), "wood"); k.box(g, "rubber_black", (-12.38, 1.0, (a + b) / 2 - 0.35), (-12.04, 1.008, (a + b) / 2 + 0.35), b=0.002)
    for i, z in enumerate((17.1, 18.6, 20.1, 21.6)):
        paint(k, f"stencil_{i + 1}.png", -11.3, 0, z, 0.62, 0.62, yaw=-90, tint=(1, 1, 1)); 
        [strip_on_floor(k, (-11.7, zz), (13.0, zz), 0.04, "arch_tape_white") for zz in ((z + 0.75,) if i < 3 else ())]
    strip_on_floor(k, (-13.58, 16.5), (-13.58, 22.3), 0.08, "arch_tape_red"); paint(k, "text_line.png", -14.1, 0, 19.4, 3.2, 0.40, yaw=-90)
    for d, x in ((7, -5.2), (12, -0.2), (20, 7.8)): strip_on_floor(k, (x, 16.5), (x, 22.3), 0.04, "arch_tape_white")
    # targets: the paper ones register every hit (training_extra.gd gives them their script)
    for i, (n, x, z) in enumerate((("target_paper_threat", -5.2, 18.6), ("target_paper_rings", -0.2, 20.1), ("target_paper_threat", 7.8, 21.6), ("target_paper_rings", 7.8, 18.2), ("target_paper_civilian", 3.6, 19.4))): P(k, n, x, 0, z, W, lane=i)
    P(k, "target_steel_round", 10.6, 0, 20.4, W); P(k, "target_steel_torso", 11.4, 0, 21.7, W)
    # bullet trap: steel plates leaning over sand, sandbags at the foot
    k.prism(g, "steel_scratched", [(16.0, 3.3), (15.94, 3.3), (14.55, 0.55), (14.62, 0.52)], "xy", 16.45, 22.35, b=0.0, texel=0.1); k.prism(g, "gravel", [(13.75, 0), (17.15, 0), (17.15, 1.5), (15.6, 0.95), (14.5, 0.62)], "xy", 16.45, 22.36, b=0.0, skip_caps=(1, -1), texel=0.1); k.hull([(x, y, z) for z in (16.42, 22.38) for x, y in ((13.75, 0), (14.5, 0.62), (15.98, 3.3), (17.1, 3.3), (17.1, 0))], "metal", "world"); [k.box(g, "steel_scratched", (14.52, 0.5, z - 0.03), (16.05, 3.3, z + 0.03), b=0.002, texel=0.12) for z in (18.4, 20.4)]
    for i in range(4): P(k, "training_sandbags", 13.35 + (i % 2) * 0.05, 0, 17.35 + i * 1.36, 90 + (i % 3 - 1) * 4)
    for x in (-6.5, 1.0, 8.6): k.box(g, OSB, (x - 0.05, 2.85, 16.45), (x + 0.05, 3.55, 22.35), b=0.004, texel=0.1); k.box(g, STL, (x - 0.06, 2.82, 16.45), (x + 0.06, 2.85, 22.35), b=0.002, texel=0.1); [k.tube("steel~", STL, [(x, 3.55, z), (x, 5.36, z)], 0.007, 5) for z in (17.4, 21.4)]; paint(k, "holes_b.png", x - 0.055, 3.18, 19.2, 0.8, 0.6, "wall", W)
    # handling table and stores behind the line
    for z in (17.6, 20.3): table(k, g, -17.4, z, 0.9, 2.2, 0.92)
    y = 0.92; P(k, "ammo_box_open", -17.45, y, 16.95, 80, free=True); P(k, "ammo_box", -17.3, y, 17.5, 96, free=True); P(k, "ammo_box", -17.35, y, 18.2, 84, free=True); P(k, "ph_clipboard", -17.55, y, 17.85, 70, free=True); P(k, "headphones", -17.2, y, 17.2, 110, free=True); P(k, "ammo_box_open", -17.4, y, 20.9, 94, free=True); P(k, "ammo_box", -17.3, y, 19.6, 88, free=True); P(k, "headphones", -17.5, y, 20.3, 60, free=True); P(k, "paper_cup_lid", -17.1, y, 20.05, free=True); P(k, "toolbox_red", -17.5, y, 19.95, 95, free=True)
    P(k, "lockers_4", -26.72, 0, 12.6, E); P(k, "lockers_4", -26.72, 0, 13.95, E); P(k, "shelving_garage", -26.72, 0, 16.2, E); easel(k, "deck_w", -21.4, 17.2, -115, "arch_board_rules", 0.86, 1.216); P(k, "ward_bench", -20.0, 0, 21.7, 0); P(k, "pallet_boxes_tarp", -25.6, 0, 20.4, 84); P(k, "cardboard_flat", -23.2, 0, 22.2, S); P(k, "ph_trash_bag", -21.6, 0, 22.0, 30); P(k, "ph_sign_wet_floor", -24.4, 0, 16.6, 120)
    P(k, "target_paper_rings", -25.9, 0, 18.3, 200); P(k, "target_paper_threat", -25.5, 0, 18.75, 215); P(k, "target_paper_threat", -26.2, 0, 18.9, 190); tape(k, [(-24.0, 10.6), (-23.2, 13.2), (-19.4, 14.6), (-15.3, 15.0), (-14.7, 17.0)], dash=0.32); arrow(k, -23.6, 11.9, 200); paint(k, "stencil_4.png", -11.0, 1.75, 11.3, 0.9, 0.9, "wall", W)


def table(k, g, x, z, w, d, h):
    k.box(g, OSB, (x - w / 2, h - 0.022, z - d / 2), (x + w / 2, h, z + d / 2), b=0.003); [k.box(g, TIM, (x + sx * (w / 2 - 0.05) - 0.035, 0, z + sz * (d / 2 - 0.08) - 0.035), (x + sx * (w / 2 - 0.05) + 0.035, h - 0.022, z + sz * (d / 2 - 0.08) + 0.035), b=0.003, skip="-y+y") for sx in (-1, 1) for sz in (-1, 1)]; k.box(g, TIM, (x - w / 2 + 0.02, h - 0.11, z - d / 2 + 0.03), (x + w / 2 - 0.02, h - 0.022, z + d / 2 - 0.03), b=0.003, skip="+y"); k.box(g, OSB, (x - w / 2 + 0.05, 0.22, z - d / 2 + 0.05), (x + w / 2 - 0.05, 0.242, z + d / 2 - 0.05), b=0.002); k.solid((x - w / 2, 0, z - d / 2), (x + w / 2, h, z + d / 2), "wood")


def dark_and_throw(k):
    P = put; g = "deck_s"
    # dark room: black boards, no window, three figures
    P(k, "target_paper_threat", -4.3, 0, 10.4, 118); P(k, "target_paper_civilian", -5.0, 0, 14.4, 96); P(k, "target_paper_threat", -9.9, 0, 10.3, 200); P(k, "sofa_waiting_2", -8.3, 0, 10.1, N); P(k, "training_barrel", -6.4, 0, 14.75); P(k, "training_barrel", -7.05, 0, 14.72, 90); P(k, "ph_rack_worn", -10.35, 0, 12.1, E)
    paint(k, "text_dark.png", -11.0, 2.36, 13.6, 1.6, 0.2, "wall", W, tint=(1, 1, 1)); paint(k, "stencil_5.png", -11.0, 1.6, 12.4, 0.8, 0.8, "wall", W); paint(k, "notice_dark.webp", -11.0, 1.52, 14.66, 0.80, 1.0, "wall", W); arrow(k, -11.9, 13.6, -90); tape(k, [(-13.0, 15.2), (-12.6, 14.0)], dash=0.3)
    paint(k, "holes_b.png", -10.79, 1.4, 10.4, 0.9, 0.9, "wall", E); paint(k, "spray_o.png", -3.41, 1.5, 13.9, 0.7, 0.7, "wall", W, tint=(3, 3, 3))
    # throwing bay: sandbags, a line, a window to hit
    for z in (11.9, 13.25, 14.6): P(k, "training_sandbags", -0.55, 0, z, 90 + (z - 13) * 2); P(k, "training_sandbags", -0.55, 0.44, z + 0.35, 92, free=True, scale=0.96) if z < 14 else None
    tape(k, [(-1.25, 11.2), (-1.25, 15.3)], 0.08, "arch_tape_red"); paint(k, "text_throw.png", -1.75, 0, 13.3, 2.6, 0.325, yaw=-90, tint=(6, 6, 6)); paint(k, "stencil_6.png", 3.94, 1.6, 11.9, 0.9, 0.9, "wall", W); decal(k, "hazard_strip", 3.94, 0.94, 13.2, on="wall", yaw=W, scale=(0.85, 1.0)); decal(k, "hazard_strip", 3.94, 2.13, 13.2, on="wall", yaw=W, scale=(0.85, 1.0))
    P(k, "target_paper_threat", 6.2, 0, 12.6, 80); P(k, "target_paper_threat", 7.6, 0, 14.4, 100); P(k, "target_paper_threat", 7.9, 0, 10.6, 70); P(k, "wood_crate", 5.4, 0, 15.6, 5); P(k, "training_barrel", 8.5, 0, 12.2); P(k, "training_wall_low_120", 6.3, 0, 10.5, 20)
    for x, z, s in ((5.6, 13.4, 1.0), (6.9, 12.0, 0.7), (6.4, 14.6, 0.6)): decal(k, "scuff_heels", x, 0, z, yaw=x * 60, scale=s * 1.6, tint=(0.2, 0.2, 0.2)); decal(k, "dust_film", x, 0, z, yaw=x * 60, scale=s, alpha=0.7)
    P(k, "pallet", -2.3, 0, 15.75, 4); P(k, "ammo_box", 0.9, 0, 15.75, 20); arrow(k, 1.6, 10.6, -90); arrow(k, 9.9, 14.7, -90); tape(k, [(-2.9, 11.2), (-2.2, 11.6)], dash=0.3)


def ready(k):
    """Lesson 7: the plan of the house, one last look at the weapon, then the door."""
    P = put; g = "deck_s"
    board(k, g, "x", 12.2, 0.95, 16.2, -1, 1.75, 1.253, "arch_board_plan"); table(k, g, 15.9, 12.3, 0.8, 1.9, 0.92); P(k, "ammo_box_open", 15.95, 0.92, 11.8, 80, free=True); P(k, "ammo_box", 15.85, 0.92, 12.6, 92, free=True); P(k, "ph_medical_case", 15.9, 0.92, 13.0, 100, free=True); P(k, "ward_bench", 10.0, 0, 9.65, 0); P(k, "ph_pen_cup", 16.1, 0.92, 12.25, free=True); P(k, "water_cooler", 16.65, 0, 10.7, W); P(k, "fire_extinguisher_wall", 9.06, 0.85, 12.4, E, free=True); P(k, "wall_clock_office", 11.0, 2.25, 16.2, S, free=True)
    P(k, "pallets_stack", 16.5, 0, 2.7, 90); P(k, "wood_crate", 13.8, 0, -4.9, 92); P(k, "wood_crate", 13.8, 0, -6.0, 86); P(k, "wood_crate_small", 13.8, 0.57, -5.0, 100, free=True); P(k, "ph_hand_truck", 16.6, 0, -5.4, W); P(k, "cable_drum", 16.4, 0, 6.6); P(k, "training_barrel", 13.7, 0, 6.2); P(k, "training_barrel", 13.62, 0, 6.85, 20)
    paint(k, "text_house.png", 13.2, 2.46, 0.0, 2.4, 0.30, "wall", E); paint(k, "stencil_7.png", 13.2, 1.5, 1.35, 0.95, 0.95, "wall", E); paint(k, "spray_arrow.png", 13.2, 1.45, 2.5, 0.8, 0.8, "wall", E); tape(k, [(13.3, 11.4), (15.0, 9.4), (15.0, 1.2), (14.1, 0.1)], dash=0.32); arrow(k, 14.5, 0.0, 90, 0.45); paint(k, "text_hold.png", 14.9, 0, 1.9, 1.3, 0.325, yaw=0)
    paint(k, "text_out.png", -13.2, 2.46, 0.0, 1.0, 0.25, "wall", W); arrow(k, -14.6, 0.0, 90, 0.45); paint(k, "spray_x.png", -13.2, 1.5, -1.3, 0.8, 0.8, "wall", W)


# ---------------------------------------------------------------- the house
def dummy(k, g, lo, hi, mat=OSB, frame=True, solid=True):
    """Furniture made of boards: a box with timber edges, exactly as large as the collision box."""
    k.box(g, mat, lo, hi, b=0.004, skip="-y", solid=solid)
    if frame:
        for x in (lo[0], hi[0]):
            for z in (lo[2], hi[2]): sx, sz = 1 if x == lo[0] else -1, 1 if z == lo[2] else -1; k.box(g + "~", TIM, (x - 0.006 * sx, 0, z - 0.006 * sz), (x + 0.045 * sx, hi[1] - 0.004, z + 0.045 * sz), b=0.002, skip="-y+y")


def house(k):
    P = put; A = {}
    B = [("hall_w", -9, -6, 1.8, 1.0, 0.8), ("hall_c", 1, -5, 1.0, 1.15, 2.2), ("hall_e", 9, -4.5, 2.0, 0.9, 0.7), ("south_e", 10, 5.5, 0.6, 2.2, 1.8)]
    for g, x, z, w, h, d in B: dummy(k, g, (x - w / 2, 0, z - d / 2), (x + w / 2, h, z + d / 2))
    for dx in (-0.31, 0.31):
        for dz in (-0.31, 0.31): P(k, "training_barrel", -8 + dx, 0, 6 + dz, 90 if dx * dz > 0 else 0)
    P(k, "tarp_floor", -8.05, 0.88, 6.0, 20, free=True, scale=0.8); P(k, "training_barrel", -4.5, 0, 0.68, 10)
    # board sofa, seat 0.46 m: somebody may sit here
    k.box("south_c", OSB, (1.3, 0, 5.62), (3.7, 0.44, 6.28), b=0.004, skip="-y", solid=True); k.box("south_c", "fabric_wool_dark", (1.42, 0.44, 5.64), (3.58, 0.47, 6.26), b=0.012, skip="-y"); k.box("south_c", OSB, (1.3, 0, 6.28), (3.7, 0.95, 6.5), b=0.004, skip="-y", solid=True); [k.box("south_c", OSB, (a, 0, 5.62), (b, 0.62, 6.28), b=0.004, skip="-y", solid=True) for a, b in ((1.3, 1.42), (3.58, 3.7))]
    # one thing in every room that tells it apart
    P(k, "ph_desk_metal", -8.4, 0, -8.38, N); P(k, "ph_bed_iron", -3.42, 0, -2.3, 0); P(k, "sheet_heap", -3.3, 0, -8.35, 30); P(k, "bookshelf_240", 12.72, 0, -6.6, W); P(k, "ph_stove_old", 6.5, 0, 8.4, S); P(k, "ph_rack_worn", 5.4, 0, 8.55, S); P(k, "tv_wall_old", -1.92, 1.9, 7.9, E, free=True); P(k, "lockers_4", 12.65, 0, 3.0, W); P(k, "filing_cabinet_4_open", 7.45, 0, 8.4, S); P(k, "ward_desk", -12.45, 0, 7.6, E); P(k, "tarp_draped_large", -9.0, 0, 1.98, 2) ; P(k, "ph_chair_plastic", 12.4, 0, 5.0, 100); P(k, "cardboard_flat", 5.25, 0, -3.4, E)
    P(k, "wood_crate", -12.4, 0, -1.75, 4); P(k, "wood_crate_small", -12.42, 0.57, -1.75, 20, free=True); P(k, "ph_tyre", -12.35, 0.09, -8.3, 0, pitch=90, free=True); P(k, "ph_tyre", -12.35, 0.262, -8.3, 40, pitch=90, free=True); P(k, "ph_tyre", -12.33, 0.434, -8.28, 15, pitch=90, free=True)
    P(k, "ph_shelf_steel_low", 4.6, 0, -4.4, W); P(k, "cardboard_box_a", 4.6, 0, -8.62, 4); P(k, "tarp_floor", 3.4, 0, -8.2, 70); P(k, "target_paper_civilian", 12.3, 0, -8.3, 140); P(k, "pallets_stack", 12.42, 0, -4.2, 90); P(k, "ward_bench", 10.9, 0, -8.6, N)
    P(k, "cardboard_boxes_stack", -12.5, 0, 1.9, E); P(k, "ph_trash_bag", -2.55, 0, 8.4, 20); P(k, "pallet", -9.55, 0, 8.45, 0); P(k, "wood_crate", -9.5, 0.15, 8.4, 3, free=True); P(k, "ph_chair_plastic", -12.2, 0, 5.8, 110); P(k, "target_steel_round", -5.6, 0, 8.3, 0)
    P(k, "ward_vending_machine", 6.42, 0, 2.6, W); P(k, "ph_chair_plastic", -1.4, 0, 2.0, 200); P(k, "ph_chair_plastic", -0.7, 0, 8.4, 20); P(k, "step_ladder", 12.2, 0, 1.9, 60); P(k, "paint_can", 11.6, 0, 1.5); P(k, "paint_can", 11.4, 0, 1.58)
    D = decal
    for rid, n, x, z, y in (("hall_w", "1", -4.09, -2.4, W), ("hall_c", "2", 3.4, -8.91, N), ("hall_e", "3", 6.4, -8.91, N), ("south_w", "4", -10.8, 8.91, S), ("south_c", "5", 0.2, 8.91, S), ("south_e", "6", 12.91, 5.6, W)): paint(k, f"stencil_{n}.png", x, 1.7, z, 0.95, 0.95, "wall", y, tint=(0.25, 0.25, 0.24) if n in "25" else None)
    for n, x, z, y, s in (("holes_a", -8.6, -8.91, N, 1.0), ("holes_b", -12.91, -5.6, E, 0.9), ("holes_a", 12.91, -3.2, W, 0.9), ("holes_b", 9.4, -8.91, N, 1.1), ("holes_a", -5.2, 8.91, S, 1.0), ("holes_b", -12.91, 3.4, E, 0.9), ("holes_a", 4.6, 8.91, S, 0.9), ("holes_b", 9.8, 8.91, S, 1.0), ("holes_b", 3.6, -1.03, S, 0.7), ("holes_a", -11.0, 1.03, N, 0.7)): paint(k, n + ".png", x, 1.35, z, s, s, "wall", y)
    for n, x, z, y, w in (("spray_x", -6.2, -1.19, S, 0.7), ("spray_o", 6.6, -1.19, S, 0.6), ("spray_arrow", -10.4, -1.03, S, 0.7), ("spray_tick", 11.6, 1.03, N, 0.6), ("spray_arrow", 5.0, 1.03, N, 0.7), ("spray_bars", -4.09, -7.6, W, 0.6), ("spray_x", 6.91, 3.2, W, 0.7), ("spray_o", -2.09, 2.6, W, 0.6), ("spray_x", 7.09, 7.6, E, 0.6)): paint(k, n + ".png", x, 1.5, z, w, w, "wall", y)
    for x, z, y, a in ((-9.0, -2.4, 0, 0.8), (-2.0, 0.1, 90, 0.6), (6.4, -0.1, -90, 0.6), (2.0, 2.6, 180, 0.8), (-6.4, 2.7, 180, 0.8), (9.2, -2.6, 0, 0.7)): D(k, "footprints_dusty", x, 0, z, yaw=y, alpha=a)
    for x, z, s in ((-10.6, -7.2, 1.2), (3.6, -3.4, 1.0), (11.4, -7.9, 1.0), (-11.4, 4.4, 1.0), (8.4, 7.2, 1.0)): D(k, "dust_corner", x, 0, z, scale=s * 1.4, alpha=0.8); D(k, "scuff_heels", x + 0.8, 0, z - 0.4, yaw=x * 30, scale=1.3, alpha=0.8)
    D(k, "papers_scattered", -5.6, 0, -6.9, yaw=24); D(k, "crack_a", -20.4, 0, 13.6, yaw=30, scale=2.0, alpha=0.7); D(k, "crack_a", 5.4, 0, 19.4, yaw=130, scale=2.0, alpha=0.6); D(k, "tyre_marks", -20.0, 0, 11.3, yaw=8, alpha=0.6); D(k, "tyre_marks", 15.6, 0, -3.6, yaw=90, alpha=0.6)
    for x, y, z, yw, n, s in ((-27.0, 3.3, 3.6, E, "leak_a", 1.6), (-27.0, 3.4, 10.6, E, "leak_rust", 1.6), (-10.0, 4.4, 22.4, S, "leak_b", 1.7), (2.2, 4.3, 22.4, S, "leak_a", 1.8), (17.2, 3.6, 14.0, W, "leak_rust", 1.6), (17.2, 3.5, -1.4, W, "leak_a", 1.6), (-20.4, 4.4, 22.4, S, "leak_rust", 1.6), (-24.6, 5.0, -9.2, N, "leak_b", 1.6)): D(k, n, x, y, z, on="wall", yaw=yw, scale=s, alpha=0.8)
    for x, z, yw in ((-26.98, 11.2, E), (-16.4, 22.4, S), (-5.0, 22.4, S), (6.0, 22.4, S), (17.18, 12.4, W), (17.18, 0.4, W)): D(k, "damp_base", x, 0.3, z, on="wall", yaw=yw, scale=1.3, alpha=0.6)


def services(k):
    """Ducts and trays under the trusses, sockets, boards of a working hall."""
    P = put
    for i in range(9): P(k, "cable_tray_300", -12.2 + i * 3.0, 5.33, 16.9)
    for i in range(3): P(k, "ph_duct_triple_01", -14.9, 5.35, -7.6 + i * 1.8, 0, free=True)
    P(k, "electrical_cabinet", -26.6, 0, 10.2, E); P(k, "fuse_box", -27.0, 1.45, 11.3, E, free=True); P(k, "conduit_200", -27.0, 2.6, 11.0, E, free=True); P(k, "ph_breaker_box", 17.2, 1.3, 8.6, W, free=True); P(k, "pallets_stack", -9.0, TOP, 6.8, 20, free=True); P(k, "ph_ladder", -13.5, 0, 5.2, W, free=True)


def build(k):
    for f in (lights, entrance, course, doors, firing_range, dark_and_throw, ready, house, services): f(k)
