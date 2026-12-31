"""THE RESIDENCE, shell: rooms, openings, glazing, stairs, facades. Plan: docs/maps/residence_plan.md
x east 0..34, z south 0..22.26, ground floor 0.0, upper floor +3.4, basement -3.4."""
from archparts import *

U, B, S1 = 3.4, -3.4, 3.4
CB, CS, CF, WP, WF = "concrete_board", "concrete_smooth", "concrete_floor", "walnut_plain", "walnut_floor"
PW, PWH, MD, PV = "plaster_warm", "plaster_white", "marble_dark", "paving_wet"


def rooms(k):
    R = k.room
    # ---- ground floor
    R("court", 0.4, 0.4, 10.8, 8.2, -0.03, 3.6, PV, None, CB, ext=True, probe_ext=True, reverb="exterior", light=0.25, name="ROOM_RESIDENCE_ENTRANCE_COURTYARD", thick=0.2)
    R("hall", 11.2, 4.4, 20.8, 9.94, 0, 2.7, MD, CS, CB, walls={"N": PWH}, open={"S": [(11.2, 12.94, 0, 2.4), (12.94, 19.06, 0, 2.7), (19.06, 20.8, 0, 2.4)]}, texel=0.035, name="ROOM_RESIDENCE_MAIN_ENTRANCE", light=0.55, ceil_holes=[(11.2, 4.4, 20.8, 4.62)])
    R("c1", 11.2, 9.94, 12.94, 13.2, 0, 2.4, MD, CS, CS, open={"N": True, "S": True, "E": True}, texel=0.035, name="ROOM_RESIDENCE_CORRIDOR", light=0.3)
    R("c2", 19.06, 9.94, 20.8, 16.06, 0, 2.4, MD, CS, CS, open={"N": True, "S": True, "W": True}, texel=0.04, name="ROOM_RESIDENCE_CORRIDOR", light=0.3)
    R("snug", 0.4, 8.6, 10.9, 13.2, 0, 2.6, WF, CS, CB, walls={"E": CS}, open={"S": True}, texel=0.035, name="ROOM_RESIDENCE_LIBRARY", light=0.5, reverb="room_soft")
    R("living", 0.4, 13.2, 12.94, 22.0, 0, 6.6, CF, CB, CB, open={"N": [(0.4, 10.9, 0, 2.6), (11.2, 12.94, 0, 2.4), (0.4, 1.7, 2.6, 6.6), (1.7, 12.94, 4.35, 6.6)], "E": [(13.2, 16.0, 0, 6.42)]}, texel=0.03, name="ROOM_RESIDENCE_LIVING_ROOM", light=0.5, reverb="hall_hard")
    R("dining", 13.2, 16.06, 21.0, 21.86, 0, 2.9, CF, CS, CB, open={"N": [(13.2, 18.94, 0, 2.7), (19.06, 20.8, 0, 2.4)], "E": True}, texel=0.03, name="ROOM_RESIDENCE_DINING_ROOM", light=0.6, probe_at=[17.1, 1.95, 18.5])        # above the pendant, or the window panes mirror a giant lamp
    R("kitchen", 21.0, 16.06, 33.6, 21.86, 0, 2.9, CF, CS, PWH, walls={"E": CB}, open={"W": True}, texel=0.035, name="ROOM_RESIDENCE_KITCHEN", light=0.6, probe_at=[22.4, 1.6, 19.8])
    R("wc", 11.2, 0.4, 13.4, 4.1, 0, 2.5, MD, PWH, PW, texel=0.06, name="ROOM_RESIDENCE_CLOAKROOM_WC", light=0.5, reverb="tile_small")
    R("cloak", 13.7, 0.4, 16.6, 4.1, 0, 2.5, WF, PWH, PW, texel=0.06, name="ROOM_RESIDENCE_CLOAKROOM", light=0.35)
    R("archive", 16.9, 0.4, 20.8, 4.1, 0, 2.5, WF, PWH, PW, texel=0.06, name="ROOM_RESIDENCE_ARCHIVE", light=0.3)
    R("study", 21.1, 0.4, 28.6, 6.2, 0, 2.8, WF, PWH, PW, walls={"E": CB}, texel=0.045, name="ROOM_RESIDENCE_STUDY", light=0.45, reverb="room_soft", probe_at=[26.4, 1.75, 2.0])
    R("c3", 21.1, 6.5, 28.6, 8.0, 0, 2.35, CF, CS, CS, texel=0.045, name="ROOM_RESIDENCE_CORRIDOR", light=0.25)
    R("media", 21.1, 11.2, 27.0, 15.76, 0, 2.7, "carpet_dark", "plaster_dark", "fabric_wool_grey", texel=0.05, name="ROOM_RESIDENCE_MEDIA_ROOM", light=0.3, reverb="room_dead")
    R("laundry", 26.6, 8.3, 33.6, 10.9, 0, 2.6, "tile_bath", PWH, PWH, texel=0.06, name="ROOM_RESIDENCE_LAUNDRY", light=0.45, reverb="tile_small")
    R("scullery", 27.3, 11.2, 33.6, 15.76, 0, 2.6, CF, PWH, PWH, texel=0.06, name="ROOM_RESIDENCE_SCULLERY", light=0.4)
    k.rooms["garden"] = dict(id="garden", x0=13.06, z0=10.06, x1=18.94, z1=15.94, y0=0.0, y1=6.9, floor=None, ceil=None, ext=True, fh=[], ch=[], meta=dict(reverb="exterior", name="ROOM_RESIDENCE_INTERIOR_GARDEN", light=0.35, probe_ext=True))
    # ---- upper floor
    R("gallery", 0.4, 8.6, 12.94, 13.2, U, 6.6, WF, CB, CB, open={"S": True, "E": [(8.6, 9.94, U, 5.9), (10.06, 13.2, U, 6.42)]}, texel=0.035, name="ROOM_RESIDENCE_GALLERY", light=0.4, reverb="hall_hard")
    R("u_n", 12.94, 8.6, 20.8, 9.94, U, 5.9, WF, PWH, PW, open={"W": True, "S": [(12.94, 19.06, U, 5.9), (19.06, 20.8, U, 5.9)]}, texel=0.05, name="ROOM_RESIDENCE_CORRIDOR_UPPER", light=0.3)
    R("u_e", 19.06, 9.94, 20.8, 16.06, U, 5.9, WF, PWH, PW, open={"N": True, "S": True, "W": True}, texel=0.05, name="ROOM_RESIDENCE_CORRIDOR_UPPER", light=0.25)
    R("u_s", 13.2, 16.06, 23.2, 17.3, U, 5.9, WF, PWH, PW, open={"N": [(13.2, 18.94, U, 5.9), (19.06, 20.8, U, 5.9)]}, texel=0.05, name="ROOM_RESIDENCE_CORRIDOR_UPPER", light=0.25)
    R("guest1", 13.2, 17.6, 18.8, 21.86, U, 6.1, "carpet_dark", PWH, PW, walls={"W": CS}, texel=0.05, name="ROOM_RESIDENCE_GUEST_BEDROOM", light=0.4, reverb="room_soft")
    R("mbath", 19.1, 17.6, 23.2, 21.86, U, 6.0, "tile_bath", PWH, "marble_light", texel=0.05, name="ROOM_RESIDENCE_MASTER_BATHROOM", light=0.5, reverb="tile_small")
    R("master", 23.5, 14.5, 30.4, 21.86, U, 6.2, WF, PWH, PW, walls={"N": CB}, texel=0.045, name="ROOM_RESIDENCE_MASTER_BEDROOM", light=0.45, reverb="room_soft")
    R("wardrobe", 21.1, 11.2, 27.0, 14.2, U, 5.9, WF, PWH, PW, texel=0.055, name="ROOM_RESIDENCE_WARDROBE", light=0.4)
    R("loggia", 30.7, 14.5, 33.6, 21.86, U - 0.03, 7.0, PV, None, CB, open={"S": [(30.7, 33.6, 4.4, 7.0)], "E": [(14.5, 21.86, 4.4, 7.0)]}, ext=True, texel=0.09, reverb="exterior", name="ROOM_RESIDENCE_LOGGIA", light=0.2)
    R("guest2", 11.2, 3.2, 16.2, 8.3, U, 6.0, "carpet_dark", PWH, PW, walls={"W": CS}, texel=0.055, name="ROOM_RESIDENCE_GUEST_BEDROOM_2", light=0.35, reverb="room_soft")
    R("gbath", 16.5, 4.0, 20.8, 8.3, U, 6.0, "tile_bath", PWH, "tile_bath", texel=0.055, name="ROOM_RESIDENCE_GUEST_BATHROOM", light=0.5, reverb="tile_small")
    R("stairb", 21.1, 8.3, 26.3, 10.9, B, 6.2, CF, CS, CB, texel=0.05, name="ROOM_RESIDENCE_STAIRCASE_SERVICE", light=0.3, reverb="stair", floor_holes=[])
    # ---- basement
    R("b_hall", 13.4, 8.4, 20.8, 9.9, B, B + 2.5, CF, CS, CS, texel=0.06, name="ROOM_RESIDENCE_CORRIDOR", light=0.25)
    R("utility", 13.4, 4.0, 20.8, 8.1, B, B + 2.6, CF, CS, CS, texel=0.07, name="ROOM_RESIDENCE_UTILITY_ROOM", light=0.35)
    R("storage", 13.4, 10.2, 20.8, 16.0, B, B + 2.35, CF, CS, CS, texel=0.07, name="ROOM_RESIDENCE_STORAGE", light=0.25)
    R("garage", 21.1, 11.2, 33.6, 21.86, B, B + 2.9, CF, CS, CS, texel=0.06, name="ROOM_RESIDENCE_GARAGE", light=0.35, reverb="garage")


