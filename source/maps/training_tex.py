"""tools/venv/bin/python source/maps/training_tex.py [name ...]   textures of the training hall.
OSB sheets come from Poly Haven "oriented_strand_board" (CC0; raw files in downloads/textures/ph_oriented_strand_board),
everything else is drawn here: stencils, spray marks, bullet clusters, boards."""
import math, os, random, sys, zlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."); OUT = f"{R}/game/maps/training/tex"; RAW = f"{R}/downloads/textures"; os.makedirs(OUT, exist_ok=True)
IMPORT = open(f"{R}/game/assets/textures/surf/concrete_cast_n.webp.import").read()


def importer(name, normal=False, alpha=False):
    """Block compression with mipmaps; without this file the first import would store the picture uncompressed."""
    p = f"{OUT}/{name}.import"
    if os.path.exists(p): return
    params = IMPORT[IMPORT.index("[params]"):].replace("compress/normal_map=2", "compress/normal_map=" + ("2" if normal else "0")).replace("roughness/mode=1", "roughness/mode=" + ("1" if normal else "0"))
    if alpha: params = params.replace("process/fix_alpha_border=false", "process/fix_alpha_border=true")
    open(p, "w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://maps/training/tex/%s"\n\n%s' % (name, params))


def save(a, name, normal=False):
    im = Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)); im.save(f"{OUT}/{name}", quality=90, method=6, exact=True) if name.endswith("webp") else im.save(f"{OUT}/{name}"); importer(name, normal, im.mode == "RGBA"); print(name, im.size, os.path.getsize(f"{OUT}/{name}") // 1024, "KB")


def noise(h, w, cells, seed, octaves=4):
    r = np.random.default_rng(seed); out = np.zeros((h, w), np.float32); amp = 1.0; tot = 0
    for o in range(octaves):
        n = min(cells << o, min(h, w)); g = r.random((n, n)).astype(np.float32); g = np.pad(g, ((0, 1), (0, 1)), "wrap"); out += amp * np.asarray(Image.fromarray(g).resize((w, h), Image.BICUBIC)); tot += amp; amp *= 0.5
    return out / tot


def osb():
    """Two 1.25 x 2.5 m sheets per tile: open joints, screw heads, a darker edge, pencil and boot dirt."""
    S = 2048; d = f"{RAW}/ph_oriented_strand_board"; rd = lambda n: np.asarray(Image.open(f"{d}/{n}.jpg").convert("RGB").resize((S, S), Image.LANCZOS)).astype(np.float32) / 255
    c, n, r = rd("diff"), rd("nor"), rd("rough")[..., 0]; half = S // 2; c[:, half:] = np.roll(c[:, half:][::-1], 311, 0); n2 = np.roll(n[:, half:][::-1], 311, 0); n2[..., 1] = 1 - n2[..., 1]; n[:, half:] = n2; r[:, half:] = np.roll(r[:, half:][::-1], 311, 0)
    y, x = np.mgrid[0:S, 0:S].astype(np.float32); mm = 2500.0 / S; dx = np.minimum(np.abs(((x + half / 2) % half) - half / 2), half) * mm; dy = np.minimum(y, S - y) * mm; e = np.minimum(dx, dy)          # distance from the nearest sheet edge in mm
    tone = 1.0 + (noise(S, S, 6, 3) - 0.5) * 0.30; tone[:, half:] *= 0.93; c = c * tone[..., None]; g = c.mean(-1, keepdims=True); c = g + (c - g) * 0.80
    gap = np.clip((3.2 - e) / 1.2, 0, 1); edge = np.exp(-e / 14.0); c *= (1 - 0.35 * edge[..., None]); ao = 1 - 0.5 * edge; h = -gap * 4.0
    for sx in (18, 625, 1232):
        for px in (sx, sx + 1250):
            for j in range(9):
                py = 24 + j * 306.5; cx, cy = px / mm + random.Random(px * 7 + j).uniform(-3, 3), min(py, 2476) / mm; q = np.hypot((x - cx), (y - cy)) * mm; m = np.clip((4.6 - q) / 0.9, 0, 1); ring = np.exp(-((q - 5.2) / 1.6) ** 2); c = c * (1 - m[..., None]) + np.array([0.20, 0.19, 0.17]) * m[..., None]; c *= 1 - 0.35 * ring[..., None]; h -= m * 1.2; r = r * (1 - m) + 0.35 * m
    dirt = np.clip(noise(S, S, 5, 8) * 1.7 - 0.72, 0, 1); c *= 1 - 0.28 * dirt[..., None] * np.array([0.9, 1.0, 1.1]); c = c * (1 - gap[..., None] * 0.92)
    gx = np.gradient(h, axis=1) * 0.9; gy = np.gradient(h, axis=0) * 0.9; nx = np.clip(n[..., 0] - gx * 0.5, 0, 1); ny = np.clip(n[..., 1] + gy * 0.5, 0, 1); ao = ao * (1 - gap * 0.6)
    save(np.dstack([c, 1 - gap]), "osb_c.webp"); lum = c.mean(-1, keepdims=True); coat = np.clip(0.80 + 0.5 * (noise(S, S, 10, 21) - 0.5), 0, 1)[..., None]; worn = np.clip(noise(S, S, 60, 22, 3) * 3 - 2.05, 0, 1)[..., None]; paint = (0.50 + 0.42 * lum) * np.array([1.0, 0.985, 0.94]); k = coat * (1 - worn * 0.8); w = c * (1 - k) + paint * k; save(np.dstack([w * (1 - gap[..., None] * 0.9), 1 - gap]), "osb_white_c.webp")
    save(np.dstack([nx, ny, np.clip(r * 0.9 + 0.12, 0, 1), ao]), "osb_n.webp", True)


FONT = f"{R}/game/assets/fonts/NotoSansTC-VF.ttf"
def font(size, weight=800):
    f = ImageFont.truetype(FONT, size)
    try: f.set_variation_by_axes([weight])
    except Exception: pass
    return f


def distress(m, seed, amount=0.5, soft=0.8):
    """Paint through a stencil on rough board: thin patches, overspray, missing flakes."""
    h, w = m.shape; a = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(soft))).astype(np.float32) / 255; k = noise(h, w, 9, seed, 5); fine = noise(h, w, 90, seed + 1, 2); keep = np.clip((k * 0.7 + fine * 0.5 - 0.28 * amount - 0.10) * 5, 0, 1)
    halo = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(w * 0.018))).astype(np.float32) / 255; speck = (np.random.default_rng(seed).random((h, w)) < 0.22) * halo * 0.35
    return np.clip(np.maximum(a * keep, speck), 0, 1)


