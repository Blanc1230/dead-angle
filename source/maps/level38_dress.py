"""LEVEL 38, dressing. 17:35, five minutes after the bell of a fire drill that was not a drill: coats on chairs, a call still running,
a cake with one slice gone. Desks are laid out seat by seat, so no two of them are the same."""
import math, random
from level38_parts import *
from level38_shell import U, H, C, T
import level38_dress_upper

N, S, E, W = 180, 0, -90, 90        # yaw of an object standing against that wall
DT = .7305                          # desk top
R = random.Random(17)


def at(x, z, yaw, px, pz):
    a = math.radians(yaw); c, s = math.cos(a), math.sin(a); return x + px * c + pz * s, z - px * s + pz * c


# (id, across, depth from the front edge, turn); the person sits at -z and looks along +z, +x is to their left
A = [("monitors_dual_a", 0, .66), ("keyboard", 0, .24), ("mouse", -.32, .24), ("mug_white", .42, .30, 40), ("papers_scattered", -.52, .28, 10)]
B = [("monitor_27_b", .05, .58, -4), ("laptop_open", -.46, .36, -18), ("keyboard", .08, .22, 3), ("mouse", -.24, .20), ("notebook_open", .52, .24, 14), ("paper_cup_lid", .40, .46), ("photo_frame_b", .66, .60, 18)]
C_ = [("monitors_dual_off", 0, .66), ("keyboard", 0, .26), ("mouse", -.30, .25), ("papers_stack_low", .55, .30, -6), ("pen_cup", .44, .56), ("desk_plant", -.64, .56), ("telephone_desk", -.56, .28, 8)]
E_ = [("monitor_ultrawide", 0, .58, 2), ("keyboard", .02, .22, -4), ("mouse", -.30, .22), ("headphones", .48, .30, 60), ("mug_red", .38, .48, 100), ("sticky_pad", -.42, .36, 12), ("notebook_closed", -.58, .24, -10)]
F = [("monitor_27_h", 0, .58), ("keyboard", 0, .24), ("mouse", -.28, .24), ("docking_station", .40, .60), ("paper_tray", .60, .36, 4), ("mug_dark", -.40, .42), ("papers_stack_high", -.60, .40, 6)]
G = [("monitors_dual_c", 0, .66), ("keyboard", 0, .26, 6), ("mouse", -.30, .28), ("paper_cup_crushed", .30, .30), ("papers_scattered", .52, .30, -20), ("telephone_off_hook", -.50, .30, 6)]
L_ = [("monitors_dual_b", 0, .66), ("keyboard", -.06, .40, 8), ("mouse", -.40, .30), ("l38_lunch", .10, .17, 176), ("tumbler_water", .40, .34), ("telephone_desk", -.60, .40, 14), ("ph_photo_frame", .64, .62, 30)]
J = [("monitor_27_e", 0, .58, 3), ("keyboard", .02, .25), ("mouse", -.30, .25), ("l38_cake_plate", .44, .30, 40), ("notebook_open", -.55, .28, -12), ("ph_plant_succulent", .66, .62), ("ph_stapler", .62, .24, 70)]
K = [("docking_station", .40, .60), ("laptop_closed", 0, .28, 5), ("desk_lamp", -.60, .56, 200), ("ph_binder_closed", .40, .22, -8), ("books_stack", -.36, .56, 12)]
M = [("docking_station", .4, .62)]
O_ = [("monitor_27_d", -.12, .58, 6), ("monitor_27_off", .52, .56, -20), ("keyboard", -.05, .24), ("mouse", -.36, .22), ("ph_notepad_yellow", .46, .24, 8), ("ph_pen_cup", -.62, .58), ("paper_cup_lid", -.52, .34)]
P_ = [("monitors_dual_a", 0, .66), ("keyboard", .0, .22, -5), ("mouse", -.31, .20), ("l38_spill", .34, .34, 200), ("papers_stack_low", -.56, .30, 5), ("sticky_pad", -.40, .54)]
Q = [("monitor_27_g", 0, .56, -3), ("keyboard", 0, .22), ("mouse", -.30, .24), ("headphones", -.55, .36, -30), ("mug_dark", .36, .44, 70), ("binders_row_office", .52, .60, 0)]
X_ = [("monitor_27_c", .10, .58), ("keyboard", .06, .24, 4), ("mouse", -.24, .24), ("l38_leaflet", .50, .28, 24), ("ph_clipboard", -.52, .30, -10), ("mug_white", -.44, .52, 200), ("photo_frame_c", .60, .60, 20)]


def seat(k, x, z, yaw, items, chair="task_chair", cz=-.32, cr=0.0, cx=0.0, edge=.80):
    for i in items:
        px, pz = at(x, z, yaw, i[1] + R.uniform(-.012, .012), i[2] - edge + .02 + R.uniform(-.008, .012)); small(k, i[0], round(px, 3), DT + (.0006 if "paper" in i[0] or "leaflet" in i[0] else 0), round(pz, 3), yaw + (i[3] if len(i) > 3 else 0) + R.uniform(-3, 3))
    if chair: px, pz = at(x, z, yaw, cx, -edge + cz); put(k, chair, round(px, 3), 0, round(pz, 3), yaw + 180 + cr)


def bench(k, x, z, yaw, n, seats, bins=True):
    """seats: list of (layout, chair, options) starting at -x on the near side, then the far side."""
    put(k, f"desk_bench_{n}", x, 0, z, yaw); m = n // 2
    for i, s in enumerate(seats):
        if s is None: continue
        back = i >= m; px, pz = at(x, z, yaw, (i % m - (m - 1) / 2) * 1.6, 0); it, ch, opt = (list(s) + [{}])[:3]; seat(k, px, pz, yaw + (180 if back else 0), it, ch, **opt)


