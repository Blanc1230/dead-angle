"""LEVEL 38, fit-out: luminaires, blinds, joinery, lift fronts, services. Coordinates as in level38_shell."""
import math
from archparts import *
from level38_parts import *
from level38_shell import U, H, C, T, DN, WN, SB, PW, PD, MD, ML

N, S, E, W = 180, 0, -90, 90        # yaw of an object standing against that wall
#          room: (starts on, [(x, z)], ceiling, energy, kelvin)
SWITCHED = {
    "meet2": (True, [(24.0, 3.3)], C, 2.5, 4100), "meet3": (True, [(39.75, 14.7)], C, 2.0, 4000), "conf_b": (False, [(43.5, 3.8)], C, 3.0, 4000), "office_4": (False, [(30.0, 3.4)], C, 2.4, 4000),
    "team": (True, [(16.9, 3.3), (19.2, 3.3)], 2.8, 1.9, 4300), "server": (False, [(18.6, 11.4)], 2.8, 2.2, 5000), "archive": (False, [(29.4, 11.4)], 2.8, 2.2, 4000), "security": (True, [(16.8, 24.2)], 2.7, 0.7, 3600),
    "wash": (True, [(31.0, 17.5), (30.75, 14.9)], 2.6, 1.7, 3800), "pantry": (True, [(41.4, 24.4)], 2.8, 1.9, 3300), "print": (True, [(11.35, 14.5)], 2.6, 1.7, 4300), "exec_office": (True, [(43.8, 31.0)], T, 2.3, 3100), "exec_back": (False, [(44.0, 24.4)], T, 2.0, 3200),
    "conf_a": (False, [(4.4, 3.7)], C, 2.8, 4000), "board": (False, [(6.2, 32.0)], T, 2.8, 3200), "mech": (True, [(20.0, 8.6), (28.6, 5.4)], 7.9, 4.6, 4300), "elec": (False, [(24.0, 15.1)], U + 2.9, 1.8, 4300)}


def cabinet(k, g, lo, hi, axis, mat="metal_painted_white", top="wood_oak_desk", bay=0.8):
    """Low storage run with a wooden top; fronts on both long sides."""
    x0, y0, z0 = lo; x1, y1, z1 = hi; k.box(g, "steel_black", (x0 + 0.03, y0, z0 + 0.03), (x1 - 0.03, y0 + 0.07, z1 - 0.03), b=0, skip="-y+y"); k.box(g, "steel_black", (x0 + 0.015, y0 + 0.07, z0 + 0.015), (x1 - 0.015, y1 - 0.03, z1 - 0.015), b=0, skip="+y", texel=0.1)
    k.box(g, top, (x0 - 0.01, y1 - 0.028, z0 - 0.01), (x1 + 0.01, y1, z1 + 0.01), b=0.002, grain=axis); a0, a1 = (x0, x1) if axis == "x" else (z0, z1); n = max(1, round((a1 - a0) / bay)); xs = [a0 + (a1 - a0) * i / n for i in range(n + 1)]
    for at, sg in ((z0 if axis == "x" else x0, -1), (z1 if axis == "x" else x1, 1)): fronts(k, g, axis, at - sg * 0.015, sg, xs, [y0 + 0.075, y1 - 0.034], mat, 0.015, 0.004)
    k.solid(lo, hi, "metal"); caster(k, lo, hi)


def room_lights(k):
    for r, (on, pts, y, e, t) in SWITCHED.items():
        for x, z in pts: light(k, "spot", (x, y - 0.05, z), e, t, rng=8.5 if r != "mech" else 11.0, angle=66, mode="hero" if on else "live", switch=r, soft=0.08, spec=0.3, name=r, fade=0.62, indirect=1.5)


