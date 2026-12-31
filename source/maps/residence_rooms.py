"""THE RESIDENCE, furniture for the rooms around the slice, plus books, wall pieces and outdoor objects."""
import random
from residence_shell import U, B
from archparts import light

N, S, E, W = 180, 0, -90, 90        # yaw of an object standing against that wall (its front faces the room)


def put(k, ids, x, y, z, yaw=0.0, **kw): k.ent("props", id=ids, pos=[x, y, z], yaw=yaw, **kw)


def lamp(k, x, y, z, e, rng=5.0, temp=2700, mode="bake", name=""): light(k, "omni", (x, y, z), e, temp, rng=rng, mode=mode, name=name, soft=0.1, spec=0.0, split=0.5)


def table(k, g, x, y, z, w, d, h=0.9, top="steel_brushed", leg="steel_black", under=True):
    k.box(g, top, (x - w / 2, y + h - 0.03, z - d / 2), (x + w / 2, y + h, z + d / 2), b=0.003, solid=False)
    for sx in (-1, 1):
        for sz in (-1, 1): a, c = x + sx * (w / 2 - 0.04), z + sz * (d / 2 - 0.04); k.box(g, leg, (a - 0.02, y, c - 0.02), (a + 0.02, y + h - 0.03, c + 0.02), b=0.002, skip="-y+y")
    if under: k.box(g, leg, (x - w / 2 + 0.04, y + 0.2, z - d / 2 + 0.04), (x + w / 2 - 0.04, y + 0.22, z + d / 2 - 0.04), b=0.002)
    k.solid((x - w / 2, y, z - d / 2), (x + w / 2, y + h, z + d / 2), "metal")


def books(k):
    r = random.Random(12)
    for b in list(k.ents.get("shelf_bays", [])):
        if b["h"] < 0.3: continue
        x0, x1, y, z = b["a0"], b["a1"], b["y"] + 0.001, b["at"] + b["sign"] * (b["depth"] - 0.13); w = x1 - x0; q = r.random()
        if q < 0.52: put(k, "books_row_60", x0 + 0.30, y, z, N, free=True); (put(k, "books_stack", x1 - 0.11, y, z, N + r.uniform(-8, 8), free=True) if r.random() < 0.45 and w > 0.8 else None)
        elif q < 0.74: put(k, "books_row_35", x0 + 0.17, y, z, N, free=True); (put(k, r.choice(["photo_frame_a", "photo_frame_c", "ph_vase_white_round", "sculpture_ring", "ph_bowl_wood"]), x0 + w * 0.68, y, z, N + r.uniform(-14, 14), free=True) if b["h"] > 0.38 else None)
        elif q < 0.86: put(k, "books_stack", x0 + w * r.uniform(0.3, 0.7), y, z, N + r.uniform(-20, 20), free=True)
        elif q < 0.93 and b["h"] > 0.38: put(k, r.choice(["ph_vase_white_square", "ph_bust_marble" if b["h"] > 0.52 else "photo_frame_b", "ph_teapot"]), x0 + w * 0.5, y, z, N, free=True)