def stencils():
    for t, name, size in [(str(i), f"stencil_{i}", 400) for i in range(1, 10)] + [("A", "stencil_a", 400), ("B", "stencil_b", 400), ("C", "stencil_c", 400)]:
        im = Image.new("L", (512, 512), 0); d = ImageDraw.Draw(im); f = font(size, 900); b = d.textbbox((0, 0), t, font=f); x = 256 - (b[0] + b[2]) / 2; d.text((x, 256 - (b[1] + b[3]) / 2), t, font=f, fill=255)
        for yy in (150, 352): d.rectangle((0, yy, 512, yy + 12), fill=0) if t not in "17" else None                      # stencil bridges
        m = distress(np.asarray(im).astype(np.float32) / 255, zlib.crc32(name.encode()) % 999); save(np.dstack([np.ones_like(m) * 0.86, np.ones_like(m) * 0.85, np.ones_like(m) * 0.80, m]), name + ".png")
    for t, name, col, w in (("射擊線  FIRING LINE", "text_line", (0.82, 0.60, 0.13), 2048), ("停  HOLD", "text_hold", (0.70, 0.13, 0.08), 1024), ("訓練屋  LIVE HOUSE", "text_house", (0.12, 0.12, 0.11), 2048), ("暗房  DARK ROOM", "text_dark", (0.86, 0.85, 0.80), 2048), ("投擲區  THROW AREA", "text_throw", (0.12, 0.12, 0.11), 2048), ("出口  OUT", "text_out", (0.12, 0.12, 0.11), 1024), ("入口  IN", "text_in", (0.12, 0.12, 0.11), 1024)):
        im = Image.new("L", (w, 256), 0); d = ImageDraw.Draw(im); f = font(150, 800); b = d.textbbox((0, 0), t, font=f); d.text((w / 2 - (b[0] + b[2]) / 2, 128 - (b[1] + b[3]) / 2), t, font=f, fill=255); m = distress(np.asarray(im).astype(np.float32) / 255, zlib.crc32(name.encode()) % 997, 0.4); save(np.dstack([np.full_like(m, v) for v in col] + [m]), name + ".png")


