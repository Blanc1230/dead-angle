"""LEVEL 38, shell: rooms, openings, curtain wall, partitions, stairs, structure. Plan: docs/maps/level38_plan.md
x east 0..48, z south 0..36, main floor 0.0, upper floor +4.25; the sun stands in the west-south-west, 4 degrees high."""
from archparts import *
from level38_parts import *

U = 4.25; H = 3.9; C = 3.0; T = 7.4; DN = -2.04                 # upper floor, slab soffit, hung ceiling, top of the upper floor, landing below
CO, CD, CT, PW, PM, PG, PD = "carpet_office", "carpet_dark", "ceiling_tile", "plaster_white", "plaster_warm", "plaster_grey", "plaster_dark"
ML, MD, CS, CP, CC, CF, CR = "marble_light", "marble_dark", "concrete_smooth", "concrete_panel", "concrete_ceiling", "concrete_floor", "concrete_floor_rough"
WP, WN, WF, FA, SB = "walnut_panel", "walnut_plain", "walnut_floor", "felt_acoustic", "steel_brushed"
K = "ROOM_LEVEL38_"


def rooms(k):
    def R(i, x0, z0, x1, z1, y0, y1, fl, ce, wa, name, light, **kw): k.room(i, x0, z0, x1, z1, y0, y1, fl, ce, wa, name=K + name, light=light, **{"texel": 0.06, "thick": 0.1, **kw})
    ALL = True
    # ---- north row
    R("conf_a", 0, 0, 8.9, 7.5, 0, C, CD, PW, PM, "CONFERENCE_ROOM_A", 0.75, walls={"E": WP}, open=dict(N=ALL, W=ALL, S=ALL), reverb="room_soft")
    R("west_n", 9.1, 0, 15, 7.5, 0, H, CO, CC, PW, "OPEN_OFFICE_WEST", 0.8, walls={"E": CS}, open=dict(N=ALL, S=ALL, E=[(6.6, 7.5, 0, 2.7)]), reverb="room_large")
    R("team", 15.2, 0, 20.9, 6.4, 0, 2.8, CO, CT, PW, "TEAM_ROOM", 0.35, walls={"E": FA}, open=dict(N=ALL), reverb="room_soft")
    R("meet2", 21.1, 0, 26.9, 6.6, 0, C, CO, PW, PW, "MEETING_ROOM_2", 0.6, walls={"W": FA, "E": WP}, open=dict(N=ALL, S=ALL), reverb="room_soft")
    R("office_4", 27.1, 0, 32.8, 6.6, 0, C, CD, CT, PM, "OFFICE_4", 0.25, open=dict(N=ALL, S=ALL), reverb="room_soft")
    R("east_n", 33, 0, 38.9, 7.5, 0, C, CO, CT, PW, "OPEN_OFFICE_EAST", 0.45, open=dict(N=ALL, S=ALL, W=[(6.6, 7.5, 0, 2.7)]), reverb="room_large")
    R("conf_b", 39.1, 0, 48, 7.5, 0, C, CD, PW, PM, "CONFERENCE_ROOM_B", 0.45, walls={"W": FA}, open=dict(N=ALL, E=ALL, S=ALL), reverb="room_soft")
    R("cor_n", 15, 6.6, 33, 9.0, 0, 2.7, CO, PW, PW, "CORRIDOR", 0.5, walls={"S": CP}, open=dict(W=ALL, E=ALL, N=[(21.1, 26.9, 0, 2.7), (27.1, 32.8, 0, 2.7)]), thick=0.15, reverb="corridor")
    # ---- west
    R("west", 0, 7.5, 15, 22.5, 0, H, CO, CC, PW, "OPEN_OFFICE_WEST", 0.9, walls={"E": CS}, open=dict(W=ALL, N=[(0, 8.9, 0, C), (9.1, 15, 0, H)], S=[(5.2, 15, 0, C)], E=[(7.5, 9.0, 0, 2.7)]), floor_holes=[(9.4, 12.4, 13.3, 16.6)], thick=0.15, reverb="room_large")
    R("print", 9.52, 12.52, 13.18, 16.48, 0, 2.6, "terrazzo", PW, PW, "PRINTING_ROOM", 0.55, walls={"N": FA}, thick=0.06, reverb="room_small", gap=False)
    R("office_1", 0, 22.7, 5.2, 26.9, 0, C, CD, CT, PM, "OFFICE_1", 0.85, open=dict(W=ALL, E=ALL), reverb="room_soft")
    R("office_2", 0, 27.1, 5.2, 31.4, 0, C, CD, CT, PM, "OFFICE_2", 0.85, open=dict(W=ALL, E=ALL), reverb="room_soft")
    R("office_3", 0, 31.6, 5.2, 36, 0, C, CD, CT, PM, "OFFICE_3", 0.85, open=dict(W=ALL, E=ALL, S=ALL), reverb="room_soft")
    R("cor_sw", 5.2, 22.5, 7.5, 36, 0, C, CO, PW, PW, "CORRIDOR", 0.8, open=dict(N=ALL, W=ALL, E=ALL, S=ALL), reverb="corridor")
    R("hub", 7.5, 22.5, 15, 29.2, 0, C, CO, PW, PW, "HUB", 0.65, walls={"E": CS}, open=dict(N=ALL, W=ALL, S=ALL, E=[(26, 29.2, 0, C)]), thick=0.15, reverb="room_medium")
    R("meet1", 7.5, 29.2, 15, 36, 0, C, CO, PW, PW, "MEETING_ROOM_1", 0.85, open=dict(N=ALL, W=ALL, E=ALL, S=ALL), reverb="room_medium")
    # ---- reception
    R("recep_low", 15, 26, 33, 29.2, 0, 3.3, MD, PW, ML, "RECEPTION", 0.75, open=dict(S=ALL, W=[(26, 29.2, 0, C)], E=[(26, 29.2, 0, C)], N=[(22.3, 25.7, 0, C)]), thick=0.15, reverb="hall_hard", texel=0.045)
    R("recep", 15, 29.2, 33, 36, 0, T, MD, PW, PW, "RECEPTION", 0.9, open=dict(S=ALL, N=[(15, 33, 0, 3.3), (15, 33, U, T)], W=[(29.2, 36, 0, C), (29.2, 36, U, T)], E=[(29.2, 36, 0, C), (29.2, 36, U, T)]), thick=0.06, reverb="hall_hard", texel=0.045)
    # ---- east
    R("east", 33, 7.5, 48, 22.5, 0, C, CO, CT, PW, "OPEN_OFFICE_EAST", 0.45, walls={"W": CS}, open=dict(E=ALL, N=[(33, 38.9, 0, C), (39.1, 48, 0, C)], W=[(7.5, 9.0, 0, 2.7)], S=[(33, 37.4, 0, 2.8)]), floor_holes=[(37.5, 12.6, 42.0, 16.8)], ceil_holes=[(37.5, 12.6, 42.0, 16.8)], thick=0.15, reverb="room_large")
    R("meet3", 37.5, 12.6, 42.0, 16.8, 0, C, CD, PW, PW, "MEETING_ROOM_3", 0.7, open=dict(N=ALL, E=ALL, S=ALL, W=ALL), reverb="room_soft")
    R("cor_e", 33, 22.5, 37.4, 26, 0, 2.8, CO, PW, PW, "CORRIDOR", 0.35, walls={"W": CS}, open=dict(N=ALL, S=ALL), thick=0.15, reverb="corridor")
    R("pantry", 37.6, 22.7, 48, 26, 0, 2.8, "terrazzo", PW, PW, "PANTRY", 0.55, walls={"N": "tile_bath"}, open=dict(S=ALL, E=ALL), reverb="room_medium")
    R("lounge", 33, 26, 48, 36, 0, C, WF, PW, PW, "LOUNGE", 0.8, walls={"N": CS}, open=dict(W=ALL, E=ALL, S=ALL, N=[(33, 37.4, 0, 2.8), (37.6, 48, 0, 2.8)]), reverb="room_medium")
    # ---- core
    R("server", 15.3, 9.3, 22.0, 13.5, 0, 2.8, "l38_raised", CC, "metal_painted_white", "SERVER_ROOM", 0.18, reverb="room_small", ambience="tone_server")
    R("archive", 26.0, 9.3, 32.7, 13.5, 0, 2.8, CF, CC, PG, "ARCHIVE", 0.15, reverb="room_dead")
    R("lobby_n", 22.3, 9.3, 25.7, 13.5, 0, 2.5, MD, PD, WP, "CORRIDOR", 0.25, reverb="corridor", texel=0.045)
    R("lobby", 22.3, 13.7, 25.7, 26, 0, C, MD, PD, ML, "ELEVATOR_LOBBY", 0.5, walls={"N": MD}, open=dict(S=ALL), reverb="hall_hard", texel=0.045)
    R("car", 20.25, 20.25, 22.0, 22.25, 0, 2.4, "rubber_floor", SB, SB, "ELEVATOR_LOBBY", 0.55, reverb="room_small", thick=0.08, texel=0.045, gap=False)
    R("security", 15.3, 20.2, 18.2, 25.7, 0, 2.7, CD, CT, PG, "SECURITY_ROOM", 0.25, reverb="room_small")
    R("mw", 18.4, 13.7, 19.8, 25.7, 0, 2.7, CR, CC, CS, "MAINTENANCE_CORRIDOR", 0.3, reverb="corridor")
    R("riser_w", 20.0, 13.7, 22.1, 16.6, 0, 2.7, CR, CC, CS, "MAINTENANCE_CORRIDOR", 0.12, reverb="room_small", texel=0.08)
    R("me", 28.2, 13.7, 29.6, 25.7, 0, 2.7, CR, CC, CS, "MAINTENANCE_CORRIDOR", 0.25, reverb="corridor")
    R("riser_e", 25.9, 13.7, 28.0, 16.6, 0, 2.7, CR, CC, CS, "MAINTENANCE_CORRIDOR", 0.12, reverb="room_small", texel=0.08)
    R("wash", 29.8, 13.7, 32.7, 19.2, 0, 2.6, "tile_dark", PW, "tile_bath", "BATHROOM", 0.45, walls={"W": "terrazzo"}, reverb="tile_small", texel=0.05)
    R("stair_a", 15.3, 13.7, 18.2, 20.0, DN, T, CF, CC, CS, "STAIRWELL_A", 0.35, reverb="stair", texel=0.07)
    R("stair_b", 29.8, 19.4, 32.7, 25.7, DN, T, CF, CC, CS, "STAIRWELL_B", 0.3, reverb="stair", texel=0.07)
    # ---- upper floor
    R("board", 0, 28.1, 12.4, 36, U, T, CD, PD, WP, "BOARD_ROOM", 0.85, open=dict(W=ALL, S=ALL, E=ALL), reverb="room_soft")
    R("gal_w", 12.4, 28.1, 15, 36, U, T, CD, PW, PM, "MEZZANINE", 0.8, walls={"N": WP}, open=dict(W=ALL, E=ALL, S=ALL), reverb="hall_hard")
    R("ante", 0, 22.5, 15, 27.9, U, T, WF, PW, PM, "BOARD_LOUNGE", 0.8, walls={"S": WP}, open=dict(W=ALL, E=[(26, 27.9, U, T)]), reverb="room_soft", thick=0.1)
    R("gal_n", 15, 26, 33, 29.2, U, T, CD, PW, ML, "MEZZANINE", 0.7, open=dict(S=ALL, W=[(26, 27.9, U, T), (28.1, 29.2, U, T)], E=ALL, N=[(22.3, 25.7, U, U + C)]), thick=0.15, reverb="hall_hard")
    R("exec_rec", 33, 22.5, 39.4, 36, U, T, MD, PW, WP, "EXECUTIVE_RECEPTION", 0.7, walls={"N": PM}, open=dict(S=ALL, W=[(26, 36, U, T)]), reverb="room_medium", texel=0.05)
    R("exec_office", 39.6, 26.4, 48, 36, U, T, WF, PW, WP, "EXECUTIVE_OFFICE", 0.7, open=dict(E=ALL, S=ALL), reverb="room_soft")
    R("exec_back", 39.6, 22.5, 48, 26.2, U, T, CD, PW, PM, "PRIVATE_SUITE", 0.3, open=dict(E=ALL), reverb="room_soft")
    R("lobby_u", 22.3, 16.8, 25.7, 26, U, U + C, MD, PD, ML, "ELEVATOR_LOBBY", 0.35, walls={"N": WP}, open=dict(S=ALL), reverb="hall_hard")
    R("mw_u", 18.4, 13.7, 19.8, 25.7, U, U + 2.7, CR, CC, CS, "MAINTENANCE_CORRIDOR", 0.25, reverb="corridor", texel=0.07)
    R("me_u", 28.2, 13.7, 29.6, 25.7, U, U + 2.7, CR, CC, CS, "MAINTENANCE_CORRIDOR", 0.25, reverb="corridor", texel=0.07)
    R("elec", 20.0, 13.7, 28.0, 16.6, U, U + 2.9, CR, CC, CS, "ELECTRICAL_ROOM", 0.2, reverb="room_small", texel=0.07)
    R("mech", 15.3, 1.2, 32.7, 13.5, U, 7.9, CR, CC, CP, "MECHANICAL_AREA", 0.3, open=dict(N=[(16.5, 31.5, U + 0.6, 7.3)]), reverb="garage", texel=0.08)