def openings(k):
    P, D = passage, door
    # entrance: a walnut pivot leaf 1.3 x 2.55 in the court wall
    D(k, "z", 11.0, 6.2, w=1.3, h=2.55, depth=0.4, style="pivot", rooms=("hall", "court"), hinge_left=True, flip=False)
    # hall, north wall: flush panelled doors
    D(k, "x", 4.25, 12.4, rooms=("hall", "wc"), pad=(0, 0.022)); D(k, "x", 4.25, 15.2, rooms=("hall", "cloak"), pad=(0, 0.022), open_=0.35); D(k, "x", 4.25, 18.9, rooms=("hall", "archive"), pad=(0, 0.022), hinge_left=False)
    D(k, "z", 20.95, 5.35, rooms=("hall", "study"), depth=0.3, flip=True, open_=0.3)
    P(k, "z", 20.95, 7.25, 1.5, 0, 2.35, ("hall", "c3"), reveal=CS); P(k, "z", 20.95, 9.1, 1.3, 0, 2.2, ("hall", "stairb"), reveal=CS)
    D(k, "z", 20.95, 2.6, rooms=("archive", "study"), depth=0.3, flip=True)
    D(k, "x", 6.35, 27.5, rooms=("c3", "study"), depth=0.3); D(k, "z", 28.8, 7.25, rooms=("c3", "yard"), depth=0.4, style="steel")
    P(k, "x", 8.15, 27.24, 1.12, 0, 2.2, ("c3", "laundry"), reveal=CS)        # no leaf: with the yard door 1.5 m away an open one shut the corridor
    P(k, "z", 11.05, 11.6, 1.5, 0, 2.25, ("c1", "snug"), reveal=WP)
    P(k, "z", 13.07, 19.0, 3.8, 0, 2.55, ("living", "dining"), reveal=CB)
    D(k, "z", 20.95, 13.6, rooms=("c2", "media"), depth=0.3, flip=True, open_=0.5); D(k, "x", 15.91, 21.85, rooms=("kitchen", "media"), depth=0.3)
    D(k, "x", 15.91, 31.6, rooms=("kitchen", "scullery"), depth=0.3, open_=0.25); D(k, "x", 11.05, 31.2, rooms=("laundry", "scullery"), depth=0.3)
    # upper floor
    P(k, "z", 13.07, 16.68, 1.1, 4.35, 5.8, ("living", "u_s"), reveal=CB)
    D(k, "x", 8.45, 14.4, y=U, rooms=("u_n", "guest2"), depth=0.3); D(k, "x", 8.45, 18.8, y=U, rooms=("u_n", "gbath"), depth=0.3, open_=0.6)
    P(k, "z", 20.95, 9.1, 1.3, U, U + 2.2, ("u_n", "stairb"), reveal=CS)
    D(k, "z", 20.95, 12.7, y=U, rooms=("u_e", "wardrobe"), depth=0.3, flip=True); D(k, "x", 17.45, 16.9, y=U, rooms=("u_s", "guest1"), depth=0.3, flip=True); D(k, "z", 23.35, 16.7, y=U, rooms=("u_s", "master"), depth=0.3, flip=True, open_=0.2)
    D(k, "x", 14.35, 25.3, y=U, rooms=("wardrobe", "master"), depth=0.3, flip=True, open_=0.7); D(k, "z", 23.35, 20.0, y=U, rooms=("master", "mbath"), depth=0.3, open_=0.45)
    D(k, "z", 30.55, 16.2, y=U, h=2.1, rooms=("master", "loggia"), depth=0.3, style="steel", flip=True)
    # basement
    P(k, "z", 20.95, 9.1, 1.3, B, B + 2.2, ("b_hall", "stairb"), reveal=CS)
    D(k, "x", 8.25, 18.6, y=B, rooms=("b_hall", "utility"), depth=0.3, style="steel"); D(k, "x", 10.05, 15.5, y=B, rooms=("b_hall", "storage"), depth=0.3, style="steel", flip=True)
    D(k, "x", 11.05, 21.7, y=B, w=0.9, rooms=("stairb", "garage"), depth=0.3, style="steel", flip=True); D(k, "z", 20.95, 14.6, y=B, rooms=("storage", "garage"), depth=0.3, style="steel", flip=True)


