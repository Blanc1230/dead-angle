#!/usr/bin/env python3
"""Paper, films, dials, panels and control faces of the ward. All content is invented.  tools/venv/bin/python source/props/hospital/make_ward.py"""
from atlaskit import *
from scipy import ndimage as ndi
R = random.Random(417); A = Atlas("atlas_ward", (4096, 2048), "print"); np.random.seed(417)
HOSP = "和安綜合醫院"; HEN = "HE-AN GENERAL HOSPITAL"
def page(w=240, h=340, bg=PAPER): return Cv(w, h, bg)
def head(c, title, sub, col=INK):
	c.text(14, 12, HOSP, 12, col, 700); c.text(c.w - 14, 13, sub, 7, GREY, 400, "r"); c.rect(14, 29, c.w - 28, 1.4, col); c.text(c.w / 2, 35, title, 13, INK, 700, "m")
def scribble(c, x, y, w, col=(36, 48, 92), amp=3.0):
	px, k = x, 0; pts = []
	while px < x + w: pts.append((px, y + math.sin(k * 1.9 + R.random()) * amp * R.uniform(.3, 1))); px += R.uniform(1.2, 2.6); k += 1
	c.line(pts, col, .9)
def hand(c, x, y, w, col=(36, 48, 92)):
	while w > 6: q = R.uniform(8, 26); scribble(c, x, y, min(q, w), col); x += q + 5; w -= q + 5
def table(c, x, y, w, rows, cols, rh, fill=.5):
	for j in range(rows + 1): c.rect(x, y + j * rh, w, .8, (110, 112, 108))
	cx = [x + w * q for q in cols]
	for q in cx: c.rect(q, y, .8, rows * rh, (110, 112, 108))
	for j in range(1, rows):
		for a, b in zip(cx, cx[1:]):
			if R.random() < fill: hand(c, a + 3, y + j * rh + rh * .55, (b - a) * R.uniform(.35, .85) - 4)
def docs():
	c = page(); head(c, "護理紀錄單", "NURSING RECORD  N-114"); [c.text(14, 54 + i * 13, t, 8, INK) for i, t in enumerate(("姓名", "床號", "診斷"))]; [scribble(c, 44, 60 + i * 13, 60 + 20 * i) for i in range(3)]; table(c, 14, 98, 212, 16, (0, .16, .3, .8, 1), 14, .7); A.add("doc_nursing", c)
	c = page(); head(c, "體溫脈搏曲線表", "TPR CHART"); gx, gy, gw, gh = 22, 58, 206, 190
	for i in range(29): c.rect(gx + gw * i / 28, gy, .5 if i % 4 else 1.1, gh, (178, 120, 112) if i % 4 else (150, 70, 62))
	for i in range(31): c.rect(gx, gy + gh * i / 30, gw, .5 if i % 5 else 1.1, (178, 120, 112) if i % 5 else (150, 70, 62))
	for col, b, a in (((36, 60, 130), .6, .18), ((160, 40, 34), .4, .15)): p = [(gx + gw * i / 28, gy + gh * (b + a * math.sin(i * .9) * R.uniform(.4, 1.4))) for i in range(22)]; c.line(p, col, 1.3); [c.disc(x, y, 1.9, col) for x, y in p]
	table(c, 14, 262, 212, 5, (0, .2, .4, .6, .8, 1), 13, .6); A.add("doc_tpr", c)
	c = page(bg=(214, 222, 214)); head(c, "檢驗報告", "LABORATORY", (30, 80, 66)); y = 58
	for i in range(19): c.text(16, y, "WBC RBC HGB HCT PLT GLU BUN CRE NA K CL CA AST ALT ALP CRP PT APTT TSH".split()[i], 8, INK, 400, "l", True); c.text(104, y, "%.1f" % R.uniform(1, 140), 8, INK if R.random() > .2 else RED, 400, "r", True); c.text(126, y, "%d - %d" % (R.randint(1, 40), R.randint(41, 160)), 8, GREY, 400, "l", True); y += 13
	c.rect(150, 300, 60, .8, INK); hand(c, 152, 295, 40); A.add("doc_lab", c)
	c = page(); head(c, "手術同意書", "CONSENT FORM"); y = 56
	for k in range(6): c.text(14, y, "一二三四五六"[k] + "、", 8, INK, 600); c.lines(28, y + 3, 196, 4, 8, (128, 128, 122), R, 1.1); y += 38
	c.text(14, 296, "立同意書人", 9, INK, 600); scribble(c, 70, 302, 60, amp=5); c.disc(186, 302, 15, None, (170, 52, 44), 1.6); c.text(186, 295, "和安", 10, (170, 52, 44), 700, "m"); A.add("doc_consent", c)
	c = page(bg=(226, 214, 172)); head(c, "轉床通知", "TRANSFER"); table(c, 14, 58, 212, 7, (0, .3, 1), 20, .8); c.text(14, 214, "三樓 第十七病區  全數撤離", 12, RED, 700); c.text(14, 234, "Ward 17 to be cleared by 06:00", 8, INK, 500); hand(c, 14, 262, 190); hand(c, 14, 276, 160); hand(c, 14, 290, 90); A.add("doc_transfer", c)
	c = page(); head(c, "藥品點班表", "DRUG COUNT"); table(c, 14, 56, 212, 19, (0, .4, .55, .7, .85, 1), 14, .55); A.add("doc_count", c)
	c = page(); c.lines(20, 26, 200, 34, 8.6, (126, 126, 120), R, 1.2); A.add("doc_text", c)
	c = page(bg=(206, 214, 220)); hand(c, 18, 40, 190); [hand(c, 18, 58 + i * 15, R.uniform(80, 200)) for i in range(13)]; [c.rect(14, 47 + i * 15, 212, .6, (150, 164, 176)) for i in range(19)]; A.add("doc_note", c)
