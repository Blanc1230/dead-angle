#!/usr/bin/env python3
"""Draws the application icon and the boot picture. Usage: tools/venv/bin/python source/ui/make_icon.py
The sign is the game in plan: an observer (amber), the end of a wall, everything it lets him see (light) and
everything it does not (black). Small sizes are drawn separately: no hatching, larger observer.
Writes game/assets/ui/icon/icon.icns, icon.png (1024), splash.png and sign.png; previews go to docs/qa/tmp/ui/icon."""
import os, shutil, subprocess, tempfile
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); OUT = os.path.join(ROOT, "game/assets/ui/icon"); QA = os.path.join(ROOT, "docs/qa/tmp/ui/icon")
INK, BLACK, WALL, AMBER = (232, 227, 216), (13, 14, 13), (58, 62, 54), (201, 138, 43)
EYE, CORNER, THICK = np.array([0.235, 0.775]), np.array([0.50, 0.515]), 0.085          # in units of the plate

def field(n, fine, bold):
    """The square drawing without its outer shape, n x n pixels."""
    y, x = (np.mgrid[0:n, 0:n] + 0.5) / n; soft = 0.6 / n
    cover = lambda d: np.clip(0.5 - d / (2 * soft), 0, 1)                                 # signed distance to coverage
    ray = (CORNER - EYE) / np.linalg.norm(CORNER - EYE); side = (x - EYE[0]) * ray[1] - (y - EYE[1]) * ray[0]
    below = cover(CORNER[1] - y); seen = np.maximum(below, cover(side)); seen = np.where(x < CORNER[0], below, seen)
    far = np.hypot(x - EYE[0], y - EYE[1]); light = 0.34 + 0.66 * np.exp(-(far / 0.60) ** 2)      # the floor darkens with distance
    base = np.array(BLACK, float)[None, None] * (1 + 0.25 * (1 - y))[..., None]
    if fine:                                                                              # hatching marks what is not seen, as on every plan of the game
        d = (x + y) * n / np.sqrt(2) % (n * 0.0265); line = np.clip(1 - np.abs(d - n * 0.013) / (n * 0.0016), 0, 1); base = base + line[..., None] * np.array([26, 27, 24.0])
    img = base * (1 - seen[..., None]) + np.array(INK, float) * light[..., None] * seen[..., None]
    wall = cover(x - CORNER[0]) * cover(CORNER[1] - THICK * bold - y) * cover(y - CORNER[1]); img = img * (1 - wall[..., None]) + np.array(WALL, float) * wall[..., None]
    if fine:                                                                              # contact shadow of the wall on the lit floor
        s = np.exp(-np.hypot(np.clip(y - CORNER[1], 0, 1), np.clip(x - CORNER[0], 0, 1) * 1.6) / 0.022) * seen * (1 - wall); img *= (1 - 0.45 * s)[..., None]
    r = 0.046 * (1.35 if bold > 1 else 1.0) * (1.25 if n < 40 else 1.0); eye = cover(np.maximum(np.abs(x - EYE[0]), np.abs(y - EYE[1])) - r); img = img * (1 - eye[..., None]) + np.array(AMBER, float) * eye[..., None]
    img = img + np.random.default_rng(38).normal(0, 1.1 if fine else 0.0, (n, n, 1))      # a trace of grain keeps the gradient free of steps
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))

def plate(n):
    """Outline of a macOS icon: 824 of 1024, radius 0.225 with corners that begin early and turn slowly."""
    y, x = np.abs((np.mgrid[0:n, 0:n] + 0.5) / n - 0.5); c, k = 0.344, 3.26; u, v = np.clip(x - (0.5 - c), 0, None) / c, np.clip(y - (0.5 - c), 0, None) / c
    return Image.fromarray((np.clip(0.5 - ((u ** k + v ** k) ** (1 / k) - 1) * c * n, 0, 1) * 255).astype(np.uint8))

