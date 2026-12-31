"""tools/venv/bin/python source/maps/residence_tex.py   draws the alpha-cut textures of the garden and landscape."""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/maps/residence/tex")


def finish(im, size, name, cut=0.5):
    """Downsample, then push leaf colour under the transparent border so mip levels keep clean edges."""
    im = im.resize(size, Image.LANCZOS); a = np.asarray(im).astype(np.float32) / 255; rgb, al = a[..., :3] * a[..., 3:], a[..., 3]; acc, w = rgb.copy(), al.copy()
    for r in (2, 4, 8, 16, 32, 64):
        f = lambda c: np.asarray(Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(r))).astype(np.float32) / 255
        bw = f(al); b = np.dstack([f(rgb[..., i]) for i in range(3)]); m = np.clip(1 - w * 4, 0, 1)[..., None]; acc += b * m; w += bw * m[..., 0]
    col = acc / np.maximum(w, 1e-3)[..., None]; out = np.dstack([np.clip(col, 0, 1), al]); Image.fromarray((out * 255).astype(np.uint8)).save(os.path.join(OUT, name)); print(name, size, "cover %.2f" % (al > cut).mean())


def maple_leaf(d, cx, cy, s, ang, col, rnd):
    """Seven-lobed palmate leaf, drawn lobe by lobe with a lighter vein."""
    for i, (a, l) in enumerate(((0, 1.0), (0.62, 0.92), (-0.62, 0.92), (1.22, 0.66), (-1.22, 0.66), (1.9, 0.36), (-1.9, 0.36))):
        t = ang + a + rnd.uniform(-0.06, 0.06); L = s * l * rnd.uniform(0.92, 1.05); w = L * 0.17; P = []
        for k in range(11): u = k / 10; ww = w * math.sin(math.pi * min(1, u * 0.93 + 0.07)) ** 0.8 * (1 - 0.35 * u) * (1 + 0.14 * (k % 2)); P.append((cx + math.cos(t) * L * u - math.sin(t) * ww, cy + math.sin(t) * L * u + math.cos(t) * ww))
        for k in range(10, -1, -1): u = k / 10; ww = w * math.sin(math.pi * min(1, u * 0.93 + 0.07)) ** 0.8 * (1 - 0.35 * u) * (1 + 0.14 * (k % 2)); P.append((cx + math.cos(t) * L * u + math.sin(t) * ww, cy + math.sin(t) * L * u - math.cos(t) * ww))
        c = tuple(int(max(0, min(255, v * rnd.uniform(0.86, 1.12)))) for v in col); d.polygon(P, fill=c + (255,)); d.line([(cx, cy), (cx + math.cos(t) * L * 0.9, cy + math.sin(t) * L * 0.9)], fill=tuple(min(255, int(v * 1.35)) for v in c) + (255,), width=max(1, int(s * 0.018)))


