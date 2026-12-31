"""WARD 17, dressing: furniture, traces of an evacuation that stopped half way, curtains, signs, stains, sounds."""
import math, random
from ward17_shell import *


def bed(k, pid, x, z, yaw=FS, y=U, **kw): put(k, pid, x, y, z, yaw, **kw)


def stall(k, room, x0, x1, z0, z1, door_open, y, n=2):
    """Row of n toilet cubicles between z0 (back wall) and z1 (front), laminate partitions on steel feet. door_open in degrees."""
    M, g = "enamel_rusted", room; w = (x1 - x0) / n; d = 1 if z1 > z0 else -1
    def bx(p, q, u, v, a, b): k.box(g, M, (p, u, min(a, b)), (q, v, max(a, b)), b=0.004, solid=True, texel=0.07)
    for i in range(1, n + 1): x = x0 + i * w; bx(x - 0.0125, x + 0.0125, y + 0.15, y + 1.95, z0, z1); k.cyl(g + "~", "steel_scratched", (x, y, z1 - d * 0.04), 0.016, 0.15, seg=10)
    for i in range(n):
        a = x0 + i * w; bx(a, a + 0.12, y + 0.15, y + 1.95, z1 - d * 0.025, z1); bx(a + w - 0.16, a + w, y + 0.15, y + 1.95, z1 - d * 0.025, z1); L = w - 0.28
        with k.at((a + 0.12, y, z1 - d * 0.0125), door_open[i] * d): k.box(g + "~", M, (0, 0.17, -0.011), (L, 1.93, 0.011), b=0.003); k.solid((0, 0.17, -0.011), (L, 1.93, 0.011), "metal"); k.cyl(g + "~", "steel_scratched", (L - 0.07, 1.05, -0.03), 0.018, 0.06, axis="z", seg=12)
        put(k, "toilet_ward", a + w / 2, y, z0 + d * 0.36, FS if d > 0 else FN)


# ---------------------------------------------------------------- ground floor
def entrance(k):
    P = lambda i, x, z, yaw=0, y=0.0, **kw: put(k, i, x, y, z, yaw, **kw)
    # ambulance bay: a stretcher half way between the van and the door
    P("stretcher_sheet", 10.4, 5.3, 78, -0.02); P("oxygen_cylinder_trolley", 11.7, 8.1, 20, -0.02); P("ph_wheelchair", 12.7, 2.2, -150, -0.02); P("wood_crate", 1.3, 6.2, 12, -0.02); P("rubbish_bag_yellow", 12.9, 8.0, 40, -0.02); P("rubbish_bags_pile", 11.0, 1.1, 0, -0.02, free=True)
    # triage
    P("reception_counter", 18.3, 9.4, FW); P("ward_office_chair", 19.15, 9.7, 80); P("stretcher", 14.65, 9.85, 0); P("crash_cart", 14.42, 7.35, FE); P("iv_stand_two_bags", 15.35, 9.2, 40); P("waste_bin_yellow", 14.35, 8.15, FE); P("oxygen_cylinders_rack", 14.17, 3.4, FE); P("blanket_heap", 16.6, 9.6, 60); P("linen_shelf", 19.15, 13.4, FN); P("papers_scattered_b", 17.6, 7.3, 80); P("wet_floor_sign", 16.6, 4.4, 25)
    P("sharps_box", 14.0, 8.85, FE, 1.35); P("sanitiser_dispenser", 14.0, 6.95, FE, 1.25); P("poster_hand_washing", 14.0, 7.9, FE, 1.6); P("fire_extinguisher_wall", 19.8, 7.7, FW, 0.55); P("wall_clock_0417", 16.9, 13.697, FN, 2.45); P("sign_no_smoking", 14.0, 3.9, FE, 1.75)
    # waiting hall: two blocks of seats, one row pushed aside to let beds through; three wheelchairs look out for a car that never came
    P("waiting_chairs_4", 22.0, 5.0, FN); P("waiting_chairs_4", 24.35, 5.0, FN); P("waiting_chairs_4", 22.0, 6.55, FN); P("waiting_chairs_broken", 24.4, 6.7, 9); P("waiting_chair_loose", 25.9, 5.7, 130); P("waiting_chairs_4", 32.9, 5.6, FW); P("waiting_chairs_3", 30.4, 7.4, 158)
    for x, a in ((30.5, 174), (31.75, 181), (33.0, 168)): P("ph_wheelchair", x, 3.35, a - 180)
    P("blanket_heap", 30.0, 4.5, 20); P("walking_frame", 29.2, 3.4, 40); P("ph_chair_plastic", 26.0, 3.75, 80, seat=True); P("papers_scattered_b", 26.6, 7.3, 10); P("planter_round", 20.75, 3.3); P("waste_bin_pedal", 20.4, 8.2, FE); P("ward_water_dispenser", 34.2, 8.55, FW)
    P("vending_machine_window", 20.42, 12.75, FE); P("ward_vending_machine", 20.42, 11.75, FE); P("waiting_chairs_3", 33.7, 12.5, FW); P("stretcher_sheet", 29.2, 9.65, 86); P("tv_wall_old", 34.4, 9.2, FW, 2.15)
    P("sign_w17_directory", 34.4, 11.5, FW, 1.62); P("notice_board", 20.0, 10.6, FE, 1.6); P("wall_clock_0417", 34.4, 8.05, FW, 2.55); P("fire_hose_cabinet", 20.0, 9.55, FE, 1.15); P("sign_w17_overhead_b", 27.0, 13.3, 0, 2.75)
    # reception: phone off the hook, a mug beside the terminal
    P("computer_old", 35.3, 5.6, FE, 0.752); P("ward_telephone_off_hook", 35.22, 6.75, FE, 0.752); P("mug_white", 35.35, 6.25, 30, 0.752); P("papers_stack_low", 35.25, 7.6, 80, 0.752); P("ward_office_chair", 36.2, 6.3, 60); P("ward_office_chair_fallen", 37.1, 4.4, 20); P("filing_cabinet_4", 39.85, 4.0, FW); P("filing_cabinet_4_open", 39.65, 4.6, FW); P("filing_cabinet_2", 39.85, 7.9, FW); P("binders_row", 39.85, 7.9, FW, 0.722, free=True); P("papers_scattered_a", 38.2, 6.2, 40); P("wall_clock_0417", 37.4, 8.597, FN, 2.1); P("waste_bin", 35.9, 8.25)


def exam_rooms(k):
    P = lambda i, x, z, yaw=0, y=0.0, **kw: put(k, i, x, y, z, yaw, **kw)
    # room 1, dark
    P("exam_couch", 1.05, 10.9, 0); P("ward_desk_office", 4.9, 9.55, 0); P("ward_office_chair", 4.7, 10.5, 15); P("medicine_cabinet", 6.62, 12.6, FW); P("wash_basin", 0.3, 13.0, FE); P("xray_lightbox_off", 0.3, 10.9, FE, 1.75, free=True); P("iv_stand_empty", 1.9, 9.4); P("papers_scattered_b", 3.6, 12.2, 30); P("ph_chair_plastic", 3.2, 9.6, 200); P("poster_hand_washing", 0.3, 12.35, FE, 1.6)
    # room 2, lit through its open door
    P("exam_couch", 11.95, 9.7, 90); P("instrument_trolley", 10.35, 10.6, 15); P("ward_desk", 9.35, 9.42, 0); P("computer_old", 9.35, 9.4, 188, 0.742); P("ward_office_chair", 9.4, 10.3, -20)
    P("wash_basin", 10.4, 13.7, FN); P("waste_bin_pedal", 9.75, 13.35, FN); P("oxygen_cylinder", 12.4, 13.4); P("sheet_heap", 10.4, 11.2, 70); P("sharps_box", 11.0, 13.7, FN, 1.35); P("cartons_spilled", 9.5, 11.6, 10); P("ph_wall_clock", 7.1, 12.4, FE, 2.1)
    # room 3: the lamp still burns over the couch
    P("exam_couch", 3.6, 19.3, 90); P("instrument_trolley", 4.2, 20.6, 8); P("ph_stool_metal", 3.1, 20.3, 0); P("medicine_cabinet", 7.95, 19.8, FW); P("medicine_cabinet", 7.95, 20.8, FW)
    P("ward_desk", 6.9, 21.9, 180); P("binder_open", 6.8, 21.85, 10, 0.742); P("ward_office_chair", 6.7, 21.1, 200); P("wash_basin", 4.6, 22.3, FN); P("xray_lightbox_on", 3.2, 22.3, FN, 1.75, free=True); P("kidney_dish_set", 4.2, 20.6, 25, 0.86, free=True); P("glove_box", 6.4, 21.95, 190, 0.742); P("ph_wheelchair", 1.0, 17.6, -40); P("waste_bin_yellow", 5.4, 22.0, 0); P("papers_scattered_b", 5.6, 17.9, 0)


