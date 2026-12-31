"""WARD 17, shell: rooms, openings, doors, glazing, stairs, facades. Plan and reasons: docs/maps/ward17_plan.md
x east 0..58, z south -7..31. Ground floor 0.0, ward floor +3.4, basement -3.4. Partitions 0.2 m, outer walls 0.3 m."""
from archparts import *
from ward17_parts import *

U, B = 3.4, -3.4
WG, WW, GP, OLD, TW = "wall_ward_green", "wall_ward_white", "wall_ward_green_plain", "plaster_old", "tile_ward"
VF, TF, TZ, CR = "w17_vinyl", "tile_ward_floor", "w17_terrazzo", "concrete_floor_rough"
CT, CW, CC, CS = "ceiling_tile_old", "ceiling_ward", "concrete_ceiling", "concrete_smooth"
N_ = "ROOM_WARD17_"
SA, SB = (8.4, 11.2), (46.8, 49.6)          # stair volumes, x range; both z 16.7..22.3


def rooms(k):
    def R(i, x0, z0, x1, z1, y0, h, fl, ce, wa, nm, light=0.4, rv="room_medium", tx=0.066, **kw): return k.room(i, x0, z0, x1, z1, y0, y0 + h, fl, ce, wa, name=N_ + nm, light=light, reverb=rv, texel=tx, gap=False, **kw)
    # ---- ground floor: entrance wing
    R("emerg", 14.0, 2.6, 19.8, 13.7, 0, 2.9, TZ, CT, WG, "EMERGENCY_ENTRANCE", 0.5, "tile", 0.06)
    R("hall", 20.0, 2.6, 34.4, 8.8, 0, 4.2, TZ, CC, WW, "WAITING_AREA", 0.45, "room_large", 0.055, open={"S": [(20.0, 34.4, 0, 2.75)]})
    R("aisle", 20.0, 8.8, 34.4, 14.3, 0, 2.75, TZ, CT, WG, "WAITING_AREA", 0.45, "room_large", 0.055, open={"N": True})
    R("recept", 34.6, 3.4, 40.2, 8.6, 0, 2.7, VF, CT, WW, "RECEPTION", 0.45, "room_small")
    # ---- ground floor: north rooms
    R("exam1", 0.3, 8.9, 6.9, 13.7, 0, 2.6, VF, CT, WG, "EXAMINATION_1", 0.3, "room_small")
    R("exam2", 7.1, 8.9, 13.8, 13.7, 0, 2.6, VF, CT, WG, "EXAMINATION_2", 0.4, "room_small")
    R("admin", 34.6, 8.9, 43.0, 13.7, 0, 2.6, VF, CT, WW, "ADMINISTRATION", 0.35, "room_soft")
    R("staff", 43.2, 8.9, 50.2, 13.7, 0, 2.6, VF, CT, WW, "STAFF_ROOM", 0.5, "room_soft")
    R("records", 50.4, 8.9, 57.7, 13.7, 0, 2.6, VF, CT, WW, "RECORDS", 0.25, "room_soft")
    # ---- main corridor in three lengths; the middle one steps 0.6 m to the south
    R("mc1", 0.3, 13.9, 19.9, 16.5, 0, 2.45, VF, CT, WG, "MAIN_CORRIDOR", 0.45, "corridor", 0.06)
    R("mc2", 20.1, 14.5, 34.4, 17.1, 0, 2.45, VF, CT, WG, "MAIN_CORRIDOR", 0.45, "corridor", 0.06)
    R("mc3", 34.6, 13.9, 57.7, 16.5, 0, 2.45, VF, CT, WG, "MAIN_CORRIDOR", 0.3, "corridor", 0.06)
    # ---- ground floor: core
    R("exam3", 0.3, 16.7, 8.2, 22.3, 0, 2.7, VF, CW, WG, "EXAMINATION_3", 0.45, "room_small")
    R("lobby", 11.4, 16.7, 17.2, 19.9, 0, 2.7, TZ, CT, WG, "ELEVATOR_LOBBY", 0.35, "tile", 0.06)
    R("lobx", 11.4, 20.1, 12.8, 22.3, 0, 2.35, TZ, CW, WG, "SERVICE_CORRIDOR", 0.2, "corridor", 0.07, probe=False)
    R("sluice", 17.4, 16.7, 19.9, 22.3, 0, 2.5, TF, CW, TW, "SLUICE", 0.2, "tile", 0.085)
    R("pharm", 20.1, 17.3, 28.6, 22.3, 0, 2.7, VF, CT, WW, "PHARMACY", 0.45, "room_small")
    R("wc", 28.8, 17.3, 34.4, 22.3, 0, 2.5, TF, CW, TW, "BATHROOM", 0.35, "tile")
    R("link", 34.6, 16.7, 36.4, 22.3, 0, 2.35, VF, CT, WG, "SERVICE_CORRIDOR", 0.2, "corridor", 0.085)
    R("xctl", 36.6, 16.7, 40.6, 22.3, 0, 2.6, VF, CT, WW, "RADIOLOGY_CONTROL", 0.3, "room_small")
    R("xray", 40.8, 16.7, 46.6, 22.3, 0, 2.8, VF, CW, GP, "RADIOLOGY", 0.25, "room_small")
    R("linen", 49.8, 16.7, 57.7, 22.3, 0, 2.7, TF, CW, TW, "LINEN", 0.3, "tile", 0.06)
    for i, a, b, l in (("sc1", 0.3, 19.9, 0.25), ("sc2", 20.1, 41.9, 0.2), ("sc3", 42.1, 57.7, 0.25)): R(i, a, 22.5, b, 24.2, 0, 2.35, VF, CW, WG, "SERVICE_CORRIDOR", l, "corridor", 0.06)
    # ---- ward floor
    R("wardA", 0.3, 8.9, 12.4, 13.7, U, 2.75, VF, CW, WG, "WARD_A", 0.35, "room_medium", 0.06)
    R("medst", 12.6, 8.9, 19.9, 13.7, U, 2.6, VF, CT, WW, "MEDICAL_STORAGE", 0.3, "room_soft")
    R("wardB", 20.1, 8.9, 33.0, 13.7, U, 2.75, VF, CW, WG, "WARD_B", 0.4, "room_medium", 0.06)
    R("iso", 33.2, 8.9, 38.6, 13.7, U, 2.75, VF, CW, TW, "ISOLATION", 0.35, "tile")
    R("bath", 38.8, 8.9, 44.2, 13.7, U, 2.5, TF, CW, TW, "BATHROOM", 0.35, "tile")
    R("duty", 44.4, 8.9, 49.6, 13.7, U, 2.6, VF, CT, WW, "DUTY_ROOM", 0.3, "room_soft")
    R("scrub", 49.8, 8.9, 57.7, 13.7, U, 2.7, "w17_vinyl_theatre", CW, TW, "SCRUB_ROOM", 0.45, "tile")
    R("uc1", 0.3, 13.9, 17.2, 16.5, U, 2.45, VF, CT, WG, "CORRIDOR_UPPER", 0.3, "corridor", 0.06)
    R("uc2", 17.4, 13.9, 33.6, 16.5, U, 2.45, VF, CT, WG, "CORRIDOR_UPPER", 0.45, "corridor", 0.06)
    R("uc3", 33.8, 13.9, 49.6, 16.5, U, 2.45, VF, CT, WG, "CORRIDOR_UPPER", 0.3, "corridor", 0.06)
    R("prep", 49.8, 13.9, 57.7, 16.5, U, 2.6, "w17_vinyl_theatre", CW, TW, "THEATRE_LOBBY", 0.4, "tile", 0.06)
    R("wcu", 0.3, 16.7, 8.2, 22.3, U, 2.5, TF, CW, TW, "BATHROOM", 0.3, "tile")
    R("lobu", 11.4, 16.7, 17.2, 19.9, U, 2.7, TZ, CT, WG, "ELEVATOR_LOBBY", 0.35, "tile", 0.06)
    R("lobux", 11.4, 20.1, 12.8, 22.3, U, 2.35, TZ, CW, WG, "SERVICE_CORRIDOR", 0.2, "corridor", 0.07, probe=False)
    R("wardC", 17.4, 16.7, 26.2, 22.3, U, 2.75, VF, CW, WG, "WARD_C", 0.35, "room_medium", 0.06)
    R("nurse", 26.4, 16.7, 33.6, 22.3, U, 2.6, VF, CT, WW, "NURSING_STATION", 0.6, "room_soft", 0.06)
    R("wardD", 33.8, 16.7, 46.6, 22.3, U, 2.75, VF, CW, WG, "WARD_D", 0.3, "room_medium", 0.06)
    R("theatre", 49.8, 16.7, 57.7, 24.2, U, 3.0, "w17_vinyl_theatre", CW, TW, "OPERATING_THEATRE", 0.55, "tile", 0.055)
    for i, a, b in (("ver1", 0.3, 17.2), ("ver2", 17.4, 33.6), ("ver3", 33.8, 49.6)): R(i, a, 22.5, b, 24.2, U, 2.6, TZ, CW, WG, "VERANDA", 0.4, "corridor", 0.065)
    # ---- basement
    R("bc1", 8.4, 14.1, 29.9, 16.5, B, 2.4, CR, CC, OLD, "BASEMENT_CORRIDOR", 0.2, "corridor", 0.085)
    R("bc2", 30.1, 14.1, 49.6, 16.5, B, 2.4, CR, CC, OLD, "BASEMENT_CORRIDOR", 0.2, "corridor", 0.085)
    R("store", 11.4, 16.7, 20.0, 24.2, B, 2.9, CR, CC, OLD, "BASEMENT_STORE", 0.15, "room_medium", 0.09)
    R("boiler", 20.2, 16.7, 32.0, 24.2, B, 3.1, CR, CC, OLD, "BOILER_ROOM", 0.25, "garage", 0.085)
    R("shop", 32.2, 16.7, 40.0, 24.2, B, 2.9, CR, CC, OLD, "BASEMENT_MAINTENANCE", 0.35, "garage", 0.085)
    R("elec", 40.2, 16.7, 46.6, 24.2, B, 2.9, CR, CC, OLD, "ELECTRICAL", 0.2, "room_medium", 0.09)
    R("tank", 21.0, 9.2, 33.0, 13.9, B, 2.9, CR, CC, OLD, "PLANT_ROOM", 0.2, "garage", 0.09)
    # ---- stairs: one volume, three storeys, so every floor has its own light, probe and name
    for s, (x0, x1), nm in (("sa", SA, "STAIRWELL_A"), ("sb", SB, "STAIRWELL_B")):
        for j, y, h in ((0, B, 3.4), (1, 0.0, 3.4), (2, U, 2.9)): R(f"{s}{j}", x0, 16.7, x1, 22.3, y, h, TZ if j == 0 else None, CW if j == 2 else None, WW, nm, 0.35, "stairwell", 0.065)