def openings(k):
    P, D = passage, door; fire, wood = "steel_fire", "office_wood"
    # north row
    D(k, "z", 9.0, 2.1, w=1.0, h=2.3, depth=0.2, style=wood, rooms=("west_n", "conf_a"), open_=0.45)
    D(k, "z", 15.1, 1.9, depth=0.2, style=wood, rooms=("team", "west_n")); D(k, "x", 6.5, 19.6, depth=0.2, style=wood, rooms=("cor_n", "team"), open_=0.3)
    D(k, "z", 39.0, 4.9, w=1.0, h=2.3, depth=0.2, style=wood, rooms=("conf_b", "east_n"), flip=True)
    D(k, "z", 32.9, 3.2, depth=0.2, style=wood, rooms=("east_n", "office_4"))
    # offices in the south-west: the connecting door between two of them stands open
    D(k, "x", 27.0, 3.9, depth=0.2, style=wood, rooms=("office_2", "office_1"), open_=0.7); D(k, "x", 31.5, 3.9, depth=0.2, style=wood, rooms=("office_3", "office_2"))
    # print room: open on both long sides
    P(k, "z", 9.46, 15.4, 1.3, 0, 2.25, ("west", "print"), reach=0.1, reveal="metal_painted_grey"); P(k, "z", 13.24, 13.6, 1.3, 0, 2.25, ("print", "west"), reach=0.1, reveal="metal_painted_grey")
    # east side
    D(k, "x", 22.6, 39.2, depth=0.2, style=wood, rooms=("east", "pantry"), open_=0.35); P(k, "z", 37.5, 24.4, 1.4, 0, 2.3, ("cor_e", "pantry"), reveal=PW)
    # core, main floor
    D(k, "x", 9.15, 17.1, depth=0.3, style=fire, rooms=("cor_n", "server")); D(k, "z", 15.15, 11.6, depth=0.3, style=fire, rooms=("server", "west"), flip=True); D(k, "x", 13.6, 19.1, depth=0.2, style=fire, rooms=("mw", "server"), open_=0.2, hinge_left=False)
    D(k, "x", 9.15, 30.9, depth=0.3, style=fire, rooms=("cor_n", "archive"), open_=0.4); D(k, "z", 32.85, 11.4, depth=0.3, style=fire, rooms=("east", "archive")); D(k, "x", 13.6, 28.9, depth=0.2, style=fire, rooms=("me", "archive"))
    P(k, "x", 9.15, 24.0, 3.0, 0, 2.45, ("cor_n", "lobby_n"), reveal=SB); P(k, "x", 13.6, 24.0, 2.4, 0, 2.4, ("lobby", "lobby_n"), reveal=SB)
    D(k, "z", 15.15, 14.45, depth=0.3, style=fire, rooms=("stair_a", "west"), flip=True); D(k, "z", 18.3, 14.45, depth=0.2, style=fire, rooms=("mw", "stair_a"), hinge_left=False)
    D(k, "x", 25.85, 16.6, depth=0.3, style=wood, rooms=("recep_low", "security"), open_=0.25); D(k, "z", 18.3, 22.4, depth=0.2, style=fire, rooms=("mw", "security"))
    D(k, "x", 25.85, 19.1, depth=0.3, style=wood, rooms=("recep_low", "mw")); D(k, "x", 25.85, 28.9, depth=0.3, style=wood, rooms=("recep_low", "me"))
    D(k, "z", 19.9, 15.7, depth=0.2, style="garage_side", rooms=("mw", "riser_w"), open_=0.5); D(k, "z", 28.1, 15.7, depth=0.2, style="garage_side", rooms=("me", "riser_e"), flip=True)
    D(k, "z", 32.85, 17.9, depth=0.3, style="restroom", rooms=("east", "wash")); D(k, "z", 29.7, 17.0, depth=0.2, style="restroom", rooms=("me", "wash"))
    D(k, "z", 29.7, 20.15, depth=0.2, style=fire, rooms=("me", "stair_b"), hinge_left=False); D(k, "z", 32.85, 20.15, depth=0.3, style=fire, rooms=("stair_b", "east"), flip=True)
    k.opening("z", 22.15, 21.25, 1.1, 0, 2.15, reach=0.2, reveal=SB, kind="passage", rooms=["car", "lobby"])                       # the lift that stayed open
    # core, upper floor
    D(k, "z", 18.3, 14.45, y=U, depth=0.2, style=fire, rooms=("mw_u", "stair_a"), hinge_left=False); D(k, "z", 29.7, 20.15, y=U, depth=0.2, style=fire, rooms=("me_u", "stair_b"), hinge_left=False)          # the leaf lies along the end wall, never across the head of the stairs
    D(k, "x", 13.6, 19.1, y=U, depth=0.2, style=fire, rooms=("mw_u", "mech"), hinge_left=False); D(k, "x", 13.6, 28.9, y=U, depth=0.2, style=fire, rooms=("me_u", "mech"), open_=0.3)
    D(k, "x", 25.85, 19.1, y=U, depth=0.3, style=wood, rooms=("gal_n", "mw_u")); D(k, "x", 25.85, 28.9, y=U, depth=0.3, style=wood, rooms=("gal_n", "me_u"))
    D(k, "z", 19.9, 15.7, y=U, depth=0.2, style="garage_side", rooms=("mw_u", "elec")); D(k, "z", 28.1, 15.7, y=U, depth=0.2, style="garage_side", rooms=("me_u", "elec"), flip=True)
    D(k, "x", 16.7, 24.0, y=U, depth=0.2, style=wood, rooms=("lobby_u", "elec")); P(k, "x", 13.6, 24.0, 1.8, U, U + 2.3, ("elec", "mech"), reveal=CS)
    # shaft doors are narrower than their opening: beside a fixed steel panel the open leaf leaves 0.74 m of the 1.4 m corridor
    for d in k.ents["doors"]:
        if d["style"] != "garage_side": continue
        x, y, z = d["pos"]; e = 0.15; d["w"] -= e; s = 1 if x < 24 else -1; d["pos"] = [x, y, z + s * e / 2]          # hinge side stays where it is
        a, b = sorted((z - s * 0.5, z - s * (0.5 - e))); k.box("shaftpanels~", "metal_painted_grey", (x - 0.03, y, a), (x + 0.03, y + d["h"], b), b=0.002, solid=True)
    # upper floor rooms
    D(k, "x", 28.0, 8.6, y=U, w=1.0, h=2.4, depth=0.2, style="walnut", rooms=("board", "ante")); P(k, "x", 28.0, 13.7, 1.8, U, U + 2.5, ("ante", "gal_w"), reveal=WN)
    D(k, "z", 39.5, 29.0, y=U, w=1.1, h=2.4, depth=0.2, style="walnut", rooms=("exec_office", "exec_rec"), open_=0.3); D(k, "z", 39.5, 24.3, y=U, depth=0.2, style="walnut", rooms=("exec_back", "exec_rec")); D(k, "x", 26.3, 44.6, y=U, depth=0.2, style="walnut", rooms=("exec_office", "exec_back"), open_=0.5)


