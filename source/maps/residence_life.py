"""THE RESIDENCE, second pass over the quieter rooms: plant room, garage, guest rooms, corridors, outside. What is
installed where, what people left there, and the marks they made. Coordinates as in residence_shell."""
import math
from residence_shell import U, B
from residence_rooms import put, N, S, E, W
from archparts import decal, light, strip


def garage(k):
    P, D = put, decal; top = B + 2.9
    # services under the soffit: duct along the north wall, cable tray along the south wall
    for x in (22.9, 25.9, 28.9, 31.9): P(k, "duct_round_300", x, top, 12.05)
    for x in (22.7, 25.7, 28.7, 31.7): P(k, "cable_tray_300", x, top, 21.45)
    P(k, "ph_breaker_box", 21.1, B + 1.25, 12.75, E, free=True); P(k, "conduit_200", 21.1, B + 2.3, 12.75, E, free=True); P(k, "fire_extinguisher_wall", 21.1, B + 0.85, 15.7, E, free=True); P(k, "sign_extinguisher", 21.1, B + 1.65, 15.7, E, free=True); P(k, "ph_camera_small", 33.6, B + 2.4, 20.4, W, free=True)
    P(k, "shelving_garage", 24.6, B, 21.6, S); P(k, "wood_crate", 22.95, B, 21.4, 188); P(k, "wood_crate_small", 22.9, B + 0.57, 21.42, 174, free=True); P(k, "cardboard_flat", 26.05, B, 21.72, S)
    for i in range(3): P(k, "ph_tyre", 32.95, B + 0.09 + i * 0.172, 12.55, i * 40, pitch=90, free=True)
    P(k, "ph_hand_truck", 23.1, B, 11.75, N); P(k, "cable_coil", 24.05, B, 11.75, 20); P(k, "ph_tool_chest", 28.75, B, 11.6, N, free=True);
    # wall charger and its cable to the covered car: somebody meant to drive in the morning
    k.box("garage", "plastic_white", (28.05, B + 1.05, 21.74), (28.37, B + 1.52, 21.86), b=0.02, skip="+z"); k.box("garage", "steel_black", (28.09, B + 1.09, 21.735), (28.33, B + 1.34, 21.742), b=0.002, skip="+z"); k.box("garage~", "arch_led_ready", (28.19, B + 1.40, 21.737), (28.23, B + 1.408, 21.74), b=0, skip="+z")
    k.tube("garage~", "rubber_black", [(28.21, B + 1.10, 21.70), (28.21, B + 0.55, 21.68), (28.16, B + 0.10, 21.60), (27.9, B + 0.014, 21.56), (27.2, B + 0.013, 21.62), (26.5, B + 0.013, 21.50), (26.2, B + 0.05, 21.36), (26.16, B + 0.42, 21.29), (26.2, B + 0.66, 21.24)], 0.012, 8)
    # rubber edges on the columns, a drain across the door
    for x, z in ((25.4, 14.6), (25.4, 18.6), (29.6, 14.6), (29.6, 18.6)):
        for sx in (-1, 1):
            for sz in (-1, 1): cx, cz = x + sx * 0.186, z + sz * 0.186; k.box("garage~", "rubber_black", (cx - 0.026, B + 0.12, cz - 0.026), (cx + 0.026, B + 1.05, cz + 0.026), b=0.006)
    k.box("garage~", "metal_perforated", (33.2, B, 14.1), (33.42, B + 0.004, 19.4), b=0, skip="-y")
    # the second bay is empty: tyres still wet when they left
    for x, z, a in ((32.3, 15.75, 0.75), (32.3, 17.25, 0.75), (29.35, 15.8, 0.5), (29.35, 17.3, 0.5), (26.6, 15.95, 0.28), (26.6, 17.45, 0.28)): D(k, "tyre_marks", x, B, z, yaw=1.5, alpha=a)
    for x, z, s, a in ((33.0, 16.4, 1.7, 0.8), (31.8, 17.6, 1.2, 0.6), (29.9, 16.2, 0.8, 0.5), (24.4, 13.2, 0.9, 0.35)): D(k, "puddle", x, B, z, yaw=x * 70, scale=s, alpha=a)
    D(k, "puddle", 27.4, B, 16.5, yaw=20, scale=0.55, tint=(0.12, 0.10, 0.08), alpha=0.7)                      # oil
    for x, y, z, y0, n in ((21.1, 1.55, 18.35, E, "leak_a"), (26.9, 2.0, 21.86, S, "leak_b"), (31.6, 2.1, 21.86, S, "leak_rust"), (33.6, 2.0, 12.6, W, "leak_b")): D(k, n, x, B + y, z, on="wall", yaw=y0, alpha=0.7)
    for x, z, y0 in ((23.4, 21.86, S), (30.4, 21.86, S), (33.6, 20.9, W), (29.4, 11.2, N), (21.1, 20.8, E)): D(k, "damp_base", x, B + 0.3, z, on="wall", yaw=y0, alpha=0.55)
    D(k, "footprints_wet", 31.6, B, 14.6, yaw=62, alpha=0.8); D(k, "footprints_wet", 30.0, B, 13.75, yaw=62, alpha=0.5); D(k, "crack_a", 28.6, B, 17.4, yaw=40, scale=1.6, alpha=0.6); D(k, "crack_b", 33.6, B + 1.5, 13.75, on="wall", yaw=W, alpha=0.8)


