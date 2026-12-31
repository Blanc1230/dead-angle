#!/usr/bin/env python3
"""Signage of the three buildings and the statutory signs they share; pictograms are drawn in atlaskit.  tools/venv/bin/python source/props/shared/make_signs.py
   Each entry of signs.json: cell, size in metres and the kind of plate that carries it (see source/props/shared/s_signs.py)."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "hospital"))
from atlaskit import *
A = Atlas("atlas_signs", (4096, 2048), "signs"); L = {}
def add(n, c, w, h, kind, desc, tags, lit=False): A.add(n, c, "signs_lit" if lit else None); L[n] = dict(size=[w, h], kind=kind, desc=desc, tags=tags)
SG = (18, 112, 76)
# --- statutory, all maps
def exit_sign(n, ang, lit):
	k = 1.0 if lit else .42; g = tuple(int(q * k) for q in SG); wh = tuple(int(q * (k + .06 if not lit else 1)) for q in (238, 244, 236)); c = Cv(420, 150, g); door_man(c, 24, 20, 1.08, wh, g); c.text(150, 24, "緊急出口" if ang is None else "安全出口", 40, wh, 700); c.text(152, 84, "EXIT", 40, wh, 700, track=3)
	if ang is not None: arrow(c, 326, 38, .84, wh, ang, 12)
	return c
for n, a in (("exit", None), ("exit_left", 180), ("exit_right", 0)): add("sign_%s_lit" % n, exit_sign(n, a, True), .42, .15, "box", "emergency exit sign, lit", "any", True); add("sign_%s_dead" % n, exit_sign(n, a, False), .42, .15, "box", "emergency exit sign, dark", "any")
def plate(bg, fg, w, h, pic, z, e, zs=22, es=11):
	c = Cv(w, h, bg); s = min(w * .62, h * .56) / 100; pic(c, w / 2 - 50 * s, h * .06, s, fg); c.text(w / 2, h * .68, z, zs, fg, 700, "m"); c.text(w / 2, h * .68 + zs * 1.25, e, es, fg, 600, "m"); return c
R1 = (164, 34, 28)
add("sign_extinguisher", plate(R1, WHITE, 180, 220, extinguisher, "滅火器", "FIRE EXTINGUISHER"), .18, .22, "plate", "fire extinguisher sign", "any")
add("sign_hv", plate((208, 164, 44), INK, 180, 220, lambda c, x, y, k, f: hazard(c, x, y, k, f, (208, 164, 44), "bolt"), "高壓危險", "HIGH VOLTAGE", 21), .18, .22, "plate", "electrical hazard sign", "any")
add("sign_no_entry", plate(WHITE, R1, 180, 220, lambda c, x, y, k, f: (c.disc(x + 50 * k, y + 50 * k, 46 * k, f), c.rect(x + 18 * k, y + 41 * k, 64 * k, 18 * k, WHITE)), "禁止進入", "NO ENTRY", 21), .18, .22, "plate", "no entry sign", "any")
def nosmoke(c, x, y, k, f): c.rect(x + 16 * k, y + 52 * k, 52 * k, 10 * k, INK); c.rect(x + 71 * k, y + 52 * k, 7 * k, 10 * k, INK); c.limb([(x + 74 * k, y + 46 * k), (x + 80 * k, y + 36 * k), (x + 73 * k, y + 28 * k)], INK, 4 * k); c.disc(x + 50 * k, y + 50 * k, 45 * k, None, f, 9 * k); c.line([(x + 19 * k, y + 19 * k), (x + 81 * k, y + 81 * k)], f, 9 * k)
add("sign_no_smoking", plate(WHITE, R1, 180, 220, nosmoke, "禁止吸菸", "NO SMOKING", 21), .18, .22, "plate", "no smoking sign", "any")
c = Cv(220, 420, (206, 162, 40)); hazard(c, 38, 26, 1.44, INK, (206, 162, 40), "slip"); c.text(110, 190, "小心地滑", 42, INK, 700, "m"); c.text(110, 246, "CAUTION", 34, INK, 700, "m"); c.text(110, 286, "WET FLOOR", 25, INK, 700, "m"); c.rect(24, 332, 172, 3, INK); A.add("wet_floor", c)
add("sign_fire_door", (lambda c: (c.text(110, 10, "防火門", 26, WHITE, 700, "m"), c.text(110, 44, "FIRE DOOR  KEEP SHUT", 12, WHITE, 600, "m"), c)[-1])(Cv(220, 70, (26, 78, 122))), .22, .07, "plate", "fire door notice", "any")
# --- WARD 17: grey-green plates, white lettering, department colour bar
WG = (58, 88, 80); WB = (222, 224, 214)
def row(c, x, y, w, z, e, ang=None, pic=None, fg=WB, s=1.0):
	if ang is not None: arrow(c, x, y - 1, .44 * s, fg, ang, 12); x += 56 * s
	if pic: pic(c, x, y, .42 * s, fg); x += 52 * s
	c.text(x, y - 2, z, 25 * s, fg, 700); c.text(x, y + 28 * s, e, 13 * s, fg, 500)
def wdir(n, rows, w=520, desc=""):
	c = Cv(w, 26 + 62 * len(rows), WG); c.rect(0, 0, w, 7, (196, 158, 70)); [row(c, 18, 22 + i * 62, w, *r) for i, r in enumerate(rows)]; [c.rect(18, 14 + i * 62, w - 36, 1, (110, 136, 126)) for i in range(1, len(rows))]; add(n, c, w / 400, (26 + 62 * len(rows)) / 400, "hang", desc, "ward17")
P1 = lambda c, x, y, k, f: elevator(c, x, y, k, f, WG)
wdir("sign_w17_overhead_a", [("第十七病區  1701 - 1712", "Ward 17", 180, person), ("手術室", "Operating Theatre", 0, cross), ("放射科", "Radiology", 0, None)], 560, "overhead direction sign, three lines")
wdir("sign_w17_overhead_b", [("護理站", "Nurses' Station", -90, cross), ("電梯 / 樓梯", "Lifts / Stairs", 0, P1)], 560, "overhead direction sign, two lines")
wdir("sign_w17_overhead_c", [("藥局", "Pharmacy", 180, None), ("候診區", "Waiting Area", 180, person)], 480, "overhead direction sign, two lines")
wdir("sign_w17_theatre", [("手術室  非請勿入", "Operating Theatre  Authorised Staff Only", None, cross)], 560, "operating theatre header")
def wdoor(n, num, z, e, col=(196, 158, 70)):
	c = Cv(260, 130, WB); c.rect(0, 0, 14, 130, col); num and c.text(30, 10, num, 52, WG, 700); c.text(30, 72 if num else 30, z, 26, WG, 700); c.text(30, 104 if num else 68, e, 14, WG, 500); add(n, c, .26, .13, "plate", "door plate " + (num or e), "ward17")
for n in range(1, 9): wdoor("sign_w17_room_%02d" % n, "17%02d" % n, "病房", "Patient Room")
RB = (150, 56, 46)
for n, z, e, col in (("nurses", "護理站", "Nurses' Station", (56, 96, 128)), ("pharmacy", "藥局", "Pharmacy", (46, 112, 84)), ("treatment", "治療室", "Treatment Room", (56, 96, 128)), ("storage", "庫房", "Storage", (120, 120, 112)), ("staff", "員工休息室", "Staff Room", (120, 120, 112)), ("isolation", "隔離病房", "Isolation", RB), ("radiology", "放射科", "Radiology", RB), ("or1", "第一手術室", "Theatre 1", RB), ("boiler", "鍋爐機房", "Boiler Room", RB), ("electric", "配電室", "Electrical Room", RB), ("laundry", "污衣間", "Soiled Linen", (120, 120, 112)), ("archive", "病歷室", "Medical Records", (120, 120, 112))): wdoor("sign_w17_" + n, "", z, e, col)
c = Cv(420, 560, WB); c.rect(0, 0, 420, 92, WG); c.text(22, 14, HOSP if (HOSP := "和安綜合醫院") else "", 32, WB, 700); c.text(22, 58, "He-An General Hospital", 16, WB, 500)
y = 106        # the building as it stands: the lifts pass from 1 to 3, what lies between is the floor of the pipes
for f, z, e in (("3", ("第十七病區  A - D 病房", "手術室  隔離病房  護理站"), ("Ward 17, Wards A to D", "Operating Theatre, Isolation")), ("2", ("管線層  電梯不停靠",), ("Service floor, lifts do not stop",)), ("1", ("急診  掛號  藥局  診察室", "放射科  行政  病歷室"), ("Emergency, Registration, Pharmacy", "Examination, Radiology, Administration")), ("B1", ("機房  庫房  維修工坊",), ("Plant, Stores, Maintenance",))):
	n = len(z); h = 26 + 31 * n + 19 * n; f == "3" and c.rect(10, y - 4, 400, h, (196, 158, 70)); t = (128, 142, 134) if f == "2" else WG; c.text(28, y + h / 2 - 32, f, 46, t, 700); [c.text(118, y + 4 + 31 * i, s, 24, t, 700) for i, s in enumerate(z)]; [c.text(118, y + 6 + 31 * n + 19 * i, s, 15, t, 500) for i, s in enumerate(e)]; y += h + 9; c.rect(22, y - 8, 376, 1, (160, 166, 156))
add("sign_w17_directory", c, .63, .84, "panel", "floor directory of the hospital", "ward17")
c = Cv(300, 300, WB); c.text(150, 20, "3", 200, WG, 700, "m"); c.text(150, 246, "樓  FLOOR", 26, WG, 600, "m"); add("sign_w17_floor3", c, .4, .4, "paint", "painted floor number", "ward17")
c = Cv(760, 150, (196, 200, 188)); c.text(20, 16, "第十七病區", 74, (74, 102, 92), 700); c.text(430, 34, "WARD 17", 62, (74, 102, 92), 700); add("sign_w17_wall", c, 2.2, .434, "paint", "large wall lettering", "ward17")
# --- LEVEL 38: anthracite, thin type, amber numerals
LD = (38, 39, 41); LF = (214, 210, 200); LA = (196, 146, 66)
def ldoor(n, num, z, e): c = Cv(240, 240, LD); c.text(20, 16, num, 58, LA, 300); c.rect(20, 96, 34, 2, LA); c.text(20, 116, z, 25, LF, 500); c.text(20, 152, e, 15, LF, 400); add(n, c, .2, .2, "plate", "door plate %s %s" % (num, e), "level38")
for n, z, e in (("01", "會議室", "Boardroom"), ("04", "會議室", "Meeting Room"), ("07", "會議室", "Meeting Room"), ("12", "交易室", "Trading Floor"), ("15", "資料中心", "Server Room"), ("18", "執行長辦公室", "Executive Office"), ("20", "茶水間", "Pantry"), ("22", "影印室", "Print Room")): ldoor("sign_l38_38" + n, "38" + n, z, e)
c = Cv(520, 190, LD); [(arrow(c, 18, 14 + i * 56, .40, LA, a, 7), c.text(74, 14 + i * 56, z, 23, LF, 500), c.text(500, 20 + i * 56, e, 15, LF, 400, "r")) for i, (z, e, a) in enumerate((("會議中心  3801 - 3809", "Conference", 180), ("交易室", "Trading Floor", 0), ("電梯", "Lifts", -90)))]; add("sign_l38_direction", c, 1.04, .38, "hang", "suspended direction sign", "level38")
c = Cv(300, 420, LD); c.text(26, 26, "38", 190, LA, 200); c.rect(30, 268, 60, 2, LA); c.text(28, 290, "三十八樓", 34, LF, 400); c.text(28, 340, "LEVEL 38", 24, LF, 300, track=3); add("sign_l38_floor", c, .5, .7, "panel", "floor marker by the lifts", "level38")
for n, p, z, e in (("wc_m", person, "男士", "Men"), ("wc_w", lambda c, x, y, k, f: person(c, x, y, k, f, True), "女士", "Women"), ("wc_a", wheel, "無障礙", "Accessible"), ("stairs", stairs, "樓梯", "Stairs")):
	add("sign_l38_" + n, plate(LD, LF, 160, 200, p, z, e, 20, 12), .16, .2, "plate", "pictogram plate " + e, "level38"); add("sign_w17_" + n, plate(WG, WB, 160, 200, p, z, e, 22, 13), .2, .25, "plate", "pictogram plate " + e, "ward17")
# --- THE RESIDENCE: small engraved steel labels
for n, z, e in (("garage", "車庫", "GARAGE"), ("plant", "機房", "PLANT"), ("cellar", "酒窖", "CELLAR"), ("camera", "監視錄影中", "RECORDING IN PROGRESS"), ("private", "私人土地", "PRIVATE PROPERTY")): c = Cv(220, 80, (150, 151, 148)); c.text(110, 10, z, 26, (40, 41, 41), 500, "m"); c.text(110, 48, e, 13, (40, 41, 41), 500, "m", track=1.6); add("sign_res_" + n, c, .16, .058, "plate", "small engraved steel label", "residence")
c = Cv(200, 200, (60, 61, 61)); c.text(100, 30, "11", 120, (196, 186, 160), 300, "m"); add("sign_res_number", c, .22, .22, "plate", "house number plate", "residence")
A.save(); json.dump(L, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "signs.json"), "w"), indent=0, ensure_ascii=False)