def facade(k):
    S = (0, 9, 15, 21, 27, 33, 39, 48); g = "facade~"
    # main floor, one line per storey side; heights follow the ceilings behind
    for a0, a1, y1 in ((0, 9, C), (9, 15, H), (15, 21, 2.8), (21, 33, C), (33, 48, C)): curtain(k, g, "x", 0.0, -1, a0, a1, 0, y1, wide=S)
    for a0, a1, y1 in ((0, 7.5, C), (7.5, 22.5, H), (22.5, 36, C)): curtain(k, g, "z", 0.0, -1, a0, a1, 0, y1, wide=(7.5, 22.5, 27.0, 31.5))
    for a0, a1, y1 in ((0, 22.5, C), (22.5, 26, 2.8), (26, 36, C)): curtain(k, g, "z", 48.0, 1, a0, a1, 0, y1, wide=(7.5, 22.5))
    curtain(k, g, "x", 36.0, 1, 0, 15, 0, C, wide=(7.5, 15)); curtain(k, g, "x", 36.0, 1, 15, 33, 0, T, transoms=(3.72,), wide=(15, 33)); curtain(k, g, "x", 36.0, 1, 33, 48, 0, C, wide=(33,))
    curtain(k, g, "z", 0.0, -1, 22.5, 36, U, T, wide=(28.0,)); curtain(k, g, "x", 36.0, 1, 0, 15, U, T, wide=(12.0,)); curtain(k, g, "x", 36.0, 1, 33, 48, U, T, wide=(39,)); curtain(k, g, "z", 48.0, 1, 22.5, 36, U, T, wide=(26.3,))
    for c, w, y1 in ((9.0, 0.2, C), (15.1, 0.2, 2.8), (21.0, 0.2, 2.8), (27.0, 0.2, C), (32.9, 0.2, C), (39.0, 0.2, C)): wall_end(k, g, "x", 0.0, c, 0, y1, w)
    for c, w in ((22.6, 0.2), (27.0, 0.2), (31.5, 0.2)): wall_end(k, g, "z", 0.0, c, 0, C, w)
    wall_end(k, g, "z", 0.0, 28.0, U, T, 0.2); wall_end(k, g, "x", 36.0, 39.5, U, T, 0.2, out=1); wall_end(k, g, "z", 48.0, 26.3, U, T, 0.2, out=1); wall_end(k, g, "z", 48.0, 22.6, 0, 2.8, 0.2, out=1)
    # plant louvres on the north side, outside air between the blades
    for i in range(22): y = U + 0.68 + i * 0.3; k.box("mech", "metal_painted_grey", (16.5, y, 1.02), (31.5, y + 0.02, 1.2), b=0.002, texel=0.12) if y < 7.25 else None
    for x in (16.5, 19.5, 22.5, 25.5, 28.5, 31.5): k.box("mech", "metal_painted_grey", (x - 0.04, U + 0.6, 1.0), (x + 0.04, 7.3, 1.24), b=0.002, texel=0.12)
    k.solid((16.4, U + 0.6, 1.0), (31.6, 7.3, 1.1), "metal", kind="louvre")