def zone(k, i, x0, z0, x1, z1, y, mat, nm, light=0.25, probe=False, **m): k.rooms[i] = dict(id=i, x0=x0, z0=z0, x1=x1, z1=z1, y0=y, y1=y + 5, floor=mat, ceil=None, ext=True, fh=[], ch=[], meta=dict(reverb="exterior", name=N_ + nm, light=light, probe_ext=probe, **m))


def openings(k):
    D, P = dr, passage
    # ---- entrances
    dd(k, "z", 13.85, 5.6, ("emerg", "fore1"), w=1.9, depth=0.3, open_=0.55); k.box("emerg", "metal_painted_white", (13.7, 2.52, 4.0), (14.0, 2.6, 7.2), b=0.003)
    dd(k, "x", 2.45, 27.2, ("hall", "fore2"), w=1.8, depth=0.3, open_=0.0)
    P(k, "z", 19.9, 6.2, 2.0, 0, 2.35, ("emerg", "hall")); D(k, "x", 13.8, 17.4, ("emerg", "mc1"), w=1.7, style="hospital_double", open_=0.75)
    # ---- main corridor: fire doors held open on magnets, waiting hall arcade
    dd(k, "z", 20.0, 15.5, ("mc1", "mc2"), w=1.7, open_=0.92, flip=True); dd(k, "z", 34.5, 15.5, ("mc2", "mc3"), w=1.7, open_=0.35)
    for c in (23.4, 26.8, 30.2): P(k, "x", 14.4, c, 2.7, 0, 2.35, ("aisle", "mc2"))
    D(k, "z", 0.15, 15.2, ("mc1", "west"), w=1.1, style="steel_fire", depth=0.3, flip=False); D(k, "z", 57.85, 15.2, ("mc3", "yardE"), w=1.1, style="steel_fire", depth=0.3, flip=True)
    # ---- north rooms
    D(k, "x", 13.8, 5.8, ("exam1", "mc1"), open_=0.0); D(k, "x", 13.8, 8.6, ("exam2", "mc1"), open_=0.3, hinge_left=False); D(k, "z", 7.0, 10.3, ("exam1", "exam2"), open_=0.6); D(k, "z", 13.9, 11.9, ("exam2", "emerg"), open_=0.0)
    D(k, "z", 34.5, 4.1, ("hall", "recept"), w=0.9, style="office_wood"); D(k, "x", 8.75, 38.9, ("recept", "admin"), style="office_wood", depth=0.3, open_=0.5); D(k, "z", 34.5, 10.4, ("aisle", "admin"), style="office_wood")
    D(k, "x", 13.8, 41.8, ("admin", "mc3"), style="office_wood", open_=0.25); D(k, "x", 13.8, 44.6, ("staff", "mc3"), open_=0.4); D(k, "z", 50.3, 10.1, ("staff", "records")); D(k, "x", 13.8, 51.35, ("records", "mc3"), open_=0.15)
    # ---- core, ground
    D(k, "x", 16.6, 6.9, ("exam3", "mc1"), w=1.1, open_=0.45); D(k, "x", 22.4, 1.6, ("exam3", "sc1"))
    P(k, "x", 16.6, 14.3, 4.6, 0, 2.35, ("lobby", "mc1")); P(k, "x", 20.0, 12.1, 1.1, 0, 2.15, ("lobby", "lobx")); D(k, "x", 22.4, 12.1, ("lobx", "sc1"), open_=0.5)
    D(k, "x", 16.6, 18.7, ("sluice", "mc1"), style="restroom", hinge_left=False); D(k, "x", 22.4, 18.7, ("sluice", "sc1"), open_=0.35)
    D(k, "x", 17.2, 27.7, ("pharm", "mc2"), open_=0.2); D(k, "x", 22.4, 21.3, ("pharm", "sc2"), style="steel_fire", hinge_left=False)
    D(k, "x", 17.2, 30.0, ("wc", "mc2"), style="restroom", open_=0.0); D(k, "x", 22.4, 33.4, ("wc", "sc2"), style="restroom")
    P(k, "x", 16.6, 35.5, 1.5, 0, 2.2, ("link", "mc3")); P(k, "x", 22.4, 35.5, 1.5, 0, 2.2, ("link", "sc2"))
    D(k, "x", 16.6, 37.6, ("xctl", "mc3"), open_=0.0); D(k, "z", 40.7, 21.4, ("xctl", "xray"), open_=0.7); D(k, "x", 16.6, 44.4, ("xray", "mc3"), w=1.2, open_=0.3); D(k, "x", 22.4, 45.6, ("xray", "sc3"))
    D(k, "x", 16.6, 55.8, ("linen", "mc3")); dd(k, "x", 22.4, 52.2, ("linen", "sc3"), w=1.6, open_=0.4)
    D(k, "z", 20.0, 23.35, ("sc1", "sc2"), w=1.1, style="steel_fire", open_=0.7); D(k, "z", 42.0, 23.35, ("sc2", "sc3"), w=1.1, style="steel_fire", open_=0.0); dd(k, "x", 24.35, 48.4, ("sc3", "yard"), w=1.7, depth=0.3, open_=0.0)
    # ---- ward floor
    D(k, "x", 13.8, 2.6, ("wardA", "uc1"), y=U, w=1.1, open_=0.55); D(k, "x", 13.8, 10.9, ("wardA", "uc1"), y=U, w=1.1); D(k, "z", 12.5, 9.9, ("wardA", "medst"), y=U, style="steel_fire"); D(k, "x", 13.8, 15.4, ("medst", "uc1"), y=U, open_=0.35, style="steel_fire")
    dd(k, "z", 17.3, 15.2, ("uc1", "uc2"), y=U, w=1.7, open_=0.9); dd(k, "z", 33.7, 15.2, ("uc2", "uc3"), y=U, w=1.7, open_=0.9, flip=True); dd(k, "z", 49.7, 15.2, ("uc3", "prep"), y=U, w=1.7, open_=0.0)
    D(k, "x", 13.8, 21.2, ("wardB", "uc2"), y=U, w=1.1, open_=0.8); D(k, "x", 13.8, 31.9, ("wardB", "uc2"), y=U, w=1.1, open_=0.0, hinge_left=False); D(k, "z", 33.1, 10.0, ("wardB", "iso"), y=U)
    D(k, "x", 13.8, 37.6, ("iso", "uc3"), y=U, w=1.1, open_=0.2); D(k, "x", 13.8, 40.2, ("bath", "uc3"), y=U, style="restroom", open_=0.6); D(k, "x", 13.8, 46.2, ("duty", "uc3"), y=U, open_=0.0); D(k, "z", 44.3, 10.2, ("bath", "duty"), y=U, style="restroom")
    D(k, "x", 13.8, 51.4, ("scrub", "prep"), y=U, w=1.1, open_=0.6); D(k, "x", 13.8, 56.4, ("scrub", "prep"), y=U); dd(k, "x", 16.6, 53.4, ("prep", "theatre"), y=U, w=1.7, open_=0.3); D(k, "z", 49.7, 23.35, ("ver3", "theatre"), y=U, w=1.1, open_=0.0)
    D(k, "x", 16.6, 2.4, ("wcu", "uc1"), y=U, style="restroom", open_=0.4); D(k, "x", 22.4, 5.4, ("wcu", "ver1"), y=U, style="restroom")
    P(k, "x", 16.6, 14.3, 4.6, U, U + 2.35, ("lobu", "uc1")); P(k, "x", 20.0, 12.1, 1.1, U, U + 2.15, ("lobu", "lobux")); D(k, "x", 22.4, 12.1, ("lobux", "ver1"), y=U, open_=0.6)
    D(k, "x", 16.6, 18.6, ("wardC", "uc2"), y=U, w=1.1, open_=0.5); dd(k, "x", 22.4, 24.6, ("wardC", "ver2"), y=U, w=1.6, open_=0.3)
    D(k, "x", 16.6, 31.95, ("nurse", "uc2"), y=U, open_=0.35); D(k, "x", 22.4, 32.6, ("nurse", "ver2"), y=U); D(k, "z", 26.3, 21.2, ("wardC", "nurse"), y=U, open_=0.0); D(k, "z", 33.7, 21.5, ("nurse", "wardD"), y=U, open_=0.5, hinge_left=False)
    D(k, "x", 16.6, 35.2, ("wardD", "uc3"), y=U, w=1.1, open_=0.0); D(k, "x", 16.6, 45.4, ("wardD", "uc3"), y=U, w=1.1, open_=0.5); dd(k, "x", 22.4, 40.2, ("wardD", "ver3"), y=U, w=1.6, open_=0.3)
    for x, a, b in ((17.3, "ver1", "ver2"), (33.7, "ver2", "ver3")): P(k, "z", x, 23.35, 1.35, U, U + 2.2, (a, b))
    # ---- stairs: steel doors to the corridors, an open arch between stair A and the lift lobby. Where there is a second way out of
    # the landing the leaf hangs on the other side, otherwise it stands open in front of that way
    for y, a, b, oa, ob in ((B, "bc1", "bc2", 0.5, 0.0), (0.0, "mc1", "mc3", 0.0, 0.6), (U, "uc1", "uc3", 0.35, 0.0)):
        j = {B: 0, 0.0: 1, U: 2}[y]; w = 1.0 if j == 1 else 1.2; D(k, "x", 16.6, 9.8, (f"sa{j}", a), y=y, w=w, style="steel_fire", open_=oa, hinge_left=j == 0); D(k, "x", 16.6, 48.2, (f"sb{j}", b), y=y, w=w, style="steel_fire", open_=ob, hinge_left=j == 0)
    P(k, "z", 11.3, 17.45, 1.05, 0, 2.15, ("sa1", "lobby")); P(k, "z", 11.3, 17.45, 1.05, U, U + 2.15, ("sa2", "lobu")); D(k, "z", 49.7, 17.45, ("sb1", "linen"), w=0.95)
    # ---- basement
    S = "garage_side"
    D(k, "z", 30.0, 15.3, ("bc1", "bc2"), y=B, w=1.3, style="steel_fire", open_=0.6); D(k, "x", 16.6, 13.4, ("store", "bc1"), y=B, w=1.2, style=S, open_=0.35); D(k, "z", 20.1, 19.4, ("store", "boiler"), y=B, style=S)
    D(k, "x", 16.6, 25.6, ("boiler", "bc1"), y=B, w=1.3, style="steel_fire", open_=0.5); D(k, "z", 32.1, 22.8, ("boiler", "shop"), y=B, style=S, open_=0.5); D(k, "x", 16.6, 36.2, ("shop", "bc2"), y=B, w=1.2, style=S)
    D(k, "z", 40.1, 18.6, ("shop", "elec"), y=B, style=S, open_=0.3); D(k, "x", 16.6, 43.6, ("elec", "bc2"), y=B, style=S); D(k, "x", 14.0, 23.0, ("tank", "bc1"), y=B, style=S, open_=0.4); D(k, "x", 14.0, 31.4, ("tank", "bc2"), y=B, style=S)


    for o in k.openings:
        if any(r[:2] in ("sa", "sb") for r in o["meta"]["rooms"]): o["floor"] = TZ          # the upper stair volumes have no floor of their own


