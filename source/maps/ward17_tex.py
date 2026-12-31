"""tools/venv/bin/python source/maps/ward17_tex.py   draws the printed matter of WARD 17: door plates, floor numbers, shift roster, bed board, notices, box labels."""
import os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."); OUT = f"{R}/game/maps/ward17/tex"; F = f"{R}/game/assets/fonts"
INK, GRN, RED, BLUE = (44, 46, 44), (62, 92, 78), (163, 48, 38), (46, 84, 128)


def zh(s, w="Medium"): return ImageFont.truetype(f"{F}/IBMPlexSansTC-{w}.ttf", s)
def en(s): return ImageFont.truetype(f"{F}/IBMPlexSans-VF.ttf", s)


def aged(im, seed=1, dirt=0.10, yellow=0.05):
    """Uneven yellowing, fine dirt and a darker rim, so printed things sit in the same air as the walls."""
    r = np.random.default_rng(seed); a = np.asarray(im.convert("RGB")).astype(np.float32) / 255; h, w = a.shape[:2]
    def noise(n): return np.asarray(Image.fromarray((r.random((max(2, h * n // max(h, w) + 1), max(2, w * n // max(h, w) + 1))) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(np.float32) / 255
    m = noise(6) * 0.6 + noise(24) * 0.4; y, x = np.mgrid[0:h, 0:w]; e = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)) / (min(h, w) * 0.12); rim = np.clip(1 - e, 0, 1) ** 2
    k = 1 - dirt * (0.35 + 0.9 * m) - 0.12 * rim - 0.05 * noise(200); a *= k[..., None]; a[..., 2] *= 1 - yellow * (0.6 + m); a[..., 1] *= 1 - yellow * 0.25; return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


def save(im, name): im.save(f"{OUT}/{name}.png", optimize=True); print(name, im.size)


def plates():
    P = dict(exam1=("第一診察室", "Examination 1", GRN), exam2=("第二診察室", "Examination 2", GRN), exam3=("第三診察室", "Examination 3", GRN), admin=("行政辦公室", "Administration", (120, 118, 110)), lift=("電梯", "Lifts", BLUE), reception=("掛號批價", "Registration", BLUE), wardA=("A 病房", "Ward A", (190, 146, 52)), wardB=("B 病房", "Ward B", (190, 146, 52)), wardC=("C 病房", "Ward C", (190, 146, 52)), wardD=("D 病房", "Ward D", (190, 146, 52)), scrub=("刷手更衣", "Scrub Room", RED), duty=("值班室", "On-call Room", (120, 118, 110)), workshop=("維修工坊", "Maintenance", (120, 118, 110)), plant=("空調機房", "Air Handling", RED))
    for i, (n, (a, b, c)) in enumerate(P.items()):
        im = Image.new("RGB", (512, 256), (224, 221, 210)); d = ImageDraw.Draw(im); d.rectangle((0, 0, 34, 256), fill=c); d.text((66, 42), a, font=zh(82 if len(a) < 6 else 74), fill=GRN); d.text((68, 160), b, font=en(42), fill=(110, 112, 106)); [d.ellipse((x - 7, y - 7, x + 7, y + 7), fill=(150, 148, 140)) for x, y in ((52, 18), (494, 18), (52, 238), (494, 238))]; save(aged(im, i + 5), "plate_" + n)


def floors():
    for i, (n, a) in enumerate((("floor_1", "1"), ("floor_3", "3"), ("floor_b1", "B1"))):
        im = Image.new("L", (512, 512), 0); d = ImageDraw.Draw(im); d.text((256, 200), a, font=en(360), fill=255, anchor="mm"); d.text((256, 440), "樓  FLOOR", font=zh(58), fill=255, anchor="mm"); r = np.random.default_rng(i)
        m = np.asarray(im).astype(np.float32) / 255; w = np.asarray(Image.fromarray((r.random((90, 90)) * 255).astype(np.uint8)).resize((512, 512), Image.BICUBIC)).astype(np.float32) / 255; m *= np.clip((w - 0.12) * 6, 0.25, 1); out = np.dstack([np.full((512, 512), v, np.uint8) for v in GRN] + [(m * 235).astype(np.uint8)]); save(Image.fromarray(out), n)
    im = Image.new("L", (1536, 768), 0); d = ImageDraw.Draw(im); d.text((768, 250), "第十七病區", font=zh(280), fill=255, anchor="mm"); d.text((768, 560), "WARD 17", font=en(230), fill=255, anchor="mm"); r = np.random.default_rng(9); m = np.asarray(im).astype(np.float32) / 255; w = np.asarray(Image.fromarray((r.random((64, 128)) * 255).astype(np.uint8)).resize((1536, 768), Image.BICUBIC)).astype(np.float32) / 255; m *= np.clip((w - 0.15) * 6, 0.2, 1); im = Image.fromarray(np.dstack([np.full((768, 1536), v, np.uint8) for v in GRN] + [(m * 230).astype(np.uint8)])); save(im.resize((1024, 512), Image.LANCZOS), "ward_big")


def roster():
    """Night roster: seven people, one crossed out by hand and nobody written in instead."""
    W, H = 868, 1176; im = Image.new("RGB", (W, H), (232, 229, 218)); d = ImageDraw.Draw(im); r = random.Random(4)
    d.text((W / 2, 60), "第十七病區  護理人員輪值表", font=zh(44), fill=INK, anchor="mm"); d.text((W / 2, 106), "Ward 17  Nursing roster  ·  week 51", font=en(24), fill=(110, 110, 104), anchor="mm")
    x0, y0, cw, rh = 40, 150, 74, 96; names = ("林淑芬", "陳雅惠", "黃志明", "張美玲", "吳佩珊", "蔡宗翰", "許文英", "鄭麗君"); days = "日一二三四五六"
    d.rectangle((x0, y0, W - 40, y0 + 60), fill=(196, 206, 196)); d.text((x0 + 100, y0 + 30), "姓名", font=zh(30), fill=INK, anchor="mm"); [d.text((x0 + 215 + i * cw + cw / 2, y0 + 30), c, font=zh(30), fill=RED if i in (0, 6) else INK, anchor="mm") for i, c in enumerate(days)]
    for j, n in enumerate(names):
        y = y0 + 60 + j * rh; d.line((x0, y, W - 40, y), fill=(130, 132, 126), width=2); d.text((x0 + 100, y + rh / 2), n, font=zh(38, "Regular"), fill=INK, anchor="mm")
        for i in range(7): s = r.choice("日夜夜小休休"); s = "夜" if i > 3 and j % 2 == 0 and s == "休" else s; d.text((x0 + 215 + i * cw + cw / 2, y + rh / 2), s, font=zh(30, "Regular"), fill={"夜": BLUE, "休": (160, 158, 150)}.get(s, INK), anchor="mm")
    b = y0 + 60 + len(names) * rh; d.line((x0, b, W - 40, b), fill=(130, 132, 126), width=2); [d.line((x, y0, x, b), fill=(150, 152, 146), width=2) for x in [x0, x0 + 215] + [x0 + 215 + i * cw for i in range(1, 8)]]
    y = y0 + 60 + 4 * rh + rh / 2                                            # one name struck through, twice, hard
    for k in range(3): P = [(x0 + 14 + t * (W - 110 if k == 2 else 180) / 14, y + (k - 1) * 9 + 5 * np.sin(t * 1.3 + k) + r.uniform(-2, 2)) for t in range(15)]; d.line(P, fill=(168, 34, 30), width=6 if k < 2 else 4, joint="curve")
    d.text((x0 + 10, b + 46), "交班請簽名。最後離開者請關閉氧氣總閥。", font=zh(27, "Regular"), fill=INK); d.text((x0 + 10, b + 92), "Last one out closes the oxygen main.", font=en(23), fill=(110, 110, 104)); save(aged(im, 3, 0.12, 0.08), "roster")


def bedboard():
    W, H = 1280, 880; im = Image.new("RGB", (W, H), (222, 226, 224)); d = ImageDraw.Draw(im); r = random.Random(8); d.text((44, 26), "病床動態", font=zh(58), fill=BLUE); d.text((310, 48), "BED BOARD   04:17", font=en(34), fill=(90, 96, 100)); cols = [40, 230, 520, 900, 1240]
    for i, h in enumerate(("床號", "狀態", "轉送", "備註")): d.text((cols[i] + 10, 118), h, font=zh(32), fill=INK)
    S = (("1701", "已轉出", "✓ 02:40"), ("1702", "已轉出", "✓ 02:55"), ("1703", "待轉", "03:30"), ("1704", "待轉", ""), ("1705", "空床", ""), ("1706", "已轉出", "✓ 03:05"), ("1707", "待轉", "04:10"), ("1708", "", ""), ("1709", "空床", ""), ("1710", "待轉", ""))
    for j, (a, b, c) in enumerate(S):
        y = 170 + j * 68; d.line((40, y, W - 40, y), fill=(150, 158, 160), width=2); d.text((50, y + 12), a, font=en(40), fill=INK); d.text((240, y + 10), b, font=zh(38, "Regular"), fill=RED if b == "待轉" else (60, 110, 76) if b == "已轉出" else (130, 132, 130)); d.text((530, y + 12), c.replace("✓ ", ""), font=en(38), fill=BLUE)
        if "✓" in c: d.line([(790, y + 34), (806, y + 52), (842, y + 16)], fill=(60, 110, 76), width=7)
    d.text((915, 182), "救護車 2 台", font=zh(36, "Regular"), fill=RED); d.text((915, 318), "等電梯", font=zh(36, "Regular"), fill=BLUE); d.text((915, 590), "家屬未到", font=zh(36, "Regular"), fill=BLUE); [d.line((x, 112, x, 170 + 680), fill=(150, 158, 160), width=2) for x in cols]
    s = Image.new("L", (W, H), 0); q = ImageDraw.Draw(s); [q.line([(900 + r.uniform(-20, 60), 680 + k * 9), (1200 + r.uniform(-60, 30), 660 + k * 10)], fill=70, width=26) for k in range(12)]; im.paste((206, 212, 214), (0, 0), s.filter(ImageFilter.GaussianBlur(9))); save(aged(im, 12, 0.06, 0.02).resize((1024, 704), Image.LANCZOS), "bedboard")


def notices():
    W, H = 595, 842; im = Image.new("RGB", (W, H), (236, 233, 224)); d = ImageDraw.Draw(im); d.rectangle((0, 0, W, 120), fill=GRN); d.text((W / 2, 58), "停止收治公告", font=zh(58), fill=(236, 233, 224), anchor="mm"); y = 168
    for t in ("本院第十七病區自即日起", "停止收治病人。", "", "現有病人分批轉送，", "請家屬向護理站洽詢。", "", "轉送期間電梯優先", "供病床使用。"): d.text((52, y), t, font=zh(36, "Regular"), fill=INK); y += 47
    for t in ("Ward 17 no longer admits patients.", "Transfers continue through the night.", "Please leave the lifts to the beds."): d.text((52, y + 14), t, font=en(24), fill=(104, 106, 100)); y += 34
    d.ellipse((W - 190, H - 190, W - 60, H - 60), outline=RED, width=5); d.text((W - 125, H - 126), "院方\n公告", font=zh(34), fill=RED, anchor="mm", align="center"); save(aged(im, 21, 0.12, 0.10), "notice_closure")
    im = Image.new("RGB", (298, 421), (236, 232, 214)); d = ImageDraw.Draw(im); d.text((149, 120), "電梯\n病床優先", font=zh(56), fill=RED, anchor="mm", align="center"); d.text((149, 270), "BEDS FIRST", font=en(36), fill=INK, anchor="mm"); save(aged(im, 31, 0.12, 0.12), "notice_lift")
    im = Image.new("RGB", (1440, 200), (150, 26, 20)); d = ImageDraw.Draw(im); d.text((420, 96), "急診入口", font=zh(150), fill=(255, 246, 236), anchor="mm"); d.text((1060, 100), "EMERGENCY", font=en(104), fill=(255, 246, 236), anchor="mm"); save(im, "emergency")
    im = Image.new("RGB", (1100, 150), (218, 216, 206)); d = ImageDraw.Draw(im); d.rectangle((0, 0, 1100, 14), fill=GRN); d.text((290, 82), "掛號 · 批價", font=zh(92), fill=GRN, anchor="mm"); d.text((790, 84), "REGISTRATION", font=en(62), fill=(100, 104, 98), anchor="mm"); save(aged(im, 41), "registration")


def labels():
    """8 x 4 atlas of handwritten and typed record labels."""
    r = random.Random(6); W, H = 1024, 512; im = Image.new("RGB", (W, H)); d = ImageDraw.Draw(im)
    for i in range(32):
        x, y = (i % 8) * 128, (i // 8) * 128; paper = r.choice(((226, 222, 208), (232, 230, 220), (214, 204, 172), (220, 216, 200))); d.rectangle((x, y, x + 127, y + 127), fill=paper); c = r.choice((GRN, BLUE, RED, INK, INK)); d.rectangle((x, y, x + 127, y + 26), fill=c); d.text((x + 64, y + 12), r.choice(("病歷", "病歷", "X 光片", "檢驗", "護理紀錄")), font=zh(19), fill=(236, 233, 224), anchor="mm"); yr = r.randint(1968, 1994); d.text((x + 64, y + 52), str(yr), font=en(34), fill=INK, anchor="mm"); a = r.randint(1, 80) * 25; d.text((x + 64, y + 82), f"{a:04d}-{a + 24:04d}", font=en(21), fill=(70, 72, 70), anchor="mm")
        if r.random() < 0.35: d.line([(x + 16, y + 106 + r.uniform(-3, 3)), (x + 60, y + 102), (x + 112, y + 108 + r.uniform(-4, 4))], fill=RED, width=4)
        else: d.text((x + 64, y + 107), r.choice(("保存 15 年", "移交", "第十七病區", "待銷毀")), font=zh(17, "Regular"), fill=(90, 90, 86), anchor="mm")
    save(aged(im, 51, 0.14, 0.09), "labels")


def van():
    """Lettering and number plate of the ambulance."""
    im = Image.new("L", (1024, 256), 0); d = ImageDraw.Draw(im); d.text((14, 78), "和安綜合醫院", font=zh(102), fill=255, anchor="lm"); d.text((1010, 78), "救護車", font=zh(102), fill=255, anchor="rm"); d.text((16, 196), "HE-AN GENERAL HOSPITAL", font=en(47), fill=255, anchor="lm"); d.text((1010, 196), "AMBULANCE", font=en(47), fill=255, anchor="rm")
    r = np.random.default_rng(12); m = np.asarray(im).astype(np.float32) / 255; w = np.asarray(Image.fromarray((r.random((72, 288)) * 255).astype(np.uint8)).resize((1024, 256), Image.BICUBIC)).astype(np.float32) / 255; m *= np.clip((w - 0.06) * 8, 0.35, 1); save(Image.fromarray(np.dstack([np.full((256, 1024), v, np.uint8) for v in (128, 22, 16)] + [(m * 245).astype(np.uint8)])), "van_side")
    im = Image.new("RGB", (256, 128), (222, 222, 214)); d = ImageDraw.Draw(im); d.rectangle((4, 4, 251, 123), outline=(40, 44, 42), width=3); d.text((128, 66), "HA · 0417", font=en(47), fill=(34, 38, 36), anchor="mm"); save(aged(im, 61, 0.22, 0.06), "van_plate")


os.makedirs(OUT, exist_ok=True); plates(); floors(); roster(); bedboard(); notices(); labels(); van()