def partitions(k):
    P = partition
    P(k, "conf_a", "x", 7.5, 0, 8.9, doors=[dict(c=7.55, open=0.0)], frost="band", rooms=("west", "conf_a"))
    P(k, "meet2", "x", 6.6, 21.1, 26.9, h=2.7, doors=[dict(c=22.4, h=2.25, open=0.25, flip=True)], frost="none", rooms=("cor_n", "meet2"))
    P(k, "office_4", "x", 6.6, 27.1, 32.8, h=2.7, doors=[dict(c=28.0, h=2.25, flip=True)], frost="tall", rooms=("cor_n", "office_4"))
    P(k, "conf_b", "x", 7.5, 39.1, 48, doors=[dict(c=46.2)], frost="lines", rooms=("east", "conf_b"))
    P(k, "office_1", "z", 5.2, 22.6, 26.9, doors=[dict(c=26.1, open=0.2, flip=True)], frost="band", rooms=("cor_sw", "office_1"))
    P(k, "office_2", "z", 5.2, 27.1, 31.4, doors=[dict(c=27.9, flip=True)], frost="tall", rooms=("cor_sw", "office_2"))
    P(k, "office_3", "z", 5.2, 31.6, 36, doors=[dict(c=32.4, open=0.22, flip=True)], frost="band", rooms=("cor_sw", "office_3"))
    P(k, "meet1", "x", 29.2, 7.5, 15, doors=[dict(c=8.7, open=0.35, flip=True)], frost="band", rooms=("hub", "meet1")); P(k, "meet1", "z", 7.5, 29.2, 36, frost="lines", rooms=("cor_sw", "meet1"))
    P(k, "meet1", "z", 15, 29.2, 36, frost="none", rooms=("meet1", "recep"), doors=[dict(c=30.4)])
    P(k, "lounge", "z", 33, 29.2, 36, frost="band", rooms=("lounge", "recep"))
    P(k, "meet3", "z", 37.5, 12.6, 16.8, doors=[dict(c=15.9, open=0.2)], frost="none", rooms=("east", "meet3")); P(k, "meet3", "z", 42.0, 12.6, 16.8, frost="lines", rooms=("meet3", "east"))
    P(k, "meet3", "x", 12.6, 37.5, 42.0, frost="none", rooms=("east", "meet3")); P(k, "meet3", "x", 16.8, 37.5, 42.0, frost="lines", rooms=("meet3", "east"))
    P(k, "board", "z", 12.4, 28.1, 36, y0=U, h=T - U, doors=[dict(c=29.0, h=2.4), dict(c=34.8, h=2.4, open=0.3)], frost="tall", rooms=("board", "gal_w"))
    P(k, "lobby_n", "x", 9.15, 22.5, 25.5, h=2.45, doors=[dict(c=24.0, w=1.0, h=2.15, open=0.0)], frost="tall", module=0.9, rooms=("cor_n", "lobby_n"))
    # corner posts of the glass box
    for x in (37.5, 42.0):
        for z in (12.6, 16.8): k.box("meet3", "steel_black", (x - 0.03, 0, z - 0.03), (x + 0.03, C, z + 0.03), b=0.002, skip="-y+y", solid=True)
    k.box("print", "steel_black", (9.4, 2.88, 12.4), (13.3, 2.92, 16.6), b=0.003, solid=True)
    for ax, at, s, a, b in (("x", 12.4, -1, 9.4, 13.3), ("x", 16.6, 1, 9.4, 13.3), ("z", 9.4, -1, 12.4, 16.6), ("z", 13.3, 1, 12.4, 16.6)): k.face("print", "wood_oak_desk", ax, at, s, a, b, 0, 2.88, thick=0.06, gap=True, grain="y")