def offices(k):
    P = lambda i, x, z, yaw=0, y=0.0, **kw: put(k, i, x, y, z, yaw, **kw)
    P("ward_desk_office", 36.4, 11.9, 90); P("ward_office_chair", 37.3, 11.8, 100); P("ward_desk_office", 40.9, 9.9, 180); P("ward_office_chair_fallen", 40.6, 11.2, 50); P("ward_desk", 38.9, 12.2, 0); P("papers_stack_high", 38.6, 12.2, 20, 0.742); P("papers_stack_low", 39.2, 12.15, -15, 0.742)
    P("filing_cabinet_4", 36.1, 9.25, FS); P("filing_cabinet_4_open", 36.6, 9.45, FS); P("filing_cabinet_4", 37.1, 9.25, FS); P("filing_cabinet_2", 42.7, 11.2, FW); P("papers_scattered_a", 38.8, 10.7, 0); P("papers_scattered_b", 40.0, 12.9, 60); P("cardboard_box_open", 35.6, 13.1, 15); P("cardboard_box_a", 36.26, 13.25, -8); P("notice_board_small", 43.0, 10.2, FW, 1.6); P("wall_clock_0417", 34.6, 12.4, FE, 2.1)
    # staff room: kettle, roster, a radio that still talks to nobody
    P("kitchenette", 49.72, 11.9, FW); P("lockers_4", 43.5, 9.75, FE); P("lockers_4_open", 43.6, 11.1, FE); P("ward_bench", 44.7, 9.9, 90); P("ward_desk", 47.0, 11.2, 0); P("ph_chair_plastic", 46.6, 10.35, 172, seat=True); P("ph_chair_plastic", 47.4, 12.05, 12); P("ph_chair_plastic", 48.1, 10.3, 150); P("mug_dark", 46.8, 11.15, 60, 0.742); P("mug_red", 47.35, 11.3, 200, 0.742)
    P("paper_cup_lid", 47.1, 11.05, 0, 0.742); P("notebook_open", 46.65, 11.33, 12, 0.742); P("waste_bin_pedal", 49.75, 9.35, FW); P("notice_board", 45.9, 13.697, FN, 1.6); P("slippers_pair", 44.6, 10.9, 80)
    # records: a wall of labelled boxes, the next ones already on the truck
    P("ph_hand_truck", 52.6, 10.2, 40); P("step_ladder", 55.0, 12.5, 170); P("archive_box", 53.6, 11.0, 14); P("archive_box", 53.62, 11.02, 4, 0.262); P("archive_box_open", 54.7, 10.2, -20); P("archive_box", 53.35, 10.35, 40); P("ward_desk", 51.4, 9.35, 0); P("computer_old", 51.4, 9.35, 176, 0.742); P("papers_stack_high", 51.95, 9.35, 20, 0.742); P("papers_scattered_a", 52.0, 12.2, 0); P("sign_w17_archive", 50.55, 13.897, FS, 1.6)


def core_ground(k):
    P = lambda i, x, z, yaw=0, y=0.0, **kw: put(k, i, x, y, z, yaw, **kw)
    # main corridor: what was wheeled out and left
    P("stretcher", 3.4, 14.35, 90); P("ph_wheelchair", 10.7, 14.57, 160); P("cleaning_cart", 12.4, 14.25, 90); P("stretcher_sheet", 22.2, 16.75, 90); P("hospital_bed_c", 36.9, 14.5, 90); P("hospital_bed_b", 39.5, 14.48, 90); P("iv_stand", 38.2, 14.2, 20)
    P("wet_floor_sign", 43.2, 15.9, 30); P("wet_floor_sign_fallen", 46.4, 15.3, 110); P("mop_bucket", 47.0, 14.25, 50); P("laundry_cart", 54.1, 14.3, 0); P("ph_wheelchair", 53.0, 16.05, -80); P("papers_scattered_a", 24.6, 15.4, 0); P("papers_scattered_b", 10.2, 15.7, 40)
    for x, z, yaw, r in ((7.95, 16.5, FN, 0), (32.0, 17.1, FN, 0), (49.75, 13.9, FS, 0)): P("fire_extinguisher_wall", x, z, yaw, 0.55); P("sign_extinguisher", x, z, yaw, 1.75)
    P("poster_evacuation", 9.5, 13.9, FS, 1.6); P("fire_alarm_button", 12.0, 13.9, FS, 1.4); P("notice_board", 40.6, 16.497, FN, 1.6); P("sign_w17_overhead_a", 11.4, 15.3, 90, 2.87); P("sign_w17_overhead_c", 41.1, 15.3, 90, 2.83)
    P("sign_w17_pharmacy", 26.95, 17.097, FN, 1.6); P("sign_w17_radiology", 43.55, 16.497, FN, 1.6); P("sign_w17_staff", 45.3, 13.9, FS, 1.6); P("sign_w17_laundry", 55.05, 16.497, FN, 1.6); P("sign_w17_stairs", 9.0, 16.497, FN, 1.65); P("sign_w17_stairs", 47.4, 16.497, FN, 1.65); P("sign_w17_wc_a", 29.3, 17.097, FN, 1.6)
    # lift lobby
    P("ph_wheelchair", 16.56, 17.4, 100); P("sign_w17_directory", 11.4, 18.7, FE, 1.6); P("waste_bin_pedal", 12.95, 19.6, FN)
    # sluice
    P("worktop_stainless_sink", 19.55, 20.9, FW); P("mop_bucket", 19.45, 17.6, 0); P("ph_cleaner_canister", 19.5, 20.3, 80, 0.9, free=True); P("cleaning_cart", 17.75, 19.9, 0); P("waste_bin_yellow", 19.55, 19.35, FW)
    # pharmacy: racks in aisles, one swept empty in a hurry
    for x, z, s in ((20.6, 18.2, "full"), (20.6, 19.2, "half"), (23.3, 19.55, "full"), (23.3, 20.55, "empty"), (23.72, 19.55, "half"), (23.72, 20.55, "full"), (25.9, 19.55, "half"), (25.9, 20.55, "full"), (26.32, 19.55, "empty"), (26.32, 20.55, "half")): P(f"pharmacy_shelf_{s}", x, z, FW if x in (23.3, 25.9) else FE)
    P("medicine_fridge", 28.25, 20.0, FW); P("medicine_fridge", 28.25, 20.75, FW); P("medicine_cabinet", 28.35, 21.7, FW); P("pharmacy_shelf_low", 24.6, 22.08, FN); P("cartons_spilled", 24.7, 19.9, 0); P("cartons_spilled", 27.1, 21.6, 120); P("cartons_stack", 22.3, 17.3, 10, 1.057); P("cartons_stack", 23.9, 17.35, 190, 1.057); P("ward_office_chair", 22.6, 18.4, 20); P("ph_clipboard", 23.2, 17.3, 20, 1.057)
    # visitors' washroom
    stall(k, "wc", 28.82, 31.5, 22.3, 20.75, (65, 14), 0.0, 2)
    for x in (31.5, 32.3): P("wash_basin", x, 17.3, FS)
    P("waste_bin_pedal", 33.1, 17.7, FS); P("mop_bucket", 34.0, 19.6, 0); P("sanitiser_dispenser", 34.4, 18.4, FW, 1.25)
    # radiology: light box burning in the control room, table under the tube in the dark
    P("ward_desk", 40.2, 18.5, FE); P("computer_old", 40.2, 18.2, 90, 0.742); P("ward_office_chair", 39.4, 18.6, -80); P("xray_lightbox_on", 36.6, 19.0, FE, 1.75, free=True); P("xray_lightbox_off", 36.6, 20.1, FE, 1.75, free=True); P("filing_cabinet_4", 36.95, 21.85, FE); P("xray_films_scattered", 38.2, 20.4, 30); P("lockers_4", 38.9, 22.03, FN)
    P("exam_couch", 43.7, 19.9, 90); P("oxygen_cylinder_trolley", 46.2, 17.3, 200); P("stretcher", 43.35, 21.8, 90); P("xray_films_scattered", 44.9, 18.4, 100); P("xray_lightbox_on", 46.6, 18.2, FW, 1.75, free=True); P("sheet_heap", 43.0, 18.5, 10); xray_stand(k, 43.7, 20.85)
    # linen and laundry collection
    for x, z in ((50.4, 22.0), ): P("linen_shelf", x, z, FN)
    P("linen_shelf", 57.4, 18.6, FW); P("linen_shelf", 57.4, 19.8, FW); P("laundry_cart", 54.6, 20.6, 15); P("laundry_cart", 53.4, 19.1, 80); P("laundry_cart", 54.9, 19.3, -30); P("rubbish_bag_yellow", 57.2, 21.8, 0); P("rubbish_bag_yellow", 56.62, 21.92, 70); P("worktop_stainless_sink", 52.6, 17.02, FS); P("sheet_heap", 51.4, 20.0, 0); P("wash_basin", 49.8, 20.6, FE)
    # service corridor
    P("oxygen_cylinders_rack", 5.0, 22.67, FS); P("linen_shelf", 9.3, 22.77, FS); P("cardboard_boxes_stack", 15.2, 22.75, FS); P("hospital_bed_frame", 26.4, 23.05, 90); P("laundry_cart", 30.6, 22.88, 0); P("ph_container_plastic", 24.3, 22.86, 0); P("cardboard_boxes_stack", 39.5, 22.75, FS); P("wood_crate_small", 43.6, 22.75, 5); P("hospital_bed_frame", 55.6, 23.05, 90); P("fuse_box_open", 37.5, 22.5, FS, 1.55, free=True); P("fire_extinguisher_wall", 20.42, 22.5, FS, 0.55); P("fire_hose_cabinet", 32.0, 22.5, FS, 1.2)