def plant(k):
    """Boiler and distribution. The board is open, one breaker is down, the ladder still stands below it."""
    P, D = put, decal; top = B + 2.6
    P(k, "boiler", 14.6, B, 5.15, N, free=True); P(k, "pipes_wall_valves", 17.6, B + 1.35, 4.0, N, free=True); P(k, "pipe_run_200", 17.3, B + 2.10, 4.0, N, free=True); P(k, "pipe_run_200", 19.3, B + 2.10, 4.0, N, free=True)
    for x in (15.0, 17.0, 19.0): P(k, "cable_tray_200", x, top, 7.35)
    P(k, "electrical_cabinet", 20.6, B, 5.0, W); P(k, "electrical_cabinet_open", 20.6, B, 5.95, W); P(k, "fuse_box_open", 20.8, B + 1.35, 6.9, W, free=True); P(k, "step_ladder", 19.6, B, 6.5, 80); P(k, "toolbox_red", 19.2, B, 5.55, 60); P(k, "water_pump", 18.9, B, 4.45, N); P(k, "ph_cleaner_canister", 14.05, B, 7.7, 30, free=True)
    P(k, "mop_bucket", 16.4, B, 7.75, 170); P(k, "sign_hv", 20.8, B + 2.05, 5.0, W, free=True); P(k, "hose_coil", 18.1, B, 4.4)
    D(k, "puddle", 17.6, B, 5.2, scale=1.3, alpha=0.7); D(k, "leak_rust", 17.1, B + 0.85, 4.0, on="wall", yaw=N, alpha=0.8); D(k, "leak_a", 19.7, B + 1.2, 4.0, on="wall", yaw=N, alpha=0.7); D(k, "footprints_dusty", 19.3, B, 7.2, yaw=10, alpha=0.8); D(k, "damp_base", 16.6, B + 0.3, 4.0, on="wall", yaw=N, alpha=0.6); D(k, "grime_edge", 15.4, B + 0.25, 8.1, on="wall", yaw=S, alpha=0.7)
    # every pipe that would end in the air turns into the wall through a rosette; the long run goes on to the east wall
    def turn(x, y, d, r, s, mat, ring="steel_galvanized"):
        """x, y, d: end of the pipe and its distance from the north wall, s: the side it points to"""
        R = d - 0.012; k.tube("utility~", mat, [(x - s * 0.01, B + y, 4.0 + d)] + [(x + s * R * math.sin(a), B + y, 4.0 + d - R * (1 - math.cos(a))) for a in (0.0, 0.26, 0.52, 0.79, 1.05, 1.31, 1.57)] + [(x + s * R, B + y, 3.99)], r, 18); k.lathe("utility~", ring, (x + s * R, B + y, 4.0), [(r + 0.03, 0.0), (r + 0.028, 0.006), (r, 0.009)], 24, axis="z")
    for x, s in ((16.6, -1), (18.6, 1)): turn(x, 1.43, 0.14, 0.045, s, "arch_pipe_foam"); turn(x, 1.65, 0.14, 0.045, s, "arch_pipe_foam"); turn(x, 1.23, 0.08, 0.014, s, "arch_pipe_copper"); turn(x, 1.11, 0.08, 0.022, s, "arch_pipe_red")
    for y, d, r, m in ((2.22, 0.13, 0.055, "arch_pipe_foil"), (2.06, 0.13, 0.055, "arch_pipe_canvas"), (1.92, 0.10, 0.021, "arch_pipe_red")): turn(16.3, y, d, r, -1, m); k.tube("utility~", m, [(20.29, B + y, 4.0 + d), (20.81, B + y, 4.0 + d)], r, 18); k.lathe("utility~", "steel_galvanized", (20.8, B + y, 4.0 + d), [(r, -0.009), (r + 0.028, -0.006), (r + 0.03, 0.0)], 24, axis="x")
    # cellar corridor and store
    P(k, "emergency_light", 16.45, B + 2.05, 10.203, N, free=True)
    P(k, "conduit_200", 14.6, B + 2.36, 8.4, N, free=True); P(k, "conduit_200", 16.6, B + 2.36, 8.4, N, free=True); P(k, "sign_res_plant", 17.9, B + 1.6, 8.4, N, free=True); P(k, "sign_res_cellar", 14.85, B + 1.6, 9.9, S, free=True); P(k, "fire_extinguisher_wall", 17.2, B + 0.85, 8.4, N, free=True); P(k, "emergency_light", 13.4, B + 2.1, 9.15, E, free=True)
    light(k, "spot", (13.55, B + 2.12, 9.15), 0.8, 3600, dir=(1, -0.55, 0), rng=6.0, angle=60)
    D(k, "footprints_dusty", 19.6, B, 9.2, yaw=90, alpha=0.6); D(k, "leak_a", 19.8, B + 1.7, 9.9, on="wall", yaw=S, alpha=0.6); D(k, "damp_base", 14.6, B + 0.3, 8.4, on="wall", yaw=N, alpha=0.5)
    P(k, "tarp_draped_large", 19.75, B, 12.6, 88); P(k, "wood_crate", 13.98, B, 14.5, 92); P(k, "wood_crate_small", 13.95, B + 0.57, 14.5, 74, free=True); P(k, "ph_box_cardboard", 16.05, B, 15.1, 100); D(k, "footprints_dusty", 15.6, B, 11.5, yaw=184, alpha=0.8); D(k, "dust_film", 17.6, B + 0.8, 13.1, scale=0.45, alpha=0.8)


