#!/usr/bin/env python3
"""Original pictures for THE RESIDENCE: abstract paintings, record sleeves, book spines, labels, food, foliage.  tools/venv/bin/python source/props/villa/make_textures.py [name ...]"""
import sys, os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from texkit import *
A = {}
def art(f): A[f.__name__] = f; return f
def canvas(w, h, seed): return .5 + .5 * np.sin(np.arange(w) * math.pi * .5)[None] * np.sin(np.arange(h) * math.pi * .5)[:, None] * .12 + (fbm(w, h, .6, seed) - .5) * .06
def finish(im, seed, tex=.05): h, w = im.shape[:2]; return np.clip(im * (1 + (canvas(w, h, seed)[..., None] - .5) * tex * 2), 0, 1)
@art
def art_field():
    """Large colour-field painting: deep blue-black over burnt ochre, scraped edges."""
    w, h = 1024, 1365; y = np.linspace(0, 1, h)[:, None] * np.ones((1, w)); e = fbm(w, h, 1.6, 3, 1, 6) - .5; f = fbm(w, h, 2.2, 5) - .5; b = fbm(w, h, 1.2, 9, 1, 9) - .5
    im = mixc((.78, .74, .67), (.70, .66, .58), f + .5); x = np.linspace(0, 1, w)[None] * np.ones((h, 1)); m = ss(.05, .062, x + e * .03) * ss(.05, .062, 1 - x + e * .03)
    up = m * ss(.045, .055, y + e * .02) * (1 - ss(.60, .63, y + e * .05 + f * .04)); lo = m * ss(.655, .68, y + e * .05) * (1 - ss(.935, .95, y + e * .03))
    im = mixc(im, mixc((.035, .055, .085), (.10, .13, .16), np.clip(b * 1.3 + .4 + f * .5, 0, 1)), up * np.clip(.93 + b * .35, 0, 1)); im = mixc(im, mixc((.60, .27, .08), (.72, .42, .16), np.clip(b + .5, 0, 1)), lo * np.clip(.9 + b * .5, 0, 1)); save(finish(im, 1), "art_field")
@art
def art_ink():
    """Black gestural ink on raw paper."""
    w, h = 1024, 1365; s = Image.new("L", (w * 2, h * 2), 0); d = ImageDraw.Draw(s); r = random.Random(11)
    for k, (p0, p1, p2, wd) in enumerate((((300, 600), (900, 150), (1650, 900), 250), ((1500, 500), (1000, 1500), (450, 1900), 180), ((500, 1500), (1100, 2300), (1700, 2050), 90))):
        for j in range(260):
            o = r.gauss(0, wd * .32); dry = abs(o) / wd; pts = [((1 - t) ** 2 * p0[0] + 2 * t * (1 - t) * p1[0] + t * t * p2[0] + o * .5, (1 - t) ** 2 * p0[1] + 2 * t * (1 - t) * p1[1] + t * t * p2[1] + o) for t in [i / 40 for i in range(41)]]; a = int(41 * r.uniform(0, .1 + dry * .4)); b = int(41 * r.uniform(1 - dry * 1.3, 1)); d.line(pts[a:max(a + 2, b)], fill=int(r.uniform(150, 255)), width=r.choice((2, 4, 7, 12)))
    for _ in range(90): x, y = r.gauss(1100, 420), r.gauss(1200, 560); q = r.uniform(1, 11) ** 1.3; d.ellipse([x - q, y - q, x + q, y + q], fill=230)
    m = np.asarray(s.filter(ImageFilter.GaussianBlur(1.6)).resize((w, h), Image.LANCZOS), float) / 255; g = fbm(w, h, 1.5, 4); im = mixc(mixc((.86, .82, .74), (.80, .755, .67), fbm(w, h, 2.4, 6)), (.045, .043, .045), np.clip(m * 1.25, 0, 1) * (.86 + g * .14)); save(finish(im, 2, .03), "art_ink")