def ceilings(k):
    g6 = lambda a: round((a - 0.3) / 0.6) * 0.6 + 0.3
    # west: suspended lines over the desks; the rows beside the glass have dimmed themselves
    for z in (9.7, 13.9, 18.1):
        for i, x in enumerate((3.0, 4.6, 6.2)): linear(k, "west", x, z, H, on=False)
    for z in (9.7, 19.8): linear(k, "west", 10.2, z, H, on=z < 12, energy=2.6); linear(k, "west", 11.8, z, H, on=True, energy=2.6)
    for z in (11.0, 13.4, 15.8, 18.2, 20.6): linear(k, "west", 14.15, z, H, axis="z", on=z not in (13.4,), energy=2.4)
    for x in (10.6, 12.8): linear(k, "west_n", x, 4.6, H, on=x > 12, energy=2.4)
    # north corridor: one line of light along the rooms
    slot(k, "cor_n", (15.6, 7.05), (32.4, 7.05), 2.7, energy=1.5)
    # hub and office passage
    slot(k, "hub", (9.0, 24.1), (14.2, 24.1), C, energy=1.8); slot(k, "hub", (9.0, 27.4), (14.2, 27.4), C, on=False); slot(k, "cor_sw", (6.35, 23.4), (6.35, 34.4), C, on=False)
    for (x, z, r) in ((2.7, 24.9, "office_1"), (2.7, 29.1, "office_2"), (2.7, 33.9, "office_3")): panels(k, r, [(g6(x - 0.9), g6(z)), (g6(x + 0.9), g6(z))], C, on=False)
    slot(k, "meet1", (9.4, 32.6), (13.2, 32.6), C, on=False)
    # reception: a line under the gallery, a grid of small spots far up that is still off
    slot(k, "recep_low", (15.8, 26.9), (22.0, 26.9), 3.3, energy=0.9, temp=3500); slot(k, "recep_low", (26.0, 26.9), (32.4, 26.9), 3.3, energy=0.9, temp=3500)
    for x in (17.2, 20.6, 24.0, 27.4, 30.8):
        for z in (30.6, 33.8): k.lathe("recep~", "steel_black", (x, T, z), [(0.085, 0.0), (0.085, -0.004), (0.07, -0.004), (0.06, -0.001)], 20); k.lathe("recep~", "light_panel_off", (x, T, z), [(0.06, -0.001), (0, -0.001)], 16)
    for x in (17.0, 20.5, 27.5, 31.0): downlight(k, "gal_n", (x, T, 27.2), 1.0, 3500, angle=52, mat="arch_led_neutral", rng=6)
    # east: evening mode, only the row along the core burns
    on = [(g6(34.2), g6(z)) for z in (9.6, 13.2, 16.8, 20.4)]; off = [(g6(x), g6(z)) for x in (36.3, 43.8, 46.2) for z in (9.6, 13.2, 20.4)] + [(g6(x), g6(20.4)) for x in (39.0, 41.4)] + [(g6(39.6), g6(9.6))]
    panels(k, "east", on, C, energy=2.0); panels(k, "east", off, C, on=False); panels(k, "east", [(g6(43.8), g6(17.0))], C, energy=1.8)
    panels(k, "east_n", [(g6(36.0), g6(2.4)), (g6(36.0), g6(5.2))], C, on=False)
    slot(k, "cor_e", (35.2, 23.2), (35.2, 25.6), 2.8, energy=1.8)
    for x in (36.6, 40.0, 43.4): slot(k, "lounge", (x, 28.6), (x, 33.8), C, on=False)
    # switched rooms: glowing bodies that follow the switch
    for r, pts, y, size in (("meet2", [(22.5, 3.3), (24.0, 3.3), (25.5, 3.3)], C, (1.2, 0.3)), ("meet3", [(38.9, 14.7), (40.6, 14.7)], C, (1.2, 0.3)), ("conf_b", [(41.7, 3.3), (43.5, 3.3), (45.3, 3.3)], C, (0.6, 0.6)), ("office_4", [(29.1, 3.3), (30.9, 3.3)], C, (0.6, 0.6)), ("team", [(16.5, 3.3), (18.3, 3.3), (19.5, 3.3)], 2.8, (0.6, 0.6)),
                            ("security", [(16.5, 24.3)], 2.7, (0.6, 0.6)), ("print", [(10.4, 14.5), (12.2, 14.5)], 2.6, (0.6, 0.6)), ("wash", [(31.0, 17.5), (30.75, 14.9)], 2.6, (0.6, 0.6)), ("pantry", [(39.6, 24.4), (41.4, 24.4), (43.2, 24.4)], 2.8, (1.2, 0.3)), ("conf_a", [(2.7, 3.3), (4.5, 3.3), (6.3, 3.3)], C, (1.2, 0.3)), ("exec_back", [(42.0, 24.4), (46.0, 24.4)], T, (0.3, 0.3)), ("exec_office", [(41.4, 28.6), (43.8, 31.2), (46.2, 33.8)], T, (0.3, 0.3)), ("board", [(3.2, 32.0), (6.2, 32.0), (9.2, 32.0)], T, (1.5, 0.12))): panels(k, r, pts, y, True, switch=r, energy=0, size=size, mat="light_panel_warm" if r == "pantry" else "light_panel_cool")
    # lobby: grazing light on the stone, both floors
    for r, y, e, z0, z1 in (("lobby", C, 1.5, 14.0, 25.6), ("lobby_u", U + C, 0.8, 17.2, 25.6)):
        for x in (22.40, 25.60): slot(k, r, (x, z0), (x, z1), y, energy=e, w=0.05, temp=3400, rng=5.0)
    slot(k, "lobby_n", (24.0, 9.9), (24.0, 13.0), 2.5, energy=0.8, w=0.04, temp=3400)
    panels(k, "car", [(21.1, 21.25)], 2.4, energy=1.1, size=(1.2, 0.9), rng=3.0, temp=3600)
    # upper floor
    for x in (2.6, 5.6, 8.6, 11.6): slot(k, "ante", (x, 23.4), (x, 27.0), T, energy=0.8 if x > 3 else 0.5, w=0.05, temp=3300)
    light(k, "area", (6.2, T - 0.05, 28.35), 1.1, 3000, dir=(0, -1, -0.35), rng=5.5, size=[11.0, 0.08], up=(1, 0, 0), mode="bake"); k.box("board~", "arch_led_dim", (0.4, T - 0.012, 28.2), (12.2, T - 0.006, 28.235), b=0, skip="+y")
    slot(k, "gal_w", (13.7, 28.8), (13.7, 35.2), T, energy=0.8, w=0.05, temp=3300, on=False)
    slot(k, "exec_rec", (39.0, 23.4), (39.0, 35.2), T, energy=1.2, w=0.05, temp=3200); downlight(k, "exec_rec", (36.2, T, 25.0), 1.4, 3200, angle=40, mat="arch_led_neutral"); downlight(k, "exec_rec", (36.2, T, 27.6), 1.4, 3200, angle=40, mat="arch_led_neutral")
    # maintenance: battens on the ceiling, every other one dead
    for r, x, y, z, a, e in (("mw", 19.1, 2.7, 16.4, 90, 1), ("mw", 19.1, 2.7, 20.6, 90, 0), ("mw", 19.1, 2.7, 24.2, 90, 0.8), ("me", 28.9, 2.7, 15.2, 90, 0.8), ("me", 28.9, 2.7, 19.4, 90, 0), ("me", 28.9, 2.7, 23.6, 90, 1), ("riser_w", 21.0, 2.7, 15.1, 0, 0), ("riser_e", 27.0, 2.7, 15.1, 0, 0), ("mw_u", 19.1, U + 2.7, 17.4, 90, 0.9), ("mw_u", 19.1, U + 2.7, 23.2, 90, 0), ("me_u", 28.9, U + 2.7, 16.4, 90, 0), ("me_u", 28.9, U + 2.7, 22.4, 90, 0.9),
                             ("stair_a", 16.8, T, 14.6, 0, 1.6), ("stair_b", 31.2, T, 20.3, 0, 1.6), ("archive", 28.0, 2.8, 11.4, 0, 0.3), ("archive", 31.0, 2.8, 11.4, 0, 0), ("server", 17.2, 2.8, 11.4, 90, 0), ("server", 20.2, 2.8, 11.4, 90, 0), ("elec", 22.0, U + 2.9, 15.1, 0, 0), ("elec", 26.0, U + 2.9, 15.1, 0, 0), ("mech", 20.0, 7.9, 8.6, 0, 1), ("mech", 28.6, 7.9, 5.4, 0, 1), ("mech", 24.5, 7.9, 11.6, 0, 0.9), ("mech", 17.0, 7.9, 3.8, 90, 0)):
        sw = dict(switch=r) if r in SWITCHED and (r, x) != ("mech", 17.0) else {}          # one tube in the plant room is dead for good, the others go with the switch
        put(k, "batten_125_lit" if e or sw else "batten_125_dead", x, y, z, a, free=True, **sw)
        if e and r not in ("mech",) or r == "mech" and z > 11: light(k, "area", (x, y - 0.11, z), 1.5 * max(e, 0.01), 4300, rng=6.5, size=[1.2, 0.12], up=(0, 0, 1) if a == 0 else (1, 0, 0), mode="bake") if e else None
    for x, y, z, a in ((15.303, 2.62, 19.2, E), (32.697, 2.62, 24.9, W)): put(k, "emergency_light", x, y, z, a); light(k, "spot", (x + (0.2 if a == E else -0.2), y, z), 1.0, 4000, dir=(0.5 if a == E else -0.5, -1, 0), rng=6, angle=62, mode="bake")
    put(k, "emergency_light", 24.9, U + 2.45, 16.597, S); light(k, "spot", (24.9, U + 2.4, 16.35), 1.3, 4000, dir=(-0.25, -1, -0.6), rng=6, angle=66, mode="bake")          # switch room
    light(k, "area", (47.7, U + 1.5, 24.3), 0.55, 6300, dir=(-1, -0.15, 0), rng=7.5, size=[3.2, 2.4], up=(0, 1, 0), mode="bake")          # evening sky into the private suite
    for x, y, z, a in ((16.7, -0.35, 19.997, S), (31.2, -0.35, 25.697, S)): put(k, "emergency_light", x, y + 0.55, z, a); light(k, "spot", (x, y + 0.5, z - 0.25), 1.2, 4000, dir=(0, -1, -0.35), rng=5, angle=62, mode="bake")