def sprays():
    """Marks made by hand with a can: soft edge, droplets, a run where the hand stopped."""
    rnd = random.Random(4)
    def can(paths, name, col, r=17, runs=()):
        S = 512; a = np.zeros((S, S), np.float32); y, x = np.mgrid[0:S, 0:S].astype(np.float32)
        for P in paths:
            for (x0, y0), (x1, y1) in zip(P, P[1:]):
                L = math.hypot(x1 - x0, y1 - y0); n = max(2, int(L / 5))
                for i in range(n): t = i / n; cx = x0 + (x1 - x0) * t + rnd.uniform(-1, 1); cy = y0 + (y1 - y0) * t + rnd.uniform(-1, 1); a += 0.30 * np.exp(-((x - cx) ** 2 + (y - cy) ** 2) / (r * r))
        for cx, cy, l in runs: t = np.clip((y - cy) / l, 0, 1); a += 0.9 * np.exp(-((x - cx) / 4.5) ** 2) * (y > cy) * (y < cy + l) * (1 - t * 0.4)
        a = 1 - np.exp(-a * 1.5); g = np.random.default_rng(len(name)).random((S, S)); a = np.where(a < 0.45, (g < a * 0.8) * 0.85, a); a = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.9))).astype(np.float32) / 255; save(np.dstack([np.full_like(a, v) for v in col] + [a]), name + ".png")
    circ = lambda cx, cy, r, a0=0, a1=390: [(cx + r * math.cos(math.radians(t)), cy + r * 0.96 * math.sin(math.radians(t))) for t in range(a0, a1, 10)]
    can([[(110, 120), (400, 400)], [(405, 110), (105, 405)]], "spray_x", (0.62, 0.12, 0.07), runs=((250, 270, 120),)); can([circ(256, 250, 165)], "spray_o", (0.10, 0.24, 0.42), runs=((130, 330, 90),)); can([[(70, 256), (430, 262)], [(320, 150), (438, 262), (325, 372)]], "spray_arrow", (0.80, 0.42, 0.06)); can([[(90, 300), (200, 400), (430, 120)]], "spray_tick", (0.12, 0.36, 0.16)); can([[(60, 140), (450, 150)], [(70, 250), (440, 256)], [(65, 360), (455, 352)]], "spray_bars", (0.08, 0.08, 0.08), r=12)