def ground(k):
    P = put
    # hall
    P(k, "telephone_off_hook", 17.2, 0.78, 4.6, 188); P(k, "letters_pile", 16.65, 0.78, 4.62, 170); P(k, "art_field_large", 11.203, 1.55, 8.75, E); P(k, "umbrella_stand", 11.5, 0, 7.5); P(k, "shoes_pair", 11.62, 0, 5.05, -60); P(k, "bag_leather", 14.35, 0.4, 9.68, 30)
    P(k, "art_photo_a", 11.203, 1.5, 10.38, E)
    for i, n in enumerate("bca"): P(k, "art_photo_" + n, 20.797, 1.5, 10.85 + i * 0.86, W)
    # guest washroom, cloakroom, archive
    P(k, "toilet_wall_hung", 11.203, 0, 1.35, E); P(k, "toilet_roll_holder", 11.203, 0.72, 1.95, E); P(k, "washbasin_console", 13.397, 0, 1.9, W); P(k, "mirror_round_lit", 13.397, 1.52, 1.9, W); lamp(k, 13.1, 1.52, 1.9, 0.25, 3); P(k, "soap_bottles", 13.18, 0.84, 1.42, W); P(k, "waste_bin", 13.15, 0, 2.95)
    P(k, "coat_hooks_wet", 15.0, 1.72, 0.403, N); P(k, "wardrobe_closed", 16.28, 0, 2.0, W); P(k, "slippers_pair", 14.1, 0, 0.75, N); P(k, "carton_medium", 14.05, 0, 3.6, 12)
    P(k, "bookshelf_240", 18.4, 0, 0.575, N); P(k, "carton_stack", 17.45, 0, 3.75, S); P(k, "books_stack_tall", 20.56, 0, 0.68, 20); P(k, "papers_scattered", 19.4, 0.002, 2.3, 40); P(k, "carton_small", 19.9, 0, 3.7, 25)
    # study
    P(k, "rug_wool", 24.7, 0, 3.1, 0, scale=1.12); P(k, "desk_study", 24.4, 0.013, 3.3, S); P(k, ["task_chair", "ph_dining_chair"], 24.7, 0.013, 4.25, 28); P(k, "desk_lamp", 23.75, 0.765, 3.15, 200); P(k, "laptop_open", 24.55, 0.765, 3.35, 180); P(k, "papers_scattered", 25.05, 0.766, 3.3, 10); P(k, "whisky_bottle", 23.95, 0.765, 3.5); P(k, "tumbler", 24.1, 0.765, 3.6); P(k, "letters_pile", 23.72, 0.766, 3.58, 160)
    light(k, "spot", (23.8, 1.17, 3.3), 1.2, 2800, dir=(0.25, -1, 0.1), rng=3.5, angle=60, mode="hero", name="desk", soft=0.05); lamp(k, 24.2, 1.3, 3.4, 0.35, 4.5)
    P(k, "bookshelf_240", 23.5, 0, 6.02, S); P(k, "ph_sideboard_slatted", 26.15, 0, 5.93, S, scale=0.62); P(k, "books_stack", 25.9, 0.42, 5.93, 12, free=True); P(k, "photo_frame_b", 26.45, 0.42, 5.95, 14, free=True); P(k, "ph_lounge_chair", 27.35, 0, 4.05, 52); P(k, "side_table_drum", 26.55, 0, 4.65); P(k, "book_open", 26.55, 0.472, 4.65, 40); P(k, "papers_scattered", 25.9, 0.002, 1.9, 70); P(k, "books_stack", 26.3, 0, 1.4, 50); P(k, "art_ink", 28.597, 1.55, 4.9, W)
    P(k, "ph_plant_broadleaf", 28.1, 0, 0.95)
    # media room: the film is over, the lamp was left on
    P(k, "rug_dark", 24.6, 0, 13.4, 90, scale=1.25); P(k, "sofa_low_3", 23.55, 0.01, 13.35, E); P(k, "tv_75", 26.997, 1.28, 13.35, W); P(k, "media_console", 26.75, 0, 13.35, W); P(k, "speaker_tower", 26.7, 0, 11.8, 80); P(k, "speaker_tower", 26.7, 0, 14.9, 100); P(k, "ph_coffee_table_round", 25.05, 0.01, 13.3); P(k, "wine_glass", 25.0, 0.5, 13.1); P(k, "magazines_fan", 25.2, 0.5, 13.5, 30); P(k, "side_table_drum", 23.4, 0, 11.62); P(k, "table_lamp_ceramic", 23.4, 0.472, 11.62); lamp(k, 23.4, 0.95, 11.7, 1.7, 6.0)
    # laundry and scullery
    k.box("laundry", "marble_light_plain", (28.55, 0.89, 8.3), (32.6, 0.93, 8.95), b=0.003, skip="-z", solid=True); P(k, "washing_machine", 29.0, 0, 8.63, N); P(k, "washing_machine", 29.65, 0, 8.63, N); k.box("laundry", "walnut_plain", (29.99, 0.08, 8.3), (32.6, 0.88, 8.9), b=0.002, skip="-z", grain="x"); P(k, "towels_folded", 30.6, 0.93, 8.6, N); P(k, "towel_floor", 28.9, 0, 9.55, 30); P(k, "tote_grey", 32.2, 0, 10.5, 12); P(k, "tote_dark", 32.25, 0.93, 8.6, N)
    table(k, "scullery", 29.6, 0, 13.4, 1.9, 0.75); P(k, "ph_shelf_steel_wide", 28.6, 0, 15.38, S); P(k, "ph_shelf_steel_low", 32.7, 0, 11.45, N); P(k, "carton_stack", 28.1, 0, 11.6, N); P(k, "plate_stack", 29.1, 0.9, 13.4); P(k, "wine_bottle", 30.1, 0.9, 13.3); P(k, "wine_bottle", 30.22, 0.9, 13.42); P(k, "saucepan", 29.85, 0.9, 13.5, 40); P(k, "ph_container_plastic", 33.0, 0, 14.9, 80)