def slat_ceiling(k):
    """Walnut blades under the high ceiling of the reception, parallel to the glass; the spots sit between them."""
    slats(k, "recep", "x", 15.02, 32.98, 29.35, 35.75, T, pitch=0.16, w=0.045, h=0.13, mat=WN); k.box("recep", "steel_black", (15.0, T - 0.004, 29.3), (33.0, T, 35.8), b=0, skip="+y", texel=0.12)


def blinds(k):
    B = lambda ax, at, inn, a, y1, drop, r, n=1: [blind(k, r + "~", ax, at, inn, a + i * 1.5 + 0.04, a + (i + 1) * 1.5 - 0.04, y1, drop) for i in range(n)]
    # west wing: somebody at the third desk could not see the screen
    for a, d in ((7.5, 0.35), (9.0, 2.35), (10.5, 2.2), (12.0, 0.5), (13.5, 2.9), (15.0, 1.5), (16.5, 2.9), (18.0, 0.4), (19.5, 0.4), (21.0, 0.8)): B("z", 0.0, 1, a, H, d, "west")
    for a, d in ((22.8, 1.0), (24.0, 1.7), (25.5, 0.3)): B("z", 0.0, 1, a, C, d, "office_1") if a != 22.8 else None
    for a, d in ((27.0, 0.3), (28.5, 2.45), (30.0, 2.45)): B("z", 0.0, 1, a, C, d, "office_2")
    for a, d in ((31.5, 0.3), (33.0, 0.9), (34.5, 0.3)): B("z", 0.0, 1, a, C, d, "office_3")
    for a, d in ((0.0, 0.3), (1.5, 0.3), (3.0, 1.3)): B("x", 36.0, -1, a, C, d, "office_3")
    for a, d in ((0.0, 0.8), (1.5, 0.8), (3.0, 1.9), (4.5, 1.9), (6.0, 0.4)): B("z", 0.0, 1, a, C, d, "conf_a")
    for a, d in ((7.5, 0.3), (9.0, 0.3), (10.5, 1.2), (12.0, 2.3), (13.5, 0.3)): B("x", 36.0, -1, a, C, d, "meet1")
    for a, d in ((15.0, 2.5), (16.5, 2.55), (18.0, 2.4), (19.5, 1.2)): B("x", 0.0, 1, a, 2.8, d, "team")
    for a, d in ((27.0, 1.9), (28.5, 2.6), (30.0, 2.6), (31.5, 0.6)): B("x", 0.0, 1, a, C, d, "office_4")
    for a, d in ((33.0, 0.3), (34.5, 1.4), (36.0, 0.3), (37.5, 0.3), (39.0, 0.3), (40.5, 1.8), (42.0, 0.3)): B("x", 36.0, -1, a, C, d, "lounge")
    for a, d in ((9.0, 0.3), (10.5, 0.3), (12.0, 1.9), (13.5, 1.9), (18.0, 0.5), (19.5, 0.3)): B("z", 48.0, -1, a, C, d, "east")
    for a, d in ((28.5, 0.35), (30.0, 0.35), (31.5, 1.3), (33.0, 1.3), (34.5, 0.35)): B("z", 0.0, 1, a, T, d, "board")
    for a, d in ((40.5, 0.4), (42.0, 2.0), (43.5, 0.4), (45.0, 0.4), (46.5, 1.0)): B("x", 36.0, -1, a, T, d, "exec_office")


