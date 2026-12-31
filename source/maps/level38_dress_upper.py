"""LEVEL 38, dressing of the upper floor: board room, board lounge, gallery, executive rooms, plant."""
import random
from level38_parts import *
from level38_shell import U, T

N, S, E, W = 180, 0, -90, 90
R = random.Random(23)


def board(k):
    x, z = 5.9, 32.3; put(k, "conference_table", x, U, z); y = U + .749
    for px, pz, a in ((-2.0, -1.02, 182), (-1.1, -1.0, 176), (-.2, -1.18, 156), (.75, -1.0, 180), (1.75, -1.02, 186), (-2.0, 1.0, 0), (-1.05, 1.02, 4), (-.1, 1.0, -3), (.85, 1.36, 34), (1.8, 1.02, 0), (3.05, .1, 88)): put(k, "chair_conference", x + px, U, z + pz, a)
    for i, px, pz, a in (("conference_phone", 0, 0, 0), ("papers_stack_low", -2.0, -.42, 0), ("papers_scattered", -1.05, -.4, 0), ("notebook_open", -.15, -.42, 0), ("laptop_sleep", .8, -.42, 0), ("tumbler_water", 1.3, -.32, 0), ("papers_stack_low", 1.8, -.4, 4), ("papers_stack_low", -2.0, .42, 180), ("tumbler_water", -1.5, .3, 0), ("papers_scattered", -1.0, .42, 176), ("mug_white", -.5, .36, 40), ("tumbler", .4, .3, 0), ("ph_binder_open", .9, .4, 190), ("papers_stack_low", 1.8, .42, 178)): small(k, i, x + px, y, z + pz, a)
    put(k, "display_wall_85", 4.7, U + 1.5, 28.103, N, free=True); put(k, "credenza", 4.7, U, 28.36, N); small(k, "vase_tall", 5.45, U + .66, 28.36); small(k, "tumbler", 3.95, U + .66, 28.4); small(k, "tumbler", 4.05, U + .66, 28.32); small(k, "whisky_bottle", 4.2, U + .66, 28.36)
    put(k, "planter_round", 11.4, U, 32.0, 20); put(k, "planter_round", .9, U, 29.0, 70); small(k, "bag_leather", 8.9, U, 33.9, 40)


def lounge(k):
    """Library of the board: the brightest room of the house at this hour."""
    r = R
    for b in k.ents.get("bays", []):                 # books along x in the library, along z behind the desk of the corner office
        if b["h"] < .3: continue
        lib = b["room"] == "ante"; w = b["a1"] - b["a0"]; at_ = b["z"] - .15; y = b["y"] + .001; q = r.random(); a = N if lib else E
        def on(id, t, turn=0.0): small(k, id, *((b["a0"] + t, y, at_) if lib else (at_, y, b["a0"] + t)), a + turn)
        if q < .5: on("books_row_60", .31); (on("books_stack", w - .2, r.uniform(-9, 9)) if w > .95 and r.random() < .6 else None)
        elif q < .7: on("books_row_35", .18); on(r.choice(["photo_frame_a", "photo_frame_c", "sculpture_ring", "ph_vase_white_round"]), w * .7, r.uniform(-14, 14))
        elif q < .82: on("binders_row_office", .4)
        elif q < .92: on("books_stack", w * .5)
    put(k, "rug_dark", 5.6, U, 25.4, 0, scale=1.5); put(k, "ph_lounge_chair", 3.9, U + .01, 25.9, -118); put(k, "ph_lounge_chair", 4.1, U + .01, 24.5, -62); put(k, "sofa_waiting_3", 6.9, U + .01, 27.2 - .1, S); put(k, "ph_coffee_table_round", 5.7, U + .01, 25.4, 0); small(k, "coffee_table_books", 5.5, U + .5, 25.5, 20); small(k, "ph_cup_saucer", 6.0, U + .5, 25.2); small(k, "magazines_fan", 5.9, U + .5, 25.65, 70)
    put(k, "credenza", 11.6, U, 27.62, S); small(k, "coffee_machine", 10.95, U + .66, 27.66, S); small(k, "ph_cup_saucer", 11.5, U + .66, 27.6); small(k, "ph_cup_saucer", 11.7, U + .66, 27.66, 50); small(k, "fruit_bowl", 12.2, U + .66, 27.62); put(k, "planter_tree", 13.6, U, 23.5, 30, scale=.85); put(k, "art_field_large", 14.997, U + 1.6, 24.3, W, free=True); put(k, "art_ink", 3.2, U + 1.65, 27.897, S, free=True)
    put(k, "l38_leaflet_wall", 9.95, U + 1.5, 27.897, S, free=True)
    k.ent("curtains", pos=[.32, U, 24.25], yaw=90, size=[2.6, 2.95], track=3.0, gathered=.55, side=-1, tint=[.66, .57, .46]); k.ent("curtains", pos=[.32, U, 27.0], yaw=90, size=[1.5, 2.95], track=3.0, gathered=.85, side=1, tint=[.66, .57, .46])