def upper(k):
    P = put
    P(k, "art_ink", 16.6, U + 1.55, 8.603, N); P(k, "ph_vase_white_round", 11.0, U + 0.6, 8.84, free=True); P(k, "books_stack", 4.2, U + 0.6, 8.84, 170, free=True); P(k, "ph_bust_marble", 8.9, U + 0.6, 8.82, 186, free=True); P(k, "books_row_35", 9.7, U + 0.6, 8.82, 180, free=True); P(k, "book_open", 5.1, U + 0.6, 8.86, 172, free=True); P(k, "ph_plant_broadleaf", 12.45, U, 12.6); P(k, "sculpture_ring", 7.4, U + 0.6, 8.84, 190, free=True)
    # master bedroom: a suitcase half packed on the bed
    P(k, "rug_wool", 28.2, U, 17.1, 90, scale=1.15); P(k, "bed_platform_unmade", 28.3, U, 15.66, N); P(k, "bedside_table", 26.95, U, 14.75, N); P(k, "bedside_table", 29.65, U, 14.75, N); P(k, "table_lamp_ceramic", 26.95, U + 0.452, 14.72); lamp(k, 26.95, U + 0.95, 14.85, 0.95, 5.5, name="bedside", mode="hero"); P(k, "book_open", 29.62, U + 0.452, 14.78, 160); P(k, "suitcase_half_packed", 28.55, U + 0.53, 16.1, 100, free=True); P(k, "slippers_pair", 26.95, U, 15.6, 160)
    P(k, "ph_lounge_chair", 25.3, U, 20.9, -150); P(k, "ph_side_table", 26.35, U, 21.25, 10); P(k, "mirror_standing", 23.86, U, 18.4, E); P(k, "art_strata_wide", 28.3, U + 1.75, 14.503, N)
    # dressing room, bathroom with the tap left running
    P(k, "wardrobe_open", 24.0, U, 11.52, N); P(k, "wardrobe_closed", 23.1, U, 13.87, S); P(k, "ottoman_low", 26.2, U, 12.4, 20); P(k, "shoes_pair", 25.7, U, 13.2, 70); P(k, "towel_floor", 24.9, U, 12.9, 60)
    P(k, "bathtub_oval", 21.0, U, 21.05, 0); P(k, "tub_filler", 22.05, U, 21.1, 90); P(k, "washbasin_console", 19.103, U, 19.7, E); P(k, "mirror_wide", 19.103, U + 1.55, 19.7, E); P(k, "toilet_wall_hung", 22.55, U, 17.603, N); P(k, "shower_glass", 19.78, U, 18.22, N); P(k, "towel_rail", 23.197, U + 1.1, 18.4, W, free=True); P(k, "bath_mat", 20.9, U, 20.2, 8); P(k, "toiletries", 19.35, U + 0.84, 20.2, E); P(k, "towel_floor", 21.9, U, 19.5, 130); lamp(k, 19.5, U + 1.9, 19.7, 0.4, 4)
    k.lathe("mbath~", "arch_water", (19.103 + 0.235, U + 0.885, 19.7), [(0.0045, 0.0), (0.0038, 0.05), (0.0036, 0.12), (0.0045, 0.155)], 10)
    # guest rooms
    P(k, "bed_single_guest", 17.62, U, 19.95, W); P(k, "bedside_table", 18.52, U, 18.85, W); P(k, "table_lamp_ceramic", 18.52, U + 0.452, 18.85); lamp(k, 18.4, U + 0.95, 18.85, 0.6, 5); P(k, "lounge_chair", 14.1, U, 18.6, -140); P(k, "art_photo_b", 18.797, U + 1.5, 20.0, W)
    P(k, "bed_single_guest", 14.75, U, 4.36, N); P(k, "bedside_table", 13.7, U, 3.45, N); P(k, "reading_lamp", 12.0, U, 7.7, 150); lamp(k, 12.3, U + 1.15, 7.2, 0.55, 4.5); P(k, "ph_armchair_leather", 12.3, U, 6.6, -60); P(k, "wardrobe_closed", 15.88, U, 6.55, W); P(k, "books_stack", 13.7, U + 0.452, 3.45, 15)
    P(k, "washbasin_console", 20.797, U, 5.2, W); P(k, "mirror_wide", 20.797, U + 1.55, 5.2, W); P(k, "shower_glass", 17.18, U, 4.65, N); P(k, "toilet_wall_hung", 20.797, U, 7.3, W); P(k, "bath_mat", 18.9, U, 5.0); P(k, "towel_rail", 16.503, U + 1.1, 7.0, E, free=True); lamp(k, 20.4, U + 1.95, 5.2, 0.12, 4)
    P(k, "planter_long", 32.2, U - 0.03, 21.4, 0); P(k, "ph_plant_broadleaf", 31.2, U - 0.03, 15.0)