def glass(k):
    W, C = window, screen
    # waiting hall: glazed front with the main doors, clerestory on two sides
    for c, w, n in ((23.0, 4.8, 4), (31.4, 4.8, 4)): W(k, "hall", "x", 2.45, c, w, 0.45, 2.6, n, "fore2", -1, dawn=2.6, transoms=(1.9,))
    W(k, "hall", "x", 2.45, 27.2, 13.2, 3.05, 3.95, 10, "sky", -1, dawn=3.2, sill=False); W(k, "hall", "z", 34.55, 6.0, 4.6, 3.35, 3.95, 4, "sky", 1, dawn=2.0, sill=False)
    W(k, "emerg", "x", 2.45, 17.0, 3.6, 1.0, 2.5, 3, "fore2", -1, dawn=2.0); W(k, "recept", "x", 3.25, 37.4, 3.6, 1.1, 2.4, 3, "fore2", -1, dawn=2.0)
    W(k, "recept", "z", 40.35, 6.0, 3.2, 1.1, 2.4, 3, "fore3", 1, dawn=2.0)
    # ribbon windows of the ward block, north
    for i, c, w, n in (("exam1", 3.6, 5.4, 4), ("exam2", 10.4, 5.4, 4), ("staff", 46.7, 5.4, 4)): W(k, i, "x", 8.75, c, w, 1.05, 2.3, n, "sky", -1, dawn=2.4)
    W(k, "admin", "x", 8.75, 41.75, 1.8, 1.05, 2.3, 2, "sky", -1, dawn=2.4); W(k, "records", "x", 8.75, 54.0, 5.4, 1.75, 2.35, 4, "sky", -1, dawn=2.0)
    y0, y1 = U + 0.9, U + 2.35
    for i, c, w, n in (("wardA", 6.35, 11.4, 9), ("wardB", 26.55, 12.0, 9), ("iso", 35.9, 4.2, 3), ("duty", 47.0, 4.0, 3)): W(k, i, "x", 8.75, c, w, y0, y1, n, "sky", -1, dawn=2.6, transoms=(U + 1.95,))
    for i, c, w, n in (("medst", 16.2, 5.4, 4), ("bath", 41.5, 3.6, 3), ("scrub", 53.7, 6.0, 5)): W(k, i, "x", 8.75, c, w, U + 1.45, y1, n, "sky", -1, kind="frosted", dawn=2.2)
    # south: strip above the service corridor, tall veranda glazing, high band in the theatre
    for i, c, w, n in (("sc1", 10.1, 18.0, 12), ("sc2", 31.0, 20.4, 14), ("sc3", 44.6, 4.0, 3), ("sc3", 53.8, 6.4, 5)): W(k, i, "x", 24.35, c, w, 1.35, 2.05, n, "garden", 1, dawn=2.0)
    for i, c, w, n in (("ver1", 8.75, 16.4, 11), ("ver2", 25.5, 15.6, 10), ("ver3", 41.7, 15.2, 10)): W(k, i, "x", 24.35, c, w, U + 0.35, U + 2.4, n, "garden", 1, dawn=3.0, transoms=(U + 0.95,))
    W(k, "theatre", "x", 24.35, 53.75, 6.0, U + 1.9, U + 2.7, 5, "garden", 1, kind="frosted", dawn=2.4)
    W(k, "wcu", "z", 0.15, 19.5, 3.6, U + 1.5, U + 2.2, 3, "west", -1, kind="frosted", dawn=2.0); W(k, "exam3", "z", 0.15, 19.6, 3.6, 1.45, 2.25, 3, "west", -1, kind="frosted", dawn=1.6)
    # ---- inside: hatches and observation windows
    C(k, "wired", "aisle", "x", 14.4, 33.05, 1.3, 1.0, 2.3, 1, ("aisle", "mc2"))
    C(k, "frosted", "exam1", "x", 13.8, 3.0, 3.0, 1.15, 2.2, 3, ("exam1", "mc1")); C(k, "frosted", "exam3", "x", 16.6, 3.3, 3.6, 1.15, 2.2, 3, ("exam3", "mc1")); C(k, "wired", "exam2", "z", 13.9, 9.9, 1.4, 1.1, 2.2, 1, ("exam2", "emerg"))
    C(k, "clear", "xctl", "z", 40.7, 18.6, 2.4, 1.0, 2.1, 1, ("xctl", "xray"), frame="steel_scratched"); C(k, "frosted", "staff", "x", 13.8, 47.6, 2.6, 1.3, 2.2, 2, ("staff", "mc3"))
    C(k, "wired", "admin", "x", 13.8, 38.0, 4.2, 1.1, 2.2, 3, ("admin", "mc3"))
    C(k, "wired", "wardA", "x", 13.8, 6.8, 4.8, U + 1.1, U + 2.2, 4, ("wardA", "uc1")); C(k, "wired", "wardB", "x", 13.8, 26.6, 7.2, U + 1.1, U + 2.2, 6, ("wardB", "uc2")); C(k, "frosted", "iso", "x", 13.8, 35.2, 2.4, U + 1.1, U + 2.2, 2, ("iso", "uc3"))
    C(k, "clear", "nurse", "x", 16.6, 28.9, 4.4, U + 1.12, U + 2.3, 4, ("nurse", "uc2"), frame="metal_painted_white", split=[26.7, 27.75, 30.0, 31.1])
    C(k, "wired", "nurse", "z", 26.3, 18.9, 3.2, U + 1.05, U + 2.3, 3, ("wardC", "nurse")); C(k, "wired", "nurse", "z", 33.7, 18.9, 3.2, U + 1.05, U + 2.3, 3, ("nurse", "wardD")); C(k, "wired", "nurse", "x", 22.4, 29.4, 3.8, U + 1.05, U + 2.3, 3, ("nurse", "ver2"))
    C(k, "frosted", "wardC", "x", 22.4, 20.6, 4.8, U + 0.95, U + 2.35, 4, ("wardC", "ver2")); C(k, "frosted", "wardD", "x", 22.4, 36.6, 4.2, U + 0.95, U + 2.35, 4, ("wardD", "ver3")); C(k, "frosted", "wardD", "x", 22.4, 43.8, 4.2, U + 0.95, U + 2.35, 4, ("wardD", "ver3"))
    C(k, "clear", "scrub", "x", 13.8, 54.0, 2.6, U + 1.1, U + 2.2, 2, ("scrub", "prep"), frame="steel_scratched"); C(k, "frosted", "theatre", "x", 16.6, 56.2, 2.0, U + 1.2, U + 2.2, 2, ("prep", "theatre"), frame="steel_scratched"); C(k, "frosted", "theatre", "x", 16.6, 51.1, 1.6, U + 1.2, U + 2.2, 1, ("prep", "theatre"), frame="steel_scratched")
    # reception counter and pharmacy hatch: the wall is open above a worktop
    k.opening("z", 34.5, 6.5, 3.4, 1.08, 2.35, kind="hatch", rooms=["hall", "recept"]); k.opening("x", 17.2, 23.2, 3.4, 1.05, 2.25, kind="hatch", rooms=["pharm", "mc2"])