def lifts(k):
    """Steel fronts with a stone frame; one car stands open."""
    for x, sg, y, zs in ((22.3, 1, 0, (18.3, 24.2)), (25.7, -1, 0, (18.3, 21.25, 24.2)), (22.3, 1, U, (18.3, 21.25, 24.2)), (25.7, -1, U, (18.3, 21.25, 24.2))):
        for z in zs:          # the leaves run 3 cm behind the wall face, so the marble ends at the frame
            put(k, "elevator_front", x + sg * 0.003, y, z, E if sg > 0 else W, free=True); k.opening("z", x - sg * 0.1, z, 1.1, y, y + 2.09, reach=0.15, kind="shaft", reveal=SB)
            k.box("lobby~" if y == 0 else "lobby_u~", "steel_black", (x - sg * 0.1 - 0.005, y, z - 0.56), (x - sg * 0.1 + 0.005, y + 2.11, z + 0.56), b=0, solid=True)
        g = "lobby" if y == 0 else "lobby_u"
        for z in (19.78, 22.75):
            put(k, "l38_call_panel", x + sg * 0.003, y + 1.1, z, E if sg > 0 else W, free=True)
    # surround of the open lift, parked leaves, sill, cabin
    for a, b, u, v in ((20.52, 20.70, 0, 2.42), (21.80, 21.98, 0, 2.42), (20.70, 21.80, 2.15, 2.42)): k.box("lobby", "marble_dark_plain", (22.296, u, a), (22.36, v, b), b=0.003, skip="-x")
    for a, b in ((20.60, 20.72), (21.78, 21.90)): k.box("car", SB, (22.06, 0.01, a), (22.10, 2.14, b), b=0.002, solid=True, grain="y")
    k.box("car", SB, (22.0, -0.012, 20.70), (22.30, 0.002, 21.80), b=0.001, skip="-y", grain="z"); k.box("car", "mirror", (20.258, 0.95, 20.45), (20.264, 2.15, 22.05), b=0, skip="-x")
    k.tube("car~", SB, [(20.31, 0.9, 20.4), (20.31, 0.9, 22.1)], 0.018, 12); put(k, "l38_cabin_panel", 21.55, 1.2, 22.247, S, free=True)