def holes():
    """Splintered bullet holes in board, grouped where people shoot."""
    rnd = random.Random(9)
    for name, n, spread in (("holes_a", 26, 0.20), ("holes_b", 12, 0.30)):
        S = 1024; col = np.zeros((S, S, 3), np.float32); al = np.zeros((S, S), np.float32); y, x = np.mgrid[0:S, 0:S].astype(np.float32); mm = 1000.0 / S
        for i in range(n):
            cx, cy = S * min(0.93, max(0.07, rnd.gauss(0.5, spread * 0.6))), S * min(0.93, max(0.07, rnd.gauss(0.5, spread * 0.6))); a = np.arctan2(y - cy, x - cx); q = np.hypot(x - cx, y - cy) * mm; jag = 1 + 0.30 * np.sin(a * rnd.randint(4, 7) + rnd.random() * 6) + 0.16 * np.sin(a * 13 + i); core = np.clip((4.6 * jag - q) / 1.0, 0, 1); chip = np.clip((rnd.uniform(9, 15) * jag - q) / 3.0, 0, 1); lead = np.exp(-(q / 11.0) ** 2) * 0.5
            c = np.array([0.72, 0.58, 0.40]) * (0.75 + 0.35 * np.sin(a * 21 + i))[..., None]; w = chip[..., None]; col = col * (1 - w) + c * w; al = np.maximum(al, chip * 0.9); col = col * (1 - core[..., None]) + 0.012 * core[..., None]; al = np.maximum(al, core); al = np.maximum(al, lead)
        save(np.dstack([col, al]), name + ".png")


def boards():
    """Notice at the entrance and the plan of the house, both printed on white board."""
    paper, ink, red, green, amber = (232, 229, 220), (28, 28, 26), (142, 47, 38), (93, 107, 78), (190, 130, 38)
    im = Image.new("RGB", (1024, 1448), paper); d = ImageDraw.Draw(im); d.rectangle((0, 0, 1024, 190), fill=green); d.text((60, 28), "場館規則", font=font(92, 800), fill=paper); d.text((560, 62), "HALL RULES", font=font(58, 600), fill=paper)
    for i, (z, e) in enumerate((("槍口永遠朝向安全方向", "Keep the muzzle pointed at the backstop"), ("就定位前手指離開扳機", "Finger off the trigger until on target"), ("進入訓練屋前先查看計畫", "Study the plan before entering the house"), ("離開靶道前確認膛室", "Check the chamber before leaving the lane"), ("聽到停止口令立即停手", "Stop at once when HOLD is called"))):
        y = 250 + i * 218; d.rectangle((60, y, 150, y + 90), fill=ink); d.text((88, y - 8), str(i + 1), font=font(74, 800), fill=paper); d.text((190, y - 14), z, font=font(64, 700), fill=ink); d.text((192, y + 74), e, font=font(36, 400), fill=(90, 90, 84)); d.line((60, y + 162, 964, y + 162), fill=(190, 188, 178), width=2)
    d.text((60, 1372), "SAFETY 01", font=font(30, 500), fill=(120, 120, 112)); a = np.asarray(im).astype(np.float32) / 255; a *= (0.9 + 0.16 * noise(1448, 1024, 5, 2))[..., None]; save(a, "board_rules.webp")
    W, H, k, ox, oy = 1536, 1100, 48, 144, 130; im = Image.new("RGB", (W, H), paper); d = ImageDraw.Draw(im); X = lambda x: ox + (x + 13) * k; Y = lambda z: oy + (z + 9) * k
    walls = [((-13, -9), (13, -9), []), ((-13, 9), (13, 9), []), ((-13, -9), (-13, 9), [(9, 1.0)]), ((13, -9), (13, 9), [(9, 1.0)]), ((-13, -1.1), (13, -1.1), [(4, 1), (13, 1.6), (21.5, 1)]), ((-13, 1.1), (13, 1.1), [(6.5, 1), (15, 1), (23, 1.2)]), ((-4, -9), (-4, -1.1), [(4, 1)]), ((5, -9), (5, -1.1), [(2.5, 1.2)]), ((-2, 1.1), (-2, 9), [(5, 1)]), ((7, 1.1), (7, 9), [(4.5, 1)])]
    for a, b, op in walls:
        L = math.dist(a, b); u = ((b[0] - a[0]) / L, (b[1] - a[1]) / L); s = 0.0
        for c, w in op + [(L, 0)]: e = c - w / 2; d.line((X(a[0] + u[0] * s), Y(a[1] + u[1] * s), X(a[0] + u[0] * e), Y(a[1] + u[1] * e)), fill=ink, width=11); s = c + w / 2
    for t, x, z in (("1", -8.5, -5), ("2", 0.5, -5), ("3", 9, -5), ("4", -7.5, 5), ("5", 2.5, 5), ("6", 10, 5)): d.text((X(x) - 26, Y(z) - 56), t, font=font(84, 300), fill=(150, 148, 140))
    P = [(14.4, 0), (9, 0), (8.5, -2.6), (7.2, -6.5), (3.4, -6.5), (0, -3), (0, 0), (2, 0.2), (2, 4), (0.2, 6.1), (-3.6, 6.1), (-6.5, 3), (-6.5, 0), (-9, 0), (-9, -3), (-9, 0.2), (-14.4, 0)]; q = [(X(x), Y(z)) for x, z in P]
    for a, b in zip(q, q[1:]): d.line((*a, *b), fill=red, width=6)
    for x, z in P[1:-1:3]: d.ellipse((X(x) - 11, Y(z) - 11, X(x) + 11, Y(z) + 11), outline=red, width=5)
    d.polygon([(X(-14.4) - 26, Y(0)), (X(-14.4) + 8, Y(0) - 18), (X(-14.4) + 8, Y(0) + 18)], fill=red); d.text((60, 24), "訓練屋平面  HOUSE PLAN", font=font(54, 700), fill=ink); d.text((X(13.4), Y(0) + 18), "入口 IN", font=font(34, 600), fill=red); d.text((X(-13.8) - 80, Y(0) + 24), "出口 OUT", font=font(34, 600), fill=red)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(0.6))).astype(np.float32) / 255; a *= (0.92 + 0.12 * noise(H, W, 4, 6))[..., None]; save(a, "board_plan.webp")