def poster():
	c = Cv(300, 420, (214, 224, 220)); c.rect(0, 0, 300, 62, TEAL); c.text(150, 9, "洗手七字訣", 26, WHITE, 700, "m"); c.text(150, 41, "SEVEN STEPS OF HAND WASHING", 10, WHITE, 500, "m")
	for i, ch in enumerate("內外夾弓大立腕"):
		x, y = 20 + (i % 2) * 135, 74 + (i // 2) * 84; c.rect(x, y, 125, 76, (234, 236, 230), r=3); c.disc(x + 20, y + 20, 13, TEAL); c.text(x + 20, y + 11, ch, 16, WHITE, 700, "m"); k = R.uniform(-8, 8)
		c.limb([(x + 56, y + 58), (x + 66, y + 38 + k * .4), (x + 88, y + 30)], (196, 168, 146), 13); c.limb([(x + 108, y + 60), (x + 98, y + 42), (x + 78, y + 34 - k * .3)], (180, 150, 128), 13); [c.limb([(x + 70 + j * 6, y + 34), (x + 74 + j * 6, y + 18 + j % 2 * 3)], (196, 168, 146), 4.5) for j in range(4)]; [c.disc(x + R.uniform(50, 112), y + R.uniform(14, 62), R.uniform(1.5, 4), None, (120, 160, 172), 1) for _ in range(7)]
	c.text(222, 340, "40-60", 28, TEAL, 700, "m"); c.text(222, 372, "秒  SECONDS", 11, INK, 500, "m"); A.add("poster_hands", c)
	c = Cv(420, 300, (226, 224, 212)); c.text(16, 10, "緊急疏散路線圖", 18, INK, 700); c.text(404, 15, "EVACUATION PLAN  3F", 10, GREEN, 700, "r"); L = (60, 62, 62)
	c.rect(16, 42, 388, 190, None, L, 2.4); [c.rect(16 + i * 48.5, 42, 48.5, 70, None, L, 1.6) for i in range(8)]; [c.rect(16 + i * 64.6, 158, 64.6, 74, None, L, 1.6) for i in range(6)]; [c.rect(32 + i * 48.5, 110, 14, 4, (226, 224, 212)) for i in range(8)]; [c.rect(38 + i * 64.6, 156, 14, 4, (226, 224, 212)) for i in range(6)]
	c.line([(230, 135), (40, 135), (40, 142)], GREEN, 5); c.line([(250, 135), (386, 135)], GREEN, 5); c.poly([(26, 135), (42, 126), (42, 144)], GREEN); c.poly([(398, 135), (384, 126), (384, 144)], GREEN); c.disc(240, 135, 7, RED); c.text(240, 145, "現在位置", 9, RED, 700, "m"); extinguisher(c, 150, 122, .24, RED); extinguisher(c, 320, 122, .24, RED); c.lines(18, 246, 180, 4, 9, (120, 120, 116), R); door_man(c, 330, 240, .5, GREEN, WHITE); arrow(c, 270, 242, .46, GREEN, 180); A.add("poster_evac", c)
	c = Cv(210, 297, (224, 216, 188)); c.text(105, 18, "公告", 30, RED, 700, "m"); c.lines(20, 66, 170, 13, 11, (110, 108, 100), R, 1.4); c.disc(158, 246, 24, None, (168, 44, 38), 2.4); c.text(158, 233, "總務", 13, (168, 44, 38), 700, "m"); c.text(158, 247, "之章", 13, (168, 44, 38), 700, "m"); A.add("notice_red", c)
	c = Cv(210, 150, (226, 226, 216)); c.text(105, 12, "請保持安靜", 28, BLUE, 700, "m"); c.text(105, 50, "QUIET PLEASE", 15, BLUE, 600, "m"); c.rect(20, 78, 170, 2, BLUE); c.text(105, 88, "探病時間", 14, INK, 600, "m"); c.text(105, 108, "11:00 - 12:30   18:30 - 20:30", 11, INK, 500, "m"); A.add("notice_quiet", c)
	c = Cv(297, 210, (222, 224, 220)); c.text(148, 8, "值班表  DUTY ROSTER", 13, INK, 700, "m"); table(c, 12, 32, 273, 12, [i / 8 for i in range(9)], 14, 0); [c.text(12 + 34.1 * i + 17, 34, d, 8, INK, 600, "m") for i, d in enumerate("姓名 一 二 三 四 五 六 日".split())]
	for j in range(1, 12):
		scribble(c, 17, 40 + j * 14, 22)
		for i in range(1, 8): R.random() < .8 and c.text(12 + 34.1 * i + 17, 34 + j * 14, R.choice(["D", "E", "N", "off", "N"]), 8, R.choice([INK, INK, BLUE, RED]), 500, "m")
	A.add("notice_roster", c)
	c = Cv(210, 260, (228, 226, 218)); c.rect(0, 0, 210, 84, (92, 118, 110)); c.poly([(0, 84), (60, 34), (104, 66), (150, 22), (210, 84)], (62, 86, 78)); c.text(12, 92, "10", 30, RED, 700); c.text(56, 98, "十月  OCTOBER", 12, INK, 600)
	for i in range(31): x, y = 22 + (i + 2) % 7 * 28, 136 + (i + 2) // 7 * 22; c.text(x, y, str(i + 1), 11, RED if (i + 2) % 7 == 0 else INK, 500, "m"); i < 17 and c.line([(x - 7, y + 14), (x + 7, y + 1)], (60, 70, 110), 1)
	A.add("calendar", c)
	c = Cv(150, 150, (222, 206, 120)); hand(c, 16, 34, 110); hand(c, 16, 56, 100); hand(c, 16, 78, 70); A.add("sticky", c)
def film(name, w, h, f):
	y, x = np.mgrid[0:h * 2, 0:w * 2]; x = x / (w * 2) * 2 - 1; y = y / (h * 2) * 2 - 1; im = f(x, y); im = ndi.gaussian_filter(im, 1.4) + np.random.normal(0, .012, im.shape); im = np.clip(im, .025, .93); rgb = np.stack([im * .82, im * .93, im * 1.0], -1); p = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)
	d = ImageDraw.Draw(p); d.rectangle([w - 62, 6, w - 6, 26], fill=(196, 208, 212)); d.text((w - 58, 9), "R %04d" % R.randint(100, 9999), fill=(20, 24, 28), font=F(11, 600)); A.add(name, p, "print_gloss")
	A.sub(name + "_lit", name, 0, 0, 1, 1, "film_lit")
