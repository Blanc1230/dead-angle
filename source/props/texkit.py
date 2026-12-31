"""Helpers for generated prop pictures (run with tools/venv/bin/python). Output: game/assets/models/_props/tex/"""
import os, math, json, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
from scipy import ndimage as nd
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")); OUT = os.path.join(ROOT, "game/assets/models/_props/tex"); os.makedirs(OUT, exist_ok=True)
SANS, MONO = (os.path.join(ROOT, "game/assets/fonts", f) for f in ("NotoSansTC-VF.ttf", "JetBrainsMono-VF.ttf")); _F = {}
def font(size, w=400, mono=False):
    k = (size, w, mono)
    if k not in _F: f = ImageFont.truetype(MONO if mono else SANS, size); f.set_variation_by_axes([max(100, min(800 if mono else 900, w))]); _F[k] = f
    return _F[k]
def importfile(path, hq=False, normal=0, mode=2):
    res = "res://" + os.path.relpath(path, os.path.join(ROOT, "game")); p = path + ".import"
    if os.path.exists(p): return
    open(p, "w").write(f'''[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="{res}"\n\n[params]\n\ncompress/mode={mode}\ncompress/high_quality={str(hq).lower()}\ncompress/lossy_quality=0.8\ncompress/hdr_compression=1\ncompress/normal_map={normal or 2}\ncompress/channel_pack=0\nmipmaps/generate=true\nmipmaps/limit=-1\nroughness/mode={0 if normal else 1}\nprocess/fix_alpha_border=true\nprocess/premult_alpha=false\nprocess/normal_map_invert_y=false\nprocess/size_limit=0\ndetect_3d/compress_to=0\n''')
def save(im, name, hq=False, normal=0):
    if isinstance(im, np.ndarray): im = Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8))
    p = os.path.join(OUT, name + ".png"); im.save(p, optimize=True); importfile(p, hq, normal); print(name, im.size, im.mode, flush=True)
def fbm(w, h, beta=2., seed=0, ax=1., ay=1., lo=1, hi=1e9):
    """Tiling noise 0..1 (about 1st..99th percentile)."""
    r = np.random.default_rng(seed); fy = np.fft.fftfreq(h)[:, None] * h * ay; fx = np.fft.fftfreq(w)[None] * w * ax; q = np.hypot(fx, fy * w / h); a = np.where((q >= lo) & (q <= hi), np.maximum(q, 1e-6) ** (-beta / 2), 0)
    n = np.fft.ifft2(np.fft.fft2(r.standard_normal((h, w))) * a).real; l, u = np.percentile(n, [1, 99]); return np.clip((n - l) / (u - l), 0, 1)
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def normal(h, k): gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * .5 * k; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * .5 * k; z = 1 / np.sqrt(1 + gx * gx + gy * gy); return np.stack([-gx * z * .5 + .5, gy * z * .5 + .5, z * .5 + .5], -1)
def col(h): h = h.lstrip("#"); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
def mixc(a, b, t): t = t[..., None] if isinstance(t, np.ndarray) else t; return np.asarray(a, float) * (1 - t) + np.asarray(b, float) * t
def text(d, xy, s, size, fill, w=400, mono=False, anchor="la", spacing=4): d.text(xy, s, font=font(size, w, mono), fill=fill, anchor=anchor, spacing=spacing)
def wrap(d, s, f, width):
    out, cur = [], ""
    for wd in s.split(" "):
        t = (cur + " " + wd).strip()
        if d.textlength(t, font=f) > width and cur: out.append(cur); cur = wd
        else: cur = t
    return out + [cur]
# ---- single-stroke handwriting: points on a 4 x 6 grid, y down; every glyph a list of strokes
_G = {"A": "0620 2046 1434", "B": "0006 00301122031 4".replace(" ", "") + "", "C": "4120020426 46".replace(" ", ""), "D": "0006 0020424406", "E": "400006 46 0333", "F": "400006 0333", "G": "41200204264644 24", "H": "0006 4046 0343", "I": "2026", "J": "30342605", "K": "0006 4003 0346", "L": "000646", "M": "0600234046", "N": "06004640", "O": "200204264442 20", "P": "0600304103", "Q": "20020426444220 2446", "R": "0600304103 1346", "S": "41200112334426 05", "T": "0040 2026", "U": "0004264440", "V": "002640", "W": "0016223640", "X": "0046 4006", "Y": "0023 4006", "Z": "00400646",
 "0": "20020426444220", "1": "112026", "2": "0120414206 46", "3": "0040 4023 23442605", "4": "300444 3036", "5": "4000022244360 6", "6": "30020526443303", "7": "004026", "8": "200122442604224120", "9": "43120120414326", "%": "4006 0110 3645", "+": "2125 0343", "-": "0333", "=": "0242 0444", ".": "1516", ",": "2526", ":": "1112 1415", "/": "4006", "(": "30122436", ")": "10323416", "?": "0120412324 2526", "!": "2024 2526", ">": "014305", "<": "410345", "$": "4120011233442605 2026", "#": "1016 3036 0242 0444", "&": "46122031140526 43", "'": "2021", "_": "0646"}
_G.update({"B": "0006 003041320 3".replace(" 3", "3") , "C": "412002042645", "E": "400006 0646 0333", "G": "4120020426444324", "O": "20020426444220", "S": "4120011233442605", "2": "01204142 4206 0646", "5": "40000222 22443605", "&": "4612203014052643"}); _G["B"] = "0006 0030410323 0323442606".replace("0323 0323", "03 0323"); _G["B"] = "0006 003041320 3".split(" ")[0] + " 00304132 3203 03334435 3506"
def hand(d, x, y, s, size, fill, width=2, rnd=None, slant=.12, lower=.72):
    """Draws text as wobbly single strokes. Returns the end x."""
    rnd = rnd or random.Random(hash(s) & 0xffff); u = size / 6; x0 = x; base = 0
    for ch in s:
        if ch == "\n": y += size * 1.55; x = x0; continue
        c = ch.upper(); k = lower if ch.islower() else 1.
        if c in "I1.,:!'": x -= size / 6 * .82 * k * 1.1
        if c in _G:
            for st in _G[c].split():
                if len(st) < 4: continue
                P = [(int(st[i]), int(st[i + 1])) for i in range(0, len(st) - 1, 2)]; Q = []
                for a, b in P: px = x + a * u * .82 * k + (6 - b) * u * slant * k; py = y + size - (6 - b) * u * k + base; Q.append((px + rnd.gauss(0, u * .13), py + rnd.gauss(0, u * .13)))
                if len(Q) > 2:
                    q = [Q[0]]
                    for i in range(len(Q) - 1):
                        a, b, c_, e = Q[max(0, i - 1)], Q[i], Q[i + 1], Q[min(len(Q) - 1, i + 2)]
                        for t in (.25, .5, .75, 1): q.append(tuple(.5 * (2 * b[j] + (c_[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c_[j] - e[j]) * t * t + (3 * b[j] - a[j] - 3 * c_[j] + e[j]) * t ** 3) for j in (0, 1)))
                    Q = q
                d.line(Q, fill=fill, width=width, joint="curve"); r = width / 2
                for a in (Q[0], Q[-1]): d.ellipse([a[0] - r, a[1] - r, a[0] + r, a[1] + r], fill=fill)
        x += size * (.42 if ch == " " else .78 * k * (.62 + 1.1 / 6 * .82 / .78 if c in "I1.,:!'" else 1)) + rnd.gauss(0, size * .02); base += rnd.gauss(0, size * .012); base *= .9
    return x