def stairs(k):
    """Two dog-leg flights per storey in terrazzo, open well with a bar balustrade, painted dado that climbs with the steps."""
    z0, z1 = 18.2, 20.72
    for s, (x0, x1) in (("sa", SA), ("sb", SB)):
        m = (x0 + x1) / 2; a1, b0 = m - 0.08, m + 0.08
        for j, y in ((0, B), (1, 0.0)):
            g = f"{s}{j}"; stair(k, g, "z", z0, 1, x0, a1, y, 10, th=0.17, mat=TZ, skip_caps=(-1,)); stair(k, g, "z", z1, -1, b0, x1, y + 1.7, 10, th=0.17, mat=TZ, skip_caps=(1,))
            for c0, c1, lo, hi, yy in ((x0, a1, z0 - 0.008, z0 + 0.004, y), (b0, x1, z1 - 0.004, z1 + 0.008, y + 1.7)): k.box(g, TZ, (c0, yy - 0.012, lo), (c1, yy + 0.166, hi), b=0.001, skip="-y")          # facing of the first riser: it covers the chamfers of slab and flight, which showed as a bright line
            k.box(g, TZ, (x0, y + 1.5, z1), (x1, y + 1.7, 22.3), b=0.004, skip="+z-x+x", solid=True, mats={"-y": CW}); k.box(f"{s}{j + 1}", TZ, (x0, y + 3.2, 16.7), (x1, y + 3.4, z0), b=0.004, skip="-z-x+x", solid=True, mats={"-y": CW})
            d = g + "~"; e = 0.04
            for s0, dr_, c0, c1, yy in ((z0, 1, x0, a1, y), (z1, -1, b0, x1, y + 1.7)):          # painted soffits under the terrazzo flights
                P = [(c0, yy + 0.02 - 0.003, s0 + dr_ * 0.36), (c1, yy + 0.02 - 0.003, s0 + dr_ * 0.36), (c1, yy + 1.331 - 0.003, s0 + dr_ * 2.52), (c0, yy + 1.331 - 0.003, s0 + dr_ * 2.52)]; k.poly(g, CW, P, (0, -0.855, 0.519 * dr_), [(p[0], p[2]) for p in P], k.chart(g, c1 - c0, 2.6), [(p[0] - c0, abs(p[2] - P[0][2]) * 1.17) for p in P])
            bars(k, d, (a1 - e, y + 0.17, z0 + 0.06), (a1 - e, y + 1.7, z1 - 0.2), h=0.92, step=0.16, r=0.007, mat="metal_painted_grey", rail_mat="wood_espresso"); bars(k, d, (b0 + e, y + 1.87, z1 - 0.06), (b0 + e, y + 3.4, z0 + 0.2), h=0.92, step=0.16, r=0.007, mat="metal_painted_grey", rail_mat="wood_espresso")
            k.tube(d, "wood_espresso", [(a1 - e, y + 2.62, z1 - 0.2), (a1 - e, y + 2.72, z1 + 0.06), (b0 + e, y + 2.72, z1 + 0.06), (b0 + e, y + 2.79, z1 - 0.06)], 0.02, 10)
            # dado: green paint 1.25 m above the walking line
            H = 1.25; t = 0.002
            for wall, L in ((x0, [(16.7, y), (z0, y), (z1, y + 1.7), (22.3, y + 1.7)]), (x1, [(16.7, y + 3.4), (z0, y + 3.4), (z1, y + 1.7), (22.3, y + 1.7)])):
                q = [(z, v) for z, v in L] + [(z, v + H) for z, v in reversed(L)]; lo, hi = (wall, wall + t) if wall == x0 else (wall - t, wall); hole = []
                if s == "sa" and wall == x1: q = [(18.02, y + 3.4), (z0, y + 3.4), (z1, y + 1.7), (22.3, y + 1.7), (22.3, y + 1.7 + H), (z1, y + 1.7 + H), (z0, y + 3.4 + H), (18.02, y + 3.4 + H)]
                if s == "sb" and wall == x1 and j == 0: q = [(17.98, y + 3.4), (z0, y + 3.4), (z1, y + 1.7), (22.3, y + 1.7), (22.3, y + 1.7 + H), (z1, y + 1.7 + H), (z0, y + 3.4 + H), (17.98, y + 3.4 + H)]
                k.prism(g, GP, q, "zy", lo, hi, b=0.0, skip_caps=(-1,) if wall == x0 else (1,))
                top = [(p, v + H) for p, v in L if p >= q[0][0] - 1e-6] if len(q) == 8 else []; top = ([(q[0][0], q[-1][1])] + top) if top and top[0][0] > q[0][0] + 1e-6 else top; xx = wall + 0.004 * (1 if wall == x0 else -1)
                if len(top) > 1: k.tube(d, "w17_skirting", [(xx, v, p) for p, v in top], 0.007, 6)
            k.box(g, GP, (x0, y + 1.7, 22.298), (x1, y + 1.7 + H, 22.3), b=0, skip="+z")
        for j, y in ((0, B), (1, 0.0), (2, U)):
            for p, q in ((x0, m - (0.55 if j == 1 else 0.65)), (m + (0.55 if j == 1 else 0.65), x1)): k.box(f"{s}{j}", GP, (p, y, 16.7), (q, y + 1.25, 16.702), b=0, skip="-z")
        k.box(f"{s}0", GP, (x0, B, 22.298), (x1, B + 1.25, 22.3), b=0, skip="+z")
        bars(k, f"{s}2~", (x0 + 0.03, U, z0 + 0.0), (a1 - 0.04, U, z0 + 0.0), h=0.98, step=0.13, r=0.007, mat="metal_painted_grey", rail_mat="wood_espresso")