def guests(k):
    P, D = put, decal
    # guest room south: lived in for a week, the bag is packed again
    P(k, "rug_wool", 15.75, U, 19.75, 90, scale=0.92); P(k, "credenza", 13.45, U, 20.05, E); P(k, "art_strata_wide", 13.203, U + 1.62, 20.05, E); P(k, "ph_vase_white_handle", 13.45, U + 0.66, 19.35, 70, free=True); P(k, "photo_frame_a", 13.42, U + 0.66, 20.75, -70, free=True); P(k, "books_stack", 13.45, U + 0.66, 20.3, -84, free=True); P(k, "laptop_sleep", 13.5, U + 0.66, 19.85, E, free=True)
    P(k, "bag_leather", 15.35, U, 21.25, 200); P(k, "shoes_pair", 16.1, U, 21.3, 170); P(k, "slippers_pair", 16.95, U, 19.0, 60); P(k, "tumbler_water", 18.36, U + 0.452, 18.98, free=True); P(k, "book_open", 18.45, U + 0.452, 18.70, 70, free=True); P(k, "ph_plant_broadleaf", 18.25, U, 21.25); P(k, "side_table_drum", 14.75, U, 18.15); P(k, "wine_glass_red", 14.72, U + 0.472, 18.1, free=True); P(k, "ph_cushion_wool", 14.05, U + 0.49, 18.62, -150, free=True)
    # guest room north: reading light on, nobody in the chair
    P(k, "rug_dark", 13.35, U, 6.35, 0, scale=1.1); P(k, "art_arcs", 14.75, U + 1.75, 3.203, N); P(k, "ph_side_table", 11.65, U, 5.85, 88); P(k, "mug_white", 11.62, U + 0.55, 5.8, 30, free=True); P(k, "book_open", 11.7, U + 0.55, 6.02, 100, free=True); P(k, "dining_bench", 14.5, U, 5.98); P(k, "suitcase_half_packed", 14.35, U + 0.451, 5.98, 90, free=True, scale=0.8); P(k, "ph_plant_succulent", 11.02, U + 0.7, 4.75, free=True); P(k, "slippers_pair", 13.85, U, 4.6, 160); P(k, "table_lamp_ceramic", 15.75, U + 0.452, 3.45); P(k, "bedside_table", 15.75, U, 3.45, N)
    light(k, "omni", (15.75, U + 0.95, 3.55), 0.55, 2700, rng=4.5, mode="bake", soft=0.1, spec=0.0)
    # bathrooms
    P(k, "toilet_roll_holder", 20.797, U + 0.72, 6.72, W, free=True); P(k, "soap_bottles", 20.6, U + 0.84, 5.7, W); P(k, "towels_folded", 20.55, U + 0.84, 4.7, W); P(k, "waste_bin", 20.5, U, 6.3); P(k, "ph_stool_metal", 16.95, U, 6.0, 20); P(k, "towel_floor", 18.1, U, 6.15, 60); P(k, "toilet_roll_holder", 23.197 - 0.45, U + 0.72, 17.603, N, free=True); P(k, "waste_bin", 22.9, U, 19.05); P(k, "ph_plant_broadleaf", 19.55, U, 21.4, scale=0.8)
    for x, z, a in ((21.6, 20.1, 0.8), (22.35, 20.7, 0.7), (20.1, 19.3, 0.5)): D(k, "puddle", x, U, z, yaw=x * 50, scale=0.6, alpha=a * 0.45)
    # dressing room: a line over the open wardrobe, clothes on the floor
    strip(k, "wardrobe", (22.85, U + 2.485, 11.26), (25.15, U + 2.485, 11.26), (0, -0.4, 1), 1.6, temp=2900, rng=3.2, width=0.012); P(k, "bag_leather", 25.85, U, 11.55, 160); P(k, "carton_small", 21.45, U, 13.85, 20)
    # upper corridors
    for i, n in enumerate("cab"): P(k, "art_photo_" + n, 18.6 + i * 0.9, U + 1.5, 17.297, S)
    P(k, "art_field_large", 20.797, U + 1.55, 14.75, W); P(k, "ph_side_table", 20.5, U, 10.75, W); P(k, "ph_vase_white_square", 20.48, U + 0.55, 10.75, free=True); D(k, "footprints_wet", 13.9, U, 9.3, yaw=-90, alpha=0.35)