def west(k):
    J_, V_, N_ = "task_chair_jacket", "task_chair_jacket_navy", "task_chair_noarms"
    bench(k, 4.5, 9.7, 0, 6, [(A, "task_chair", dict(cr=18)), (B, V_, dict(cr=-12)), (L_, "task_chair", dict(cz=-.52, cr=34)), (C_, "task_chair", dict(cz=-.05)), (E_, J_, dict(cr=8)), (O_, "task_chair", dict(cz=-.46, cr=-28))])
    bench(k, 3.7, 13.9, 0, 4, [(G, None), (X_, J_, dict(cr=10)), (P_, "task_chair", dict(cz=-.55, cr=48)), (F, N_, dict(cz=-.02))])
    bench(k, 4.5, 18.1, 0, 6, [(J, "task_chair", dict(cr=-20)), (Q, N_, dict(cr=10)), (A, V_, dict(cr=5)), (K, "task_chair", dict(cz=.0)), (B, "task_chair", dict(cz=-.6, cr=-50)), (C_, "task_chair", {})])
    bench(k, 11.0, 9.7, 0, 4, [(F, "task_chair", dict(cr=9)), (E_, "task_chair", dict(cz=-.44, cr=26)), (O_, J_, dict(cr=-14)), (G, N_, dict(cz=-.5, cr=30))])
    bench(k, 11.0, 19.8, 0, 4, [(B, V_, dict(cr=12)), (K, "task_chair", dict(cz=.02)), (Q, "task_chair", dict(cr=-9)), (L_, "task_chair", dict(cz=-.5, cr=24))])
    # somebody got up so fast that the chair went over
    put(k, "task_chair", 2.55, .33, 12.05, 130, roll=88, free=True); small(k, "papers_scattered", 2.0, .002, 12.6, 50); small(k, "papers_scattered", 1.7, .002, 11.7, 200); small(k, "paper_ball", 3.2, 0, 12.2); small(k, "l38_spill_floor", 5.0, .001, 14.86, 30)
    for x, z, a in ((2.2, 9.22, 0), (6.8, 10.18, 180), (2.2, 18.58, 180), (6.8, 17.62, 0), (9.6, 9.22, 0), (12.4, 20.28, 180)): put(k, "pedestal_drawers", x, 0, z, a)
    for x, z in ((3.0, 9.3), (4.6, 14.2), (3.95, 18.5), (10.2, 19.3)): loose(k, "bin", x, 0, z)
    small(k, "bag_leather", 5.95, 0, 9.35, 80); small(k, "backpack", 3.95, 0, 17.75, 160); small(k, "backpack", 9.6, 0, 20.2, 20)
    # the birthday: a standing table between two rows
    put(k, "high_table", 7.55, 0, 14.6, 90); y = 1.05; small(k, "l38_cake", 7.55, y, 14.35, 205); small(k, "ph_plate_stack", 7.72, y, 15.1); small(k, "l38_cake_plate", 7.38, y, 14.95, 200); small(k, "l38_cake_plate", 7.70, y, 13.95, 20); small(k, "paper_cup_lid", 7.36, y, 14.05); small(k, "tumbler", 7.75, y, 14.72); small(k, "tumbler_water", 7.42, y, 15.25)
    put(k, "bar_stool", 8.25, 0, 14.95, 78); put(k, "bar_stool", 6.95, 0, 14.0, -110)
    # planting, boards, coats
    put(k, "planter_round", .75, 0, 21.4, 30); put(k, "planter_round", 8.95, 0, 12.0, 110); put(k, "planter_long", 1.0, 0, 15.2, 90, scale=.8); put(k, "coat_stand", 8.7, 0, 21.3, 20); put(k, "whiteboard_mobile_rota", 8.75, 0, 16.9, 116)
    for x, i in ((6.6, "papers_stack_high"), (7.4, "binders_row_office"), (8.6, "ph_vase_white_square"), (9.3, "binders_row_office")): small(k, i, x, 1.12, 21.98, 180 + R.uniform(-9, 9))
    put(k, "fire_extinguisher_wall", 14.997, .55, 12.75, W, free=True); put(k, "fire_alarm_button", 14.997, 1.3, 13.2, W, free=True); put(k, "sign_exit_lit", 14.997, 2.35, 14.45, W, free=True); put(k, "l38_leaflet_wall", 14.997, 1.55, 15.5, W, free=True); put(k, "wall_clock_office", 14.997, 2.45, 17.0, W, free=True); put(k, "sign_l38_stairs", 14.997, 1.55, 13.65, W, free=True)
    put(k, "art_strata_wide", 14.997, 1.65, 19.2, W, free=True); put(k, "sign_l38_3812", 14.997, 1.5, 9.25, W, free=True)


def west_wall(k):
    """The white end wall of the west office: a board for everything nobody wants to throw away."""
    put(k, "whiteboard_wall", 2.9, 1.5, 22.497, S, free=True); put(k, "ph_art_frame_b", 4.65, 1.55, 22.497, S, free=True); put(k, "filing_cabinet", 4.9, 0, 22.0, S)