def glass(k):
    G = glazing
    # steel thresholds under every glazed line, so floors never end in a gap where a leaf stands open
    for lo, hi, g in (((12.94, -0.12, 9.94), (19.06, 0.0, 10.06), "hall"), ((12.94, -0.12, 10.06), (13.06, 0.0, 15.94), "c1"), ((18.94, -0.12, 10.06), (19.06, 0.0, 15.94), "c2"), ((12.94, -0.12, 15.94), (19.06, 0.0, 16.06), "dining")): k.box(g, "steel_black", lo, hi, b=0.0, skip="-y", solid=True, texel=0.08)
    # living: full-height wall to the terrace, one sliding leaf left open (x 10.45..11.55)
    k.opening("x", 22.06, 6.67, 12.54, 0, 6.42, reach=0.5, reveal=CS, kind="window", rooms=["living", "terrace"])
    z = 22.0; xs = [0.4, 2.91, 5.42, 7.93, 10.44]
    G(k, "living", "x", z, 0.4, 10.44, 0, 2.62, split=xs, rain=1, rooms=("living", "terrace"), frame=0.06, depth=0.12); G(k, "living", "x", z, 11.56, 12.94, 0, 2.62, n=1, rain=1, rooms=("living", "terrace"), frame=0.06, depth=0.12)
    G(k, "living", "x", z, 0.4, 12.94, 2.62, 6.42, split=xs + [12.94], rain=1, rooms=("living", "terrace"), frame=0.06, depth=0.12, breakable=False)
    G(k, "living", "x", z + 0.09, 9.33, 10.5, 0.01, 2.60, n=1, rain=1, rooms=("living", "terrace"), frame=0.05, depth=0.045)
    # garden, ground floor; sliding leaves open to the hall and to the living room
    G(k, "hall", "x", 10.0, 13.06, 15.0, 0, 2.7, n=1, rain=1, rooms=("hall", "garden")); G(k, "hall", "x", 10.0, 16.05, 18.94, 0, 2.7, n=2, rain=1, rooms=("hall", "garden")); G(k, "hall", "x", 9.92, 15.95, 17.05, 0.01, 2.68, n=1, rain=1, rooms=("hall", "garden"), depth=0.045)
    G(k, "c1", "z", 13.0, 10.06, 13.2, 0, 2.4, n=2, rain=1, rooms=("c1", "garden")); G(k, "c2", "z", 19.0, 10.06, 15.94, 0, 2.4, n=4, rain=-1, rooms=("c2", "garden"))
    G(k, "living", "z", 13.0, 13.2, 14.55, 0, 2.62, n=1, rain=1, rooms=("living", "garden")); G(k, "living", "z", 13.0, 15.6, 16.0, 0, 2.62, n=1, rain=1, rooms=("living", "garden")); G(k, "living", "z", 13.0, 13.2, 16.0, 2.62, 6.42, n=2, rain=1, rooms=("living", "garden"), breakable=False)
    G(k, "dining", "x", 16.0, 13.2, 18.94, 0, 2.7, n=3, rain=-1, rooms=("dining", "garden"))
    # garden, upper floor
    G(k, "gallery", "z", 13.0, 10.06, 13.2, U, 6.42, n=2, rain=1, rooms=("gallery", "garden")); G(k, "u_n", "x", 10.0, 13.06, 18.94, U, 5.9, n=4, rain=1, rooms=("u_n", "garden"))
    G(k, "u_e", "z", 19.0, 10.06, 15.94, U, 5.9, n=4, rain=-1, rooms=("u_e", "garden")); G(k, "u_s", "x", 16.0, 13.2, 18.94, U, 5.9, n=4, rain=-1, rooms=("u_s", "garden"))
    # facade windows: (axis, plane, centre, width, y0, y1, bays, room, wet side)
    for ax, at, c, w, y0, y1, n, rm, rn, out in [
        ("x", 22.06, 17.2, 6.4, 0.0, 2.6, 3, "dining", 1, "terrace"), ("x", 22.06, 24.6, 5.2, 1.0, 2.5, 3, "kitchen", 1, "terrace"), ("x", 22.06, 30.9, 4.0, 0.0, 2.6, 2, "kitchen", 1, "terrace"), ("z", 33.8, 19.0, 0.6, 0.0, 2.9, 1, "kitchen", 1, "ext"),
        ("x", 8.4, 5.6, 5.0, 0.95, 1.4, 2, "snug", -1, "court"), ("x", 8.4, 7.0, 7.0, U + 1.0, U + 1.45, 3, "gallery", -1, "court"),
        ("x", 0.2, 24.6, 4.8, 0.85, 2.3, 3, "study", -1, "ext"), ("x", 0.2, 12.3, 0.5, 1.5, 2.3, 1, "wc", -1, "ext"), ("z", 28.8, 2.6, 2.2, 0.0, 2.3, 1, "study", 1, "yard"),
        ("x", 22.06, 16.0, 3.6, U + 0.6, U + 2.5, 2, "guest1", 1, "ext"), ("x", 22.06, 21.0, 2.4, U + 1.1, U + 2.3, 1, "mbath", 1, "ext"), ("x", 22.06, 26.95, 5.6, U + 0.05, U + 2.6, 3, "master", 1, "ext"),
        ("z", 30.55, 19.2, 4.2, U + 0.05, U + 2.5, 2, "master", 1, "loggia"), ("z", 11.0, 5.7, 2.6, U + 0.7, U + 2.3, 1, "guest2", -1, "court"), ("x", 3.8, 18.6, 1.2, U + 1.3, U + 2.2, 1, "gbath", -1, "ext"), ("z", 33.8, 13.4, 1.6, 1.2, 2.2, 1, "scullery", 1, "ext")]:
        k.opening(ax, at, c, w, y0, y1, reach=0.62, reveal=CS, kind="window", rooms=[rm, out]); G(k, rm, ax, at, c - w / 2, c + w / 2, y0, y1, n=n, rain=rn, rooms=(rm, out), breakable=y1 - y0 < 2.7)
    k.opening("z", 33.8, 16.75, 5.5, B, B + 2.45, reach=0.5, reveal=CS, kind="garage", rooms=["garage", "forecourt"])