def xray_stand(k, x, z):
    """Floor column with a tube arm over the couch, model of the sixties."""
    d, M = "xray~", "metal_painted_white"
    k.box("xray", "steel_scratched", (x - 1.3, 0, z - 0.05), (x + 1.3, 0.025, z + 0.05), b=0.004); k.box("xray", M, (x - 0.13, 0.02, z - 0.13), (x + 0.13, 0.22, z + 0.13), b=0.012, solid=True); k.box("xray", M, (x - 0.07, 0.22, z - 0.07), (x + 0.07, 2.35, z + 0.07), b=0.01, solid=True); k.box("xray", "steel_black", (x - 0.02, 0.3, z - 0.075), (x + 0.02, 2.3, z - 0.069), b=0)
    y = 1.86; k.box("xray", M, (x - 0.12, y - 0.13, z - 0.14), (x + 0.12, y + 0.13, z + 0.12), b=0.015); k.tube(d, "steel_brushed", [(x, y, z), (x, y, z - 0.92)], 0.035, 14); k.lathe(d, M, (x - 0.24, y, z - 0.95), [(0, 0), (0.08, 0.0), (0.1, 0.03), (0.1, 0.45), (0.08, 0.48), (0, 0.48)], 20, axis="x"); k.box(d, "steel_black", (x - 0.1, y - 0.24, z - 1.05), (x + 0.1, y - 0.08, z - 0.85), b=0.012); k.box(d, "glass_tinted", (x - 0.07, y - 0.243, z - 1.02), (x + 0.07, y - 0.24, z - 0.88), b=0); [k.tube(d, "steel_brushed", [(x + s * 0.12, y - 0.16, z - 1.0), (x + s * 0.2, y - 0.16, z - 1.12)], 0.01, 8) for s in (-1, 1)]
    k.tube(d, "rubber_black", [(x + 0.24, y, z - 0.95), (x + 0.5, y + 0.25, z - 0.7), (x + 0.42, y + 0.62, z - 0.2), (x + 0.1, y + 0.945, z)], 0.016, 8)
    k.box("xray", M, (45.9, 0.0, 20.6), (46.1, 0.06, 21.3), b=0.006); k.box("xray", M, (46.02, 0.06, 20.9), (46.1, 1.95, 21.0), b=0.006, solid=True); k.box("xray", "metal_painted_grey", (45.94, 1.05, 20.72), (46.02, 1.6, 21.18), b=0.008)


# ---------------------------------------------------------------- ward floor
def wards(k):
    P = lambda i, x, z, yaw=0, y=0.0, **kw: put(k, i, x, U + y, z, yaw, **kw)
    # ward A: unlit, four bays against the dawn; the second is closed off completely
    for x, i in ((1.65, "hospital_bed_b"), (4.4, "hospital_bed_a"), (7.2, "hospital_bed_c"), (10.05, "hospital_bed_tilted")): bed(k, i, x, 10.25 if "tilted" not in i else 10.4)
    for x, i in ((2.55, "bedside_locker"), (5.3, "bedside_locker_open"), (8.1, "bedside_locker"), (11.2, "bedside_locker")): P(i, x, 9.35, FS)
    P("patient_monitor_flatline", 3.62, 9.55, 188); P("iv_stand_two_bags", 5.25, 10.05, 10); P("overbed_table", 7.1, 10.95, 0); P("meal_tray", 7.0, 10.95, 8, 0.965, free=True); P("ph_wheelchair", 11.6, 11.7, 60); P("sheet_heap", 9.1, 12.0, 40); P("oxygen_cylinder", 0.65, 9.3); P("walking_frame", 6.0, 12.3, 30); P("wash_basin", 0.3, 12.6, FE); P("ph_chair_plastic", 8.7, 9.75, 200)
    # ward B: the first bay is lit, a torn curtain, one bed already gone
    for x, i in ((21.65, "hospital_bed_a"), (24.5, "hospital_bed_c"), (30.35, "hospital_bed_b")): bed(k, i, x, 10.25)
    for x, i in ((22.55, "bedside_locker_open"), (25.4, "bedside_locker"), (28.25, "bedside_locker"), (31.25, "bedside_locker_open")): P(i, x, 9.35, FS)
    P("blanket_heap", 27.3, 10.4, 10); P("iv_stand_empty", 26.7, 9.5); P("overbed_table", 27.2, 11.4, 25); P("iv_stand", 22.6, 10.2, 0); P("patient_monitor_off", 25.3, 10.15, 200); P("papers_scattered_a", 24.0, 12.6, 10); P("oxygen_cylinder_trolley", 29.4, 9.4, 170); P("wash_basin", 32.99, 12.4, FW); P("ph_chair_plastic", 20.55, 12.1, -60); P("meal_tray", 25.4, 9.35, 190, 0.84, free=True)
    # ward C: beds under the bedhead panels, one reading lamp still on
    for x, i in ((20.9, "hospital_bed_c"), (23.1, "hospital_bed_a"), (25.25, "hospital_bed_b")): bed(k, i, x, 17.98); P("bedhead_panel", x, 16.7, FS, 1.45)
    P("bedside_locker", 21.85, 16.98, FS); P("bedside_locker", 24.1, 16.98, FS); P("book_open", 24.1, 16.98, 160, 0.84, free=True); P("tumbler_water", 24.25, 17.05, 0, 0.84, free=True); P("iv_stand_two_bags", 22.2, 18.2, 80); P("hospital_bed_frame", 18.25, 20.9, 0); P("ph_chair_plastic", 22.1, 20.6, 20); P("ph_chair_plastic", 23.0, 21.7, -170); P("laundry_cart", 20.1, 21.75, 4); P("blanket_heap", 23.8, 20.4, 0); P("tv_wall_old", 17.4, 18.9, FE, 2.1)
    # ward D: four panels, two beds already turned towards the door
    for x, i in ((37.1, "hospital_bed_b"), (39.2, "hospital_bed_c"), (43.3, "hospital_bed_a")): bed(k, i, x, 17.98)
    for x in (37.1, 39.2, 41.25, 43.3): P("bedhead_panel", x, 16.7, FS, 1.45)
    P("hospital_bed_a", 41.4, 20.35, 62); P("bedside_locker", 38.15, 16.98, FS); P("bedside_locker_open", 40.2, 16.98, FS); P("bedside_locker", 42.25, 16.98, FS); P("ph_medical_case", 42.25, 16.98, 170, 0.84, free=True); P("iv_stand", 42.6, 18.9, 0); P("patient_monitor_off", 44.3, 17.3, 170); P("ph_wheelchair", 36.2, 21.3, 130); P("oxygen_cylinder_trolley", 34.3, 20.0, FE); P("crash_cart", 34.3, 17.6, FE); P("sheet_heap", 39.8, 19.4, 80); P("linen_shelf", 46.33, 19.4, FW); P("wash_basin", 46.6, 21.5, FW); P("papers_scattered_b", 44.6, 21.1, 0)


