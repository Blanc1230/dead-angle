"""TRAINING, play: starts, exits, opponents, cover, camera marks and the markers that lead the lessons."""
import math
from training_shell import *


def yaw_to(p, t): return math.degrees(math.atan2(-(t[0] - p[0]), -(t[1] - p[1])))


def cam(k, name, p, t, fov=62):
    dx, dy, dz = t[0] - p[0], t[1] - p[1], t[2] - p[2]; k.ent("cameras", name=name, pos=list(p), yaw=math.degrees(math.atan2(-dx, -dz)), pitch=math.degrees(math.atan2(dy, math.hypot(dx, dz))), fov=fov)


ROOMS = [["hall_w", -8.5, -5.05, 9, 7.9], ["hall_c", 0.5, -5.05, 9, 7.9], ["hall_e", 9, -5.05, 8, 7.9], ["corridor", 0, 0, 26, 2.2], ["south_w", -7.5, 5.05, 11, 7.9], ["south_c", 2.5, 5.05, 9, 7.9], ["south_e", 10, 5.05, 6, 7.9]]
# lesson markers: where the pupil stands, looking at what the exercise is about. docs/maps/training_plan.md
LESSONS = [("0_start", -17.5, -7.4, -18.9, -3.2), ("1_move", -18.9, -2.4, -24.0, -1.7), ("2_lean", -25.7, -1.3, -18.0, 0.9), ("2_lean_b", -18.9, 1.7, -17.7, 6.0), ("3_door", -18.7, 5.9, -20.4, 5.9), ("3_peek", -24.0, 7.9, -24.0, 9.2), ("4_weapon", -16.4, 18.7, -17.4, 18.7), ("4_lane", -13.2, 18.6, 7.8, 18.6), ("5_reload", -13.2, 20.1, 7.8, 20.1), ("5_firemode", -13.2, 21.6, 7.8, 21.6), ("6_dark", -11.9, 13.6, -10.9, 13.6), ("6_dark_inside", -9.2, 13.8, -4.4, 11.0), ("7_throw", -1.75, 13.2, 4.0, 13.2), ("8_plan", 12.2, 14.4, 12.2, 16.2), ("8_house", 14.6, 0.0, 13.0, 0.0), ("9_debrief", -15.6, 0.0, -24.0, -4.8)]
# places for the falling steel of the mission, facing the pupil: lesson, x, z, towards
TARGETS = [("2_lean", -17.2, 0.9, -25.7, -1.3), ("3_peek", -23.8, 14.4, -24.0, 9.2), ("4_lane", -1.2, 18.6, -13.2, 18.6), ("4_lane", 4.6, 17.2, -13.2, 17.2), ("5_reload", 2.4, 20.2, -13.2, 20.1), ("5_reload", 5.2, 21.7, -13.2, 20.1), ("5_reload", 9.4, 19.0, -13.2, 20.1), ("6_dark", -6.3, 10.6, -6.9, 13.6), ("6_dark", -4.4, 13.9, -9.2, 13.8), ("7_throw", 7.0, 13.5, -1.7, 13.2)]