def basement(k):
    P = put
    P(k, "ph_covered_car", 28.35, B, 20.45, 91); P(k, "workbench", 25.6, B, 11.63, N); P(k, "tool_board", 25.6, B + 1.62, 11.203, N, free=True); P(k, "shelving_garage", 21.36, B, 17.3, E); P(k, "shelving_garage", 21.36, B, 19.25, E); P(k, "toolbox_red", 26.9, B, 11.75, 15); P(k, "ph_stool_metal", 25.2, B, 12.55, 30); P(k, "jerrycan", 27.4, B, 11.6, 10); P(k, "bicycle", 31.4, B, 11.75, 82); P(k, "paint_can", 27.8, B, 11.55); P(k, "paint_can", 27.98, B, 11.62); P(k, "hose_coil", 30.2, B, 11.6); P(k, "sign_res_garage", 22.42, B + 1.6, 10.897, S, free=True)
    for x, w in ((14.7, N), (17.2, N)): P(k, "shelving_garage", x, B, 15.74, S)
    P(k, "shelving_garage", 13.66, B, 12.6, E); P(k, "carton_stack", 18.75, B, 15.65, S); P(k, "carton_medium", 18.7, B, 12.2, 20); P(k, "ph_container_plastic", 14.1, B, 10.75, 4); P(k, "tote_grey", 18.4, B, 10.65, -10); table(k, "storage", 17.6, B, 13.1, 1.6, 0.7, 0.8, top="oak_light"); P(k, "tote_dark", 17.2, B + 0.8, 13.1, 10); P(k, "ph_ladder", 20.62, B, 11.35, W, pitch=0, free=True)
    P(k, "water_softener", 16.2, B, 4.36, N); P(k, "shelving_garage", 13.66, B, 6.6, E); P(k, "carton_stack", 14.75, B, 7.85, S); P(k, "carton_small", 14.0, B, 9.5, 14); P(k, "tote_grey", 14.0, B, 8.85, 4)