def mezzanine(k):
    """Slab edge, balustrades and the folded steel stair of the reception."""
    for a, b in ((15.0, 23.4), (24.88, 33.0)): balustrade(k, "gal_n", "x", 29.2, a, b, U)
    balustrade(k, "gal_w", "z", 15.0, 29.2, 36, U); balustrade(k, "exec_rec", "z", 33.0, 29.2, 36, U)
    # landing and flight
    k.box("stairs_open", "steel_black", (23.4, U - 0.22, 29.2), (24.88, U, 30.9), b=0.004, solid=True, mats={"+y": WN}, texel=0.05)
    stair(k, "stairs_open", "x", 31.6, -1, 29.4, 30.9, 0.0, 25, th=0.09, mat="steel_black", tread=WN)
    for z in (29.36, 30.94): bars(k, "recep~", (31.5, 0.17, z), (24.88, U, z), h=0.98, step=0.16, rail=0.02, mat="steel_black", rail_mat=SB) if z > 30 else None
    bars(k, "recep~", (23.42, U, 30.94), (24.88, U, 30.94), h=1.03, step=0.16, mat="steel_black", rail_mat=SB); bars(k, "recep~", (23.42, U, 29.3), (23.42, U, 30.9), h=1.03, step=0.16, mat="steel_black", rail_mat=SB)
    bars(k, "recep~", (31.5, 0.17, 29.36), (24.88, U, 29.36), h=0.98, step=0.16, rail=0.02, mat="steel_black", rail_mat=SB, solid=False)