def leaves():
    rnd = random.Random(7); S = 2048
    # four twigs with leaves on a 2 x 2 sheet
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im); pal = [(112, 90, 50), (124, 96, 52), (98, 88, 48), (84, 84, 48), (120, 82, 46), (106, 76, 44), (90, 80, 46)]
    for q in range(4):
        ox, oy = (q % 2) * S / 2, (q // 2) * S / 2; H = S / 2; x, y, a = ox + H * 0.5, oy + H * 0.97, -math.pi / 2; nodes = []
        for k in range(7): nx, ny = x + math.cos(a) * H * 0.105, y + math.sin(a) * H * 0.105; d.line([(x, y), (nx, ny)], fill=(52, 36, 26, 255), width=max(2, int(6 - k * 0.6))); x, y = nx, ny; a += rnd.uniform(-0.22, 0.22); nodes.append((x, y, a))
        for k, (x, y, a) in enumerate(nodes):
            for s in (-1, 1):
                b = a + s * rnd.uniform(0.7, 1.15); L = H * rnd.uniform(0.09, 0.15); px, py = x + math.cos(b) * L, y + math.sin(b) * L; d.line([(x, y), (px, py)], fill=(70, 44, 30, 255), width=3); sz = H * rnd.uniform(0.135, 0.19)
                if ox + sz * 0.4 < px < ox + H - sz * 0.4 and py > oy + sz: maple_leaf(d, px, py, sz, b + rnd.uniform(-0.3, 0.3), rnd.choice(pal), rnd)
        maple_leaf(d, x, y + H * 0.02, H * 0.17, a, rnd.choice(pal), rnd)
    finish(im, (1024, 1024), "maple_c.png")
    im = Image.new("RGBA", (S // 2, S // 2), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for q in range(4): maple_leaf(d, (q % 2 + 0.5) * S / 4, (q // 2 + 0.72) * S / 4, S / 4 * 0.52, -math.pi / 2 + rnd.uniform(-0.2, 0.2), pal[q], rnd)
    finish(im, (512, 512), "leaf_fallen_c.png")


def fern():
    rnd = random.Random(3); W, H = 1024, 3072; im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); n = 46
    for k in range(n):
        u = k / n; y = H * (0.98 - 0.95 * u); env = math.sin(math.pi * min(1, (u * 0.86 + 0.13))) ** 0.75; L = W * 0.46 * env
        for s in (-1, 1):
            a = -0.42 * s if s > 0 else math.pi + 0.42; dx, dy = math.cos(a) * s * s, math.sin(-0.42); dx = s * math.cos(0.42); m = max(4, int(L / 17)); g = rnd.uniform(0.85, 1.12)
            for j in range(m):
                v = (j + 0.5) / m; px, py = W / 2 + dx * L * v, y + dy * L * v; r = 15 * (1 - v * 0.72) + 3
                for t in (-1, 1): d.polygon([(px - 5, py), (px + s * 8, py + t * r * 1.7), (px + s * 15, py + t * r * 1.5), (px + 7, py)], fill=(int(46 * g), int((70 + 16 * u) * g), int(30 * g), 255))
            d.line([(W / 2, y), (W / 2 + dx * L, y + dy * L)], fill=(60, 78, 38, 255), width=5)
    d.line([(W / 2, H), (W / 2, H * 0.03)], fill=(66, 58, 34, 255), width=12); finish(im, (256, 768), "fern_c.png")


def conifer():
    rnd = random.Random(11); W, H = 1024, 2048; im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.line([(W / 2, H), (W / 2, 20)], fill=(16, 16, 15, 255), width=16)
    for k in range(420):
        u = rnd.random() ** 0.8; y = H * (0.02 + 0.93 * u); L = W * 0.47 * (u ** 0.85) * rnd.uniform(0.45, 1.0); s = rnd.choice((-1, 1)); g = rnd.uniform(0.7, 1.2); x, yy = W / 2, y; m = int(L / 9) + 2
        for j in range(m):
            v = j / m; nx = W / 2 + s * L * v; ny = y + L * 0.30 * v * v + 6 * math.sin(v * 9 + k); d.line([(x, yy), (nx, ny)], fill=(18, 19, 16, 255), width=5); x, yy = nx, ny; h = 34 * (1 - v * 0.55) + 8
            for t in range(3): q = rnd.uniform(-6, 6); d.line([(nx + q, ny), (nx + q + s * rnd.uniform(4, 14), ny + rnd.uniform(0.5, 1) * h)], fill=(int(20 * g), int(27 * g), int(20 * g), 255), width=4)
    finish(im, (512, 1024), "conifer_c.png")


def footprints():
    """Wet sole print: coverage in alpha, left foot; mirrored for the right one."""
    S = 512; im = Image.new("L", (S, S * 2), 0); d = ImageDraw.Draw(im); d.ellipse((120, 60, 400, 560), fill=255); d.polygon([(150, 380), (170, 640), (350, 640), (385, 380)], fill=200); d.ellipse((150, 640, 362, 960), fill=255)
    for y in range(90, 560, 44): d.line([(100, y + 14), (420, y - 10)], fill=60, width=9)
    for y in range(680, 950, 40): d.line([(120, y), (400, y)], fill=60, width=9)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(7))).astype(np.float32) / 255; rng = np.random.default_rng(5); n = np.asarray(Image.fromarray((rng.random((64, 32)) * 255).astype(np.uint8)).resize((S, S * 2), Image.BICUBIC)).astype(np.float32) / 255; n2 = np.asarray(Image.fromarray((rng.random((256, 128)) * 255).astype(np.uint8)).resize((S, S * 2), Image.BICUBIC)).astype(np.float32) / 255
    m = np.clip((a * 0.9 + (n - 0.5) * 0.9 + (n2 - 0.5) * 0.5 - 0.28) * 3.2, 0, 1) * (a > 0.03); Image.fromarray((np.dstack([np.zeros_like(m)] * 3 + [m]) * 255).astype(np.uint8)).resize((128, 256), Image.LANCZOS).save(os.path.join(OUT, "footprint_c.png"))