def print_room(k):
    put(k, "copier", 12.7, 0, 15.95, S); put(k, "shredder", 11.75, 0, 16.2, S); put(k, "waste_bin", 11.2, 0, 16.25)
    for x, i, a in ((9.85, "papers_stack_high", 0), (10.3, "paper_tray", 184), (10.7, "papers_stack_low", 176), (11.15, "ph_stapler", 40), (11.6, "papers_scattered", 0)): small(k, i, x, .921, 12.8, a)
    for x, i in ((9.9, "binders_row_office"), (10.7, "binders_row_office"), (11.6, "carton_small"), (12.2, "carton_small")): small(k, i, x, 1.651, 12.67, 180)
    put(k, "carton_medium", 12.3, 0, 12.85, 8); put(k, "carton_medium", 12.3, .32, 12.86, -6); small(k, "papers_scattered", 10.6, .002, 14.9, 70); small(k, "paper_ball", 11.6, 0, 15.2); small(k, "paper_ball", 11.9, 0, 15.5)
    put(k, "sign_l38_3822", 13.303, 1.5, 12.68, E, free=True); k.ent("sounds", sound="loop_printer", pos=[12.7, .9, 15.9], db=0)


def west_north(k):
    put(k, "rug_dark", 11.7, 0, 2.9, 0, scale=1.2); put(k, "armchair_lounge", 10.95, .01, 2.0, -50); put(k, "armchair_lounge", 12.9, .01, 3.7, 118); put(k, "armchair_lounge", 11.5, .01, 4.35, 10); put(k, "ph_coffee_table_round", 11.7, .01, 2.95, 20); small(k, "laptop_sleep", 11.45, .50, 2.75, 120); small(k, "paper_cup_lid", 12.0, .50, 3.1); small(k, "magazines_fan", 11.8, .50, 2.6, 60)
    put(k, "whiteboard_wall_week", 9.103, 1.5, 4.6, E, free=True); put(k, "planter_tree", 13.7, 0, 1.4, 40, scale=.92); put(k, "coat_stand", 14.4, 0, 5.4, 60)
    for x, i in ((10.1, "books_row_60"), (11.0, "ph_vase_white_round"), (12.3, "papers_stack_high")): small(k, i, x, 1.12, 5.98, 180)


def conf(k, x, z, y, chairs, items, chair="chair_conference"):
    put(k, "conference_table", x, y, z)
    for px, pz, a in chairs: put(k, chair, x + px, y, z + pz, a)
    for i, px, pz, a in items: small(k, i, x + px, y + .749, z + pz, a)


def meeting(k):
    conf(k, 4.4, 3.9, 0, [(-1.8, -1.0, 183), (-.86, -1.14, 158), (0, -.98, 180), (.87, -1.03, 188), (1.8, -1.28, 214), (-1.8, 1.0, 3), (-.9, 1.0, 0), (.04, 1.22, -22), (.9, 1.02, 6), (2.0, 1.45, 40), (-2.95, .05, -92)],
         [("conference_phone", 0, 0, 0), ("papers_scattered", -1.0, -.44, 0), ("laptop_open", .85, -.44, 2), ("notebook_open", 1.75, .42, 184), ("tumbler_water", -1.35, -.30, 0), ("tumbler_water", .45, -.28, 0), ("tumbler_water", 1.35, .30, 0), ("mug_white", -.4, .42, 70), ("papers_stack_low", -1.75, .40, 176), ("l38_leaflet", .3, .4, 160)])
    put(k, "display_wall_85", 8.897, 1.5, 4.7, W, free=True); put(k, "credenza", 8.64, 0, 4.9, W); small(k, "coffee_machine", 8.62, .66, 5.55, W); small(k, "ph_cup_saucer", 8.6, .66, 5.05); small(k, "tumbler", 8.55, .66, 4.4); put(k, "planter_round", .85, 0, 6.6, 70); put(k, "sign_l38_3807", 9.103, 1.5, 1.35, E, free=True)
    # meeting room 1: visitors were being shown the floor plan
    put(k, "meeting_table_glass", 11.2, 0, 32.3, 0)
    for px, pz, a in ((-.75, -.86, 186), (.05, -1.1, 158), (.8, -.84, 176), (-.75, .84, 4), (.12, .82, -6), (1.0, 1.15, -34)): put(k, "chair_conference", 11.2 + px, 0, 32.3 + pz, a)
    for i, px, pz, a in (("laptop_open", -.7, -.32, 0), ("paper_cup_lid", -.3, -.3, 0), ("ph_cup_saucer", .55, .3, 0), ("papers_scattered", .4, -.25, 10), ("notebook_closed", -.62, .3, 170)): small(k, i, 11.2 + px, .745, 32.3 + pz, a)
    put(k, "whiteboard_mobile_plan", 13.7, 0, 33.6, 74); put(k, "planter_round", 14.25, 0, 35.2, 10); put(k, "bag_leather", 9.7, 0, 33.2, 200)
    # meeting room 2 on the axis of the lobby: nobody has hung up
    put(k, "meeting_table_glass", 24.0, 0, 3.55, 90)
    for px, pz, a in ((-.88, -.7, -88), (-1.12, .1, -112), (-.86, .8, -94), (.86, -.65, 86), (.9, .15, 92), (1.3, 1.0, 130)): put(k, "chair_conference", 24.0 + px, 0, 3.55 + pz, a)
    for i, px, pz, a in (("laptop_open", -.34, .75, 88), ("paper_cup_lid", .28, .5, 0), ("mug_red", -.3, -.4, 30), ("papers_scattered", .22, -.35, 90), ("conference_phone", 0, .1, 20), ("tumbler_water", .38, -.75, 0), ("l38_leaflet", -.3, .15, 70)): small(k, i, 24.0 + px, .745, 3.55 + pz, a)
    for x in (23.5, 24.5): k.box("meet2", "steel_black", (x - .03, 0, .93), (x + .03, 1.95, .99), b=.002, skip="-y", solid=True)
    for x in (23.5, 24.5): k.box("meet2", "steel_black", (x - .03, 0, .62), (x + .03, .05, 1.34), b=.004, skip="-y")
    put(k, "l38_display_call", 24.0, 1.56, .995, N, free=True); light(k, "area", (24.0, 1.56, 1.12), .55, 5200, dir=(0, 0, 1), rng=5.0, size=[1.8, 1.0], up=(0, 1, 0), mode="bake"); put(k, "planter_round", 26.2, 0, .95, 200); put(k, "sign_l38_3804", 20.75, 1.5, 6.603, N, free=True)
    # meeting room 3: glass box, a small lit stage in the dark half of the floor
    put(k, "table_glass_round", 39.7, 0, 14.6); put(k, "sofa_waiting_2", 39.7, 0, 13.3, 180); put(k, "armchair_lounge", 41.1, 0, 15.1, 96); put(k, "armchair_lounge", 40.3, 0, 16.0, 16); small(k, "laptop_open", 39.55, .40, 14.5, 190); small(k, "mug_white", 39.95, .40, 14.75, 40); small(k, "papers_scattered", 39.75, .002, 15.5, 20)
    # conference room B: the last slide is still up
    conf(k, 43.9, 4.0, 0, [(-1.7, -1.02, 178), (-.8, -1.0, 184), (.15, -1.25, 160), (1.05, -1.0, 180), (1.9, -1.02, 176), (-1.75, 1.02, 0), (-.85, 1.35, 30), (.1, 1.0, 4), (1.0, 1.02, -4), (1.95, 1.0, 2)], [("projector_ceiling", 0, 0, 0)][:0] + [("papers_scattered", -1.0, .4, 170), ("laptop_open", -2.05, -.3, -64), ("tumbler_water", .4, .3, 0), ("tumbler", -.3, -.3, 0), ("papers_stack_low", 1.1, .38, 180), ("ph_binder_open", .2, -.4, 0)])
    put(k, "projector_screen_wall", 39.105, 2.55, 2.3, E, free=True); put(k, "projector_ceiling", 42.4, C, 2.3, W); light(k, "area", (39.25, 1.75, 2.3), .5, 4600, dir=(1, 0, 0), rng=6.0, size=[2.3, 1.3], up=(0, 1, 0), mode="bake"); put(k, "planter_round", 47.2, 0, .9, 0); put(k, "sign_l38_3802", 38.897, 1.5, 4.15, W, free=True)


