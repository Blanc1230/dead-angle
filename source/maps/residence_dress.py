"""THE RESIDENCE, dressing: camera marks, props, spawns, markers."""
import math
from residence_shell import U, B
from archprops import piano
import residence_rooms


def yaw_pitch(p, t):
    dx, dy, dz = t[0] - p[0], t[1] - p[1], t[2] - p[2]; return math.degrees(math.atan2(-dx, -dz)), math.degrees(math.atan2(dy, math.hypot(dx, dz)))


def cam(k, name, p, t, fov=62):
    y, x = yaw_pitch(p, t); k.ent("cameras", name=name, pos=list(p), yaw=y, pitch=x, fov=fov)


def cameras(k):
    cam(k, "arrival", (1.6, 1.6, 1.2), (10.6, 1.35, 6.4), 58); cam(k, "hall", (11.7, 1.6, 6.0), (18.6, 1.05, 10.6), 62); cam(k, "passage", (12.1, 1.55, 8.6), (10.4, 1.9, 20.0), 58)
    cam(k, "living", (12.1, 1.45, 21.0), (2.6, 2.35, 12.6), 66); cam(k, "library", (3.2, 1.5, 9.8), (8.4, 1.75, 21.0), 60); cam(k, "gallery", (12.3, 5.0, 12.55), (3.0, 4.45, 9.6), 62); cam(k, "overlook", (3.1, 5.2, 12.75), (10.2, 0.9, 19.6), 64)
    cam(k, "axis", (6.6, 1.4, 19.1), (30.0, 1.25, 18.9), 46); cam(k, "dining", (14.0, 1.45, 21.2), (19.8, 1.1, 14.0), 62); cam(k, "kitchen", (29.6, 1.5, 21.0), (22.6, 1.15, 16.4), 60); cam(k, "garden", (20.3, 1.6, 10.6), (12.4, 1.5, 15.2), 60)
    cam(k, "stair", (6.4, 1.2, 19.7), (0.4, 2.5, 14.6), 58); cam(k, "terrace", (5.2, 1.5, 26.4), (8.4, 2.5, 14.0), 58); cam(k, "upper", (20.0, 5.0, 9.0), (13.0, 4.4, 13.4), 62)
    cam(k, "study", (28.0, 1.5, 5.7), (21.4, 1.1, 1.4), 64); cam(k, "master", (24.0, 4.95, 18.9), (28.9, 4.0, 15.3), 62); cam(k, "guest", (11.7, 4.95, 7.9), (15.2, 4.1, 4.2), 66); cam(k, "stairwell", (25.95, 3.2, 9.0), (21.6, 2.0, 10.1), 70); cam(k, "bath", (22.8, 4.95, 18.1), (19.4, 4.3, 20.9), 66); cam(k, "media", (21.7, 1.5, 15.2), (26.6, 1.0, 12.4), 64); cam(k, "wardrobe", (26.5, 4.95, 12.9), (21.8, 4.25, 12.3), 68); cam(k, "garage", (22.0, -1.8, 12.0), (33.0, -2.4, 19.5), 66)


# ---------------------------------------------------------------- furniture
def put(k, ids, x, y, z, yaw=0.0, **kw): k.ent("props", id=ids, pos=[x, y, z], yaw=yaw, **kw)


def living(k):
    P = put
    P(k, "rug_wool", 6.75, 0.0, 17.15, 0, scale=1.42); P(k, "sofa_low_corner", 6.95, 0, 19.15, 2); P(k, "sofa_low_3", 3.75, 0, 17.0, -90); P(k, "coffee_table_stone", 6.75, 0.012, 17.05, 4)
    P(k, "lounge_chair", 9.7, 0, 18.1, 82); P(k, "lounge_chair", 3.35, 0, 20.75, 196); P(k, "ottoman_low", 5.35, 0.012, 15.35, 12); P(k, "floor_lamp_arc", 9.05, 0, 19.55, 40); P(k, "side_table_drum", 4.35, 0, 19.15, 0); P(k, "log_basket", 9.15, 0, 12.95, 8)
    y = 0.335 + 0.012; P(k, "wine_glass_red", 6.35, y, 16.9); P(k, "wine_glass_fallen", 7.02, y, 17.34, 140); P(k, "candle_holder", 6.9, y, 16.75); P(k, "tumbler", 6.1, y, 17.2)
    P(k, "coffee_table_books", 7.2, y, 16.95, 12)
    piano(k, "living", (9.75, 0, 16.15), 152); P(k, "whisky_bottle", 4.28, 0.472, 19.1); P(k, "tumbler", 4.45, 0.472, 19.22)
    light_at(k, 9.05, 1.36, 19.05, 1.7, rng=7.5, name="floorlamp")
    P(k, "sculpture_plinth", 12.55, 0, 16.55, 30); P(k, "ph_bronze_whale", 1.35, 0, 20.9, 215)


def light_at(k, x, y, z, e, rng=7.0, name="", mode="hero", temp=2700):
    from archparts import light
    light(k, "omni", (x, y, z), e, temp, rng=rng, mode=mode, name=name, soft=0.12, split=0.5, spec=0.0)