G = lambda d, s: np.exp(-(d / s) ** 2)
def ell(x, y, cx, cy, a, b, soft=.15): return 1 / (1 + np.exp((np.sqrt(((x - cx) / a) ** 2 + ((y - cy) / b) ** 2) - 1) / soft))
def chest(x, y):
	body = ell(x, y, 0, .15, .98, 1.25, .05) * .42; lung = ell(x, y, -.45, .02, .34, .66, .10) + ell(x, y, .45, .02, .33, .64, .10); im = .06 + body - lung * .30; im += G(x, .10) * .30 * (y < .95); im += G(np.mod(y * 7, 1) - .5, .18) * G(x, .07) * .10; im += ell(x, y, .16, .30, .30, .34, .10) * .24; im += ell(x, y, -.45, .92, .5, .26, .08) * .30 + ell(x, y, .45, .96, .5, .24, .08) * .28
	for s in (-1, 1):
		for i in range(9): yy = -.72 + i * .17; c = yy + .42 * (x * s - .08) ** 1 * .55 + .50 * np.maximum(x * s - .1, 0) ** 2.0; im += G(y - c, .026) * .085 * (x * s > .08) * (x * s < .84) + G(y - (yy + .34 - .55 * x * s), .02) * .04 * (x * s > .25) * (x * s < .84)
		im += G(y - (-.70 - .16 * (x * s) + .10 * np.sin(x * s * 4)), .035) * .20 * (x * s > .06) * (x * s < .82)
	return im
def bone(im, x, y, a, b, r, v=.42):
	a, b = np.array(a), np.array(b); d = b - a; t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1]) / (d @ d), 0, 1); q = np.hypot(x - a[0] - t * d[0], y - a[1] - t * d[1]); rr = r * (1 + .5 * (np.abs(t - .5) * 2) ** 4); s = 1 / (1 + np.exp((q / rr - 1) / .10)); return im + s * v * (.62 + .5 * np.clip(q / rr, 0, 1) ** 3)