def gallery(k):
    put(k, "art_strata_wide", 21.0, U + 1.6, 26.003, N, free=True); put(k, "art_ink", 27.1, U + 1.6, 26.003, N, free=True); put(k, "planter_round", 16.0, U, 26.6, 0); put(k, "sculpture_plinth", 32.45, U, 26.5, 160); put(k, "planter_round", 14.4, U, 35.2, 50); put(k, "sofa_waiting_2", 14.35, U, 32.2, W); small(k, "magazines_fan", 14.3, U + .47, 31.8, 40)
    put(k, "sign_exit_lit", 19.1, U + 2.45, 26.003, N, free=True); put(k, "sign_exit_lit", 28.9, U + 2.45, 26.003, N, free=True); put(k, "security_camera_dome", 24.0, T, 26.5); small(k, "papers_scattered", 26.4, U + .002, 28.0, 60); small(k, "l38_leaflet", 22.4, U + .002, 27.4, 100); put(k, "sign_l38_3801", 12.36, U + 1.5, 28.3, W, free=True)
    put(k, "l38_name_small", 24.0, U + 2.2, 16.803, N, free=True)
    for zz in (18.3, 21.25, 24.2):
        for xx, a in ((22.303, E), (25.697, W)): put(k, "l38_lift_display", xx, U + 2.64, zz, a, free=True)
    put(k, "planter_round", 22.85, U, 17.4, 0); put(k, "planter_round", 25.15, U, 17.4, 90)


def executive(k):
    x, z = 37.0, 26.2; put(k, "reception_desk", x, U, z, 90); small(k, "monitor_27_h", x + .02, U + .752, z + .6, -90); small(k, "keyboard", x + .22, U + .752, z + .6, -90); small(k, "mouse", x + .22, U + .752, z + .3, -90); small(k, "telephone_desk", x + .1, U + .752, z - .2, -90); put(k, "task_chair_jacket", x + .95, U, z + .5, 108); small(k, "ph_vase_white_round", x - .2, U + 1.14, z - 1.3); small(k, "l38_leaflet", x - .2, U + 1.141, z + .9, 70); small(k, "paper_tray", x + .1, U + .752, z - .9, -90)
    put(k, "rug_dark", 36.3, U, 33.2, 0, scale=1.25); put(k, "sofa_waiting_3", 36.0, U + .01, 34.35, S); put(k, "sofa_waiting_2", 38.2, U + .01, 32.5, W); put(k, "ph_armchair_leather", 34.2, U + .01, 32.5, -110); put(k, "table_glass_round", 36.1, U + .01, 32.7); small(k, "magazines_fan", 36.0, U + .41, 32.6, 20); small(k, "ph_cup_saucer", 36.4, U + .41, 32.85)
    put(k, "art_field_large", 39.397, U + 1.6, 31.6, W, free=True); put(k, "art_arcs", 35.4, U + 1.65, 22.503, N, free=True); put(k, "planter_tree", 34.4, U, 23.6, 0, scale=.9); put(k, "sign_l38_3818", 39.397, U + 1.5, 28.2, W, free=True)
    # the corner office: the safe papers are gone, the lamp still burns
    a = 225; put(k, "rug_dark", 44.9, U, 32.4, 0, scale=1.6); put(k, "desk_executive", 44.9, U + .01, 32.4, a); from level38_dress import at
    for i, px, pz, r in (("laptop_open", .15, -.14, 4), ("desk_lamp", -.82, .22, -30), ("telephone_off_hook", -.45, -.08, 6), ("photo_frame_a", .78, .26, -24), ("photo_frame_c", .94, .16, -34), ("papers_stack_low", .62, -.2, 8), ("sculpture_ring", -.6, .30, 20), ("tumbler", -.3, .2, 0)): q = at(44.9, 32.4, a, px, pz); small(k, i, q[0], U + .762, q[1], a + r)
    for i, px, pz, r in (("chair_executive", .15, -1.02, 150), ("chair_conference", -.35, 1.12, 8), ("chair_conference", .6, 1.25, -30)): q = at(44.9, 32.4, a, px, pz); put(k, i, q[0], U + .01, q[1], a + r)
    q = at(44.9, 32.4, a, -.8, .1); light(k, "spot", (q[0], U + 1.18, q[1]), .9, 2900, dir=(.1, -1, .1), rng=3.0, angle=62, mode="bake")
    put(k, "sofa_waiting_2", 42.0, U, 26.85, N); put(k, "ph_lounge_chair", 47.0, U, 28.2, 120); put(k, "ph_lounge_chair", 47.1, U, 29.6, 70); put(k, "side_table_drum", 46.5, U, 28.95); small(k, "whisky_bottle", 46.45, U + .472, 28.9); small(k, "tumbler", 46.6, U + .472, 29.05); put(k, "l38_plinth_dark", 40.75, U, 35.1); put(k, "ph_bust_marble", 40.75, U + .95, 35.1, 205, gi="dynamic"); put(k, "planter_round", 47.2, U, 35.2, 0); small(k, "papers_scattered", 43.0, U + .002, 31.0, 80); small(k, "papers_scattered", 42.6, U + .002, 31.6, 190)
    put(k, "art_strata_wide", 41.9, U + 1.65, 26.403, N, free=True)
    # private suite: a suitcase, half packed, long before the drill
    put(k, "wardrobe_open", 42.6, U, 22.82, N); put(k, "sofa_waiting_3", 46.4, U, 25.55 + .2, S); small(k, "suitcase_half_packed", 46.2, U + .47, 25.5, 92); put(k, "shredder", 40.2, U, 25.7, E); small(k, "papers_scattered", 40.9, U + .002, 25.3, 20); put(k, "mirror_wide", 44.9, U + 1.5, 22.503, N, free=True); put(k, "credenza", 45.0, U, 22.76, N); small(k, "toiletries", 45.3, U + .66, 22.76); small(k, "shoes_pair", 44.2, U, 24.7, 70); put(k, "coat_stand", 47.3, U, 23.1, 40)
    k.ent("sounds", sound="loop_computer", pos=[44.9, U + .8, 32.4], db=-2)