def film():
    """The picture on the television: a paused night drive, letterboxed, with the player's own controls. Own work."""
    W, H = 1280, 720; rng = np.random.default_rng(8); y, x = np.mgrid[0:H, 0:W].astype(np.float32); u, v = x / W, y / H; hor = 0.47; sky = np.clip((hor - v) / hor, 0, 1); im = np.zeros((H, W, 3), np.float32)
    im += np.array([0.10, 0.15, 0.21]) * (0.35 + 0.95 * np.exp(-sky * 3.2))[..., None]
    for k, (f, a, c) in enumerate(((3.1, 0.030, 0.62), (6.3, 0.045, 0.34), (13.0, 0.06, 0.12))):
        ridge = hor + 0.045 * k - 0.05 - a * (np.sin(u * f * 6.28 + k * 2.1) + 0.6 * np.sin(u * f * 15.7 + k)) * 0.5; trees = 0.012 * k * np.abs(np.sin(u * 420 + 5 * np.sin(u * 37))); m = 1 / (1 + np.exp(-(v - ridge + trees) * 420)); im = im * (1 - m[..., None]) + np.array([0.06, 0.085, 0.11]) * c * m[..., None]
    road = np.clip((v - hor - 0.08) / 0.45, 0, 1); half = 0.02 + road * 0.52; m = (np.abs(u - 0.53) < half) * (road > 0); im = im * (1 - m[..., None] * 0.75) + np.array([0.075, 0.08, 0.085]) * (m * 0.75)[..., None] * (0.5 + road)[..., None]
    for cx, cy, r, e in ((0.512, 0.555, 0.0045, 9.0), (0.536, 0.555, 0.0045, 9.0)):
        d = np.sqrt((u - cx) ** 2 + ((v - cy) * H / W) ** 2); im += np.array([1.0, 0.86, 0.62]) * (e * np.exp(-(d / r) ** 2) + 0.55 * np.exp(-d / 0.035) + 0.12 * np.exp(-d / 0.16))[..., None]; g = np.exp(-((u - cx) / (0.006 + 0.05 * road)) ** 2) * (v > cy) * np.exp(-(v - cy) * 5); im += np.array([0.5, 0.42, 0.29]) * g[..., None] * 0.9
    im *= 1 + rng.normal(0, 0.035, (H, W, 1)); bar = int(H * 0.115); im[:bar] = 0; im[-bar:] = 0; out = (np.clip(im, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8); p = Image.fromarray(out); d = ImageDraw.Draw(p, "RGBA")
    d.rectangle((62, H - 62, 72, H - 28), fill=(232, 227, 216, 235)); d.rectangle((82, H - 62, 92, H - 28), fill=(232, 227, 216, 235)); d.rectangle((124, H - 47, W - 150, H - 43), fill=(140, 141, 134, 150)); d.rectangle((124, H - 47, 124 + int((W - 274) * 0.63), H - 43), fill=(201, 138, 43, 235)); d.ellipse((124 + int((W - 274) * 0.63) - 7, H - 52, 124 + int((W - 274) * 0.63) + 7, H - 38), fill=(232, 227, 216, 255))
    p.filter(ImageFilter.GaussianBlur(0.7)).save(os.path.join(OUT, "film_paused.png"))


import sys
if len(sys.argv) > 1: [globals()[n]() for n in sys.argv[1:]]
else: leaves(); fern(); conifer(); footprints(); film()