def offices(k):
    for i, (z, lay, ch, cr) in enumerate(((24.5, E_, "task_chair_jacket", 24), (29.6, C_, "task_chair", -16), (33.1, B, "task_chair_jacket_navy", -40))):
        put(k, "desk_single", 2.7, 0, z, E + 180); seat(k, 2.7, z, 90, lay, ch, cz=-.36, cr=cr, edge=.40); put(k, "chair_conference", 4.1, 0, z + (-.42 if i != 2 else .55), 84 if i != 1 else 112); put(k, "chair_conference", 4.05, 0, z + .5, 100) if i == 1 else None; put(k, "pedestal_drawers", 2.55, 0, z + .5, 90)
    put(k, "bookshelf_240", 2.6, 0, 22.87, N); put(k, "planter_round", .8, 0, 23.4, 60); small(k, "backpack", 1.6, 0, 26.1, 100); put(k, "art_photo_a", 1.4, 1.55, 26.897, S, free=True)
    put(k, "credenza", 1.7, 0, 31.13, S); small(k, "ph_vase_white_square", 1.1, .66, 31.13, 170); small(k, "books_row_35", 2.2, .66, 31.2, 0); put(k, "art_arcs", 1.7, 1.75, 27.103, N, free=True); put(k, "ph_plant_broadleaf", .75, 0, 27.75); small(k, "bag_leather", 1.9, 0, 30.55, 10)
    put(k, "sofa_waiting_2", 1.5, 0, 32.05, N); put(k, "art_ink", 1.5, 1.7, 31.603, N, free=True); put(k, "planter_round", 4.5, 0, 35.2, 140); small(k, "papers_scattered", 3.4, .002, 34.6, 20); small(k, "suitcase_half_packed", 1.2, .002, 34.9, 60)
    # office 4 is dark: one screen, one lamp
    put(k, "desk_single", 29.2, 0, 2.5, 0); seat(k, 29.2, 2.5, 180, Q, "task_chair", cz=-.5, cr=30, edge=.40); put(k, "desk_single", 31.0, 0, 2.5, 0); seat(k, 31.0, 2.5, 180, K, "task_chair_noarms", cz=-.02, edge=.40); put(k, "bookshelf_240", 27.27, 0, 3.2, E); put(k, "coat_stand", 32.3, 0, 5.7, -60); light(k, "area", (29.2, 1.05, 2.75), .22, 5600, dir=(0, .1, 1), rng=3.5, size=[.55, .3], up=(0, 1, 0), mode="bake")


def team(k):
    """The audit team had taken this room for the week."""
    bench(k, 17.9, 2.9, 0, 4, [(Q, "task_chair", dict(cr=20)), (B, "task_chair", dict(cz=-.5, cr=-30)), (G, "task_chair_jacket", dict(cr=8)), (O_, None)])
    put(k, "whiteboard_wall_audit", 20.897, 1.5, 3.3, W, free=True); put(k, "filing_cabinet", 15.7, 0, 3.6, E); put(k, "filing_cabinet", 15.7, 0, 4.1, E); put(k, "shredder", 20.5, 0, 5.4, W); put(k, "archive_box_open", 16.4, 0, 5.4, 30)
    for x, y, z, a in ((20.5, 0, .7, 12), (20.05, 0, .72, -5), (20.45, .26, .7, 5), (20.5, 0, 1.25, 90), (20.48, .26, 1.24, 84), (20.46, .52, 1.26, 95), (17.0, 0, 5.9, 4)): put(k, "archive_box", x, y, z, a)
    small(k, "papers_scattered", 19.8, .002, 4.9, 80); small(k, "papers_scattered", 20.2, .002, 4.4, 10); small(k, "paper_ball", 19.5, 0, 5.3); loose(k, "bin", 16.4, 0, 4.7)


