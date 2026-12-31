#!/usr/bin/env python3
"""Medicine cartons, bottle wraps and vial labels. Every name, maker and mark is invented.  tools/venv/bin/python source/props/hospital/make_pharma.py"""
from atlaskit import *
R = random.Random(1704); A = Atlas("atlas_pharma", (2048, 2048), "pharma")
NAMES = "VERADOL NOXIPRIN HALTEMOR CEDRAVINE OSTRALIN PULMOSET LIDEXANE AMBROVIT SOLVANIC KETORVAN BELOMAR DORMINEX CALVORIN TREMASOL NEPHRIX CORDAVAL GASTRELLE HEMOVANE SINUFORT ZEPRALIN OPTIDRA MYORELAN FENTRIVAL GLUCORAN ALBUSTEN VASOPRIME DERMACLIN RESPIVENT ANTIVOMEL FEROSTAT QUINALEX BUPRADEX".split()
ZH = "維樂達 諾西平 海特默 賽達文 歐斯寧 普摩舒 利得生 安柏維 舒凡尼 克多凡 貝洛瑪 多眠適 卡爾寧 特瑪舒 腎立喜 可達暢 胃舒樂 血優凡 鼻暢 澤普寧 優視達 肌鬆寧 芬特伐 糖利康 雅博順 維壓平 膚淨 呼立通 止吐寧 鐵適達 奎納樂 布百舒".split()
FORM = [("tablets", "錠", "100 錠"), ("capsules", "膠囊", "60 粒"), ("injection", "注射液", "10 安瓿"), ("oral solution", "口服液", "120 毫升"), ("ointment", "軟膏", "30 公克"), ("film-coated tablets", "膜衣錠", "500 錠"), ("suppositories", "栓劑", "20 粒"), ("eye drops", "眼藥水", "5 毫升")]
DOSE = ["5 mg", "10 mg", "20 mg", "25 mg", "50 mg", "100 mg", "250 mg", "500 mg", "2 mg/mL", "1 g"]
PAL = [((226, 226, 220), (38, 82, 120), (150, 176, 190)), ((226, 224, 214), (150, 44, 36), (208, 170, 150)), ((222, 226, 220), (40, 104, 84), (150, 186, 168)), ((228, 222, 206), (170, 108, 30), (222, 190, 130)), ((214, 222, 226), (44, 56, 78), (130, 146, 166)), ((226, 218, 222), (112, 48, 88), (188, 152, 174)), ((222, 222, 218), (52, 54, 56), (164, 164, 158)), ((206, 218, 214), (28, 96, 104), (126, 172, 172))]
def bars(c, x, y, w, h):
	while w > 2: b = R.choice([1, 1, 1.5, 2, 3]); c.rect(x, y, b, h, INK); x += b + R.choice([1, 1.5, 2]); w -= b + 2
def face(w, h, i, st, big=True):
	bg, ink, sec = PAL[i % len(PAL)]; f = FORM[(i * 3) % 8]; d = DOSE[(i * 7) % 10]; c = Cv(w, h, bg); n, z = NAMES[i % 32], ZH[i % 32]; m = h * .08; t = min(h * .24, w * .155)
	if st == 0: c.rect(0, h * .72, w, h * .28, ink); c.rect(0, h * .69, w, h * .03, sec)
	elif st == 1: c.rect(0, 0, w * .16, h, ink); c.rect(w * .16, 0, w * .02, h, sec)
	elif st == 2: c.poly([(w * .55, 0), (w, 0), (w, h), (w * .82, h)], sec); c.poly([(w * .74, 0), (w, 0), (w, h * .8)], ink)
	elif st == 3: c.rect(0, 0, w, h * .2, ink); [c.disc(w * (.72 + .09 * k), h * .74, h * .13, None, sec, 2.4) for k in range(3)]
	elif st == 4: [c.rect(0, h * (.56 + .06 * k), w, h * .028, sec if k % 2 else ink) for k in range(7)]
	else: c.rect(w * .04, h * .05, w * .92, h * .9, None, ink, 1.6)
	x = w * .22 if st == 1 else w * .06; y = h * .24 if st == 3 else m; t = min(t, h * .19 if st == 3 else t); room = w * (.52 if st == 2 else .74 if st == 1 else .88); t *= min(1, room / c.width(n, t, 700))
	c.text(x, y, n, t, ink, 700, track=.3); c.text(x, y + t * 1.18, z, t * .72, ink, 600); y2 = y + t * 2.1
	if st == 4: c.text(w * .95, h * .36, d, t * .5, INK, 600, "r")
	else: c.text(x, y2, d, t * .62, INK, 600); c.text(x + c.width(d + "  ", t * .62, 600), y2 + t * .1, f[1], t * .5, INK)
	low = (232, 232, 226) if st == 0 else INK; (st == 4 or y2 + t * .7 > h * .8) or c.text(x, h * .82, f[2], t * .5, low, 500); st == 4 or c.text(w * .95, h * .83, "Rx", t * .46, low, 700, "r"); return c