def joinery(k):
    # west wing: low storage in front of the hub, planting on top
    cabinet(k, "west", (6.1, 0, 21.75), (9.9, 1.12, 22.2), "x"); cabinet(k, "west_n", (9.7, 0, 5.75), (13.0, 1.12, 6.2), "x"); cabinet(k, "east", (35.2, 0, 15.6), (35.65, 1.12, 18.2), "z"); cabinet(k, "east_n", (34.4, 0, 1.4), (38.0, 1.12, 1.85), "x")
    # team room and exec: shelving
    k.linings[("exec_rec", "z", -1)] = 0.0
    # phone booths in the hub
    for z in (22.85, 24.35):
        x0, x1 = 13.75, 14.98; z1 = z + 1.42; g = "hub"
        for lo, hi, m in (((x0, 0, z), (x1, 2.32, z + 0.07), "felt_acoustic"), ((x0, 0, z1 - 0.07), (x1, 2.32, z1), "felt_acoustic"), ((x0, 2.25, z), (x1, 2.36, z1), "felt_acoustic"), ((x1 - 0.06, 0, z), (x1, 2.3, z1), "felt_acoustic")): k.box(g, m, lo, hi, b=0.006, skip="-y" if lo[1] == 0 else "", solid=True); caster(k, lo, hi)
        k.box(g, "steel_black", (x0 - 0.02, 0, z), (x0 + 0.03, 2.36, z + 0.05), b=0.002, skip="-y"); k.box(g, "steel_black", (x0 - 0.02, 0, z1 - 0.05), (x0 + 0.03, 2.36, z1), b=0.002, skip="-y"); k.box(g, "steel_black", (x0 - 0.02, 2.31, z), (x0 + 0.03, 2.36, z1), b=0.002)
        k.box(g, "wood_oak_desk", (14.42, 1.02, z + 0.07), (14.92, 1.05, z1 - 0.07), b=0.002, grain="z", solid=True); k.box(g + "~", "light_panel_cool", (14.2, 2.245, z + 0.5), (14.5, 2.25, z + 0.92), b=0, skip="+y"); light(k, "area", (14.35, 2.22, z + 0.71), 0.6, 3800, rng=2.6, size=[0.4, 0.3], up=(1, 0, 0), mode="bake")
    # print room counter with paper stock below
    k.box("print", "wood_oak_desk", (9.52, 0.88, 12.52), (12.3, 0.92, 13.12), b=0.002, grain="x", skip="-x-z", solid=True); k.box("print", "metal_painted_white", (9.52, 0.06, 12.52), (11.6, 0.88, 13.06), b=0.002, skip="-x-z+y", solid=True)
    fronts(k, "print", "x", 13.06, 1, [9.52, 10.2, 10.9, 11.6], [0.08, 0.87], "metal_painted_white", 0.015, 0.004)
    k.box("print", "wood_oak_desk", (9.52, 1.62, 12.52), (13.0, 1.65, 12.82), b=0.002, grain="x", skip="-x-z")
    # pantry bar towards the lounge and a high window bench
    k.box("pantry", "terrazzo", (40.2, 1.02, 25.35), (45.6, 1.07, 26.0), b=0.004, solid=True); k.box("pantry", "wood_oak_desk", (40.3, 0.08, 25.42), (45.5, 1.02, 25.8), b=0.003, solid=True, grain="y"); k.box("pantry", "steel_black", (40.35, 0, 25.47), (45.45, 0.08, 25.75), b=0, skip="-y+y"); caster(k, (40.2, 0, 25.4), (45.6, 1.07, 26.0))
    # board lounge: wall of books and a long bench under the window line
    b = shelves(k, "ante", "x", 22.5, 1, 2.0, 11.0, U, U + 2.7, depth=0.36, cols=8, rows=6, mat=WN, back="wood_espresso")
    for a0, a1, y, h in b: k.ent("bays", a0=a0, a1=a1, y=y, h=h, z=22.5 + 0.36, room="ante")
    caster(k, (2.0, U, 22.5), (11.0, U + 2.7, 22.86))
    # executive office: wall of cupboards with an open niche
    b = shelves(k, "exec_office", "z", 39.6, 1, 30.4, 34.6, U, U + 2.4, depth=0.36, cols=4, rows=6, mat=WN, back="wood_espresso")
    for a0, a1, y, h in b: k.ent("bays", a0=a0, a1=a1, y=y, h=h, z=39.6 + 0.36, room="exec_office")
    # wash room: basins on a stone shelf, cubicle walls
    k.box("wash", "marble_dark_plain", (29.8, 0.82, 13.75), (30.32, 0.87, 16.2), b=0.003, skip="-x", solid=True); k.box("wash", "mirror", (29.803, 1.1, 13.9), (29.81, 2.1, 16.05), b=0, skip="-x")
    for z in (14.3, 15.6): k.lathe("wash", "metal_painted_white", (30.08, 0.87, z), [(0.0, 0.012), (0.12, 0.014), (0.17, 0.05), (0.19, 0.10), (0.20, 0.10), (0.18, 0.0)], 28); k.tube("wash~", SB, [(29.86, 0.87, z), (29.86, 1.12, z), (29.98, 1.12, z)], 0.011, 10)
    for z in (13.72, 15.05): k.box("wash", "metal_painted_grey", (31.35, 0.12, z + 1.30), (32.7, 2.1, z + 1.33), b=0.002, solid=True); k.box("wash", "metal_painted_grey", (31.35, 0.12, z), (31.38, 2.1, z + 0.36), b=0.002, solid=True); k.box("wash", "metal_painted_grey", (31.35, 0.12, z + 1.06), (31.38, 2.1, z + 1.33), b=0.002, solid=True); k.box("wash", SB, (31.33, 2.07, z), (31.40, 2.11, z + 1.33), b=0.002)