def lifts(k):
    """Two lifts per floor, one with its doors stopped ajar in front of a dark shaft."""
    for g, y, ajar in (("lobby", 0.0, 1), ("lobu", U, 0)):
        for i, x in enumerate((14.0, 16.1)):
            put(k, "elevator_doors_ajar" if i == ajar else "elevator_doors", x, y, 19.9, FN, free=True)
            k.opening("x", 20.0, x, 1.1, y, y + 2.1, reach=0.2, kind="shaft"); e = 0.02          # the leaves run 3 to 6 cm behind the wall face, so the wall ends at the frame
            if i != ajar: k.box(g + "~", "steel_black", (x - 0.56, y, 19.99), (x + 0.56, y + 2.12, 20.0), b=0, solid=True)
            else:
                for lo, hi in (((x - 0.9, y - 0.25, 21.9), (x + 0.9, y + 3.0, 21.9 + e)), ((x - 0.9 - e, y - 0.25, 20.06), (x - 0.9, y + 3.0, 21.9)), ((x + 0.9, y - 0.25, 20.06), (x + 0.9 + e, y + 3.0, 21.9)), ((x - 0.9, y - 0.25 - e, 20.06), (x + 0.9, y - 0.25, 21.9)), ((x - 0.9, y + 3.0, 20.06), (x + 0.9, y + 3.0 + e, 21.9))): k.box(g + "~", "concrete_floor_rough", lo, hi, b=0)
                k.solid((x - 0.55, y, 20.0), (x + 0.55, y + 2.1, 20.05), "metal"); k.tube(g + "~", "steel_black", [(x - 0.2, y - 0.25, 21.3), (x - 0.2, y + 3.0, 21.3)], 0.012, 6); k.tube(g + "~", "steel_black", [(x - 0.12, y - 0.25, 21.3), (x - 0.12, y + 3.0, 21.3)], 0.012, 6)
        put(k, "elevator_call_panel", 15.05, y + 1.15, 19.897, FN)