def station(k):
    P = lambda i, x, z, yaw=0, y=0.0, **kw: put(k, i, x, U + y, z, yaw, **kw)
    P("nursing_station", 28.9, 18.05, FN); P("ward_office_chair", 28.4, 18.75, -5); P("ph_chair_plastic", 29.7, 19.3, 34, seat=True); P("mug_white", 28.05, 17.95, 30, 0.76, free=True); P("patient_monitor_flatline", 30.95, 17.5, 20)
    P("filing_cabinet_2", 33.25, 18.3, FW); P("filing_cabinet_2", 33.25, 18.8, FW); P("binders_row", 33.27, 18.3, FW, 0.722, free=True); P("ward_desk_office", 30.6, 21.75, 180); P("ward_office_chair_fallen", 30.2, 20.5, 80); P("wash_basin", 27, 22.3, FN); P("waste_bin_pedal", 28.0, 21.95, FN); P("sharps_box", 26.4, 22.02, FE, 1.3); P("instrument_trolley", 27.0, 19.8, 90); P("papers_scattered_a", 31.6, 19.8, 30); P("ward_telephone_off_hook", 30.0, 17.95, 160, 0.76, free=True)
    # ward corridor: beds queued head to tail towards the lifts
    P("hospital_bed_c", 24.3, 14.5, 90); P("hospital_bed_a", 26.75, 14.52, 90); P("hospital_bed_b", 29.2, 14.47, 90); P("iv_stand_two_bags", 25.55, 14.2, 0); P("ph_wheelchair", 30.92, 14.55, 110); P("stretcher_sheet", 13.05, 14.3, 90); P("oxygen_cylinder_small", 28.0, 15.3, 30); P("blanket_heap", 20.2, 14.6, 0); P("papers_scattered_b", 21.9, 15.8, 0)
    P("cleaning_cart", 5.2, 14.25, 90); P("ph_wheelchair", 7.7, 14.58, 200); P("laundry_cart", 43.0, 14.35, 0); P("crash_cart", 38.4, 16.15, 0); P("ph_wheelchair", 44.7, 14.5, 40); P("step_ladder", 41.7, 14.5, 80); P("hospital_bed_frame", 35.9, 14.5, 90)
    for x, z, yaw in ((7.3, 16.5, FN), (25.2, 16.5, FN), (44.3, 16.5, FN)): P("fire_extinguisher_wall", x, z, yaw, 0.55); P("sign_extinguisher", x, z, yaw, 1.75)
    P("notice_board", 20.5, 16.497, FN, 1.6); P("poster_evacuation", 12.6, 13.9, FS, 1.62); P("sign_w17_nurses", 32.8, 16.497, FN, 1.6); P("sign_w17_overhead_a", 19.2, 15.3, 90, 2.87); P("sign_w17_theatre", 47.2, 15.3, 90, 2.72); P("sign_w17_isolation", 38.35, 13.9, FS, 1.6); P("sign_w17_storage", 14.7, 13.9, FS, 1.6); P("sign_w17_or1", 52.35, 16.497, FN, 1.7); P("sign_w17_wc_w", 1.7, 16.497, FN, 1.6); P("sign_w17_wc_a", 39.5, 13.9, FS, 1.6); P("sign_w17_stairs", 9.0, 16.497, FN, 1.65); P("sign_w17_stairs", 47.4, 16.497, FN, 1.65); P("sign_no_entry", 49.6, 14.05, FW, 1.7)
    P("hospital_bed_b", 13.6, 18.1, 90); P("sign_w17_directory", 11.4, 18.7, FE, 1.6); P("waste_bin_pedal", 16.95, 19.6, FN)


def theatre(k):
    P = lambda i, x, z, yaw=0, y=0.0, **kw: put(k, i, x, U + y, z, yaw, **kw)
    P("operating_table", 54.1, 19.95, 90); P("anaesthesia_machine", 56.2, 19.2, 70); P("instrument_trolley", 52.6, 18.75, 20); P("instrument_trolley", 53.3, 21.5, 170); P("iv_stand_two_bags", 55.6, 21.0, 0); P("worktop_stainless_150", 50.12, 19.0, FE); P("worktop_stainless_150", 50.12, 20.55, FE); P("medicine_cabinet", 57.44, 21.4, FW); P("medicine_cabinet", 57.44, 22.35, FW); P("ph_stool_metal", 54.3, 21.05, 0); P("xray_lightbox_on", 57.7, 19.9, FW, 1.75, free=True); P("waste_bin_yellow", 50.1, 17.5, FE); P("gas_outlets_wall", 57.7, 18.6, FW, 1.45); P("sheet_heap", 52.4, 22.4, 20); P("kidney_dish_set", 50.1, 19.1, 80, 0.9, free=True); P("glove_box", 50.1, 20.5, 95, 0.9, free=True); P("patient_monitor_off", 55.7, 17.4, 200); P("wall_clock_0417", 49.8, 21.7, FE, 2.2); P("oxygen_cylinder", 57.35, 23.6)
    P("scrub_sink", 52.0, 9.22, FS); P("scrub_sink", 53.7, 9.22, FS); P("scrub_sink", 55.4, 9.22, FS); P("lockers_4", 57.42, 11.0, FW); P("lockers_4_open", 57.3, 12.35, FW); P("ward_bench", 54.6, 11.9, 0); P("linen_shelf", 50.08, 10.2, FE); P("waste_bin_pedal", 56.6, 9.3, FS); P("poster_hand_washing", 49.8, 12.2, FE, 1.6); P("slippers_pair", 54.3, 11.6, 10); P("slippers_pair", 55.0, 12.25, 190); P("sheet_heap", 51.6, 12.2, 130)
    P("stretcher", 56.35, 16.05, 90); P("instrument_trolley", 53.3, 14.2, 0)
    # isolation, washroom, duty room, medical store, upper washroom
    bed(k, "hospital_bed_a", 36.9, 10.25); P("bedside_locker", 37.85, 9.35, FS); P("iv_stand_empty", 36.12, 9.45); P("patient_monitor_flatline", 35.5, 9.6, 200); P("wash_basin", 33.2, 12.2, FE); P("sharps_box", 33.2, 11.6, FE, 1.35); P("waste_bin_yellow", 33.55, 13.2, FE); P("overbed_table", 36.8, 11.7, 10); P("ph_chair_plastic", 34.7, 9.4, 190)
    stall(k, "bath", 38.82, 41.5, 8.9, 10.45, (75, 0), U, 2)
    for z in (11.4, 12.2): P("wash_basin", 44.2, z + 0.6, FW)
    P("mop_bucket", 43.3, 9.4, 30); P("laundry_cart", 42.6, 9.35, 0); P("wet_floor_sign", 42.0, 12.0, 15)
    P("ph_bed_iron", 48.95, 10.05, 180); P("ward_desk", 46.7, 9.42, 0); P("desk_lamp", 46.3, 9.35, 200, 0.742); P("ward_office_chair", 46.7, 10.4, 5); P("lockers_4", 49.33, 12.6, FW); P("mug_red", 47.0, 9.4, 0, 0.742); P("notebook_open", 46.75, 9.5, 184, 0.742); P("blanket_heap", 47.9, 11.6, 0); P("coat_stand", 44.8, 13.2, 0)
    for z, s in ((9.6, "full"), (10.62, "half")): P(f"pharmacy_shelf_{s}", 19.68, z, FW)
    for z, s in ((11.2, "half"), ): P(f"pharmacy_shelf_{s}", 16.4, z, FE); P(f"pharmacy_shelf_empty", 15.98, z, FW); P("pharmacy_shelf_full", 16.4, z - 1.0, FE); P("pharmacy_shelf_half", 15.98, z - 1.0, FW)
    P("cardboard_boxes_stack", 13.2, 13.42, FN); P("oxygen_cylinders_rack", 17.7, 13.52, FN); P("cardboard_box_b", 14.4, 9.4, 10); P("cardboard_box_a", 14.45, 9.4, 25, 0.402, free=True); P("wood_crate_small", 18.2, 9.4, 20); P("cartons_spilled", 17.6, 11.7, 0)
    stall(k, "wcu", 0.32, 3.0, 22.3, 20.75, (0, 80), U, 2)
    for x in (4.4, 5.2, 6.0): P("wash_basin", x, 16.7, FS)
    P("ph_wheelchair", 7.4, 21.0, 40); P("waste_bin_pedal", 3.7, 16.98, FS); P("laundry_cart", 7.6, 18.6, 90)