def stairwell(k, g, x0, z0, below):
    """Dog-leg stair: landing on the north side, half landing on the south side, one more flight down to a locked door."""
    xa, xb, xm = x0, x0 + 2.9, x0 + 1.45; w = 0.1; zl, zh = z0 + 1.5, z0 + 4.86
    k.box(g, CS, (xm - w, DN - 0.2, zl), (xm + w, T, zh), skip="-y+y", solid=True, occlude=True, texel=0.08)
    stair(k, g, "z", zl, 1, xa, xm - w, 0.0, 13, th=0.18, mat=CS, skip_caps=(-1,)); stair(k, g, "z", zh, -1, xm + w, xb, 2.21, 12, th=0.18, mat=CS, skip_caps=(1,)); stair(k, g, "z", zh, -1, xm + w, xb, DN, 12, th=0.18, mat=CS, skip_caps=(1,))
    k.box(g, CS, (xa, 2.01, zh), (xb, 2.21, z0 + 6.3), skip="-x+x+z", solid=True, mats={"+y": CF}, texel=0.08)
    for y, zz in ((0.0, z0 + 1.78), (U, z0 + 1.78)): k.box(g, CS, (xa, y - 0.2, z0), (xm - w, y, zl), skip="-x-z", solid=True, mats={"+y": CF}, texel=0.08); k.box(g, CS, (xm - w, y - 0.2, z0), (xb, y, zz), skip="+x-z", solid=True, mats={"+y": CF}, texel=0.08)
    k.box(g, CS, (xa, DN, zh - 0.12), (xm - w, 0.9, zh), skip="-x-y+x", solid=True, texel=0.08); k.box(g, CS, (xa, 0.4, zl + 2.0), (xm - w, 0.41, zh), b=0, skip="-x+x", texel=0.1)
    bars(k, g + "~", (xa + 0.02, U, zl), (xm - w, U, zl), h=1.0)
    for a, b in (((xa + 0.06, 0.95, zl), (xa + 0.06, 3.0, zh - 0.05)), ((xb - 0.06, 3.16, zh), (xb - 0.06, U + 0.95, z0 + 1.9)), ((xb - 0.06, DN + 0.95, zh), (xb - 0.06, 0.95, z0 + 1.9))): k.tube(g + "~", SB, [a, b], 0.019, 10)
    k.ent("locked", pos=[x0 + 0.72, DN, z0 + 6.28], yaw=0, w=1.0, h=2.05, style="steel_fire", why=below)