def facades(k):
    F = k.face; k.group_texel.update(fN=0.17, fW=0.2, fS=0.17, fE=0.2, wing=0.14, roof=0.5); cp, t = "concrete_panel", 0.15
    for x0, x1, y in ((0, 13.7, -0.3), (13.7, 19.7, 3.3), (19.7, 34.7, 4.6), (34.7, 40.5, 3.1), (40.5, 58, -0.3)): F("fN", cp, "x", 8.6, -1, x0, x1, y, 7.0, thick=t)
    F("fS", cp, "x", 24.5, 1, 0, 58, -0.3, 7.0, thick=t); F("fW", cp, "z", 0.0, -1, 8.6, 24.5, -0.3, 7.0, thick=t); F("fE", cp, "z", 58.0, 1, 8.6, 24.5, -0.3, 7.0, thick=t)
    g = "wing"; F(g, WW, "z", 13.7, -1, 2.3, 8.6, -0.2, 3.3, thick=t); F(g, WW, "x", 2.3, -1, 13.7, 19.7, -0.2, 3.3, thick=t); F(g, CS, "x", 2.3, -1, 19.7, 34.7, -0.2, 4.6, thick=t); F(g, CS, "z", 19.7, -1, 2.3, 8.6, 3.3, 4.6, thick=t)
    F(g, CS, "z", 34.7, 1, 2.3, 3.1, -0.2, 4.6, thick=t); F(g, CS, "z", 34.7, 1, 3.1, 8.6, 3.1, 4.6, thick=t); F(g, WW, "x", 3.1, -1, 34.7, 40.5, -0.2, 3.1, thick=t); F(g, WW, "z", 40.5, 1, 3.1, 8.6, -0.2, 3.1, thick=t)
    for x0, z0, x1, z1, y in ((0, 8.6, 58, 24.5, 6.95), (13.7, 2.3, 19.7, 8.6, 3.28), (19.7, 2.3, 34.7, 8.6, 4.58), (34.7, 3.1, 40.5, 8.6, 3.08)):
        c = k.chart("roof", x1 - x0, z1 - z0); P = [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)]; k.poly("roof", "gravel", P, (0, 1, 0), [(p[0], p[2]) for p in P], c, [(p[0] - x0, p[2] - z0) for p in P])
        k.solid((x0, y - 0.1, z0), (x1, y, z1), "concrete", block=True)