def verandas(k):
    P = lambda i, x, z, yaw=0, y=0.0, **kw: put(k, i, x, U + y, z, yaw, **kw)
    P("ph_wheelchair", 28.2, 23.55, 150); P("waiting_chairs_3", 19.4, 22.82, FS); P("ward_bench", 31.2, 22.76, 0); P("ph_wheelchair", 45.6, 23.6, 205); P("hospital_bed_frame", 36.7, 23.05, 90); P("waiting_chairs_3", 8.0, 22.82, FS); P("iv_stand_empty", 1.0, 23.8); P("walking_frame", 22.4, 23.75, 10); P("stretcher_sheet", 14.6, 22.95, 90); P("blanket_heap", 42.7, 23.6, 20)


def basement(k):
    P = lambda i, x, z, yaw=0, y=0.0, **kw: put(k, i, x, B + y, z, yaw, **kw)
    P("boiler", 24.6, 22.3, FN); P("boiler", 26.6, 22.3, FN); P("water_pump", 29.4, 23.5, 0); P("water_pump", 30.7, 23.5, 0); P("pipe_valves", 30.2, 24.2, FN, 1.35); P("pipe_run_200", 21.4, 24.2, FN, 1.7, free=True); P("pipe_valves", 20.2, 22.2, FE, 1.3); P("ph_utility_cabinet", 31.75, 18.0, FW); P("ph_utility_cabinet", 31.75, 18.6, FW); P("toolbox_red", 27.9, 20.9, 20); P("step_ladder", 29.6, 18.4, 30); P("pipe_vertical", 20.9, 16.77, FS); P("cable_coil", 22.3, 18.0, 0); P("fire_extinguisher", 27.4, 17.0, 0); P("wood_crate", 21.0, 20.9, 6); P("sign_w17_boiler", 24.65, 16.497, FN, 1.6)
    P("ward_workbench", 34.2, 23.8, FN); P("ward_workbench", 36.1, 23.8, FN); P("work_light_on", 38.6, 19.0, 128); P("cable_drum", 39.3, 22.8, 0); P("wood_crate", 37.7, 21.2, 20); P("wood_crate_small", 37.6, 21.2, 0, 0.572, free=True); P("ph_rack_worn", 32.55, 19.2, FE); P("ph_rack_worn", 32.55, 20.3, FE); P("ph_wheelchair", 34.6, 20.7, 40); P("ph_wheelchair", 35.7, 20.2, -20); P("hospital_bed_frame", 38.9, 17.45, 90); P("ph_stool_metal", 35.2, 22.7, 0, seat=True); P("lockers_4", 33.1, 16.97, FS)
    for x, s in ((40.9, ""), (41.75, "_open"), (42.6, ""), (43.45, ""), (44.3, "")): P("electrical_cabinet" + s, x, 24.0 - (0.0 if s == "" else 0.18), FN)
    P("cable_drum", 45.8, 17.6, 0); P("fuse_box_open", 46.6, 19.0, FW, 1.5, free=True); P("fuse_box", 46.6, 19.6, FW, 1.5, free=True); P("sign_hv", 44.45, 16.497, FN, 1.6); P("sign_w17_electric", 44.45, 16.497, FN, 1.4); P("cable_coil", 44.6, 20.6, 40); P("vent_grille_floor_loose", 41.8, 20.5, 25); P("ph_rack_worn", 46.34, 21.0, FW); P("wood_crate", 40.95, 17.15, 4); P("wood_crate_small", 40.95, 17.15, -12, 0.572, free=True); P("paint_can", 41.75, 16.95, 0); P("paint_can", 42.0, 17.0, 60)
    # store: everything the closed wards left behind
    for x, z, a in ((17.0, 18.0, 0), (18.35, 18.0, 0), (17.7, 22.6, 90)): P("hospital_bed_frame", x, z, a)
    P("tarp_draped_large", 14.4, 22.9, 0); P("wood_crate", 19.3, 21.0, 90); P("wood_crate", 19.3, 21.0, 84, 0.572, free=True); P("pallet_boxes_tarp", 14.2, 18.7, 0); P("ph_wheelchair", 16.9, 20.6, 70); P("walking_frame", 13.2, 20.7, 0); P("sign_w17_storage", 12.35, 16.497, FN, 1.6)
    # plant room and corridor
    P("air_handling_unit", 25.4, 10.0, FS); P("air_handling_unit", 29.0, 10.0, FS); [P("duct_straight_200", 22.0 + i * 2.01, 12.1, 90, 2.9) for i in range(6)]; P("water_pump", 22.0, 9.9, 90); P("pipe_valves", 21.0, 11.4, FE, 1.3); P("ph_utility_cabinet", 32.65, 11.4, FW); P("wood_crate_small", 27.2, 13.4, 0); P("paint_can", 24.6, 13.6, 0); P("paint_can", 24.85, 13.5, 0)
    P("ph_hand_truck", 20.4, 16.05, 200); P("pallets_stack", 33.6, 16.0, 0); P("cardboard_flat", 41.2, 16.42, FN); P("hospital_bed_tilted", 46.4, 15.45, 80); P("wood_crate", 15.6, 16.1, 0)