def corridors(k):
    put(k, "sign_exit_ceiling_right_lit", 18.6, 2.7, 8.0, 90); put(k, "fire_hose_cabinet", 20.0, .55, 8.997, S, free=True); put(k, "l38_leaflet_wall", 21.3, 1.55, 8.997, S, free=True); put(k, "sign_l38_3815", 16.3, 1.5, 8.997, S, free=True); put(k, "art_photo_b", 27.0, 1.5, 8.997, S, free=True); put(k, "art_photo_c", 27.95, 1.5, 8.997, S, free=True); put(k, "thermostat", 26.35, 1.4, 8.997, S, free=True)
    put(k, "ph_sign_wet_floor", 32.0, 0, 8.55, 30); small(k, "papers_scattered", 25.4, .002, 7.6, 40); small(k, "l38_leaflet", 19.4, .002, 7.9, 70)
    put(k, "security_camera_dome", 23.99, 2.5, 11.4, 0); put(k, "smoke_detector", 30.0, 2.7, 7.8)
    # hub: where visitors became guests
    put(k, "rug_dark", 10.5, 0, 25.6, 90, scale=1.15); put(k, "sofa_waiting_2", 9.2, .01, 25.6, E); put(k, "armchair_lounge", 11.7, .01, 24.9, 80); put(k, "armchair_lounge", 11.6, .01, 26.4, 104); put(k, "table_glass_round", 10.45, .01, 25.6); small(k, "magazines_fan", 10.5, .41, 25.5, 30); small(k, "paper_cup_lid", 10.2, .41, 25.8)
    put(k, "credenza", 12.4, 0, 28.88, S); small(k, "coffee_machine", 13.0, .66, 28.9, S); small(k, "ph_cup_saucer", 12.4, .66, 28.86); small(k, "ph_cup_saucer", 12.58, .66, 28.92, 40); small(k, "ph_vase_white_round", 11.75, .66, 28.9); put(k, "planter_long", 9.4, 0, 23.0, 0); small(k, "bag_leather", 9.0, 0, 26.75, 60)
    for z in (22.85, 24.35): put(k, "bar_stool", 14.2, 0, z + .74, -84)
    small(k, "laptop_open", 14.66, 1.05, 23.55, 90); small(k, "headphones", 14.66, 1.05, 25.2, 120)
    put(k, "planter_round", 7.0, 0, 35.3, 0); small(k, "papers_scattered", 6.5, .002, 28.7, 110)


def reception(k):
    x, z = 24.0, 32.6; put(k, "reception_desk", x, 0, z, 0)
    for s in (-1, 1): small(k, "monitor_27_h" if s < 0 else "monitor_27_d", x + s * .7, .752, z - .02, 180); small(k, "keyboard", x + s * .7, .752, z + .22, 180); small(k, "mouse", x + s * .7 + .3, .752, z + .22, 180)
    put(k, "task_chair", x - .74, 0, z + .74, 10); put(k, "task_chair_jacket", x + .95, 0, z + 1.15, -52); small(k, "telephone_off_hook", x + .12, .752, z + .1, 180); small(k, "vase_tall", x + 1.35, 1.14, z - .2); small(k, "l38_leaflet", x - 1.0, 1.141, z - .2, 190); small(k, "l38_leaflet", x - .96, 1.143, z - .17, 205); small(k, "paper_cup_lid", x - 1.45, 1.14, z - .16); small(k, "pen_cup", x - .3, 1.14, z - .2)
    put(k, "l38_name", 19.15, 3.60, 29.203, N, free=True); put(k, "access_gates", 15.25, 0, 27.1, 90); put(k, "planter_tree", 16.7, 0, 34.3, 20); put(k, "l38_plinth_light", 19.6, 0, 31.2); put(k, "ph_bronze_ray", 19.6, .95, 31.2, 35, gi="dynamic")
    put(k, "rug_dark", 30.6, 0, 33.9, 0, scale=1.2); put(k, "sofa_waiting_3", 30.9, .01, 35.15 - .05, S); put(k, "sofa_waiting_2", 28.75, .01, 33.3, E); put(k, "table_glass_round", 30.6, .01, 33.7); put(k, "armchair_lounge", 32.35, .01, 33.6, 96); small(k, "magazines_fan", 30.65, .41, 33.7, 30); small(k, "paper_cup_lid", 30.35, .41, 33.55); small(k, "papers_scattered", 30.2, .012, 32.9, 60); small(k, "bag_leather", 29.4, .01, 34.0, 100)
    put(k, "planter_round", 32.3, 0, 30.2, 0); put(k, "sign_l38_floor", 22.303, 1.62, 15.2, E, free=True); put(k, "l38_direction", 18.4, 3.3, 27.6, 90)
    put(k, "sign_exit_lit", 28.9, 2.45, 26.003, N, free=True); put(k, "sign_exit_lit", 19.1, 2.45, 26.003, N, free=True); put(k, "security_camera_dome", 21.4, 3.3, 28.3); put(k, "l38_leaflet_wall", 26.4, 1.55, 26.003, N, free=True); put(k, "art_field_large", 31.2, 1.6, 26.003, N, free=True)
    small(k, "shoes_pair", 20.9, 0, 28.3, 40); small(k, "papers_scattered", 22.2, .002, 30.1, 25); small(k, "papers_scattered", 22.7, .002, 30.5, 130); small(k, "ph_clipboard", 25.6, .002, 30.9, 30)
    # lift displays, bins, the car that waits
    for zz in (18.3, 21.25, 24.2):
        for xx, a in ((22.303, E), (25.697, W)): put(k, "l38_lift_display", xx, 2.64, zz, a, free=True)
    put(k, "waste_bin", 25.4, 0, 16.0); small(k, "l38_leaflet", 21.6, .002, 20.7, 50); put(k, "carton_stack", 22.62, 0, 16.0, E)
    k.ent("sounds", sound="loop_lift", pos=[21.0, 2.2, 24.0], db=-3)