def plant(k):
    """Risers, tanks, a wire cage and pipework that divide the plant room into aisles."""
    g = "mech"; Z = "steel_galvanized"; top = 7.9
    for x0, z0, x1, z1 in ((18.5, 8.6, 19.6, 9.3), (26.1, 9.4, 27.2, 10.1), (24.9, 2.2, 25.9, 2.9)):
        k.box(g, Z, (x0, U + 0.12, z0), (x1, top, z1), b=0.004, skip="+y", solid=True, texel=0.1); k.box(g, "concrete_floor_rough", (x0 - 0.08, U, z0 - 0.08), (x1 + 0.08, U + 0.12, z1 + 0.08), b=0.008, skip="-y"); caster(k, (x0, U, z0), (x1, top, z1))
        for y in (U + 1.25, U + 2.45): k.box(g, Z, (x0 - 0.03, y, z0 - 0.03), (x1 + 0.03, y + 0.035, z1 + 0.03), b=0.002, texel=0.12)
    for x in (28.6, 29.8, 31.0):
        k.lathe(g, "metal_painted_grey", (x, U, 2.35), [(0, 0.16), (0.40, 0.16), (0.47, 0.24), (0.48, 0.32), (0.48, 1.72), (0.45, 1.84), (0.30, 1.95), (0.08, 2.0), (0.08, 2.1), (0, 2.1)], 32, texel=0.08); k.solid((x - 0.42, U, 1.93), (x + 0.42, U + 2.0, 2.77), "metal"); caster(k, (x - 0.42, U, 1.95), (x + 0.42, U + 1.9, 2.75))
        for a in (45, 135, 225, 315): dx, dz = 0.36 * math.cos(math.radians(a)), 0.36 * math.sin(math.radians(a)); k.box(g, "steel_black", (x + dx - 0.03, U, 2.35 + dz - 0.03), (x + dx + 0.03, U + 0.2, 2.35 + dz + 0.03), b=0.002, skip="-y+y")
        k.tube(g + "~", "metal_painted_grey", [(x, U + 2.08, 2.35), (x, U + 2.95, 2.35), (x, U + 2.95, 3.6)], 0.045, 12)
    # cage of perforated sheet round the control panels
    for a, b in (((22.9, 10.7), (24.7, 10.7)), ((24.7, 9.0), (24.7, 10.7))):
        ax = a[1] == b[1]; n = 2
        for i in range(n):
            t0, t1 = i / n, (i + 1) / n; p = (a[0] + (b[0] - a[0]) * t0, a[1] + (b[1] - a[1]) * t0); q = (a[0] + (b[0] - a[0]) * t1, a[1] + (b[1] - a[1]) * t1)
            lo, hi = ((p[0] + 0.03, U + 0.1, p[1] - 0.004), (q[0] - 0.03, U + 2.1, q[1] + 0.004)) if ax else ((p[0] - 0.004, U + 0.1, p[1] + 0.03), (q[0] + 0.004, U + 2.1, q[1] - 0.03)); k.box(g, "metal_perforated", lo, hi, b=0.0, texel=0.1, solid=True)
            for c in (p, q): k.box(g, "steel_black", (c[0] - 0.025, U, c[1] - 0.025), (c[0] + 0.025, U + 2.15, c[1] + 0.025), b=0.002, skip="-y", texel=0.12)
    # flow and return under the ceiling, drops to the pumps
    for z, y in ((8.0, U + 2.85), (8.3, U + 2.85), (8.58, U + 2.85)): k.tube(g + "~", "metal_painted_grey" if z < 8.5 else "brass_aged", [(15.35, y, z), (32.65, y, z)], 0.075 if z < 8.5 else 0.02, 12)
    for x, z in ((17.0, 10.6), (17.0, 11.8)): k.tube(g + "~", "metal_painted_grey", [(x, U + 0.55, z), (x, U + 2.55, z), (x, U + 2.55, 8.3), (x, U + 2.8, 8.3)], 0.05, 12)
    for x in (16.2, 20.4, 24.2, 28.4, 31.8): k.box(g + "~", "steel_black", (x - 0.02, U + 2.72, 7.85), (x + 0.02, U + 2.76, 8.75), b=0.001); [k.tube(g + "~", "steel_black", [(x, U + 2.74, z), (x, top, z)], 0.005, 6) for z in (7.87, 8.73)]