def ceilings(k):
    """Small things overhead: diffusers, detectors, conduits, sockets, bed numbers."""
    for room, L in (("mc1", (4.2, 11.4)), ("mc3", (42.0, 49.2, 56.4)), ("uc1", (5.4,)), ("uc2", (18.6, 31.8)), ("uc3", (43.8,))):
        for x in L: r = k.rooms[room]; x, z = snap(x, 1), snap((r["z0"] + r["z1"]) / 2 + 0.3, 1); ceil_hole(k, room, x - 0.3, z - 0.3, x + 0.3, z + 0.3); put(k, "vent_diffuser_60", x, r["y1"], z)
    for room, x, z, i in (("mc1", 8.0, 14.6, ""), ("mc2", 27.0, 15.0, ""), ("mc3", 38.5, 14.6, ""), ("mc3", 50.0, 15.8, "_hanging"), ("uc1", 10.0, 14.6, ""), ("uc2", 26.4, 15.8, ""), ("uc3", 44.6, 14.7, "_hanging"), ("wardA", 6.4, 12.8, ""), ("wardB", 28.6, 12.8, ""), ("wardC", 22.0, 21.4, ""), ("wardD", 38.4, 21.2, ""), ("nurse", 30.0, 20.6, ""), ("staff", 46.4, 13.0, ""), ("theatre", 51.0, 18.0, ""), ("hall", 30.8, 3.4, ""), ("bc1", 14.0, 15.6, ""), ("boiler", 30.0, 18.0, "")): put(k, "smoke_detector" + i, x, k.rooms[room]["y1"], z, 40)
    for g, x0, x1, z in (("mc1", 0.3, 19.9, 13.93), ("mc3", 34.6, 57.7, 13.93), ("uc1", 0.3, 17.2, 13.93), ("uc2", 17.4, 33.6, 13.93), ("uc3", 33.8, 49.6, 13.93), ("mc2", 20.1, 34.4, 17.07)):
        y = k.rooms[g]["y1"] - 0.07; k.tube(g + "~", "metal_painted_white", [(x0, y, z), (x1, y, z)], 0.011, 8); k.tube(g + "~", "metal_painted_white", [(x0, y - 0.034, z), (x1, y - 0.034, z)], 0.008, 8)
        for i in range(int((x1 - x0) / 1.6)): x = x0 + 0.8 + i * 1.6; k.box(g + "~", "steel_galvanized", (x - 0.008, y - 0.05, z - 0.03 if z < 15 else z - 0.014), (x + 0.008, y + 0.016, z + 0.014 if z < 15 else z + 0.03), b=0)
    for x, y, z, yaw in ((2.1, 0.3, 16.5, FN), (16.2, 0.3, 13.9, FS), (25.6, U + 0.3, 16.5, FN), (39.1, U + 0.3, 13.9, FS), (52.4, 0.3, 13.9, FS), (45.6, 0.35, 13.7, FN), (18.2, U + 0.9, 22.3, FN), (6.2, 1.0, 22.3, FN)): put(k, "wall_socket_classic_2", x, y, z, yaw)
    for i, (x, r) in enumerate(((20.9, 0), (23.1, 0), (25.2, 0), (37.1, 0), (39.2, 0), (41.25, 0), (43.3, 0))): put(k, f"sign_w17_room_0{i + 1}", x - 0.45, U + 2.12, 16.7, FS)


def garden(k):
    """Trees between the veranda and the city, seen as silhouettes only."""
    for i, x, z, a, s in (("tree_garden", 6.5, 33.0, 0, 1.9), ("tree_garden_small", 13.5, 30.5, 70, 2.1), ("tree_garden", 22.0, 35.0, 130, 2.2), ("tree_garden", 31.5, 31.5, 210, 1.7), ("tree_garden_small", 37.8, 34.0, 20, 2.3), ("tree_garden", 50.5, 36.0, 300, 2.0), ("tree_garden", 48.0, 5.4, 40, 1.8), ("tree_garden_small", 18.0, -11.5, 10, 2.2)): put(k, i, x, -0.3, z, a, scale=s, free=True)


def yard(k):
    P = lambda i, x, z, yaw=0, y=-0.02, **kw: put(k, i, x, y, z, yaw, **kw)
    P("ph_covered_car", 60.7, 20.4, 4); P("pallets_stack", 44.0, 25.6, 0); P("wood_crate", 43.0, 27.4, 20); P("pallet_boxes_tarp", 52.4, 25.6, 8); P("ph_aircon_outdoor", 55.4, 24.75, FS); P("ph_aircon_outdoor", 56.6, 24.75, FS); P("rubbish_bags_pile", 58.4, 25.4, 30); P("cable_drum", 47.4, 30.4, 0); P("cardboard_boxes_stack", 45.9, 24.8, FS); P("laundry_cart", 51.0, 27.6, 30); P("hospital_bed_frame", 62.1, 29.0, 4); P("ph_container_plastic", 62.2, 26.4, 90); P("wood_crate", 58.7, 13.0, 0); P("rubbish_bag_black", 62.4, 13.6, 0); P("waste_bin_yellow", 58.4, 17.6, FE); P("waste_bin_yellow", 58.4, 18.2, FE)
    P("ph_aircon_outdoor", -5.6, 11.0, FE); P("pallet", -4.6, 16.6, 10); P("ph_tyre", -5.4, 13.2, 0)


# ---------------------------------------------------------------- curtains
def curtains(k):
    C = curtain
    # A: partitions between the bays run from the window wall, one bay closed in front
    for x, z, w, g in ((3.0, 10.35, 2.1, 0.0), (5.85, 10.35, 2.1, 0.15), (8.65, 10.35, 2.1, 0.55)): C(k, x, U, z, 90, w, g, side=1)
    C(k, 4.42, U, 11.5, 0, 2.7, 0.0, 1); C(k, 7.25, U, 11.6, 0, 2.6, 0.72, -1); C(k, 1.65, U, 11.55, 0, 2.5, 0.5, 1)
    for x, z, w, g in ((23.05, 10.35, 2.1, 0.0), (28.9, 10.35, 2.1, 0.0)): C(k, x, U, z, 90, w, g, side=1)
    C(k, 24.5, U, 11.55, 0, 2.6, 0.35, -1); C(k, 30.4, U, 11.6, 0, 2.6, 0.0, 1); put(k, "ward_curtain_fallen", 25.95, U, 10.4, 90); put(k, "ward_curtain_open_200", 21.75, U, 11.55, 0)
    for x, w, g in ((22.05, 2.1, 0.0), (24.2, 2.1, 0.3)): C(k, x, U, 18.05, 90, w, g, side=-1)
    C(k, 23.1, U, 19.3, 0, 1.95, 0.0, 1); C(k, 20.95, U, 19.3, 0, 1.9, 0.6, -1); put(k, "ward_curtain_gap_200", 25.2, U, 19.35, 0)
    for x, w, g in ((38.15, 2.1, 0.0), (40.25, 2.1, 0.6), (42.3, 2.1, 0.1), (44.35, 2.1, 0.0)): C(k, x, U, 18.05, 90, w, g, side=-1)
    C(k, 37.05, U, 19.3, 0, 1.95, 0.0, 1); C(k, 39.2, U, 19.3, 0, 1.9, 0.45, -1); C(k, 43.35, U, 19.3, 0, 1.9, 0.2, 1)
    # examination rooms, triage, isolation, theatre lobby
    C(k, 2.15, 0, 10.9, 90, 2.2, 0.0, 1, ceil=2.6); C(k, 11.9, 0, 10.85, 0, 2.4, 0.4, -1, ceil=2.6); C(k, 3.4, 0, 18.05, 0, 2.6, 0.55, 1, ceil=2.7); C(k, 14.85, 0, 11.2, 0, 1.5, 0.0, 1, ceil=2.9); C(k, 15.6, 0, 10.0, 90, 2.2, 0.35, -1, ceil=2.9)
    C(k, 35.0, U, 11.3, 90, 2.2, 0.25, 1); C(k, 41.9, 0, 18.4, 90, 2.4, 0.7, 1, ceil=2.8)


# ---------------------------------------------------------------- words, stains, repairs
def signs(k):
    S = sign
    def plate(t, x, y, z, yaw): S(k, "plate_" + t, x, y, z, yaw, 0.30, 0.15)
    for t, x, y, z, yaw in (("exam1", 6.55, 1.62, 13.9, FS), ("exam2", 7.85, 1.62, 13.9, FS), ("exam3", 6.05, 1.62, 16.5, FN), ("admin", 42.55, 1.62, 13.9, FS), ("lift", 11.65, 1.62, 16.5, FN), ("reception", 34.4, 1.72, 4.85, FW), ("wardA", 3.45, U + 1.62, 13.9, FS), ("wardA", 11.75, U + 1.62, 13.9, FS), ("wardB", 22.05, U + 1.62, 13.9, FS), ("wardB", 32.75, U + 1.62, 13.9, FS), ("wardC", 19.45, U + 1.62, 16.5, FN), ("wardD", 36.05, U + 1.62, 16.5, FN), ("wardD", 44.55, U + 1.62, 16.5, FN), ("scrub", 50.55, U + 1.62, 13.9, FS), ("duty", 45.45, U + 1.62, 13.9, FS), ("workshop", 35.3, B + 1.62, 16.5, FN), ("plant", 23.85, B + 1.62, 14.1, FS), ("lift", 11.65, U + 1.62, 16.5, FN)): plate(t, x, y, z, yaw)
    for t, x, y, z, yaw in (("floor_1", 10.95, 1.75, 16.704, FS), ("floor_3", 10.95, U + 1.75, 16.704, FS), ("floor_b1", 10.95, B + 1.75, 16.704, FS), ("floor_1", 49.35, 1.75, 16.704, FS), ("floor_3", 49.35, U + 1.75, 16.704, FS), ("floor_b1", 49.35, B + 1.75, 16.704, FS), ("floor_1", 17.2, 1.7, 18.3, FW), ("floor_3", 17.2, U + 1.7, 19.05, FW)): S(k, t, x, y, z, yaw, 0.42, 0.42, depth=0.0)
    S(k, "roster", 26.95, U + 1.62, 22.3, FN, 0.62, 0.84, depth=0.004)
    S(k, "bedboard", 25.95, U + 1.58, 16.5, FN, 1.25, 0.86, depth=0.014)
    S(k, "roster", 46.95, 1.6, 13.7, FN, 0.62, 0.84, depth=0.004); S(k, "notice_closure", 21.3, 1.62, 14.3, FN, 0.42, 0.594, depth=0.002); S(k, "notice_closure", 25.1, 1.5, 14.3, FN, 0.42, 0.594, depth=0.002); S(k, "notice_lift", 15.05, 1.62, 19.9, FN, 0.21, 0.297, depth=0.001); S(k, "notice_lift", 15.05, U + 1.62, 19.9, FN, 0.21, 0.297, depth=0.001); S(k, "notice_closure", 18.3, U + 1.55, 13.9, FS, 0.42, 0.594, depth=0.002)
    S(k, "emergency", 9.0, 3.46, -0.02, FN, 3.6, 0.5, glow_=2.2, depth=0.08); S(k, "registration", 34.4, 2.52, 6.5, FW, 2.2, 0.30, depth=0.02)
    S(k, "ward_big", 17.2, U + 1.63, 17.75, FW, 1.5, 0.75, depth=0.0)