def east(k):
    J_, V_, N_ = "task_chair_jacket", "task_chair_jacket_navy", "task_chair_noarms"
    bench(k, 36.7, 9.9, 0, 4, [(F, "task_chair", dict(cr=12)), (C_, J_, dict(cr=-9)), (A, "task_chair", dict(cz=-.5, cr=36)), (X_, "task_chair", {})]); bench(k, 44.2, 9.9, 0, 4, [(E_, V_, dict(cr=15)), (K, "task_chair", dict(cz=0)), (Q, N_, dict(cr=-20)), (B, "task_chair", dict(cz=-.44, cr=25))])
    bench(k, 45.0, 14.8, 90, 4, [(O_, "task_chair", dict(cr=9)), (J, "task_chair", dict(cr=-26)), (C_, J_, {}), (G, "task_chair", dict(cz=-.5, cr=42))])
    bench(k, 36.9, 20.1, 0, 4, [(L_, "task_chair", dict(cz=-.45, cr=-30)), (A, V_, dict(cr=10)), (F, N_, dict(cz=0)), (E_, "task_chair", dict(cr=18))]); bench(k, 44.2, 20.1, 0, 4, [(M, N_, dict(cz=.05)), (M, N_, dict(cz=.05)), (M, N_, dict(cz=.02)), (M, None)])
    for x, z, a in ((38.0, 9.42, 0), (42.9, 10.38, 180), (35.5, 20.58, 180)): put(k, "pedestal_drawers", x, 0, z, a)
    for x, z in ((36.4, 9.4), (44.5, 10.4), (37.5, 20.6)): loose(k, "bin", x, 0, z)
    for z, i in ((16.0, "books_row_60"), (16.8, "ph_vase_white_round"), (17.6, "papers_stack_high")): small(k, i, 35.42, 1.12, z, 90)
    for x, z in ((43.6, 19.2), (43.1, 19.5)): put(k, "cardboard_flat", 47.3, 0, 21.9, 200) if x > 43.5 else None
    put(k, "carton_stack", 46.4, 0, 22.1, S); put(k, "carton_medium", 43.6, DT, 20.2, 12); put(k, "carton_small", 44.6, DT, 19.9, 40); put(k, "planter_round", 47.2, 0, 8.2, 0); put(k, "planter_long", 40.1, 0, 8.6, 0, scale=.9); put(k, "coat_stand", 33.5, 0, 13.2, -80)
    put(k, "sign_exit_lit", 33.003, 2.35, 20.15, E, free=True); put(k, "fire_extinguisher_wall", 33.003, .55, 18.9, E, free=True); put(k, "sign_l38_stairs", 33.003, 1.55, 20.95, E, free=True); put(k, "sign_l38_wc_a", 33.003, 1.55, 17.1, E, free=True); put(k, "sign_l38_wc_w", 33.003, 1.55, 16.85, E, free=True); put(k, "sign_l38_wc_m", 33.003, 1.55, 16.6, E, free=True); put(k, "l38_leaflet_wall", 33.003, 1.55, 15.6, E, free=True); put(k, "wall_clock_office", 33.003, 2.4, 14.6, E, free=True); put(k, "art_photo_a", 33.003, 1.5, 13.9, E, free=True)
    # north-east corner: sofas nobody uses, storage
    put(k, "rug_dark", 36.2, 0, 4.2, 0, scale=1.1); put(k, "sofa_waiting_3", 36.2, .01, 5.6, S); put(k, "armchair_lounge", 34.9, .01, 3.6, -120); put(k, "armchair_lounge", 37.2, .01, 2.95, 150); put(k, "table_glass_round", 36.2, .01, 4.1); small(k, "magazines_fan", 36.1, .41, 4.1, 80); put(k, "planter_round", 38.3, 0, 6.6, 0); small(k, "books_row_60", 35.2, 1.12, 1.62, 0); small(k, "ph_vase_white_square", 37.2, 1.12, 1.62)
    k.ent("sounds", sound="loop_computer", pos=[36.6, .9, 9.9], db=0); k.ent("sounds", sound="loop_computer", pos=[4.6, .9, 13.9], db=0); k.ent("sounds", sound="loop_vent", pos=[11.9, 3.2, 14.0], db=-2); k.ent("sounds", sound="loop_ballast", pos=[34.2, 2.9, 13.2], db=-2)