def dark_notice():
    """Printed sheet beside the door of the dark room: what the exercise is and how it is done."""
    ink, paper, amber = (24, 24, 22), (232, 229, 220), (214, 150, 44); W, H = 1024, 1280; im = Image.new("RGB", (W, H), ink); d = ImageDraw.Draw(im)
    d.text((56, 40), "暗房", font=font(150, 800), fill=paper); d.text((400, 84), "DARK ROOM", font=font(86, 700), fill=paper); d.rectangle((56, 238, W - 56, 250), fill=amber)
    d.text((56, 276), "裡面沒有燈光。擊倒一個鋼靶，再從另一扇門離開。", font=font(38, 600), fill=amber); d.text((56, 330), "No light inside. Drop one steel target, leave by the far door.", font=font(32, 500), fill=amber)
    for i, (z, e) in enumerate((("進門前先開手電筒", "Flashlight on before you go in"), ("看清楚再開槍，有一張是平民", "See it before you shoot. One is a bystander"), ("照一下，關燈，換位置", "Look, light off, move. The beam shows you too"))):
        y = 428 + i * 268; d.rectangle((56, y, 188, y + 132), outline=paper, width=7); n = str(i + 1); b = d.textbbox((0, 0), n, font=font(104, 800)); d.text((122 - (b[0] + b[2]) / 2, y + 66 - (b[1] + b[3]) / 2), n, font=font(104, 800), fill=paper); d.text((226, y - 12), z, font=font(54, 700), fill=paper); d.text((228, y + 74), e, font=font(33, 500), fill=(170, 168, 158)); d.line((56, y + 196, W - 56, y + 196), fill=(74, 74, 70), width=3)
    a = np.asarray(im).astype(np.float32) / 255; g = noise(H, W, 5, 11)[..., None]; a = a * (0.90 + 0.16 * g) + 0.018 * g; save(np.dstack([a, np.ones((H, W), np.float32)]), "notice_dark.webp")


ALL = dict(osb=osb, stencils=stencils, sprays=sprays, holes=holes, boards=boards, dark_notice=dark_notice)
for f in (sys.argv[1:] or ALL): ALL[f]()