def stains(k):
    D, r = decal, random.Random(17); R = k.rooms
    # trolley traffic and heels along the corridors
    for g in ("mc1", "mc2", "mc3", "uc1", "uc2", "uc3"):
        q = R[g]; x = q["x0"] + 1.6
        while x < q["x1"] - 1.4: D(k, r.choice(("tracks_trolley", "scuff_heels", "tracks_trolley")), x, q["y0"], (q["z0"] + q["z1"]) / 2 + r.uniform(-0.5, 0.6), 2.4 if r.random() < 0.7 else 1.3, 0.35 if r.random() < 0.7 else 1.1, yaw=r.uniform(-7, 7), alpha=0.8); x += r.uniform(3.4, 5.2)
        for i in range(3): D(k, r.choice(("scuff_trolley", "chipped_plaster_b", "chipped_plaster_a", "tape_marks", "leak_b")), r.uniform(q["x0"] + 1, q["x1"] - 1), q["y0"] + r.uniform(0.55, 1.5), q["z0"], 0.8, 0.5, axis=FS); D(k, r.choice(("scuff_trolley", "chipped_plaster_a", "crack_a", "leak_a")), r.uniform(q["x0"] + 1, q["x1"] - 1), q["y0"] + r.uniform(0.55, 1.5), q["z1"], 0.8, 0.6, axis=FN)
    # leak under the open ceiling of the dark corridor, mirrored one floor up by the washroom
    D(k, "puddle", 45.2, 0, 15.2, 2.6, 2.1); D(k, "puddle", 46.6, 0, 15.9, 1.2, 0.9, yaw=40); D(k, "leak_a", 45.9, 1.5, 13.9, 0.9, 1.7, axis=FS); D(k, "leak_rust", 44.4, 1.45, 16.5, 0.8, 1.7, axis=FN); D(k, "mould_a", 45.6, 2.0, 13.9, 1.3, 0.9, axis=FS); D(k, "footprints_wet", 48.0, 0, 15.4, 0.55, 1.76, yaw=-88); D(k, "puddle", 41.6, U, 11.3, 1.9, 1.5); D(k, "footprints_wet", 40.4, U, 13.2, 0.55, 1.76, yaw=12, alpha=0.7)
    for g, x, z in (("mc3", 43.2, 14.6), ("mc3", 47.0, 15.5), ("uc1", 10.8, 15.2), ("wardA", 9.2, 11.8), ("wardD", 40.6, 19.6), ("staff", 45.6, 11.9), ("hall", 32.4, 5.0), ("wardC", 19.2, 20.2), ("scrub", 55.2, 12.0), ("linen", 55.0, 20.8), ("exam3", 6.4, 18.4)): D(k, r.choice(("stain_ceiling_a", "stain_ceiling_b")), x, R[g]["y1"], z, 1.5, 1.5, axis="ceil", yaw=r.uniform(0, 360))
    for x, y, z, a, t, w, h in ((21.0, U + 1.8, 13.7, FN, "leak_a", 0.8, 1.6), (12.4, U + 1.2, 12.2, FW, "chipped_plaster_a", 1.0, 0.9), (0.3, U + 1.2, 10.6, FE, "peeling_paint", 1.4, 1.2), (46.6, U + 1.4, 18.0, FW, "peeling_paint", 1.2, 1.2), (8.2, 1.3, 18.4, FW, "crack_b", 0.6, 1.8), (20.0, 2.6, 5.0, FE, "drips_wide", 1.8, 1.8), (34.4, 3.0, 5.6, FW, "leak_b", 0.8, 1.6), (11.4, B + 1.3, 20.0, FE, "damp_base", 2.4, 0.6), (20.2, B + 1.0, 20.0, FE, "leak_rust", 0.8, 1.6), (25.0, B + 1.2, 14.1, FS, "damp_base", 2.4, 0.7), (40.0, B + 1.1, 16.5, FN, "leak_a", 0.9, 1.6), (33.0, B + 1.2, 14.1, FS, "mould_a", 1.2, 1.2), (58.0, 1.6, 20.0, FE, "leak_rust", 0.8, 1.7), (50.0, 1.9, 24.5, FS, "drips_wide", 1.8, 1.8)): D(k, t, x, y, z, w, h, axis=a)
    for x, z, w, h, g, t in ((12.6, 5.4, 3.0, 0.5, "fore1", "tyre_marks"), (3.0, 1.4, 3.0, 0.5, "fore1", "tyre_marks"), (9.6, -2.0, 3.0, 0.5, "fore1", "tyre_marks"), (17.0, 4.6, 0.55, 1.76, "emerg", "footprints_mud"), (17.3, 9.0, 0.55, 1.76, "emerg", "footprints_mud"), (24.8, 21.6, 1.2, 1.2, "pharm", "dust_film"), (50.4, 11.8, 1.2, 1.2, "records", "dust_film"), (22.4, 19.4, 1.5, 1.5, "boiler", "puddle"), (30.0, 22.6, 1.4, 1.2, "boiler", "puddle"), (13.4, 15.4, 1.6, 1.6, "bc1", "puddle"), (38.4, 15.4, 1.3, 1.1, "bc2", "puddle"), (49.2, 27.6, 3.0, 0.5, "yard", "tyre_marks"), (52.0, 29.4, 2.4, 2.0, "yard", "puddle"), (31.6, 19.4, 1.1, 1.0, "wc", "puddle")): D(k, t, x, R[g]["y0"], z, w, h, yaw=r.uniform(0, 360) if t in ("dust_film", "puddle") else 0 if "foot" in t else r.uniform(-20, 20))
    # guide lines that lead visitors: green to the wards, red to emergency
    for x in range(1, 19, 2): D(k, "line_floor", x + 0.9, 0, 16.24, 2.0, 0.07, tint=[0.62, 0.16, 0.12], alpha=0.8)
    # repair sheets in the vinyl
    for g, x0, z0, x1, z1, m in (("mc1", 7.0, 14.6, 8.4, 15.9, "w17_patch"), ("mc3", 42.6, 14.2, 44.2, 15.6, "w17_patch"), ("mc3", 49.6, 14.9, 52.0, 16.1, "w17_patch_b"), ("uc1", 4.0, 14.9, 5.6, 16.2, "w17_patch_b"), ("uc2", 21.6, 14.6, 23.2, 16.0, "w17_patch"), ("uc3", 44.4, 14.6, 46.6, 15.7, "w17_patch"), ("wardB", 26.4, 11.9, 28.0, 13.1, "w17_patch_b"), ("wardD", 38.8, 20.1, 40.4, 21.4, "w17_patch"), ("exam2", 9.6, 11.6, 11.0, 12.6, "w17_patch_b")): patch(k, g, x0, z0, x1, z1, m)