def plant(k):
    for x, z, a in ((19.4, 5.4, 0), (24.6, 5.0, 180), (29.8, 9.3, 90)): put(k, "air_handling_unit", x, U + .1, z, a)
    put(k, "water_pump", 17.0, U, 10.6, 90); put(k, "water_pump", 17.0, U, 11.8, 90); put(k, "pipe_valves", 15.303, U + 1.3, 9.6, E, free=True); put(k, "pipes_wall_valves", 15.303, U + 1.6, 7.0, E, free=True); put(k, "pipes_wall_valves", 15.303, U + 1.6, 4.9, E, free=True); put(k, "pipe_vertical", 15.55, U, 12.4, E)
    for x in (22.0, 22.85): put(k, "electrical_cabinet", x, U, 13.28, S)
    put(k, "electrical_cabinet_open", 26.4, U, 13.28, S); put(k, "work_light_on", 25.6, U, 11.4, -30); light(k, "spot", (25.6, U + 1.6, 11.4), 1.6, 4200, dir=(.35, -.3, 1), rng=6, angle=50, mode="bake"); put(k, "toolbox_red", 26.0, U, 12.2, 20); put(k, "step_ladder", 21.2, U, 8.9, 30); put(k, "cable_drum", 31.7, U, 12.6, 0); put(k, "cable_coil", 25.4, U, 11.0, 40); put(k, "cardboard_boxes_stack", 31.6, U, 5.2, W); put(k, "ph_hand_truck", 31.9, U, 6.6, 100)
    put(k, "fire_extinguisher_wall", 20.6, U + .5, 13.497, S, free=True); put(k, "sign_hv", 26.4, U + 2.1, 13.497, S, free=True); put(k, "sign_exit_lit", 19.1, U + 2.35, 13.497, S, free=True); put(k, "sign_exit_lit", 28.9, U + 2.35, 13.497, S, free=True)
    for snd, x, y, z, db in (("loop_vent", 19.4, 1.5, 5.4, 2), ("loop_vent", 24.6, 1.5, 5.0, 0), ("loop_pump", 17.0, .5, 11.2, 0), ("loop_vent", 29.8, 1.5, 9.3, -1), ("loop_ballast", 26.4, 1.5, 13.2, -2)): k.ent("sounds", sound=snd, pos=[x, U + y, z], db=db)
    # switch room
    for x in (20.6, 21.45): put(k, "electrical_cabinet", x, U, 13.9, N)
    put(k, "electrical_cabinet", 26.9, U, 13.9, N); put(k, "server_rack", 22.6, U, 16.05, S); put(k, "patch_cabinet", 27.2, U + 1.2, 16.597, S, free=True); k.ent("sounds", sound="loop_ballast", pos=[21.0, U + 1.4, 14.1], db=0)
    put(k, "tote_dark", 18.65, U, 21.4, 90); put(k, "paint_can", 29.35, U, 15.2); put(k, "paint_can", 29.33, U, 15.45, 40)


def build(k):
    for f in (board, lounge, gallery, executive, plant): f(k)