def stairs(k):
    # main stair: a concrete flight against the west wall, walnut pads, bar balustrade
    stair(k, "living", "z", 18.52, -1, 0.4, 1.7, 0.0, 20, th=0.17, mat=CS, tread=WP, skip_caps=(-1,))
    bars(k, "living~", (1.66, 0.17, 18.4), (1.66, 3.4, 13.32), h=0.92); k.tube("living~", "steel_black", [(0.47, 1.0, 18.6), (0.47, 4.3, 13.24), (0.47, 4.3, 12.7)], 0.019, 12)
    # service stair: dog-leg through three storeys
    g = "stairb"; x0, x1 = 22.3, 24.82
    for y in (B, 0.0):
        stair(k, g, "x", x0, 1, 8.3, 9.54, y, 10, th=0.18, mat=CS, skip_caps=(-1,)); stair(k, g, "x", x1, -1, 9.66, 10.9, y + 1.7, 10, th=0.18, mat=CS, skip_caps=(1,))
        k.box(g, CS, (x1, y + 1.5, 8.3), (26.3, y + 1.7, 10.9), skip="+x-z+z", solid=True, mats={"+y": CF})
    for y in (0.0, U): k.box(g, CS, (21.1, y - 0.2, 8.3), (x0, y, 10.9), skip="-x-z+z", solid=True, mats={"+y": CF})
    k.box(g, CB, (x0, B, 9.54), (x1, 6.2, 9.66), skip="-y+y", solid=True, occlude=True)
    k.box(g, CB, (21.1, U, 9.54), (21.16, U + 0.01, 9.66), b=0)
    bars(k, g + "~", (x0 - 0.05, U, 8.34), (x0 - 0.05, U, 9.5), h=0.95)
    for y in (B, 0.0): k.tube(g + "~", "steel_black", [(x0 - 0.1, y + 0.95, 8.37), (x1 - 0.1, y + 2.6, 8.37)], 0.019, 10); k.tube(g + "~", "steel_black", [(x1, y + 2.62, 10.83), (x0, y + 4.32, 10.83)], 0.019, 10)