@art
def art_strata():
    """Wide horizontal landscape in torn layers, slate to sand."""
    w, h = 2048, 1024; im = mixc((.62, .66, .67), (.76, .73, .66), np.linspace(0, 1, h)[:, None] * np.ones((1, w))); y = np.arange(h)[:, None] / h; pal = [(.47, .53, .56), (.33, .40, .44), (.55, .50, .42), (.21, .27, .31), (.40, .33, .25), (.12, .16, .19), (.07, .085, .10)]
    for i, c in enumerate(pal):
        n = fbm(w, 8, 1.9, 20 + i)[0]; n2 = fbm(w, 8, 1., 60 + i, lo=30)[0]; e = .30 + i * .095 + (n - .5) * .17 + (n2 - .5) * .012; g = fbm(w, h, 1.7, 40 + i, 5, 1); m = ss(0, .004, y - e[None]); im = mixc(im, np.array([.9, .87, .8]), (ss(0, .002, y - e[None] + .007) - m).clip(0, 1) * .55); im = mixc(im, mixc(np.array(c) * .85, np.array(c) * 1.18, g), m)
    save(finish(im, 3, .04), "art_strata")
@art
def art_arcs():
    """Hard-edged geometry: arcs in charcoal, bone, rust."""
    w = h = 1024; Y, X = np.mgrid[0:h, 0:w] / 1024.; im = np.ones((h, w, 3)) * (.80, .765, .69); g = fbm(w, h, 1.4, 8)
    def c(cx, cy, r0, r1, k): 
        q = np.hypot(X - cx, Y - cy); return ss(r0, r0 + .002, q) * (1 - ss(r1, r1 + .002, q)) * k
    for m, q in ((c(.32, .62, .0, .30, X > -1), (.13, .13, .13)), (c(.70, .38, .14, .27, Y > .38), (.56, .22, .10)), (c(.70, .38, .14, .27, Y <= .38), (.44, .45, .40)), (c(.32, .62, .12, .135, X > .32), (.80, .765, .69)), (((X > .52) & (X < .535)).astype(float), (.13, .13, .13))): im = mixc(im, mixc(np.array(q) * .92, np.array(q) * 1.08, g), m.astype(float))
    save(finish(im, 4), "art_arcs")
@art
def art_photo():
    """Three long-exposure sea photographs in one strip (thirds)."""
    w, h = 1536, 640; t = []
    for i in range(3):
        W = 512; Y = np.linspace(0, 1, h)[:, None] * np.ones((1, W)); hz = (.55, .42, .68)[i]; cl = fbm(W, h, 2.4, 70 + i, 3.5, 1); wa = fbm(W, h, 1.7, 80 + i, 14, 1); sk = (.50 + .32 * (Y / hz) ** 2) * (.72 + .45 * cl); se = .20 + .34 * np.exp(-(Y - hz) * 9) + (wa - .5) * .16 * np.clip((Y - hz) * 3, .1, 1); v = np.where(Y < hz, sk, se); v = nd.gaussian_filter(v, .7) * (.96, .92, .8)[i]; im = np.stack([v * .97, v * .99, v], -1); X = np.linspace(0, 1, W)
        if i == 1: im *= 1 - .8 * (np.exp(-((X - .64) / .012) ** 2)[None] * ((Y > hz - .11) & (Y < hz + .02)))[..., None]
        t.append(im)
    save(np.clip(np.concatenate(t, 1), 0, 1), "art_photo")