def icon(size):
    n = max(size, 256) * (2 if size > 256 else 4); small = size <= 64; body = round(n * (0.86 if size <= 32 else 824 / 1024)); body += (n - body) % 2; at = (n - body) // 2
    art = field(body, not small, 1.35 if small else 1.0); mask = plate(body); out = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    if not small:
        s = Image.new("L", (n, n), 0); s.paste(mask, (at, at + round(n * 0.010))); s = s.filter(ImageFilter.GaussianBlur(n * 0.013)); out = Image.merge("RGBA", (*(Image.new("L", (n, n), 0),) * 3, s.point(lambda v: int(v * 0.36))))
    top = Image.new("RGBA", (n, n), (0, 0, 0, 0)); top.paste(art, (at, at), mask); out = Image.alpha_composite(out, top)
    # one fine lighter edge keeps the plate apart from a dark desktop
    ring = Image.new("L", (n, n), 0); ring.paste(mask, (at, at)); w = max(n // 340, 1); hole = plate(body - 2 * w); inner = Image.new("L", (n, n), 0); inner.paste(hole, (at + w, at + w)); edge = np.clip(np.asarray(ring, int) - np.asarray(inner, int), 0, 255) * 0.16
    out = Image.alpha_composite(out, Image.merge("RGBA", (*(Image.new("L", (n, n), 255),) * 3, Image.fromarray(edge.astype(np.uint8)))))
    return out.resize((size, size), Image.LANCZOS)

def splash(w=2560, h=1440, ground=(11, 12, 11, 255)):
    """The boot picture; with a clear ground it is the sign the interface keeps on screen until the menu is ready."""
    img = Image.new("RGBA", (w, h), ground); e = 236; sign = field(e * 4, True, 1.0).resize((e, e), Image.LANCZOS); x, y = (w - e) // 2, round(h * 0.365); img.paste(sign, (x, y))
    f = ImageFont.truetype(os.path.join(ROOT, "game/assets/fonts/IBMPlexSans-VF.ttf"), 58); f.set_variation_by_axes([230, 100]); track = 16; d = ImageDraw.Draw(img); t = "DEAD ANGLE"; wide = sum(d.textlength(c, f) + track for c in t) - track; px = (w - wide) / 2
    for c in t: d.text((px, y + e + 118), c, fill=(*INK, 255), font=f, anchor="ls"); px += d.textlength(c, f) + track
    return img

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); os.makedirs(QA, exist_ok=True); tmp = tempfile.mkdtemp(suffix=".iconset"); done = {}
    for s in (16, 32, 128, 256, 512):
        for k in (1, 2): done.setdefault(s * k, None); done[s * k] = done[s * k] or icon(s * k); done[s * k].save(os.path.join(tmp, f"icon_{s}x{s}{'@2x' if k == 2 else ''}.png"))
    subprocess.run(["/usr/bin/iconutil", "-c", "icns", "-o", os.path.join(OUT, "icon.icns"), tmp], check=True); shutil.rmtree(tmp); done[1024].save(os.path.join(OUT, "icon.png")); splash().convert("RGB").save(os.path.join(OUT, "splash.png"), optimize=True); splash(ground=(*INK, 0)).save(os.path.join(OUT, "sign.png"), optimize=True)
    sheet = Image.new("RGB", (1024 + 512 + 60, 1080), (120, 122, 126)); ImageDraw.Draw(sheet).rectangle((1084, 540, 1596, 1080), fill=(24, 24, 26)); sheet.paste(done[1024], (20, 28), done[1024])
    for j, base in enumerate((20, 560)):
        px = 1100
        for s in (256, 128, 64, 32, 16): sheet.paste(done[s], (px, base), done[s]); px += s + 12
        px = 1100
        for s in (32, 16): big = done[s].resize((s * 5, s * 5), Image.NEAREST); sheet.paste(big, (px, base + 290), big); px += s * 5 + 20
    sheet.save(os.path.join(QA, "sheet.png")); print("icon:", {f: os.path.getsize(os.path.join(OUT, f)) for f in sorted(os.listdir(OUT))})