def library(k):
    P = put
    P(k, "rug_dark", 2.75, 0, 11.1, 90, scale=1.15); P(k, "lounge_chair", 3.55, 0, 10.35, 62); P(k, "lounge_chair", 3.35, 0, 12.0, 112); P(k, "side_table_drum", 3.95, 0, 11.2); P(k, "reading_lamp", 4.35, 0, 10.15, 60)
    P(k, "media_console", 0.66, 0, 10.9, -90); P(k, "record_player", 0.64, 0.5, 10.35, -90); P(k, "hifi_amp", 0.64, 0.5, 10.95, -90); P(k, "records_leaning", 0.62, 0.5, 11.55, -90); P(k, "speaker_tower", 0.62, 0, 9.42, -80); P(k, "speaker_tower", 0.62, 0, 12.4, -98)
    P(k, "chess_board", 6.9, 0.52, 8.92, 8, free=True); P(k, "whisky_bottle", 3.9, 0.472, 11.12); P(k, "tumbler_water", 4.05, 0.472, 11.3); light_at(k, 4.0, 1.12, 10.45, 0.8, rng=4.5, name="", mode="bake")


def dining(k):
    P = put; t = 0.742; P(k, "dining_table_260", 16.9, 0, 18.9)
    for x, z, yaw in ((16.22, 18.2, 180), (17.5, 18.12, 174), (16.25, 19.62, 4), (17.95, 19.98, -38), (15.25, 18.9, -90), (18.6, 18.88, 90)): P(k, "dining_chair", x, 0, z, yaw)
    P(k, "place_setting_eaten", 16.22, t, 18.68, 0); P(k, "place_setting_eaten_b", 17.5, t, 18.68, 0); P(k, "place_setting_eaten_c", 16.25, t, 19.13, 180); P(k, "place_setting_eaten", 17.5, t, 19.13, 180)
    P(k, "serving_dish", 16.85, t, 18.95, 78); P(k, "wine_bottle_open", 17.12, t, 18.78, 20); P(k, "candle_lit", 16.62, t, 18.88); P(k, "bread_board", 17.95, t, 18.85, 96); P(k, "bowl_small", 15.95, t, 18.92)


def kitchen(k):
    P = put
    for x, z, yaw in ((24.35, 19.78, 0), (25.35, 19.82, 14), (26.75, 20.02, -46)): P(k, "bar_stool", x, 0, z, yaw)
    y = 0.92; P(k, "fruit_bowl", 25.45, y, 18.95); P(k, "plate_stack", 23.95, y, 19.15); P(k, "tumbler", 24.95, y, 19.2); P(k, "wine_glass", 25.15, y, 19.25); P(k, "bread_board", 27.1, y, 19.17, 12); P(k, "wine_bottle", 28.35, y, 16.28); P(k, "wine_bottle", 28.24, y, 16.36, 60); P(k, "espresso_cup", 26.2, y, 16.42)
    P(k, "kettle", 27.9, y, 16.35, 200); P(k, "knife_block", 27.55, y, 16.25, 190); P(k, "cutting_board_veg", 26.3, y, 19.24, 185); P(k, "soap_bottles", 24.98, y, 18.62, 90); P(k, "dish_towel_hung", 23.7, 0.86, 18.95, 90, free=True); P(k, "frying_pan", 26.1, y + 0.006, 18.72, 205); P(k, "saucepan", 26.56, y + 0.006, 18.92, 233)
    P(k, "plate_dinner", 24.15, y, 18.75, free=True); P(k, "bowl_small", 24.1, y + 0.02, 18.75); P(k, "vase_tall", 22.4, 0.84, 21.55, 60)


def gallery(k):
    P = put; P(k, "lounge_chair", 2.4, U, 10.9, -130); P(k, "reading_lamp", 1.5, U, 10.2, -40); P(k, "side_table_drum", 1.75, U, 11.6); P(k, "ottoman_low", 3.5, U, 11.9, 30); P(k, "rug_dark", 2.8, U, 11.2, 0, scale=1.1); light_at(k, 1.85, U + 1.12, 10.45, 0.7, rng=4.5, mode="bake")
    P(k, "vase_tall", 6.2, U + 0.6, 8.86, 0, free=True)


def outside(k):
    k.ent("rain", pos=[-4.0, -4.5, -7.0], size=[49.0, 12.5, 36.0], intensity=0.9, wind=[0.5, 0.2], ambient=[0.145, 0.17, 0.205])
    for x, z, r, n in ((15.6, 13.2, 2.5, 230), (14.0, 11.6, 1.2, 40), (16.2, 9.75, 0.5, 5)): k.ent("litter", pos=[x, 0.012 if r > 1 else 0.0, z], r=r, n=n)
    k.ent("litter", pos=[6.0, -0.03, 3.6], r=3.0, n=26)
    # someone came in from the terrace, crossed the living room and stopped at the hearth, then went to the stair
    path = [(11.0, 24.0), (11.0, 22.6), (10.95, 21.2), (10.6, 20.2), (9.9, 19.9), (8.9, 20.7), (6.8, 20.9), (4.9, 20.6), (3.2, 19.9), (2.2, 19.2), (1.2, 18.9)]; pts = []
    for (x0, z0), (x1, z1) in zip(path, path[1:]):
        n = max(1, round(math.hypot(x1 - x0, z1 - z0) / 0.12)); pts += [(x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * i / n) for i in range(n)]
    acc, last, left, i = 0.0, pts[0], True, 0
    for a, b in zip(pts, pts[1:]):
        acc += math.hypot(b[0] - a[0], b[1] - a[1])
        if acc < 0.68: continue
        acc = 0.0; dx, dz = b[0] - a[0], b[1] - a[1]; l = math.hypot(dx, dz); dx, dz = dx / l, dz / l; s = -1 if left else 1
        if b[1] < 21.85: i += 1; k.ent("footprints", pos=[b[0] - dz * s * 0.10, 0.0, b[1] + dx * s * 0.10], yaw=math.degrees(math.atan2(-dx, -dz)) + s * -7, left=left, wet=max(0.18, 1.0 - i * 0.045))
        left = not left


def build(k):
    for f in (cameras, living, library, dining, kitchen, gallery, outside, residence_rooms.build): f(k)