def handf(x, y):
	im = np.full(x.shape, .05); tips = [(-.62, -.10), (-.36, -.72), (-.04, -.86), (.27, -.74), (.55, -.44)]; base = [(-.26, .52), (-.15, .22), (-.01, .18), (.13, .22), (.25, .30)]
	for (tx, ty), (bx, by) in zip(tips, base): im += ell(x, y, (tx + bx) / 2, (ty + by) / 2 + .05, .17, .56, .2) * .10
	im += ell(x, y, 0, .45, .40, .42, .12) * .16
	for (tx, ty), (bx, by) in zip(tips, base):
		k = [0, .42, .70, .88, 1.0]
		for i in range(4): im = bone(im, x, y, (bx + (tx - bx) * (k[i] + .02), by + (ty - by) * (k[i] + .02)), (bx + (tx - bx) * (k[i + 1] - .025), by + (ty - by) * (k[i + 1] - .025)), .050 - .008 * i, .40)
	for i in range(8): im += ell(x, y, -.17 + (i % 4) * .115, .44 + (i // 4) * .12, .06, .065, .12) * .34
	return bone(bone(im, x, y, (-.10, .74), (-.12, 1.1), .10), x, y, (.12, .74), (.15, 1.1), .075)
def spine(x, y):
	im = .07 + ell(x, y, 0, 0, .9, 1.6, .1) * .15
	for i in range(8): yy = -.95 + i * .26; im += ell(x, y, .03 * math.sin(i), yy, .19, .098, .10) * .36; im += ell(x, y, -.32, yy + .03, .16, .03, .3) * .16 + ell(x, y, .32, yy + .03, .16, .03, .3) * .16; im += ell(x, y, 0, yy + .06, .03, .08, .3) * .14
	return im
def skull(x, y):
	im = .05 + ell(x, y, .02, -.18, .72, .66, .035) * .36 - ell(x, y, .02, -.18, .64, .58, .05) * .12; im += ell(x, y, -.42, .36, .30, .36, .08) * .22; im -= ell(x, y, -.48, .06, .14, .13, .08) * .20; im += ell(x, y, -.30, .74, .34, .09, .14) * .30; im = bone(im, x, y, (.18, .22), (.08, .66), .08, .22)
	for i in range(8): im += ell(x, y, -.58 + i * .06, .56, .026, .075, .15) * .30
	for i in range(4): im += ell(x, y, .34 + .02 * i, .50 + i * .17, .12, .07, .12) * .26
	return im
def pelvis(x, y):
	im = .07 + ell(x, y, 0, .1, .95, 1.1, .08) * .16
	for s in (-1, 1): im += (ell(x, y, s * .48, -.28, .36, .42, .06) - ell(x, y, s * .50, -.32, .26, .32, .12) * .55) * .36; im = bone(im, x, y, (s * .52, .22), (s * .72, .40), .09, .3); im = bone(im, x, y, (s * .72, .36), (s * .64, 1.1), .10, .34); im += ell(x, y, s * .47, .16, .13, .12, .06) * .30; im += (ell(x, y, s * .20, .44, .22, .20, .08) - ell(x, y, s * .22, .44, .13, .11, .12)) * .34
	return im + ell(x, y, 0, -.28, .20, .34, .12) * .30 + sum(ell(x, y, 0, -.95 + .2 * i, .16, .075, .12) for i in range(3)) * .28
def gauges():
	c = Cv(200, 200, (228, 226, 214)); c.disc(100, 100, 99, (228, 226, 214), INK, 2.5)
	for i in range(60): a = math.radians(i * 6); r0 = 82 if i % 5 == 0 else 89; c.line([(100 + r0 * math.sin(a), 100 - r0 * math.cos(a)), (100 + 94 * math.sin(a), 100 - 94 * math.cos(a))], INK, 3 if i % 5 == 0 else 1.2)
	for i in range(1, 13): a = math.radians(i * 30); c.text(100 + 68 * math.sin(a), 100 - 68 * math.cos(a) - 11, str(i), 20, INK, 600, "m")
	A.add("clock_face", c)
	def gauge(n, t, mx, red, unit):
		c = Cv(120, 120, (230, 229, 222)); c.disc(60, 60, 59, (230, 229, 222), INK, 2); at = lambda q: math.radians(-135 + 270 * q)
		for i in range(41): a = at(i / 40); r0 = 42 if i % 5 == 0 else 48; c.line([(60 + r0 * math.sin(a), 60 - r0 * math.cos(a)), (60 + 53 * math.sin(a), 60 - 53 * math.cos(a))], RED if i / 40 > red else INK, 2 if i % 5 == 0 else .9)
		for i in range(0, 9, 2): a = at(i / 8); c.text(60 + 32 * math.sin(a), 60 - 32 * math.cos(a) - 5, "%g" % (mx * i / 8), 9, INK, 600, "m")
		c.text(60, 78, unit, 9, INK, 500, "m"); c.text(60, 92, t, 8, GREY, 500, "m"); A.add(n, c)
	gauge("gauge_o2", "O2", 25, .8, "MPa"); gauge("gauge_water", "", 16, .7, "bar"); gauge("gauge_temp", "", 120, .75, "°C"); gauge("gauge_vac", "VAC", 760, .9, "mmHg")
def screens():
	c = Cv(400, 300, (4, 8, 8)); t = (90, 214, 130); c.line([(6, 78), (394, 78)], t, 2.2); c.line([(6, 150), (394, 150)], (220, 196, 80), 1.8); c.line([(6, 216), (394, 216)], (90, 190, 214), 1.8); c.rect(0, 250, 400, 1, (50, 60, 60))
	c.text(8, 10, "II  x1.0", 13, t, 500); c.text(8, 100, "RESP", 13, (220, 196, 80), 500); c.text(8, 168, "SpO2", 13, (90, 190, 214), 500); c.text(388, 14, "--", 46, t, 600, "r"); c.text(388, 102, "--", 32, (220, 196, 80), 600, "r"); c.text(388, 168, "--", 32, (90, 190, 214), 600, "r"); c.text(8, 262, "BED 17-04", 15, (200, 206, 200), 500); c.text(388, 262, "04:17", 18, (200, 206, 200), 600, "r"); c.rect(150, 256, 110, 28, (130, 30, 24)); c.text(205, 260, "ASYSTOLE", 15, (240, 220, 200), 700, "m"); A.add("ecg_flat", c, "print_lit")
	c = Cv(300, 60, (166, 163, 146)); [c.rect(12 + i * 36, 12, 28, 18, (196, 193, 176), (110, 108, 98), .8, 3) for i in range(6)]; [c.text(26 + i * 36, 35, s, 8, INK, 500, "m") for i, s in enumerate("ALARM FREEZE LEAD NIBP REC PWR".split())]; c.disc(262, 28, 17, (90, 90, 84), INK, 1); c.disc(262, 28, 13, (120, 120, 112)); A.add("monitor_keys", c)
	c = Cv(420, 150, (120, 118, 106)); x0 = 8
	def key(x, y, w, l="", dark=False): c.rect(x, y, w, 19, (84, 82, 74)); c.rect(x + 1.2, y + .4, w - 2.4, 16, (168, 164, 146) if dark else (196, 192, 174), r=2.5); l and c.text(x + 5, y + 2, l, 8.5, INK, 500)
	[key(8 + i * 21.2 + (i > 0) * 8 + (i > 4) * 6 + (i > 8) * 6, 8, 20.4, "Esc" if i == 0 else "F%d" % i, i == 0 or 4 < i < 9) for i in range(13)]
	for r, (s, off) in enumerate((("`1234567890-=", 0), ("QWERTYUIOP[]\\", 31), ("ASDFGHJKL;'", 36), ("ZXCVBNM,./", 47))):
		off and key(8, 36 + r * 21, off - 1, "", True); [key(8 + off + i * 21.2, 36 + r * 21, 20.4, ch) for i, ch in enumerate(s)]; e = 8 + off + len(s) * 21.2; e < 292 and key(e, 36 + r * 21, 304 - e, "", True)
	key(8, 120, 28, "Ctrl", True); key(58, 120, 28, "Alt", True); key(88, 120, 130); key(220, 120, 28, "Alt", True); key(270, 120, 29, "Ctrl", True); [key(308 + i % 3 * 19, 36 + i // 3 * 21, 18.4, "", True) for i in range(6)]; key(327, 99, 18.4, "", True); [key(308 + i * 19, 120, 18.4, "", True) for i in range(3)]; [key(370 + i % 3 * 15, 36 + i // 3 * 21, 14.6, "789456123" [i] if i < 9 else "") for i in range(12)]; A.add("keyboard", c)
	c = Cv(120, 160, (150, 147, 132)); [(c.rect(10 + i % 3 * 35, 10 + i // 3 * 28, 30, 21, (206, 203, 188), (90, 90, 82), .8, 3), c.text(25 + i % 3 * 35, 13 + i // 3 * 28, "123456789*0#"[i], 12, INK, 600, "m")) for i in range(12)]; [c.rect(10, 126 + i * 11, 100, 7, (222, 220, 208)) for i in range(3)]; A.add("phone_keys", c)
	c = Cv(120, 34, (22, 26, 20)); c.text(60, 3, "88.8", 24, (50, 60, 44), 600, "m", True); A.add("lcd_dead", c); c = Cv(120, 34, (12, 14, 12)); c.text(60, 3, "11.4°C", 23, (214, 60, 44), 600, "m", True); A.add("lcd_fridge", c, "print_lit")
	c = Cv(90, 60, (10, 8, 8)); c.text(45, 6, "B1", 40, (230, 70, 40), 700, "m", True); A.add("lift_display", c, "print_lit"); c = Cv(90, 60, (16, 14, 14)); c.text(45, 6, "88", 40, (40, 26, 24), 700, "m", True); A.add("lift_display_off", c)
	c = Cv(200, 420, (150, 152, 150)); c.text(100, 12, "載重 1000 公斤  15 人", 11, INK, 500, "m"); names = ["8", "7", "6", "5", "4", "3", "2", "1", "B1", "B2"]
	for i, n in enumerate(names): x, y = 62 + i % 2 * 76, 64 + i // 2 * 52; c.disc(x, y, 19, (196, 197, 192), INK, 1.4); c.disc(x, y, 15.5, (178, 180, 176), (120, 120, 116), .8); c.text(x, y - 9, n, 15, INK, 600, "m")
	for i, n in enumerate(("◁▷", "▷◁")): x = 62 + i * 76; c.disc(x, 330, 19, (196, 197, 192), INK, 1.4); s = 1 if i == 0 else -1; c.poly([(x - 3, 322), (x - 3, 338), (x - 3 - 9 * s, 330)] if s > 0 else [(x - 12, 322), (x - 12, 338), (x - 3, 330)]); c.poly([(x + 3, 322), (x + 3, 338), (x + 12, 330)] if s > 0 else [(x + 12, 322), (x + 12, 338), (x + 3, 330)])
	c.disc(100, 384, 19, (196, 170, 60), INK, 1.4); c.poly([(100, 370), (112, 392), (88, 392)], INK); A.add("lift_panel", c)
def plates():
	for n, t, z, col in (("gas_o2", "O2", "氧氣", (34, 98, 66)), ("gas_air", "AIR", "空氣", (56, 60, 62)), ("gas_vac", "VAC", "真空", (150, 122, 40)), ("gas_n2o", "N2O", "笑氣", (42, 78, 128))): c = Cv(90, 60, col); c.text(45, 6, t, 26, WHITE, 700, "m"); c.text(45, 36, z, 15, WHITE, 600, "m"); A.add(n, c, "print_gloss")
	for n, z, e, col in (("cart_airway", "呼吸道", "AIRWAY", BLUE), ("cart_drugs", "急救藥品", "EMERGENCY DRUGS", RED), ("cart_iv", "靜脈輸液", "IV ACCESS", GREEN), ("cart_circ", "循環", "CIRCULATION", AMBER), ("cart_misc", "其他耗材", "SUPPLIES", (70, 74, 76))): c = Cv(220, 44, (228, 226, 216)); c.rect(0, 0, 14, 44, col); c.text(24, 7, z, 17, INK, 700); c.text(212, 17, e, 9, col, 700, "r"); A.add(n, c)
	c = Cv(150, 180, (196, 158, 40)); bio(c, 75, 62, .62, INK, (196, 158, 40)); c.text(75, 118, "感染性廢棄物", 16, INK, 700, "m"); c.text(75, 140, "SHARPS / BIOHAZARD", 11, INK, 700, "m"); c.rect(10, 160, 130, 1.6, INK); c.text(75, 164, "滿八分即更換", 9, INK, 500, "m"); A.add("sharps", c, "print_gloss")
	c = Cv(120, 150, (222, 226, 224)); c.text(60, 10, "手部消毒液", 17, TEAL, 700, "m"); c.text(60, 34, "HAND SANITISER", 11, TEAL, 700, "m"); c.limb([(36, 100), (52, 84), (84, 80)], (120, 160, 156), 15); c.poly([(62, 54), (70, 68), (54, 68)], TEAL); c.disc(62, 69, 7.6, TEAL); c.lines(16, 122, 88, 3, 7, (130, 134, 130), R); A.add("sanitiser", c, "print_gloss")
	c = Cv(200, 260, (30, 92, 62)); c.text(100, 14, "醫用氧氣", 26, WHITE, 700, "m"); c.text(100, 48, "MEDICAL OXYGEN", 15, WHITE, 700, "m"); c.poly([(100, 78), (142, 120), (100, 162), (58, 120)], (226, 196, 60)); c.disc(100, 116, 13, None, INK, 4); flame(c, 86, 88, .28, INK); c.lines(24, 178, 152, 7, 8, (190, 206, 194), R, 1.2); A.add("cylinder", c, "print_gloss")
	c = Cv(200, 260, (206, 202, 190)); c.rect(0, 0, 200, 46, (150, 34, 26)); c.text(100, 4, "乾粉滅火器", 19, WHITE, 700, "m"); c.text(100, 27, "DRY POWDER 5 KG", 11, WHITE, 700, "m"); extinguisher(c, 20, 62, .5, RED); extinguisher(c, 76, 62, .5, RED); extinguisher(c, 132, 62, .5, RED); [c.text(45 + i * 56, 116, s, 9, INK, 600, "m") for i, s in enumerate(("拉插梢", "握壓把", "向火源"))]; c.lines(16, 140, 168, 7, 8, (110, 110, 104), R, 1.2); c.rect(60, 206, 80, 40, (228, 226, 214), INK, 1); c.text(100, 211, "檢修期限", 9, INK, 600, "m"); hand(c, 70, 234, 50); A.add("extinguisher", c, "print_gloss")
	for i, col in enumerate(((40, 66, 94), (120, 40, 36), (58, 92, 70), (60, 62, 64), (150, 120, 54), (92, 70, 98))): c = Cv(56, 240, col); c.rect(6, 22, 44, 110, (226, 224, 210)); [c.text(28, 28 + k * 18, ch, 14, INK, 600, "m") for k, ch in enumerate(["交班紀錄", "藥品請領", "儀器保養", "病歷借閱", "感染管制", "護理常規"][i])]; c.text(28, 108, "%d" % (R.randint(1, 12)), 13, INK, 600, "m"); c.disc(28, 206, 11, (28, 28, 28), (150, 150, 146), 2.4); A.add("binder%d" % i, c)
	c = Cv(240, 90, (206, 160, 42)); hazard(c, 8, 4, .8, INK, (206, 160, 42), "bolt"); c.text(98, 14, "高壓危險", 26, INK, 700); c.text(98, 50, "DANGER 380 V", 17, INK, 700); A.add("hv", c, "print_gloss")
	c = Cv(300, 70, (206, 204, 192)); [(c.rect(6 + i * 36.5, 10, 33, 50, (226, 224, 214), (90, 90, 84), .8), c.text(22 + i * 36.5, 14, "%02d" % (i + 1), 9, INK, 600, "m"), hand(c, 10 + i * 36.5, 36, 24), hand(c, 10 + i * 36.5, 46, 20)) for i in range(8)]; A.add("breaker_tags", c)
	c = Cv(160, 90, (168, 40, 32)); c.text(80, 8, "火警", 30, WHITE, 700, "m"); c.text(80, 46, "FIRE ALARM", 15, WHITE, 700, "m"); c.text(80, 68, "強壓按鈕", 11, WHITE, 500, "m"); A.add("fire_call", c, "print_gloss")
	c = Cv(260, 200, (150, 118, 76)); c.rect(16, 14, 228, 110, None, (52, 42, 32), 2); c.text(130, 24, "醫療耗材", 34, (52, 42, 32), 700, "m"); c.text(130, 68, "MEDICAL SUPPLIES", 17, (52, 42, 32), 700, "m"); c.text(130, 96, "STERILE - KEEP DRY   24 PCS", 10, (52, 42, 32), 600, "m")
	for k in range(2): x = 30 + k * 44; c.poly([(x, 158), (x + 14, 138), (x + 28, 158)], (52, 42, 32)); c.rect(x + 9, 158, 10, 24, (52, 42, 32)); c.rect(x, 186, 28, 3, (52, 42, 32))
	c.poly([(140, 140), (170, 140), (160, 162), (150, 162)], (52, 42, 32)); c.rect(153, 160, 4, 20, (52, 42, 32)); c.rect(144, 180, 22, 4, (52, 42, 32)); c.text(246, 152, "3F-17", 20, (40, 44, 80), 700, "r"); A.add("box_print", c)
	c = Cv(300, 110, (206, 216, 218)); c.rect(0, 0, 300, 30, (44, 86, 116)); c.text(12, 4, "檢診手套", 20, WHITE, 700); c.text(288, 10, "NON-STERILE", 10, WHITE, 600, "r"); c.text(12, 40, "EXAMINATION GLOVES", 17, (44, 86, 116), 700); c.text(12, 64, "無粉  100 只  M", 14, INK, 500); c.lines(12, 88, 150, 2, 7, (120, 128, 130), R); c.limb([(236, 98), (236, 66)], (120, 156, 176), 26); [c.limb([(226 + i * 7, 62), (222 + i * 9.5, 42 + abs(i - 1.5) * 3)], (120, 156, 176), 7) for i in range(4)]; c.limb([(246, 80), (262, 68)], (120, 156, 176), 7); A.add("glove_box", c)
	c = Cv(180, 120, (226, 222, 206)); c.text(12, 10, "寄件 / 收件", 11, INK, 600); [hand(c, 12, 36 + i * 15, 150 - i * 20) for i in range(4)]; c.rect(110, 86, 60, 24, WHITE); [c.rect(112 + i * 3, 88, R.choice([1, 2]), 20, INK) for i in range(19)]; A.add("box_label", c)
def machines():
	c = Cv(420, 780, (24, 30, 38)); c.rect(0, 0, 420, 96, (58, 84, 92)); c.text(210, 14, "清涼一下", 38, (206, 212, 206), 700, "m"); c.text(210, 62, "COLD DRINKS", 18, (206, 212, 206), 600, "m"); cols = [(142, 52, 40), (46, 96, 78), (170, 128, 50), (62, 84, 122), (112, 120, 116), (128, 74, 100), (190, 184, 166)]
	for r in range(5):
		y = 112 + r * 104; c.rect(16, y, 388, 96, (10, 13, 16))
		for i in range(8):
			x = 24 + i * 47.5; col = R.choice(cols); h = 62 if r % 2 else 70; c.rect(x + 4, y + 82 - h, 34, h, col, r=5); c.rect(x + 4, y + 82 - h, 34, 6, (150, 152, 150), r=2); c.rect(x + 8, y + 82 - h * .62, 26, h * .34, tuple(min(255, int(q * 1.5 + 30)) for q in col)); c.rect(x + 31, y + 82 - h, 3, h, tuple(int(q * .6) for q in col)); c.rect(x + 9, y + 86, 24, 7, (60, 62, 60)); c.text(x + 21, y + 85, "20", 7, (190, 190, 184), 600, "m")
	c.rect(16, 640, 388, 124, (36, 42, 50)); c.rect(300, 652, 88, 40, (16, 20, 16)); c.text(344, 656, "SOLD OUT", 13, (70, 60, 40), 600, "m"); c.rect(330, 704, 30, 8, (8, 8, 8)); c.text(24, 660, "本機故障  請洽總務", 16, (196, 190, 170), 600); c.text(24, 690, "OUT OF ORDER", 13, (150, 146, 132), 600); im = c.done(); A.add("vending", im.point(lambda v: int(v * .62)), "print_gloss")
	c = Cv(320, 200, (92, 96, 94)); [c.rect(14 + i * 48, 14, 40, 60, (30, 32, 32), (150, 152, 148), 1.4) for i in range(3)]; [c.rect(20 + i * 48, 40, 28, 24, (160, 164, 158)) for i in range(3)]; [(c.disc(180 + i * 46, 44, 18, (196, 194, 184), INK, 1.6), c.line([(180 + i * 46, 44), (180 + i * 46 + 9, 34)], INK, 1.8)) for i in range(3)]; [c.disc(32 + i * 42, 120, 13, [(40, 98, 64), (40, 40, 42), (42, 76, 124)][i % 3], INK, 1.4) for i in range(7)]; [c.text(32 + i * 42, 140, s, 9, WHITE, 500, "m") for i, s in enumerate("O2 AIR N2O APL VOL RATE PEEP".split())]; [c.rect(16 + i * 24, 166, 18, 12, (174, 172, 158), INK, .7) for i in range(12)]; A.add("anaes_panel", c)
def tactical():
	c = Cv(240, 90, (176, 160, 112)); c.text(12, 8, "FIELD DRESSING", 22, (40, 40, 30), 700); c.text(12, 36, "壓力止血繃帶", 16, (40, 40, 30), 700); c.lines(12, 62, 150, 3, 7, (70, 66, 50), R, 1.3); cross(c, 186, 22, .46, (120, 40, 30)); A.add("dressing", c)
	c = Cv(240, 90, (70, 74, 56)); y = (206, 178, 70); c.text(12, 8, "5.56 x 45  BALL", 21, y, 700); c.text(12, 36, "420 RDS IN CARTONS", 13, y, 600); c.text(12, 56, "LOT DA-0417", 13, y, 600); hazard(c, 178, 18, .54, y, (70, 74, 56)); A.add("ammo_print", c)
	c = Cv(200, 70, (206, 200, 180)); c.rect(0, 0, 200, 16, RED); c.text(100, 1, "機密  SEALED", 11, WHITE, 700, "m"); c.text(10, 22, "NO. 17-0417", 14, INK, 600, "l", True); hand(c, 10, 50, 120); bar = 130; [c.rect(bar + i * 3, 26, R.choice([1, 2]), 34, INK) for i in range(20)]; A.add("case_tag", c)
	c = Cv(200, 110, (30, 33, 34)); c.text(12, 10, "ENCRYPTED VOLUME", 14, (200, 200, 190), 700); c.text(12, 30, "加密儲存裝置", 13, (200, 200, 190), 600); c.rect(12, 54, 176, 1.2, AMBER); c.text(12, 62, "AES-256  2 TB", 11, (170, 172, 164), 500, "l", True); c.text(12, 80, "SN 38A4-117C", 11, (170, 172, 164), 500, "l", True); A.add("drive_label", c, "print_gloss")
	# paper silhouettes: plain grey torso and an unarmed, hands-raised no-shoot
	def sil(n, bg, col, ring, raised):
		c = Cv(300, 480, bg); b = [(0, 0)]; sh = [(150 - 88, 150), (150 + 88, 150)]; c.disc(150, 74, 40, col); c.poly([(134, 104), (166, 104), (172, 128), (232, 148), (246, 190), (240, 480), (60, 480), (54, 190), (68, 148), (128, 128)], col)
		if raised: c.limb([(66, 176), (30, 120), (52, 56)], col, 30); c.limb([(234, 176), (270, 120), (248, 56)], col, 30); c.disc(54, 42, 18, col); c.disc(246, 42, 18, col)
		if ring: [c.disc(150, 236, r, None, ring, 1.6) for r in (22, 46, 72)]; c.disc(150, 236, 3, ring); c.disc(150, 74, 20, None, ring, 1.6); [c.text(150, 236 - r + 3, str(q), 11, ring, 600, "m") for r, q in ((22, 10), (46, 9), (72, 8))]
		else: c.disc(150, 250, 34, None, WHITE, 5); c.line([(126, 226), (174, 274)], WHITE, 5)
		c.rect(4, 4, 292, 472, None, GREY, .8); c.text(290, 460, "DA-T%d" % (2 if raised else 1), 9, GREY, 500, "r"); A.add(n, c)
	sil("target_threat", (206, 200, 184), (66, 68, 68), (214, 210, 198), False); sil("target_civil", (206, 200, 184), (66, 96, 122), None, True)
	c = Cv(300, 300, (206, 200, 184)); [c.disc(150, 150, r, (56, 58, 58) if r < 80 else None, (200, 196, 184) if r < 80 else (56, 58, 58), 1.6) for r in (140, 120, 100, 78, 60, 40, 20)]; A.add("target_rings", c)
	for i in range(6): c = Cv(120, 160, (84, 92, 78)); c.text(60, 8, "ABCDEF"[i], 118, (214, 208, 190), 700, "m"); A.add("panel_%s" % "abcdef"[i], c)
def stains():
	"""Mineral ceiling tile with dried water rings."""
	n = 512; fx = np.fft.fftfreq(n, 1 / n); f = np.hypot(fx, fx[:, None]); f[0, 0] = 1
	def noise(b, lo=1): a = f ** (-b / 2); a[f < lo] = 0; a[0, 0] = 0; q = np.real(np.fft.ifft2(np.fft.fft2(np.random.standard_normal((n, n))) * a)); return q / q.std()
	y, x = np.mgrid[0:n, 0:n] / n; w = noise(2.8); fine = noise(.6, 40); pits = np.clip(noise(1.0, 30) - 1.5, 0, 1); base = np.stack([.74 + .012 * fine, .725 + .012 * fine, .68 + .012 * fine], -1); st = np.zeros((n, n))
	for cx, cy, r, k in ((.40, .42, .30, 1.0), (.46, .50, .20, .8), (.72, .74, .13, .7), (.30, .30, .12, .6)):
		d = np.hypot(x - cx, y - cy) + .035 * w * (.6 + r); st = np.maximum(st, k * (np.exp(-((d - r) / .010) ** 2) * .85 + .38 / (1 + np.exp((d - r) / .006)) * (.7 + .3 * np.clip(d / r, 0, 1))))
	col = base * (1 - st[..., None] * np.array([.34, .50, .74])) * (1 - .45 * pits[..., None]); A.add("tile_stain", Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)), "tile_stain")
stains(); docs(); poster(); film("film_chest", 230, 280, chest); film("film_hand", 200, 260, handf); film("film_spine", 160, 300, spine); film("film_skull", 220, 260, skull); film("film_pelvis", 280, 230, pelvis); gauges(); screens(); plates(); machines(); tactical(); A.save()