def side(w, h, i, st):
	bg, ink, sec = PAL[i % len(PAL)]; c = Cv(w, h, bg); c.rect(0, 0, w, h * .1, ink); t = min(w * .13, h * .16); c.text(w / 2, h * .15, NAMES[i % 32], t, ink, 700, "m"); c.lines(w * .1, h * .15 + t * 1.6, w * .8, int((h * .44 - t) / 4.2), 4.2, (150, 150, 146), R, .9); c.rect(w * .1, h * .7, w * .5, h * .22, (238, 238, 234)); bars(c, w * .13, h * .72, w * .42, h * .15); c.text(w * .66, h * .74, "LOT %d" % R.randint(1000, 9999), 5.5, INK, 400); c.text(w * .66, h * .82, "EXP 08/14", 5.5, INK, 400); return c
def top(w, h, i, st):
	bg, ink, sec = PAL[i % len(PAL)]; c = Cv(w, h, bg); c.rect(0, 0, w, h * .14, sec); t = min(w * .13, h * .3); c.text(w / 2, h * .28, NAMES[i % 32], t, ink, 700, "m"); c.text(w / 2, h * .28 + t * 1.2, DOSE[(i * 7) % 10], t * .6, INK, 500, "m"); return c
# (front w, front h, side w) in pixels, 2 px per mm: flat, upright, cube, long, slab
SZ = [(220, 110, 90), (130, 200, 80), (160, 150, 120), (280, 84, 70), (190, 130, 60)]
for i in range(30):
	w, h, d = SZ[i % 5]; n = "carton%d" % i; A.add(n + ".front", face(w, h, i, i * 5 % 6)); A.add(n + ".side", side(d, h, i, 0)); A.add(n + ".top", top(w, d, i, 0))
for i in range(12):
	w, h = 300, 100; bg, ink, sec = PAL[(i * 3 + 1) % 8]; c = Cv(w, h, (226, 223, 210)); c.rect(0, 0, w, h * .13, ink); c.rect(0, h * .87, w, h * .13, ink); n = NAMES[(i + 13) % 32]
	c.text(w / 2, h * .2, n, 24, ink, 700, "m"); c.text(w / 2, h * .47, ZH[(i + 13) % 32] + "  " + DOSE[i % 10], 14, INK, 500, "m"); c.text(w / 2, h * .66, FORM[i % 8][0].upper(), 9, INK, 500, "m"); c.lines(10, 22, 62, 12, 5, (140, 140, 136), R, 1); bars(c, 226, 24, 60, 44); A.add("wrap%d" % i, c)
for i in range(4):
	c = Cv(220, 260, (226, 228, 224)); ink = [BLUE, TEAL, (120, 44, 40), (60, 66, 72)][i]; n = ["0.9% SODIUM CHLORIDE", "GLUCOSE 5%", "RINGER-TYPE SOLUTION", "STERILE WATER"][i]; z = ["生理食鹽水", "葡萄糖注射液 5%", "複方電解質輸液", "注射用水"][i]; c.text(110, 18, z, 21, ink, 700, "m"); c.text(110, 46, n, 12, ink, 700, "m"); c.text(110, 64, "500 mL   IV INFUSION", 11, INK, 500, "m"); c.rect(14, 84, 192, 1.6, ink); c.lines(20, 94, 110, 7, 7, (130, 132, 130), R, 1.1); bars(c, 146, 92, 50, 44)
	for k in range(10): y = 148 + k * 11; c.rect(176 - (12 if k % 2 else 22), y, 12 if k % 2 else 22, 1.6, INK); (k % 2) or c.text(150, y - 6, str(k * 50), 9, INK, 500, "r")
	c.text(20, 160, "LOT 7731", 9, INK, 400); c.text(20, 174, "EXP 11/2013", 9, INK, 400); c.text(20, 200, "檢查藥袋完整", 11, RED, 600); A.add("ivbag%d" % i, c)
A.save()