def lounge(k):
    put(k, "pantry_unit", 41.9, 0, 23.013, N, switch="pantry"); y = .90; small(k, "coffee_machine", 42.85, y, 22.96, N); small(k, "kettle", 42.3, y, 22.95, 40); small(k, "mug_dark", 42.5, y, 23.14, 60); small(k, "fruit_bowl", 40.7, y, 22.98); small(k, "soap_bottles", 41.2, y, 22.92, N); small(k, "ph_cleaner_bottle", 41.45, y, 22.88)
    put(k, "water_cooler", 43.85, 0, 22.94, N); put(k, "vending_machine_window", 44.75, 0, 23.11, N); put(k, "waste_bin", 40.05, 0, 23.0); put(k, "sign_l38_3820", 37.397, 1.5, 23.4, W, free=True); light(k, "area", (44.75, 1.2, 23.6), .5, 5200, dir=(0, 0, 1), rng=4.0, size=[.6, 1.2], up=(0, 1, 0), mode="bake")
    for x, a in ((41.0, 6), (42.2, -14), (43.3, 0), (44.7, 36)): put(k, "bar_stool", x, 0, 26.45 if x < 44 else 26.75, a)
    y = 1.07; small(k, "l38_lunch", 42.25, y, 25.72, 4); small(k, "mug_white", 41.05, y, 25.7, 40); small(k, "ph_cup_saucer", 43.35, y, 25.66); small(k, "fruit_bowl", 44.9, y, 25.6); small(k, "tumbler_water", 42.6, y, 25.6); small(k, "laptop_sleep", 41.4, y, 25.62, 180)
    # standing tables by the window, the sofa corner, a green screen between
    put(k, "high_table", 36.2, 0, 32.6, 0); put(k, "bar_stool", 35.7, 0, 32.05, 180); put(k, "bar_stool", 36.6, 0, 33.2, -10); put(k, "high_table", 36.2, 0, 29.3, 0); put(k, "bar_stool", 36.55, 0, 28.7, 200); put(k, "bar_stool", 35.6, 0, 29.95, 24); y = 1.05
    for i, x, z, a in (("l38_lunch", 35.75, 32.45, 180), ("paper_cup_lid", 36.1, 32.5, 0), ("notebook_open", 36.65, 32.8, 0), ("mug_red", 36.9, 32.7, 80), ("l38_cake_plate", 35.6, 29.4, 60), ("paper_cup_lid", 36.4, 29.2, 0), ("magazines_fan", 36.8, 29.35, 20)): small(k, i, x, y, z, a)
    put(k, "planter_long", 38.9, 0, 29.4, 90); put(k, "planter_long", 38.9, 0, 32.1, 90); put(k, "rug_dark", 43.4, 0, 31.4, 0, scale=1.45); put(k, "sofa_waiting_3", 43.4, .01, 33.55, S); put(k, "sofa_waiting_2", 41.2, .01, 31.3, E); put(k, "armchair_lounge", 45.5, .01, 30.6, 112); put(k, "armchair_lounge", 45.6, .01, 32.2, 78); put(k, "ph_coffee_table_round", 43.4, .01, 31.4); y = .50
    small(k, "magazines_fan", 43.6, y, 31.6, 30); small(k, "mug_dark", 43.1, y, 31.2, 0); small(k, "ph_cup_saucer", 43.6, y, 31.05); small(k, "book_open", 43.0, y, 31.65, 70); put(k, "planter_tree", 46.6, 0, 34.6, 0); put(k, "ph_lounge_chair", 40.5, 0, 34.6, 160)
    put(k, "sign_exit_ceiling_right_lit", 35.2, 2.8, 24.3, 0); put(k, "fire_hose_cabinet", 33.003, .55, 24.6, E, free=True); k.ent("sounds", sound="loop_fridge", pos=[44.75, 1.0, 23.2], db=0); k.ent("sounds", sound="loop_drip", pos=[41.3, .9, 23.0], db=-4)
    k.ent("curtains", pos=[40.5, 0, 35.72], yaw=0, size=[2.9, 2.86], track=2.9, gathered=.86, side=-1, tint=[.62, .55, .46]); k.ent("curtains", pos=[46.4, 0, 35.72], yaw=0, size=[2.8, 2.86], track=2.9, gathered=.12, side=1, tint=[.62, .55, .46])