def service(k):
    """Laundry, scullery, small rooms on the north side."""
    P, D = put, decal; g = "laundry"
    for a, b in ((28.55, 29.25), (29.25, 29.95), (29.95, 30.65)): k.box(g, "walnut_plain", (a + 0.002, 1.5, 8.62), (b - 0.002, 2.2, 8.642), b=0.002, skip="-z", grain="y")
    k.box(g, "walnut_plain", (28.55, 1.5, 8.3), (30.65, 2.2, 8.62), b=0.002, skip="-z+z", grain="y", solid=True); strip(k, g, (28.65, 1.488, 8.52), (30.55, 1.488, 8.52), (0, -1, -0.2), 1.3, temp=3000, rng=2.6, area=0.06)
    k.box(g, "walnut_plain", (30.95, 1.62, 8.3), (32.6, 1.645, 8.56), b=0.002, skip="-z", grain="x"); P(k, "towels_folded", 31.25, 1.645, 8.43, N, free=True); P(k, "towels_folded", 31.65, 1.645, 8.43, 176, free=True); P(k, "ph_cleaner_canister", 32.1, 1.645, 8.43, 10, free=True); P(k, "ph_cleaner_bottle", 32.35, 1.645, 8.43, free=True)
    P(k, "laundry_cart", 33.1, 0, 9.55, 90); P(k, "linen_stack", 31.35, 0.93, 8.58, N, free=True); P(k, "blanket_heap", 29.55, 0, 9.65, 20); P(k, "ph_cleaner_bottle", 29.2, 0.93, 8.5, 30, free=True); P(k, "towel_rail", 29.0, 1.1, 10.897, S, free=True); D(k, "puddle", 29.3, 0, 9.35, scale=0.9, alpha=0.8)
    P(k, "filing_cabinet", 17.2, 0, 1.3, E); P(k, "archive_box", 17.15, 1.32, 1.3, E, free=True); P(k, "archive_box", 20.35, 0, 1.55, 80); P(k, "archive_box", 20.0, 0, 0.72, 4); P(k, "archive_box", 19.98, 0.26, 0.74, -8, free=True); D(k, "papers_scattered", 18.8, 0, 2.6, yaw=30)
    P(k, "ph_box_cardboard", 28.2, 0, 13.0, 10); P(k, "plate_stack", 29.4, 0.9, 13.55, free=True); P(k, "wood_crate_small", 32.9, 0, 13.6, 84)