def sounds(k):
    for snd, x, y, z, db in (("loop_ballast", 6.0, 2.4, 15.3, 0), ("loop_ballast", 28.8, 2.4, 15.9, -1), ("loop_ballast", 40.2, 2.4, 15.3, 3), ("loop_ballast", 7.8, U + 2.4, 15.3, 3), ("loop_ballast", 29.4, U + 2.4, 15.3, 0), ("loop_ballast", 39.4, B + 2.2, 15.3, 3), ("loop_ballast", 45.0, 2.5, 11.7, -2), ("loop_fridge", 20.4, 1.0, 12.7, 3), ("loop_fridge", 28.2, 1.0, 20.3, 0), ("loop_drip", 45.2, 0.3, 15.1, 5), ("loop_tap", 44.1, U + 0.9, 12.0, -7), ("loop_drip", 26.0, B + 0.3, 23.6, 2), ("loop_drip", 32.3, 0.6, 17.7, 0), ("loop_pump", 29.4, B + 0.4, 23.4, 1), ("loop_pump", 24.6, B + 0.8, 21.6, -2), ("loop_vent", 27.2, B + 1.4, 10.4, 2), ("loop_vent", 24.0, 2.7, 9.9, -1), ("loop_vent", 54.0, U + 2.8, 21.0, 0), ("loop_vent", 48.4, 2.9, 25.2, -2), ("loop_computer", 28.8, U + 1.0, 18.0, 2), ("loop_computer", 38.4, 1.4, 19.0, -2), ("loop_lift", 14.0, 1.2, 20.8, -4), ("voice_radio", 49.6, 1.1, 11.0, -13), ("loop_city_opening", 6.0, 2.0, -5.0, -3), ("loop_foliage", 52.0, 2.4, 31.0, -6), ("loop_plastic", 14.2, B + 0.8, 18.7, -2)): k.ent("sounds", sound=snd, pos=[x, y, z], db=db)      # the last one: the sheet over the pallets in the store moves in the draught


def forecourt(k):
    """The street side in front of the main door: what a closing hospital puts out, and what was left behind. Added after the bake: nothing here takes
    part in it, and it comes last so that the names of the baked furniture stay the same."""
    P = lambda i, x, z, yaw=0, y=-0.02, **kw: put(k, i, x, y, z, yaw, **kw); G = lambda i, x, z, yaw, s=1.0, y=0.045: P(i, x, z, yaw, y, scale=s, free=True)
    # the last smokers sat beside the door; a bicycle nobody came back for
    P("ward_bench", 24.15, 1.98, 1); P("paper_cup_lid", 24.52, 2.02, 30, 0.43); P("waste_bin_pedal", 25.78, 2.02, FN); P("bicycle", 32.0, 1.84, 91); S_ = sign; S_(k, "notice_closure", 28.56, 1.55, 2.3, FN, 0.42, 0.594, depth=0.002)
    # beds run wild
    for i, x, z, a, s in (("tree_garden_small", 16.7, -1.42, 40, 0.95), ("ph_pachira_small", 17.75, -1.42, 10, 1.0), ("grass_tuft", 18.45, -1.32, 80, 1.05), ("grass_low", 18.95, -1.55, 200, 1.0), ("fern_large", 19.6, -1.38, 30, 0.85), ("grass_tuft", 20.35, -1.5, 300, 0.95), ("ph_calathea_a", 20.95, -1.35, 140, 1.0), ("grass_tuft", 21.45, -1.52, 20, 1.1), ("grass_tuft", 15.6, -1.3, 160, 0.9), ("grass_low", 16.1, -1.6, 60, 0.9),
                          ("grass_tuft", 31.95, -1.42, 45, 1.05), ("fern_large", 32.6, -1.38, 210, 0.8), ("ph_pachira_small", 33.3, -1.42, 95, 0.95), ("grass_tuft", 33.95, -1.35, 250, 1.0)): G(i, x, z, a, s)
    for x, z, a, s in ((18.3, -6.86, 20, 0.62), (22.9, -6.88, 140, 0.5), (34.9, -6.86, 260, 0.6), (43.86, -4.1, 80, 0.62), (43.84, 0.3, 10, 0.5), (39.9, 2.95, 190, 0.55), (13.9, -6.86, 70, 0.6)): G("grass_low", x, z, a, s, -0.03)
    P("ivy_wall", 15.7, -7.0, FS, free=True); P("ivy_wall", 44.0, -4.75, FW, free=True)
    # put out along the wall and never collected
    P("pallets_stack", 27.3, -6.42, 2); P("tarp_draped_large", 29.4, -6.16, 4); P("ph_bed_iron", 31.75, -6.4, 88); P("ph_stove_old", 33.35, -6.6, 172); P("rubbish_bags_pile", 34.38, -6.34, 12)
    # three parking bays by the gate, one still taken; somebody tried to get that car going
    P("ph_covered_car", 41.55, -2.12, 91); P("jerrycan", 40.35, -0.86, 20); P("ph_tyre", 43.9, -0.45, 88); P("toolbox_red", 39.75, -0.98, 65)
    for x, a in ((40.1, 184), (40.68, 176), (41.3, 181)): P("waste_bin_yellow", x, -6.72, a)
    P("rubbish_bag_yellow", 41.95, -6.62, 30); [P("ph_aircon_outdoor", x, 2.85, FN) for x in (36.1, 37.1)]; P("cable_drum", 43.35, 2.45, 15); P("wood_crate", 42.35, 2.6, 4)
    for z in (-6.02, -3.42, -0.82, 1.78): [decal(k, "line_floor", x, -0.02, z, 2.42, 0.11, tint=[0.72, 0.72, 0.66], alpha=0.6) for x in (40.4, 42.8)]
    for z in (-4.72, 0.48): k.box("stops~", CS, (43.30, -0.02, z - 0.85), (43.46, 0.09, z + 0.85), b=0.02, skip="-y", solid=True)
    for t, x, z, w, h, a in (("tyre_marks", 37.6, -4.6, 3.0, 0.5, 78), ("tyre_marks", 39.4, -2.7, 3.0, 0.5, 24), ("tyre_marks", 30.4, -3.9, 3.0, 0.5, 4), ("crack_c", 22.4, -3.6, 1.8, 0.9, 20), ("crack_a", 38.4, 0.9, 1.5, 1.5, 70), ("crack_c", 29.8, -0.6, 1.6, 0.8, 100)): decal(k, t, x, -0.02, z, w, h, yaw=a, alpha=0.8)
    for t, x, y, z, w, h, a in (("drips_wide", 26.2, 1.7, -7.0, 1.8, 1.8, FS), ("leak_a", 32.9, 1.8, -7.0, 0.8, 1.6, FS), ("damp_base", 20.6, 0.3, -7.0, 2.6, 0.7, FS), ("damp_base", 42.4, 0.3, -7.0, 2.6, 0.7, FS), ("leak_b", 44.0, 1.8, -1.4, 0.8, 1.6, FW), ("damp_base", 44.0, 0.3, 1.2, 2.6, 0.7, FW), ("drips_wide", 42.2, 1.7, 3.1, 1.8, 1.8, FN), ("leak_rust", 35.55, 1.35, -7.0, 0.6, 1.4, FS)): decal(k, t, x, y, z, w, h, axis=a, alpha=0.85)
    # the way out: a caged lamp beside the gate, the only light on this side that still burns. Live, because the bake does not know it
    P("ph_bulkhead_lamp", 35.55, -7.0, FS, 2.15); P("ph_camera_housing", 39.5, -7.0, FS, 2.3); light(k, "omni", (35.55, 2.15, -6.78), 2.1, rng=9.0, mode="live", color=kel(2700), soft=0.06, spec=0.15, name="gate", fade=1.2, vol=2.0)


def build(k):
    for f in (entrance, exam_rooms, offices, core_ground, wards, station, theatre, verandas, basement, ceilings, garden, yard, curtains, signs, stains, sounds, forecourt): f(k)