def core(k):
    # security: whoever sat here saw it first
    put(k, "security_desk", 16.75, 0, 20.72, N); put(k, "filing_cabinet", 15.8, 0, 24.1, E); put(k, "patch_cabinet", 15.303, 1.3, 23.2, E, free=True); small(k, "mug_dark", 17.5, .76, 20.95, 40); small(k, "paper_cup_crushed", 15.9, 1.32, 24.0, 0); small(k, "l38_leaflet", 16.2, .761, 21.0, 20); light(k, "area", (16.75, 1.25, 20.95), .5, 5600, dir=(0, 0, 1), rng=3.5, size=[1.7, .6], up=(0, 1, 0), mode="bake"); put(k, "waste_bin", 17.9, 0, 21.2)
    # server room: one rack has been opened in a hurry
    for i, x in enumerate((18.62, 19.24, 19.86, 20.48, 21.10, 21.72)): put(k, "server_rack_open" if i == 3 else "server_rack" if i % 2 else "server_rack_b", x, 0, 9.86, N)
    for i, x in enumerate((20.48, 21.10, 21.72)): put(k, "server_rack_b" if i == 1 else "server_rack", x, 0, 12.96, S)
    small(k, "floor_cables", 20.2, .002, 10.8, 192); small(k, "laptop_open", 19.9, .002, 11.3, 20); put(k, "patch_cabinet", 15.303, 1.3, 10.3, E, free=True); put(k, "step_ladder", 16.2, 0, 12.7, 20); put(k, "toolbox_red", 17.3, 0, 12.9, 30); light(k, "omni", (19.9, 1.3, 10.55), .22, 7000, rng=3.6, mode="bake", spec=0); light(k, "omni", (21.2, 1.2, 12.3), .16, 7000, rng=3.0, mode="bake", spec=0); k.ent("sounds", sound="loop_server", pos=[20.2, 1.2, 10.8], db=0)
    # archive
    for z in (9.78, 10.62, 12.18, 13.02): put(k, "archive_shelf_roller", 26.66, 0, z, 180)
    for x in (28.05, 28.55, 29.05, 29.55): put(k, "filing_cabinet", x, 0, 9.72, N)
    put(k, "emergency_light", 28.8, 2.15, 9.303, N)          # what is left of the light when the switch is off
    put(k, "archive_box_open", 28.2, 0, 11.3, 60); put(k, "archive_box", 31.9, 0, 13.15, 8); put(k, "archive_box", 32.36, 0, 13.1, -6); put(k, "archive_box", 31.95, .26, 13.12, 3); put(k, "archive_box", 30.6, 0, 13.2, 84); small(k, "papers_scattered", 27.9, .002, 11.9, 10); small(k, "papers_scattered", 28.7, .002, 10.9, 200)
    # service corridors and shafts
    put(k, "electrical_cabinet", 21.4, 0, 13.9, N); put(k, "electrical_cabinet_open", 20.55, 0, 13.9, N); put(k, "patch_cabinet", 22.097, 1.3, 15.6, W, free=True); put(k, "cable_coil", 21.4, 0, 16.2, 30); k.ent("sounds", sound="loop_ballast", pos=[21.0, 1.6, 14.2], db=0)
    put(k, "ph_shelf_steel_low", 26.15, 0, 15.3, E); put(k, "ph_cleaner_canister", 26.3, 0, 16.2, 20); put(k, "ph_cleaner_canister", 26.55, 0, 16.3, -10); put(k, "ph_sign_wet_floor", 26.3, 0, 14.1, 60); put(k, "carton_medium", 27.5, 0, 14.0, 5)
    put(k, "fuse_box", 18.403, 1.4, 17.6, E, free=True); put(k, "carton_small", 18.62, 0, 18.4, 10); put(k, "paint_can", 18.55, 0, 19.0); put(k, "paint_can", 18.6, 0, 19.25); put(k, "tote_grey", 29.32, 0, 22.4, 90); put(k, "tote_grey", 29.32, .30, 22.42, 86); put(k, "carton_small", 28.45, 0, 21.5, 20)
    put(k, "l38_leaflet_wall", 18.197, 1.5, 15.4, W, free=True); put(k, "fire_extinguisher_wall", 15.303, .5, 15.5, E, free=True); put(k, "fire_extinguisher_wall", 32.697, .5, 21.4, W, free=True); put(k, "sign_exit_lit", 16.1, 2.45, 13.703, N, free=True); put(k, "sign_exit_lit", 31.9, 2.45, 19.403, N, free=True)
    put(k, "paint_can", 15.6, -2.04, 19.7)
    # wash room
    for z in (14.38, 15.72): put(k, "toilet_wall_hung", 32.697, 0, z, W); put(k, "toilet_roll_holder", 32.0, .75, z + .62, S, free=True)
    small(k, "soap_bottles", 29.95, .87, 14.95, 90); put(k, "waste_bin", 30.0, 0, 16.55 - .1); put(k, "ph_sign_wet_floor", 31.4, 0, 18.4, 200); k.ent("sounds", sound="loop_drip", pos=[30.1, .95, 14.3], db=0)
    put(k, "vent_grille_wall_60x30", 31.2, 2.3, 13.703, N, free=True)


def specials(k):
    for id, x, z, y, a in (("task_chair", 16.75, 21.75, 0, 8), ("ph_dining_chair", 1.9, 24.0, U, -98), ("armchair_lounge", 34.6, 2.4, 0, -150)): put(k, id, x, y, z, a)
    k.ent("specials", kind="phone", pos=[2.95, DT, 17.72], yaw=14)            # on the third desk of the south row
    k.ent("marks38", id="coffee_ring", pos=[3.55, DT + .001, 10.05], size=[.11, .11], yaw=20); k.ent("marks38", id="coffee_ring", pos=[11.6, .77, 32.5], size=[.11, .11], yaw=70)
    for x, z, y, a, s in ((14.98, 27.1, 0, 90, 1.0), (24.0, 14.6, 0, 0, 1.0), (19.1, 20.0, 0, 0, .9), (28.9, 18.6, 0, 0, .9)): k.ent("marks38", id="scuff_heels", pos=[x, y, z], size=[s, s], yaw=a, alpha=.5)
    k.ent("marks38", id="footprints_dusty", pos=[24.0, U, 12.2], size=[.55, 1.76], yaw=0, alpha=.7); k.ent("marks38", id="dust_film", pos=[21.2, U, 11.4], size=[1.6, 1.6], yaw=30, alpha=.8)


# things that can be pushed, shot and knocked over, and how many of each at most
MOVE = dict(mug_dark=4, mug_red=3, paper_cup_lid=5, tumbler=3, headphones=3, ph_stapler=2, notebook_closed=2, desk_plant=2, ph_plant_succulent=1, photo_frame_b=2, photo_frame_c=1, ph_photo_frame=1, laptop_closed=1, kettle=1, whisky_bottle=1, ph_cleaner_bottle=1, ph_binder_closed=1,
            waste_bin=5, carton_small=3, carton_medium=2, archive_box=2, tote_dark=1, paint_can=2, ph_cleaner_canister=1, ph_sign_wet_floor=2, toolbox_red=1, backpack=2, bag_leather=2)


def build(k):
    for f in (west, west_wall, print_room, west_north, meeting, offices, team, corridors, reception, east, lounge, core, specials): f(k)
    level38_dress_upper.build(k); from level38_play import OBJECTIVES, STARTS, EXITS; loosen(k, MOVE, [dict(pos=p[:3]) for p in OBJECTIVES + STARTS + EXITS], shelves=[(9.5, 12.5, 13.0, 12.85, 1.65)])