def services(k):
    """Everything under the open slab of the west wing, in the plant room and in the service corridors."""
    for i in range(5): small(k, "duct_round_300", 11.9, H, 8.4 + i * 3.0, 90)
    for i in range(4): small(k, "cable_tray_300", 1.9 + i * 3.0, H, 16.3)
    for i in range(7): small(k, "sprinkler_pipe_200", 1.2 + i * 2.0, H, 12.4)
    for i in range(7): small(k, "sprinkler_pipe_200", 1.2 + i * 2.0, H, 20.7)
    for i in range(3): small(k, "duct_straight_200", 7.0, H, 8.6 + i * 2.01)
    for i in range(2): small(k, "duct_straight_200", 10.4, H, 1.6 + i * 2.01)
    for i in range(6): small(k, "sprinkler_pipe_200", 19.05, 2.7, 14.8 + i * 2.0, 90); small(k, "conduit_200", 28.203, 2.45, 14.8 + i * 1.8, E)
    for i in range(6): put(k, "pipe_run_200", 19.797, 2.45, 14.7 + i * 2.0, W, free=True)          # over the riser door, from wall to wall
    # louvre light in the plant room comes from the sky; the machines stand on plinths
    for x, z, a in ((19.4, 5.4, 0), (24.6, 5.0, 0), (29.8, 9.3, 90)): k.box("mech", "concrete_floor_rough", (x - (1.45 if a == 0 else 0.8), U, z - (0.8 if a == 0 else 1.45)), (x + (1.45 if a == 0 else 0.8), U + 0.1, z + (0.8 if a == 0 else 1.45)), b=0.01, skip="-y", solid=True)
    for i in range(6): small(k, "duct_straight_200", 22.0, 7.9, 2.6 + i * 2.01)
    for i in range(5): small(k, "duct_straight_200", 17.4 + i * 2.01, 7.9, 9.6, 90)
    for i in range(5): small(k, "cable_tray_300", 17.0 + i * 3.0, 7.5, 12.2)
    for i in range(3): small(k, "duct_round_300", 27.6, 7.9, 3.0 + i * 3.0, 90)


def build(k):
    for f in (ceilings, room_lights, slat_ceiling, blinds, lifts, joinery, plant, services): f(k)