def grounds(k):
    P = put; y = -0.03
    P(k, "planter_tree", 1.5, y, 7.1, 15); P(k, "stones_garden", 2.0, y, 5.0, 40); P(k, "ivy_wall", 0.403, y, 3.0, E); P(k, "ivy_wall", 5.3, y, 0.403, N); P(k, "planter_round", 9.9, y, 7.7)
    P(k, "planter_long", 21.3, -0.02, 22.75, 0); P(k, "planter_long", 28.0, -0.02, 22.75, 0); P(k, "planter_round", 33.1, -0.02, 22.9); P(k, "sculpture_ring", 14.7, 0.42, 24.55, 24, scale=1.8)
    P(k, "ph_aircon_outdoor", 31.2, y, 7.7, S); P(k, "ph_aircon_outdoor", 32.4, y, 7.7, S); P(k, "sign_res_number", 3.2, 1.62, -0.003, S, free=True); P(k, "sign_res_private", 1.05, 1.5, -0.003, S, free=True)


def drapes(k):
    """Heavy curtains that can be drawn: middle and width of the track, whether the cloth is drawn, and the end at which it hangs when it is not."""
    def c(x, z, w, y, top, shut, side, yaw=0): k.ent("curtains", pos=[x, y, z], yaw=yaw, w=w, track=top, gathered=0.0 if shut else 1.0, side=side)
    c(2.2, 21.72, 3.495, 0, 6.55, True, -1)                                                          # living room, the big one
    c(23.05, 0.55, 3.1, 0, 2.765, False, -1); c(26.15, 0.55, 3.1, 0, 2.765, False, 1)                # study
    c(25.78, 21.72, 3.36, U, 2.765, False, -1); c(28.6, 21.72, 2.28, U, 2.765, True, 1)              # master bedroom
    c(14.5, 21.72, 1.14, U, 2.665, True, -1); c(16.44, 21.72, 2.74, U, 2.665, False, 1); c(11.33, 5.45, 3.1, U, 2.565, False, 1, 90)      # guest rooms


def sounds(k):
    for snd, x, y, z, db in (("loop_fire", 6.7, 0.5, 12.7, 0), ("loop_fridge", 23.6, 1.0, 16.6, 0), ("loop_tap", 19.4, U + 0.95, 19.7, 2), ("loop_foliage", 15.7, 2.8, 13.3, 0), ("loop_gutter", 13.4, 0.2, 15.4, -2), ("loop_gutter", 0.8, 0.2, 7.8, 0), ("loop_glass_rain", 3.0, 3.0, 21.9, 0), ("loop_glass_rain", 9.0, 3.0, 21.9, 0), ("loop_glass_rain", 17.2, 1.4, 21.9, -2), ("loop_glass_rain", 26.9, U + 1.4, 21.9, -2), ("loop_glass_rain", 24.6, 1.6, 0.4, -3), ("loop_pump", 14.6, B + 1.2, 5.0, -2), ("loop_vent", 24.0, B + 2.6, 15.0, -2), ("loop_drip", 31.0, B + 0.2, 20.0, -2), ("loop_drip", 33.2, B + 0.2, 16.5, 0), ("loop_gutter", 33.9, B + 0.5, 21.9, 0)): k.ent("sounds", sound=snd, pos=[x, y, z], db=db)


def build(k):
    import residence_life
    for f in (sounds, drapes, books, ground, upper, basement, grounds, residence_life.build): f(k)