def grounds(k):
    """Forecourt with the ambulance canopy on the north side, loading yard in the south-east, both walled in."""
    k.group_texel.update(fore1=0.12, fore2=0.16, fore3=0.2, west=0.2, yard=0.14, yardE=0.18, walls=0.2); A = "w17_asphalt"; y = -0.02
    zone(k, "fore1", -6.0, -7.0, 13.7, 8.6, y, A, "AMBULANCE_BAY", 0.35, probe=True); zone(k, "fore2", 13.7, -7.0, 34.7, 2.3, y, A, "FORECOURT", 0.25); zone(k, "fore3", 34.7, -7.0, 44.0, 3.1, y, A, "FORECOURT", 0.3); zone(k, "west", -6.0, 8.6, 0.0, 17.6, y, A, "FORECOURT", 0.15)
    zone(k, "yard", 42.0, 24.5, 63.0, 32.0, y, A, "LOADING_YARD", 0.25, probe=True); zone(k, "yardE", 58.0, 11.0, 63.0, 24.5, y, A, "LOADING_YARD", 0.2)
    def wall(x0, z0, x1, z1, h=2.6): k.box("walls", "concrete_panel", (x0, -0.4, z0), (x1, h, z1), b=0.01, skip="-y", solid=True, occlude=True); k.box("walls", CS, (x0 - 0.04, h, z0 - 0.04), (x1 + 0.04, h + 0.07, z1 + 0.04), b=0.008)
    wall(-6.3, -7.0, -6.0, 17.9); wall(-6.0, 17.6, 0.0, 17.9); wall(44.0, -7.0, 44.3, 3.4); wall(40.5, 3.1, 44.0, 3.4); wall(41.7, 24.5, 42.0, 32.3); wall(42.0, 32.0, 63.3, 32.3); wall(63.0, 11.0, 63.3, 32.0); wall(58.0, 10.7, 63.3, 11.0)
    wall(-6.3, -7.3, 3.0, -7.0); wall(9.4, -7.3, 36.0, -7.0); wall(39.0, -7.3, 44.3, -7.0)
    # sliding steel gates in the two gaps of the street wall
    for x0, x1 in ((3.0, 9.4), (36.0, 39.0)):
        n = round((x1 - x0) / 0.14); [k.box("walls~", "metal_painted_grey", (x0 + (x1 - x0) * i / n - 0.012, 0.08, -7.18), (x0 + (x1 - x0) * i / n + 0.012, 2.3, -7.156), b=0.002) for i in range(n + 1)]
        for yy in (0.08, 1.2, 2.3): k.box("walls~", "metal_painted_grey", (x0, yy - 0.03, -7.2), (x1, yy + 0.03, -7.13), b=0.003)
        k.solid((x0, 0, -7.2), (x1, 2.4, -7.13), "metal")
    # street side beyond the walls and the dark garden south of the building, seen through glass only. It reaches as far as the last tower of
    # ward17_extra.gd stands, or the towers would hang in the sky; the middle of the whole stays where it was, because the probes light it from there.
    # The lower garden runs on under its neighbours, otherwise the sky shines through the step between them
    for i, (x0, z0, x1, z1, yy) in enumerate(((-392, -407, 452, -7.0, -0.12), (-392, -7.3, -6.3, 437, -0.12), (-6.3, 17.9, 0, 437, -0.12), (-60, 24.5, 140, 437, -0.3), (41.7, 32.3, 452, 437, -0.12), (63.3, -7.3, 452, 32.3, -0.12), (44.3, -7.3, 63.3, 8.6, -0.12), (58, 8.6, 63.3, 10.7, -0.12), (40.5, 3.4, 44.3, 8.6, -0.12))):
        P = [(x0, yy, z0), (x1, yy, z0), (x1, yy, z1), (x0, yy, z1)]; k.poly("outskirts~", "w17_ground", P, (0, 1, 0), [(p[0], p[2]) for p in P], -1, [(0, 0)] * 4)


def build(k):
    for f in (rooms, openings, glass, stairs, lifts, facades, grounds): f(k)