def traces(k):
    """The people who came in by the front door walked to the telephone; others came over the terrace."""
    P, D = put, decal
    for x, z, y, a in ((12.7, 6.15, -92, 0.85), (14.4, 5.95, -98, 0.6), (16.1, 5.6, -104, 0.42)): D(k, "footprints_wet", x, 0, z, yaw=y, alpha=a)
    D(k, "puddle", 11.75, 0, 7.55, scale=0.5, alpha=0.7); D(k, "puddle", 12.0, 0, 6.6, yaw=70, scale=0.8, alpha=0.6)
    P(k, "table_lamp_ceramic", 17.9, 0.78, 4.62, free=True); light(k, "omni", (17.9, 1.27, 4.72), 0.95, 2700, rng=5.5, mode="bake", soft=0.1, spec=0.0)


def outside(k):
    P, D = put, decal; y = -0.02
    # terrace: furniture put away for the winter, a glass where somebody stood
    P(k, "tarp_draped_large", 24.6, y, 25.55, 4); P(k, "dining_bench", 20.2, y, 25.9, 2); P(k, "planter_tree", 29.4, y, 25.6, 40); P(k, "planter_round", 18.0, y, 25.9, 70); P(k, "wine_glass_fallen", 12.75, y, 23.0, 40, free=True)
    for x, z, s in ((11.0, 23.1, 1.6), (15.2, 23.3, 1.3), (22.6, 24.4, 2.0), (27.0, 23.6, 1.4), (31.6, 24.8, 1.8)): D(k, "puddle", x, y, z, yaw=x * 47, scale=s, alpha=0.7)
    # loggia
    P(k, "ph_coffee_table_lattice", 32.3, U - 0.03, 18.9, 12); P(k, "dining_bench", 33.2, U - 0.03, 18.7, 90); P(k, "tumbler", 32.4, U + 0.34, 18.75, free=True); P(k, "ph_bulkhead_lamp", 30.7, U + 2.1, 17.0, E, free=True); light(k, "spot", (30.9, U + 2.1, 17.0), 1.5, 2700, dir=(0.45, -1, 0), rng=5.0, angle=66)
    # yard and forecourt
    P(k, "ph_trash_bag", 33.25, -0.03, 7.45, 20); P(k, "ph_trash_bag", 33.95, -0.03, 7.35, 130); P(k, "pallets_stack", 34.6, -0.03, 4.4, 84); P(k, "planter_long", 35.2, -0.03, 6.4, 90); P(k, "planter_tree", 42.9, B - 0.02, 15.0, 60); P(k, "planter_round", 34.9, B - 0.02, 22.6, 10); P(k, "ph_bulkhead_lamp", 34.0, B + 2.1, 20.6, E, free=True); light(k, "spot", (34.2, B + 2.1, 20.6), 1.8, 2800, dir=(0.4, -1, 0), rng=6.0, angle=66)
    for x, z, s in ((36.5, 17.5, 2.2), (39.0, 20.0, 2.6)): D(k, "puddle", x, B - 0.02, z, yaw=x * 31, scale=s, alpha=0.6)


def build(k):
    for f in (garage, plant, guests, service, traces, outside): f(k)