def structure(k):
    # columns behind the glass and inside the wings, beams and services only where the ceiling is open
    for x, z in ((1.0, 11.25), (1.0, 18.75), (8.0, 11.25), (8.0, 18.75)): column(k, "west", x, z, 0, H, turn=True)
    column(k, "west_n", 11.25, 1.0, 0, H); column(k, "conf_a", 3.75, 1.0, 0, C); column(k, "conf_a", 1.0, 3.75, 0, C, turn=True)
    column(k, "office_1", 1.0, 25.4, 0, C, turn=True); column(k, "office_3", 3.75, 35.0, 0, C); column(k, "meet1", 11.25, 35.0, 0, C)
    for x in (18.75, 29.25): column(k, "recep", x, 35.0, 0, T, s=0.40)
    for x in (36.75, 44.25): column(k, "lounge", x, 35.0, 0, C); column(k, "exec_rec" if x < 39 else "exec_office", x, 35.0, U, T)
    for z in (11.25, 18.75): column(k, "east", 47.0, z, 0, C, turn=True); column(k, "east", 40.0, z, 0, C, turn=True)
    column(k, "conf_b", 44.25, 1.0, 0, C); column(k, "lounge", 47.0, 28.0, 0, C, turn=True); column(k, "east_n", 36.75, 1.0, 0, C)
    column(k, "board", 1.0, 33.75, U, T, turn=True); column(k, "board", 8.25, 35.0, U, T); column(k, "ante", 1.0, 25.4, U, T, turn=True)
    for z in (11.25, 18.75): beam(k, "west", "x", z, 0.02, 15, H)
    for x in (4.5, 11.25): beam(k, "west", "z", x, 7.5, 22.5, H, h=0.3, w=0.16)
    beam(k, "west_n", "x", 3.75, 9.1, 15, H); k.box("west", PW, (0, C, 7.38), (15, H, 7.5), b=0.003, skip="-x+x+y", texel=0.1)


def build(k):
    for f in (rooms, openings, facade, partitions, mezzanine, structure): f(k)
    stairwell(k, "stair_a", 15.3, 13.7, "37"); stairwell(k, "stair_b", 29.8, 19.4, "37")