def gallery_edge(k):
    """Concrete upstand between gallery and living room with a walnut coping; the band reads as one beam."""
    k.face("gallery", CS, "x", 13.05, -1, 1.7, 12.94, U, 4.35, thick=0.07); k.box("gallery", WP, (1.7, 4.35, 13.02), (12.94, 4.385, 13.23), grain="x", skip="+x"); k.box("gallery", CS, (1.69, U, 13.05), (1.7, 4.35, 13.2), b=0, skip="+x+y-y")
    k.box("living", CS, (0.4, 2.6, 13.0), (1.7, U - 0.01, 13.2), b=0.004, skip="-x+y-z")
    k.solid((1.7, 2.6, 13.05), (12.94, 4.385, 13.2), "concrete", True)


def facades(k):
    """Outer skins. The living-room side is seen from the terrace, the north side from the road."""
    g = "facade_s"; k.group_texel.update(facade_s=0.09, facade_n=0.12, facade_e=0.12, facade_w=0.2, gardenw=0.06, roof=0.25)
    k.face(g, CB, "x", 22.26, 1, 0, 34.0, -0.05, 7.0, thick=0.2); k.face("facade_w", CB, "z", 0.0, -1, 0, 22.26, -0.4, 7.0, thick=0.2)
    k.face("facade_n", CB, "x", 0.0, -1, 0, 29.0, -0.3, 3.6, thick=0.2); k.face("facade_e", CB, "z", 29.0, 1, 0, 7.9, -0.3, 3.6, thick=0.2); k.face("facade_e", CB, "x", 7.9, -1, 29.0, 34.0, -0.3, 3.6, thick=0.2)
    k.face("facade_e", CB, "z", 34.0, 1, 7.9, 22.26, B - 0.1, 3.6, thick=0.2); k.face("facade_e", CB, "z", 34.0, 1, 14.1, 22.26, 3.6, 4.4, thick=0.2)
    k.face("facade_n", CB, "x", 2.8, -1, 10.8, 16.4, 3.6, 7.0, thick=0.2); k.face("facade_n", CB, "x", 3.6, -1, 16.4, 21.2, 3.6, 7.0, thick=0.2); k.face("facade_n", CB, "z", 16.4, 1, 2.8, 3.6, 3.6, 7.0, thick=0.2)
    k.face("facade_w", CB, "z", 10.8, -1, 2.8, 8.2, 3.6, 7.0, thick=0.2); k.face("facade_n", CB, "x", 8.2, -1, 0, 10.8, 3.6, 7.0, thick=0.2)
    k.face("facade_e", CB, "x", 7.9, -1, 21.2, 26.7, 3.6, 7.0, thick=0.2); k.face("facade_e", CB, "z", 26.7, 1, 7.9, 11.0, 3.6, 7.0, thick=0.2); k.face("facade_e", CB, "x", 10.8, -1, 26.7, 30.8, 3.6, 7.0, thick=0.2); k.face("facade_e", CB, "z", 21.2, 1, 3.6, 7.9, 3.6, 7.0, thick=0.2)
    k.face("facade_e", CB, "z", 27.4, 1, 10.8, 14.1, 3.6, 7.0, thick=0.2); k.face("facade_e", CB, "x", 14.1, -1, 27.4, 34.0, 3.6, 4.4, thick=0.2); k.face("facade_e", CB, "x", 14.1, -1, 27.4, 30.8, 4.4, 7.0, thick=0.2)
    # concrete bands of the garden court: slab edges and parapet
    g = "gardenw"; Z = [("x", 10.06, 1, 13.06, 18.94, 2.7), ("z", 18.94, -1, 10.06, 15.94, 2.4), ("x", 15.94, -1, 13.06, 18.94, 2.7)]
    for ax, at, s, a, b, y in Z: k.face(g, CS, ax, at, s, a, b, y, U, thick=0.1); k.face(g, CS, ax, at, s, a, b, 5.9, 7.0, thick=0.1)
    k.face(g, CS, "z", 13.06, 1, 10.06, 13.2, 2.4, U, thick=0.1); k.face(g, CS, "z", 13.06, 1, 10.06, 15.94, 6.42, 7.0, thick=0.1)
    for x, z in ((12.94, 9.94), (18.94, 9.94), (12.94, 15.94), (18.94, 15.94)): k.box("gardenw", CS, (x, -0.2, z), (x + 0.12, 7.0, z + 0.12), skip="-y+y", solid=True)
    k.box("living", CS, (12.94, 0, 15.94), (13.2, 6.6, 16.06), skip="-y+y", solid=True)
    # small end walls of dining and passages next to the garden corners
    k.box("dining", CS, (18.94, 0, 16.0), (19.06, 2.9, 16.06), b=0, skip="-y+y-x+x-z")
    # roofs and copings
    for q in [(0, 8.2, 12.94, 22.26, 6.9), (12.94, 16.06, 30.8, 22.26, 6.9), (10.8, 2.8, 21.2, 9.94, 6.9), (19.06, 9.94, 27.4, 16.06, 6.9), (10.8, 0, 29.0, 2.8, 3.55), (16.4, 2.8, 21.2, 3.6, 3.55), (21.2, 2.8, 29.0, 7.9, 3.55), (26.7, 7.9, 34.0, 10.8, 3.55), (27.4, 10.8, 34.0, 14.1, 3.55)]:
        c = k.chart("roof", q[2] - q[0], q[3] - q[1]); P = [(q[0], q[4], q[1]), (q[2], q[4], q[1]), (q[2], q[4], q[3]), (q[0], q[4], q[3])]; k.poly("roof", "gravel", P, (0, 1, 0), [(p[0], p[2]) for p in P], c, [(p[0] - q[0], p[2] - q[1]) for p in P])