@art
def record_sleeves():
    im = Image.new("RGB", (1024, 1024)); r = random.Random(5); pal = ["d8cfbd", "1b1c1e", "8c3a23", "2f4a52", "c98a2b", "5d6b4e", "a9a49a", "3a2c2a", "e3ddcf", "44576b", "b5623a", "16211f"]; N = "NORTH PIER|Ilse Varga Trio|Slow Weather|The Lamplighters|Quiet Rooms|Oto Fields|Nocturnes 1-6|Marrow & Pine|Harbour Lines|After Rain|Tilde|Low Country|Glass Hours|Second Floor|Antenna|Winter Garden".split("|")
    for i in range(16):
        c = Image.new("RGB", (512, 512), col(r.choice(pal))); d = ImageDraw.Draw(c); f = [col(x) for x in r.sample(pal, 4)]; k = i % 8
        if k == 0: [d.ellipse([256 - q, 290 - q, 256 + q, 290 + q], outline=f[0], width=9) for q in range(30, 220, 26)]
        if k == 1: [d.rectangle([j * 64, 512 - r.randint(60, 420), j * 64 + 46, 512], fill=f[j % 3]) for j in range(8)]
        if k == 2: [d.line([(0, y), (512, y + r.randint(-60, 60))], fill=f[y // 24 % 3], width=r.randint(3, 16)) for y in range(130, 512, 24)]
        if k == 3: d.polygon([(0, 512), (190, 180), (330, 380), (420, 270), (512, 400), (512, 512)], fill=f[0]); d.ellipse([330, 70, 430, 170], fill=f[1])
        if k == 4: d.rectangle([70, 150, 442, 440], fill=f[0]); d.rectangle([140, 220, 372, 370], fill=f[1])
        if k == 5:
            g = fbm(512, 512, 2.1, 90 + i); c = Image.fromarray((mixc(np.array(f[0]) / 255, np.array(f[1]) / 255, ss(.35, .65, g)) * 255).astype(np.uint8)); d = ImageDraw.Draw(c)
        if k == 6: [d.pieslice([x * 128 + 6, y * 128 + 6, x * 128 + 122, y * 128 + 122], r.choice((0, 90, 180, 270)), r.choice((360, 450)), fill=r.choice(f)) for x in range(4) for y in range(1, 4)]
        if k == 7: [d.line([(256, 256), (256 + 400 * math.cos(a), 256 + 400 * math.sin(a))], fill=f[1], width=3) for a in np.linspace(0, 6.28, 48)]; d.ellipse([170, 170, 342, 342], fill=f[0])
        t = (235, 228, 212) if sum(c.getpixel((40, 40))) < 380 else (25, 25, 25); text(d, (28, 24), N[i], 34, t, 600); text(d, (28, 66), r.choice(("STEREO", "33 1/3", "LIVE", "VOL. II", "RE-ISSUE")), 17, t, 400); a = np.asarray(c, float) / 255 * (.93 + .1 * fbm(512, 512, 1.4, i))[..., None]
        ring = np.hypot(*(np.mgrid[0:512, 0:512] - 256.)); a = a + (np.exp(-((ring - 232) / 5) ** 2) * .06 * fbm(512, 512, 1.5, 200 + i))[..., None]; im.paste(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).resize((256, 256), Image.LANCZOS), (i % 4 * 256, i // 4 * 256))
    save(im, "record_sleeves")
@art
def record_label():
    im = Image.new("RGB", (256, 256), col("8c3a23")); d = ImageDraw.Draw(im); d.ellipse([8, 8, 248, 248], outline=col("e3ddcf"), width=2); text(d, (128, 54), "NORTH PIER", 24, col("e3ddcf"), 700, anchor="mm"); text(d, (128, 200), "SIDE A  ·  33 1/3", 15, col("e3ddcf"), 400, anchor="mm"); text(d, (128, 180), "Slow Weather", 17, col("e3ddcf"), 400, anchor="mm"); save(im, "record_label")
@art
def wine_label():
    im = Image.new("RGB", (1024, 256)); r = random.Random(2)
    for i, (n, s, y, bg, fg) in enumerate((("Clos Verane", "Réserve du Coteau", "2014", "e9e2d0", "2a2422"), ("Tenuta Orsaro", "Rosso Riserva", "2016", "221f20", "cdb684"), ("Weingut Halde", "Spätburgunder", "2019", "dcd6c8", "5a2620"), ("Quinta do Sal", "Tinto", "2017", "cfc6b2", "1f2d33"))):
        c = Image.new("RGB", (256, 256), col(bg)); d = ImageDraw.Draw(c); f = col(fg); d.rectangle([10, 10, 246, 246], outline=f, width=2); d.line([(40, 122), (216, 122)], fill=f, width=1); d.polygon([(128, 34), (142, 60), (128, 72), (114, 60)], outline=f); text(d, (128, 98), n, 27, f, 600, anchor="mm"); text(d, (128, 146), s, 17, f, 400, anchor="mm"); text(d, (128, 182), y, 24, f, 300, anchor="mm"); text(d, (128, 222), "750 ml   13.5% vol", 11, f, 400, anchor="mm"); im.paste(c, (i * 256, 0))
    save(im, "wine_label")
SPINES = [("Tide Tables", "M. Okafor"), ("The Glass Orchard", "Lena Brandt"), ("CONCRETE", "Forms 1955-1975"), ("A History of Silence", "P. Aldous"), ("光與牆", "建築筆記"), ("Small Rooms", "Ida Holm"), ("On Weather", "Essays"), ("長夜", "林默"), ("Structures in Wood", "Vol. 2"), ("The Ferryman's Ledger", "T. Quist"), ("Nine Houses", ""), ("Salt", "R. Amari"), ("Atlas of Minor Islands", ""), ("靜物", "陳以安"), ("Night Trains", "Jon Sæther"), ("The Second Key", "Clara Voss"), ("Practical Geology", "4th edition"), ("Light & Interior", ""), ("Hours", "Poems"), ("The Long Field", "E. Marsh"), ("城市邊緣", ""), ("Typologies", "Water Towers"), ("Cold Harbour", "D. Renn"), ("Botanica", "I"), ("Botanica", "II"), ("Drawing", "Notes 1990-98"), ("The Quiet Engine", "S. Ito"), ("Of Iron", ""), ("山海", "散文集"), ("Interval", "Music & Space"), ("Letters from Tarn", ""), ("Maps", "")]
@art
def book_spines():
    """16 x 2 atlas of spines; palette (linear) goes to source/props/villa/spines.json for the covers."""
    im = Image.new("RGB", (1024, 1024)); r = random.Random(8); P = "d9d1bf 232425 7c2f20 2d4550 bb8a3c 55614a 9b968b 3b2d28 e6e0d2 3f5063 a5583a 1c2a26 6b2430 c8c2b2 4a4a4a 8a6f4d".split(); pal = []
    for i, (t, a) in enumerate(SPINES):
        bg = col(P[(i * 7 + i // 16 * 3) % 16]); pal.append([((c / 255 + .055) / 1.055) ** 2.4 for c in bg]); fg = (28, 26, 24) if sum(bg) > 390 else (r.choice(((232, 226, 210), (205, 178, 112)))); c = Image.new("RGB", (512, 64), bg); d = ImageDraw.Draw(c); k = r.randint(0, 4); s = 30
        if k == 1: d.rectangle([0, 0, 60, 64], fill=fg)
        if k == 2: [d.line([(x, 0), (x, 64)], fill=fg, width=2) for x in (24, 30, 482, 488)]
        if k == 3: d.rectangle([60, 8, 360, 56], outline=fg, width=2)
        while d.textlength(t, font=font(s, 600)) > 290: s -= 2
        text(d, (78, 32), t, s, fg, r.choice((400, 600, 700)), anchor="lm"); text(d, (470, 32), a, 15, fg, 400, anchor="rm") if a and len(t) < 20 else None
        v = np.asarray(c, float) / 255; n = fbm(512, 64, 1.1, 300 + i); v = v * (.90 + .16 * n[..., None]); e = np.minimum(np.arange(512), 511 - np.arange(512)) / 10; v = v + (np.exp(-e)[None, :, None] * .10 * fbm(512, 64, .8, 400 + i)[..., None]); im.paste(Image.fromarray((np.clip(v, 0, 1) * 255).astype(np.uint8)).rotate(-90, expand=True), (i % 16 * 64, i // 16 * 512))
    save(im, "book_spines", True); json.dump(pal, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "spines.json"), "w"))
@art
def book_covers():
    """2 x 2 large coffee-table books and magazines."""
    im = Image.new("RGB", (1024, 1024)); 
    for i, (t, s, bg, fg) in enumerate((("CONCRETE", "Forms 1955–1975", "b9b3a6", "1d1d1c"), ("LIGHT &\nINTERIOR", "Photographs", "15181b", "e6dfcf"), ("quiet", "Issue 38 · winter", "a5583a", "f0e9da"), ("ATLAS OF\nMINOR ISLANDS", "", "2d4550", "e3ddcf"))):
        a = np.ones((512, 512, 3)) * np.array(col(bg)) / 255; g = fbm(512, 512, 2.3, 500 + i); Y, X = np.mgrid[0:512, 0:512] / 512.
        if i == 0: m = ((X * 6 % 1 < .55) & (Y > .36) & (Y < .92) & (X > .1) & (X < .9)); a = mixc(a, np.stack([g * .5 + .12] * 3, -1), m.astype(float))
        if i == 1: a = mixc(a, (.92, .72, .42), np.exp(-(((X - .66) / .12) ** 2 + ((Y - .62) / .3) ** 2)) * .8)
        if i == 2: a = mixc(a, (.95, .88, .76), ss(.49, .5, .5 - np.abs(np.hypot(X - .5, Y - .6) - .2)) * (np.abs(np.hypot(X - .5, Y - .6) - .2) < .01))
        if i == 3: a = mixc(a, (.72, .70, .60), ss(.62, .63, fbm(512, 512, 2.6, 510)))
        c = Image.fromarray((np.clip(a * (.95 + .1 * fbm(512, 512, 1.3, 520 + i)[..., None]), 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(c); d.multiline_text((40, 34), t, font=font(46 if i != 2 else 96, 700 if i != 2 else 300), fill=col(fg), spacing=0); text(d, (42, 468), s, 20, col(fg), 400); im.paste(c, (i % 2 * 512, i // 2 * 512))
    save(im, "book_covers")
@art
def food():
    """Small tiling albedo maps: meat, bread crust, crumb, greens, orange root."""
    n = 256
    for name, a, b, be, s, k in (("food_meat", (.20, .085, .045), (.46, .24, .15), 1.4, 1, (1, 5)), ("food_bread", (.36, .19, .08), (.66, .44, .23), 1.7, 2, (1, 1)), ("food_crumb", (.70, .60, .43), (.86, .78, .62), .9, 3, (1, 1)), ("food_green", (.10, .19, .05), (.27, .40, .12), 1.6, 4, (1, 1)), ("food_orange", (.62, .24, .04), (.82, .42, .10), 1.8, 5, (1, 3))):
        g = fbm(n, n, be, s, *k); save(np.clip(mixc(a, b, ss(.1, .9, g)) * (.9 + .2 * fbm(n, n, .6, s + 9)[..., None]), 0, 1), name)
@art
def wood_bits():
    n = 512; g = fbm(n, n, 1.4, 31, 1, 9); c = fbm(n, n, 1.5, 32, 1, 3); h = np.clip(g * .7 + c * .3, 0, 1); save(mixc((.075, .058, .045), (.30, .245, .195), ss(.25, .85, h)), "bark"); save(normal(h, 9), "bark_n", normal=1); save(np.clip(mixc((.45, .30, .17), (.70, .52, .34), fbm(256, 256, 1., 33)) * (.8 + .3 * fbm(256, 256, .4, 34, lo=20)[..., None]), 0, 1), "cork")
@art
def foliage():
    """1024 atlas, RGBA: left top fern frond, right top broad leaf, left bottom grass tuft, right bottom twig with small leaves. Stems at the bottom."""
    S = 2; im = Image.new("RGBA", (1024 * S, 1024 * S), (0, 0, 0, 0)); d = ImageDraw.Draw(im); r = random.Random(4); C = 512 * S
    def blade(ox, oy, pts, w, c0, c1, vein=True):
        P = [np.array(p, float) for p in pts]; n = len(P); L, Rr = [], []
        for i, p in enumerate(P): t = i / (n - 1); g = P[min(n - 1, i + 1)] - P[max(0, i - 1)]; g = g / (np.linalg.norm(g) + 1e-6); q = np.array((-g[1], g[0])); k = w * math.sin(math.pi * min(1, t * .92 + .06)) ** .8; L.append(p - q * k); Rr.append(p + q * k)
        d.polygon([(ox + a[0], oy + a[1]) for a in L + Rr[::-1]], fill=c0); d.polygon([(ox + a[0], oy + a[1]) for a in P + Rr[::-1]], fill=c1)
        if vein: d.line([(ox + a[0], oy + a[1]) for a in P], fill=tuple(int(x * 1.25) if j < 3 else 255 for j, x in enumerate(c0)), width=max(1, int(w * .09)))
    def g(v=1., y=0.): return (int(min(255, (52 + y * 60) * v)), int(min(255, (84 + y * 34) * v)), int(38 * v), 255)
    d.line([(C / 2, C - 4), (C / 2, 40)], fill=(74, 62, 34, 255), width=7 * S // 2)                                                            # fern
    for i in range(30):
        t = i / 29; y = C - 90 - t * (C - 140); l = C * .45 * math.sin(math.pi * (.18 + .8 * t)) ** .75 * (1 - t * .25)
        for s in (-1, 1):
            a = -.32 - t * .5; e = (C / 2 + s * l * math.cos(a), y + l * math.sin(a) + r.uniform(-8, 8)); m = 9
            for j in range(m): u = (j + 1) / m; px, py = lerp2((C / 2, y), e, u); q = 19 * S * .55 * (1 - u * .68) * (1 - t * .4) + 8; v = r.uniform(.8, 1.12); [blade(0, 0, [(px, py), (px + s * q * .55, py + z * q * .75), (px + s * q * 1.1, py + z * q * 1.25)], q * .62, g(v, t * .3), g(v * 1.12, t * .3), False) for z in (-1, 1)]
            d.line([(C / 2, y), e], fill=g(.8), width=S)
    P = [(C / 2 + 10 * math.sin(t * 3), C - 6 - t * (C - 30)) for t in np.linspace(0, 1, 24)]; blade(C, 0, P, C * .27, g(.92), g(1.06))                                    # broad leaf
    for i in range(3, 22):
        for s in (-1, 1): p = P[i]; l = C * .25 * math.sin(math.pi * i / 23) ** .8; d.line([(C + p[0], p[1]), (C + p[0] + s * l * .5, p[1] - l * .3), (C + p[0] + s * l * .8, p[1] - l * .56)], fill=g(1.25, .3), width=S)
    for i in range(46):                                                                                                                        # grass
        x = C / 2 + r.gauss(0, 60); le = r.uniform(-1, 1) * C * .34; hh = r.uniform(.5, .97) * C; v = r.uniform(.65, 1.2); blade(0, C, [(x + (le) * t ** 2.1, C - 2 - hh * t * (1 - .12 * abs(le) / C * t)) for t in np.linspace(0, 1, 12)], r.uniform(3.2, 6.5) * S * .7, g(v, r.uniform(0, .7)), g(v * 1.1, r.uniform(0, .7)), False)
    def twig(x, y, a, l, k):                                                                                                                   # twig
        e = (x + l * math.cos(a), y + l * math.sin(a)); d.line([(x, y), e], fill=(70, 54, 38, 255), width=max(2, int(k * 2.2 * S)))
        n = 13 if k > 1 else 10
        for i in range(n):
            u = (i + .6) / n; px, py = lerp2((x, y), e, u); s = 1 if i % 2 else -1; b = a + s * r.uniform(.6, 1.1); q = r.uniform(74, 112) * S * .75; v = r.uniform(.72, 1.15); blade(C, C, [(px - 0 + q * t * math.cos(b + .25 * s * t), py + q * t * math.sin(b + .25 * s * t) + 6 * t * t) for t in np.linspace(0, 1, 9)], q * .24, g(v, .1), g(v * 1.13, .15)) if True else None
        if k > 1:
            for u, s in ((.3, -1), (.5, 1), (.68, -1), (.84, 1)): px, py = lerp2((x, y), e, u); twig(px, py, a + s * .75, l * (.52 - u * .2), k - 1)
    old = d.line; d.line = lambda pts, **kw: old([(p[0] + (C if tw[0] else 0), p[1] + (C if tw[0] else 0)) for p in pts], **kw) if tw[0] else old(pts, **kw); tw = [True]
    _b = blade
    def blade(ox, oy, pts, w, c0, c1, vein=True): tw[0] = False; _b(ox, oy, pts, w, c0, c1, vein); tw[0] = True
    twig(C / 2, C - 6, -math.pi / 2, C * .9, 2); im = im.resize((1024, 1024), Image.LANCZOS); a = np.asarray(im, float) / 255; al = a[..., 3]; rgb = a[..., :3] / np.maximum(1e-3, 1); m = al > .5; idx = nd.distance_transform_edt(~m, return_distances=False, return_indices=True); rgb = rgb[idx[0], idx[1]]; rgb = rgb * (.82 + .36 * fbm(1024, 1024, 1.6, 77)[..., None]); save(np.dstack([rgb, np.clip((al - .2) * 1.4, 0, 1)]), "foliage", True)
def lerp2(a, b, t): return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
@art
def small_marks():
    im = Image.new("RGB", (512, 128), (3, 3, 4)); d = ImageDraw.Draw(im); [d.ellipse([20 + i * 78, 34, 60 + i * 78, 74], outline=(120, 120, 122), width=3) for i in range(6)]; text(d, (40, 100), "–   +        2    4    6    8", 24, (120, 120, 122), 300, anchor="lm"); save(im, "hob_marks")
    im = Image.new("RGB", (256, 64), (0, 0, 0)); d = ImageDraw.Draw(im); text(d, (128, 32), "23:41", 46, (255, 255, 255), 300, True, "mm"); save(im, "screen_clock")
@art
def photos():
    """4 x 2 desk photographs: coast, pier, mountain, garden, city, lake, dog on a beach, birthday table (all synthetic, soft focus)."""
    W = Image.new("RGB", (1024, 512)); r = random.Random(12)
    for i in range(8):
        n = 256; Y, X = np.mgrid[0:n, 0:n] / n; sky = mixc(((.55, .66, .78), (.86, .70, .52), (.62, .72, .82), (.70, .76, .74), (.30, .33, .45), (.80, .82, .84), (.74, .80, .86), (.30, .20, .14))[i], (.93, .90, .84), ss(0, .7, Y)); im = sky * (.9 + .16 * fbm(n, n, 2.4, 600 + i, 3, 1)[..., None])
        def hill(im, base, amp, c, s, lo=1): e = base + (fbm(n, 4, 2.1, s, lo=lo)[0] - .5) * amp; return mixc(im, np.array(c) * (.85 + .3 * fbm(n, n, 1.3, s + 50)[..., None]), ss(0, .012, Y - e[None]))
        if i in (0, 6): im = hill(im, .42, .10, (.30, .38, .40), 611); im = mixc(im, mixc((.24, .40, .48), (.62, .70, .70), fbm(n, n, 1.6, 612, 12, 1)), ss(.47, .48, Y)); im = hill(im, .74, .06, (.72, .62, .47), 613)
        if i == 1: im = mixc(im, mixc((.34, .30, .34), (.85, .62, .40), fbm(n, n, 1.6, 614, 14, 1)), ss(.55, .56, Y)); im = mixc(im, (.10, .08, .08), ss(0, .01, Y - .72 + abs(X - .5) * .02)); 
        if i == 2: im = hill(im, .42, .5, (.40, .47, .55), 620); im = hill(im, .62, .3, (.20, .28, .24), 621); im = hill(im, .82, .1, (.33, .37, .20), 622)
        if i == 3: im = mixc(im, mixc((.10, .22, .07), (.45, .58, .22), fbm(n, n, 1.2, 630)), ss(.25, .5, Y + .2 * (fbm(n, n, 2., 631) - .5)))
        if i == 4:
            for k in range(26): x0 = k / 26; h = r.uniform(.25, .75); b = (X > x0) & (X < x0 + r.uniform(.03, .07)) & (Y > h); im = mixc(im, (.06, .07, .11), b.astype(float)); im = mixc(im, (.95, .75, .42), (b & ((X * 90 % 1) < .4) & ((Y * 60 % 1) < .4) & (fbm(n, n, .3, 640 + k) > .62)).astype(float) * .8)
        if i == 5: im = hill(im, .40, .16, (.30, .36, .33), 650); im = mixc(im, im[::-1] * .72, ss(.52, .53, Y))
        if i == 7: im = mixc(im, (.62, .45, .30), ss(.6, .62, Y)); [im.__setitem__(slice(None), mixc(im, (1., .82, .45), np.exp(-(((X - x) / .012) ** 2 + ((Y - .5) / .03) ** 2)))) for x in (.4, .45, .5, .55, .6)]
        people = {1: ((.42, .50, 1.), (.55, .52, .92)), 6: ((.6, .50, 1.1),), 3: ((.36, .42, 1.3), (.52, .45, 1.2), (.65, .56, .8)), 7: ((.25, .38, 1.6), (.74, .36, 1.7))}.get(i, ())
        for x, y, s in people: c = r.choice(((.12, .14, .20), (.60, .16, .12), (.75, .72, .66), (.16, .26, .24))); im = mixc(im, c, ss(1.1, .9, np.hypot((X - x) / (.045 * s), (Y - y - .10 * s) / (.085 * s)))); im = mixc(im, (.62, .43, .33), ss(1.1, .9, np.hypot((X - x) / (.022 * s), (Y - y) / (.030 * s)))); im = mixc(im, (.10, .07, .05), ss(1.1, .9, np.hypot((X - x) / (.024 * s), (Y - y + .012 * s) / (.024 * s))))
        im = np.stack([nd.gaussian_filter(im[..., c], .9) for c in range(3)], -1); im = im * (1 - .35 * (np.hypot(X - .5, Y - .5)[..., None] * 1.3) ** 2.5); W.paste(Image.fromarray((np.clip(im * np.array((1.02, .99, .93)), 0, 1) * 255).astype(np.uint8)), (i % 4 * 256, i // 4 * 256))
    save(W, "photos")
@art
def pages():
    im = Image.new("RGB", (1024, 724), (236, 230, 214)); d = ImageDraw.Draw(im); r = random.Random(3); W_ = "the a of light wall stone door window rain slow under across between morning silence corridor glass he she had were turned toward opened without sound floor hand while evening room grey water long stood only never again nothing half before after house stair cold shadow line".split()
    for s in (0, 512):
        y = 60
        if s: text(d, (s + 60, 56), "Seven", 30, (40, 36, 32), 600); y = 130
        while y < 650: 
            t = ""; 
            while d.textlength(t, font=font(14)) < (392 if r.random() > .12 else 200): t += r.choice(W_) + " "
            text(d, (s + 60, y), t.strip().capitalize() if r.random() < .3 else t.strip(), 14, (52, 47, 42), 400); y += 21
        text(d, (s + 256, 682), str(112 + (s > 0)), 13, (70, 64, 58), 400, anchor="mm")
    a = np.asarray(im, float) / 255; x = np.abs(np.linspace(-1, 1, 1024)); a *= (1 - .3 * np.exp(-x / .05))[None, :, None]; save(a, "page_text")
@art
def lcds():
    im = Image.new("RGB", (256, 96), (150, 172, 150)); d = ImageDraw.Draw(im); text(d, (14, 10), "52", 58, (24, 32, 26), 500, True); text(d, (92, 18), "°C  1.6 bar", 22, (24, 32, 26), 500, True); text(d, (92, 52), "HEATING ON", 20, (24, 32, 26), 500, True); save(im, "lcd_boiler")
    im = Image.new("RGB", (256, 128), (128, 146, 138)); d = ImageDraw.Draw(im); text(d, (14, 12), "EXT 3804", 26, (22, 28, 26), 500, True); text(d, (14, 48), "2 missed calls", 20, (22, 28, 26), 400, True); text(d, (14, 84), "17:35      Fri", 20, (22, 28, 26), 400, True); save(im, "lcd_phone")
@art
def lcd_amp():
    im = Image.new("RGB", (256, 80), (8, 5, 2)); d = ImageDraw.Draw(im); text(d, (14, 40), "PHONO", 30, (255, 150, 50), 600, True, "lm"); text(d, (242, 40), "-32 dB", 26, (255, 150, 50), 400, True, "rm"); save(im, "lcd_amp")
if __name__ == "__main__":
    for n in (sys.argv[1:] or A): A[n]()