def build(k):
    for x, z, t in ((-17.5, -11.3, (-17.5, -9.0)), (-19.2, -12.5, (-17.5, -9.6)), (-15.4, -12.2, (-17.5, -9.6)), (-16.3, -10.6, (-17.5, -9.6))): k.ent("starts", pos=[x, 0, z], yaw=yaw_to((x, z), t))
    for x, z in ((-17.5, -12.5), (15.2, -7.8)): k.ent("exits", pos=[x, 0, z], yaw=0)
    waves = []
    for r, cx, cz, w, d in ROOMS:                                        # four posts per room, unchanged since the first test map
        for i in range(4):
            p = [cx + (-1 if i < 2 else 1) * w * 0.33, 0, cz + (-1 if i % 2 else 1) * d * 0.33]; e = dict(group="a" if i % 2 == 0 else "b", room=r, pos=p, yaw=math.degrees(i * 1.7), posture="stand", patrol=[])
            if r == "corridor": waves.append(e)
            else: k.ent("spawns", **e)
            if i == 0: waves.append(dict(e))
        if r != "corridor": k.ent("objectives", pos=[cx + 1.2, 0.0, cz - 1.2], yaw=0)
    for x, z, t, r in ((-20.2, -12.6, (-17.5, -9.6), "lobby"), (15.6, -7.6, (15, 0), "deck_e"), (-25.4, 21.4, (-15, 18), "deck_w"), (16.2, 9.9, (14, 0), "deck_s"), (-25.9, 5.6, (-20.4, 5.9), "deck_w"), (-22.4, -8.0, (-21, -7), "control")): waves.append(dict(group="wave", room=r, pos=[x, 0, z], yaw=yaw_to((x, z), t), posture="stand", patrol=[]))
    for e in waves: k.ent("spawns", **{**e, "wave": True})
    add = lambda x, z, yaw: k.ent("cover", pos=[x, 0, z], yaw=yaw)
    for x, z, w, d in ((-9, -6, 1.8, 0.8), (1, -5, 1.0, 2.2), (9, -4.5, 2.0, 0.7), (-8, 6, 1.24, 1.24), (2.5, 6.05, 2.4, 0.9), (10, 5.5, 0.6, 1.8), (-4.5, 0.7, 0.6, 0.6)):
        for sx, sz, y in ((0, 1, 0), (0, -1, 180), (1, 0, 90), (-1, 0, -90)): add(x + sx * (w / 2 + 0.45), z + sz * (d / 2 + 0.45), y)
    for o in k.openings:
        m = o["meta"]
        if m.get("kind") not in ("door", "passage"): continue
        for s in (-1, 1):
            for e in (-1, 1):
                a = (o["a0"] if e < 0 else o["a1"]) + e * 0.42; q = o["at"] + s * 0.55
                if o["axis"] == "x": add(a, q, 0 if s > 0 else 180)
                else: add(q, a, 90 if s > 0 else -90)
    for x, z, y in ((-1.2, 12.2, -90), (-1.2, 14.4, -90), (-18.1, 18.0, -90), (13.0, 5.6, 0), (-14.0, 4.4, 0), (15.0, 11.4, 0), (-12.0, 16.9, 180), (-20.9, -3.4, 180)): add(x, z, y)
    for n, x, z, tx, tz in LESSONS: k.ent("marks", name="Lesson_" + n, pos=[x, 0, z], yaw=yaw_to((x, z), (tx, tz)))
    c = {}
    for n, x, z, tx, tz in TARGETS: c[n] = c.get(n, 0) + 1; k.ent("marks", name=f"Target_{n}_{c[n]}", pos=[x, 0, z], yaw=yaw_to((x, z), (tx, tz)))
    cameras(k)
    for snd, x, y, z, db in (("loop_ballast", -14.6, 3.5, 19.4, -4), ("loop_vent", -15.0, 5.2, -5.0, -3), ("loop_vent", 9.0, 5.2, 15.0, -5), ("loop_ballast", -17.5, 2.8, -11.5, -4)): k.ent("sounds", sound=snd, pos=[x, y, z], db=db)


def cameras(k):
    # the first two names belong to older tests
    cam(k, "corridor", (-11.0, 1.66, 0.0), (0.0, 1.66, 0.0), 62); cam(k, "room", (-12.4, 1.66, -1.9), (-7.0, 1.3, -7.3), 66)
    cam(k, "hall", (-14.3, 1.7, 21.2), (-24.5, 2.3, -2.0), 64); cam(k, "entrance", (-16.6, 1.6, -8.7), (-24.6, 1.5, -2.6), 66); cam(k, "lobby", (-14.6, 1.6, -9.95), (-20.2, 1.2, -13.0), 68); cam(k, "control", (-26.2, 1.62, -8.4), (-21.6, 1.35, -2.0), 68)
    cam(k, "course", (-25.9, 1.6, -0.9), (-18.4, 1.2, 1.2), 66); cam(k, "doors", (-18.3, 1.6, 7.6), (-21.6, 1.35, 4.6), 66); cam(k, "range", (-15.9, 1.62, 18.0), (4.0, 1.3, 19.8), 56); cam(k, "lane", (-13.3, 1.66, 18.6), (7.8, 1.25, 18.7), 44); cam(k, "targets", (-8.6, 1.5, 17.0), (9.0, 1.1, 20.4), 60)
    cam(k, "dark", (-10.0, 1.6, 14.6), (-4.4, 1.2, 11.2), 70); cam(k, "throw", (-2.7, 1.62, 11.6), (6.0, 1.2, 13.4), 66); cam(k, "ready", (16.4, 1.65, 9.7), (11.6, 1.3, 15.8), 66); cam(k, "house_in", (15.8, 1.62, 2.6), (13.0, 1.35, -0.6), 66); cam(k, "overview", (16.2, 4.4, 21.6), (-12.0, 1.2, 6.0), 66)
    cam(k, "room_4", (-2.9, 1.62, 8.2), (-10.6, 1.0, 3.4), 68); cam(k, "room_5", (6.0, 1.62, 3.7), (-0.4, 1.0, 6.9), 70); cam(k, "room_2", (4.2, 1.62, -1.9), (-1.8, 1.0, -7.4), 68); cam(k, "room_3", (5.7, 1.62, -8.2), (12.0, 1.0, -2.6), 68); cam(k, "room_6", (7.8, 1.62, 1.9), (12.0, 1.0, 7.8), 70)
