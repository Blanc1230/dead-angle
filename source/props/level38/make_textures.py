#!/usr/bin/env python3
"""Pictures made only for LEVEL 38: a video call nobody hangs up, the fire-drill leaflet, a ringing phone, lift displays and panels, plates,
whiteboards, and what the security cameras see. All people, companies and numbers are invented.
tools/venv/bin/python source/props/level38/make_textures.py [name ...]"""
import os, sys; H_ = os.path.dirname(os.path.abspath(__file__)); sys.path += [os.path.join(H_, ".."), os.path.join(H_, "../hospital")]
import texkit
from texkit import *
texkit.OUT = os.path.join(ROOT, "game/maps/level38/tex"); os.makedirs(texkit.OUT, exist_ok=True); R = random.Random(38)
FONTS = os.path.join(ROOT, "game/assets/fonts"); _C = {}


def font(size, w=400, mono=False):
    """The interface typeface of the game in its static cuts."""
    f = f"IBMPlexMono-{'Light' if w < 400 else 'Regular'}.ttf" if mono else f"IBMPlexSansTC-{'Light' if w < 400 else 'Regular' if w < 500 else 'Medium'}.ttf"
    if (f, size) not in _C: _C[(f, size)] = ImageFont.truetype(os.path.join(FONTS, f), size)
    return _C[(f, size)]
texkit.font = font


def blur(im, r): return im.filter(ImageFilter.GaussianBlur(r))


def tile(name, w, h):
    """A still taken by the game itself (qa/tools/level38_shots.gd --views), softened like the picture of a cheap camera."""
    im = Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), name + ".jpg")).convert("RGB"); k = max(w / im.width, h / im.height); im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS); x, y = (im.width - w) // 2, (im.height - h) // 2; return blur(im.crop((x, y, x + w, y + h)), 1.1)


def call():
    """Four cameras are off. The two that are on show rooms without people."""
    W, H = 1920, 1080; im = Image.new("RGB", (W, H), (20, 21, 23)); d = ImageDraw.Draw(im); text(d, (36, 30), "Lantern - weekly review", 26, (214, 212, 205), 600); text(d, (W - 36, 30), "00:52:18", 26, (214, 212, 205), 400, True, "ra"); text(d, (420, 34), "Recording", 20, (206, 92, 76), 500); d.ellipse([396, 40, 410, 54], fill=(206, 72, 58)); w, h = 596, 440
    P = [("I. Marchetti   Milan", "IM", (96, 74, 60)), ("K. Oyelaran   London", "KO", (62, 82, 92)), ("38F Meeting room 2", "tile_meet2", None), ("T. Lindqvist   Oslo", "TL", (74, 92, 74)), ("S. Achterberg   Zurich", "tile_zurich", None), ("H. Nakhoda   Dubai", "HN", (104, 88, 54))]
    for i, (n, q, c) in enumerate(P):
        x, y = 36 + (i % 3) * (w + 20), 92 + (i // 3) * (h + 20)
        if c is None: im.paste(tile(q, w, h), (x, y))
        else: d.rectangle([x, y, x + w, y + h], fill=(33, 35, 38)); d.ellipse([x + w / 2 - 88, y + h / 2 - 100, x + w / 2 + 88, y + h / 2 + 76], fill=c); text(d, (x + w / 2, y + h / 2 - 13), q, 68, (232, 228, 218), 500, anchor="mm")
        if i == 3: d.rectangle([x - 3, y - 3, x + w + 2, y + h + 2], outline=(112, 160, 120), width=5)
        d.rectangle([x, y + h - 38, x + 28 + d.textlength(n, font=font(20, 500)), y + h], fill=(14, 15, 16)); text(d, (x + 14, y + h - 19), n, 20, (226, 224, 216), 500, anchor="lm")
    d.rectangle([0, H - 66, W, H], fill=(14, 15, 16)); text(d, (W / 2, H - 33), "T. Lindqvist:  Hello?  ...  Is anybody still in the room?", 27, (228, 226, 218), 500, anchor="mm"); save(im, "l38_call")


def leaflet():
    W, H = 724, 1024; im = Image.new("RGB", (W, H), (236, 233, 224)); d = ImageDraw.Draw(im); d.rectangle([0, 0, W, 210], fill=(152, 42, 32)); text(d, (44, 42), "FIRE DRILL", 84, (245, 242, 234), 800); text(d, (46, 146), "Friday 28 November, 17:30", 34, (245, 242, 234), 600); y = 250
    for i, s in enumerate(("When the bell rings, leave everything where it is.", "Do not use the lifts. Take stairwell A or B down to level 12.", "Wardens in yellow vests check every room behind you.", "Wait at the meeting point until your name has been read out.", "Doors lock behind you. Badges stop working during the drill.")):
        d.ellipse([44, y, 92, y + 48], fill=(28, 29, 27)); text(d, (68, y + 24), str(i + 1), 27, (236, 233, 224), 700, anchor="mm")
        for l in wrap(d, s, font(28, 500), W - 170): text(d, (116, y + 4), l, 28, (34, 34, 32), 500); y += 38
        y += 34
    d.line([44, H - 196, W - 44, H - 196], fill=(60, 60, 58), width=2); text(d, (44, H - 172), "演習時請立即離開，勿搭乘電梯。", 30, (34, 34, 32), 600); text(d, (44, H - 118), "Facilities, level 38   ext. 3800", 23, (90, 88, 82), 500); text(d, (44, H - 82), "ORREN VALE CAPITAL", 23, (90, 88, 82), 700); save(im, "l38_leaflet")


def phone():
    W, H = 400, 832; a = np.linspace(0, 1, H)[:, None, None]; base = (np.array([26, 32, 44]) * (1 - a) + np.array([58, 40, 38]) * a) * np.ones((H, W, 3)); im = Image.fromarray(base.astype(np.uint8)); d = ImageDraw.Draw(im); text(d, (W / 2, 60), "17:35", 26, (225, 222, 214), 500, anchor="mm")
    d.ellipse([W / 2 - 62, 150, W / 2 + 62, 274], fill=(112, 120, 132)); text(d, (W / 2, 212), "媽", 62, (236, 234, 228), 500, anchor="mm"); text(d, (W / 2, 330), "媽媽", 46, (240, 238, 232), 500, anchor="mm"); text(d, (W / 2, 384), "Incoming call", 24, (190, 188, 182), 400, anchor="mm"); text(d, (W / 2, 470), "11 missed calls", 25, (218, 128, 110), 600, anchor="mm")
    for x, c in ((100, (178, 60, 50)), (300, (76, 150, 92))): d.ellipse([x - 44, 664, x + 44, 752], fill=c)
    save(im, "l38_phone")


def lift():
    im = Image.new("RGB", (256, 128), (6, 6, 7)); d = ImageDraw.Draw(im); text(d, (92, 62), "38", 84, (240, 170, 92), 500, True, "mm"); d.polygon([(196, 34), (222, 74), (170, 74)], fill=(60, 42, 26)); d.rectangle([170, 86, 222, 92], fill=(240, 170, 92)); save(im, "l38_lift")


def icing():
    S = 512; im = Image.new("RGB", (S, S), (243, 236, 222)); d = ImageDraw.Draw(im); hand(d, 118, 176, "HAPPY 30", 58, (122, 44, 40), 9, random.Random(2)); hand(d, 150, 262, "MEI-LIN", 58, (122, 44, 40), 9, random.Random(5)); save(im, "l38_icing")


# ---------------------------------------------------------------- plates and panels, in the style of source/props/shared/make_signs.py
LD, LF, LA = (38, 39, 41), (214, 210, 200), (196, 146, 66)


def plate():
    """Door plate of conference room B, a sister of the plates in the shared sign atlas."""
    from atlaskit import Cv
    c = Cv(240, 240, LD); c.text(20, 16, "3802", 58, LA, 300); c.rect(20, 96, 34, 2, LA); c.text(20, 116, "B 會議廳", 25, LF, 500); c.text(20, 152, "Conference Room B", 15, LF, 400); save(c.im, "l38_plate_3802")


def direction():
    """The sign in the reception: what lies ahead is another thing for people who come from the west (upper half) than from the east."""
    from atlaskit import Cv, arrow
    im = Image.new("RGB", (1040, 760))
    for k, rows in enumerate(((("電梯", "Lifts", 180), ("接待櫃檯", "Reception", 0), ("休息區  茶水間", "Lounge, Pantry", -90)), (("交易室  3812", "Trading Floor", -90), ("會議中心  3802 - 3807", "Conference", -90), ("電梯", "Lifts", 0)))):
        c = Cv(520, 190, LD); [(arrow(c, 18, 14 + i * 56, .40, LA, a, 7), c.text(74, 14 + i * 56, z, 23, LF, 500), c.text(500, 20 + i * 56, e, 15, LF, 400, "r")) for i, (z, e, a) in enumerate(rows)]; im.paste(c.im, (0, 380 * k))
    save(im, "l38_direction")


def call_panel():
    """Display of the call panels beside the lifts."""
    im = Image.new("RGB", (192, 128), (6, 6, 7)); d = ImageDraw.Draw(im); text(d, (96, 60), "38", 88, (240, 170, 92), 500, True, "mm"); save(im, "l38_call_display")


def cabin():
    """Buttons of the car that waits: a lift for the upper third of the tower. Its display says where it stands."""
    from atlaskit import Cv, INK
    c = Cv(200, 420, (150, 152, 150)); c.text(100, 10, "載重 1350 公斤  20 人", 11, INK, 500, "m"); N = ["42", "41", "40", "39", "38", "37", "36", "35", "34", "33", "32", "31", "1", "B2"]
    for i, n in enumerate(N): x, y = 62 + i % 2 * 76, 54 + i // 2 * 40; on = n == "38"; c.disc(x, y, 16.5, (196, 197, 192), INK, 1.2); c.disc(x, y, 13.5, (250, 206, 132) if on else (178, 180, 176), (206, 140, 60) if on else (120, 120, 116), 1.6 if on else .8); c.text(x, y - 8, n, 12.5, INK, 600, "m")
    for i in range(2): x = 62 + i * 76; s = 1 if i == 0 else -1; c.disc(x, 340, 16.5, (196, 197, 192), INK, 1.2); [c.poly([(x + q * (3 if s > 0 else 11), 333), (x + q * (3 if s > 0 else 11), 347), (x + q * (11 if s > 0 else 3), 340)], INK) for q in (-1, 1)]
    c.disc(100, 386, 17, (196, 170, 60), INK, 1.4); c.poly([(100, 374), (111, 393), (89, 393)], INK); save(c.im, "l38_cabin")


# ---------------------------------------------------------------- whiteboards
K_, B_, C_, G_ = (34, 36, 42), (30, 66, 150), (176, 40, 34), (30, 110, 70)


def board(name, ghosts, seed, draw):
    """White enamel with what was wiped off before, handwriting on top, a little smear over everything."""
    W, H = 2048, 1024; a = np.ones((H, W, 3)) * (.90, .905, .90); a = a * (1 - .05 * ss(.45, .9, fbm(W, H, 1.8, 900 + seed, 3, 1)))[..., None]; im = Image.fromarray((a * 255).astype(np.uint8)); gh = Image.new("L", (W, H), 0); r = random.Random(seed); [hand(ImageDraw.Draw(gh), r.uniform(80, 1400), r.uniform(90, 860), t, 54, 30, 9, random.Random(seed + i)) for i, t in enumerate(ghosts)]
    im = Image.composite(Image.new("RGB", (W, H), (150, 160, 175)), im, gh.filter(ImageFilter.GaussianBlur(3))); d = ImageDraw.Draw(im); draw(d, lambda x, y, t, s, c=K_, w=6: hand(d, x, y, t, s, c, w, random.Random(seed + int(x * 3 + y))), random.Random(seed))
    a = np.asarray(im, float) / 255; save(np.clip(a + (.90 - a) * (.10 * fbm(W, H, 1.5, 905 + seed, 1, 4))[..., None], 0, 1), name, True)
def wob(d, P, c, w, r, amp=2.2):
    """A line drawn by hand: slightly bent, never quite straight."""
    Q = []
    for a, b in zip(P, P[1:]): n = max(2, int(math.dist(a, b) / 60)); Q += [(a[0] + (b[0] - a[0]) * i / n + r.gauss(0, amp), a[1] + (b[1] - a[1]) * i / n + r.gauss(0, amp)) for i in range(n)]
    d.line(Q + [P[-1]], fill=c, width=w, joint="curve")
def tip(d, a, b, c, w, r): t = math.atan2(b[1] - a[1], b[0] - a[0]); wob(d, [a, b], c, w, r); [d.line([b, (b[0] - 34 * math.cos(t + s * .45), b[1] - 34 * math.sin(t + s * .45))], fill=c, width=w) for s in (-1, 1)]


def board_rota():
    """West office: who sits here on which evening, and a cake that was meant to be a secret."""
    def draw(d, h, r):
        h(84, 60, "Late desk  -  w48", 72, K_, 8); wob(d, [(84, 158), (900, 152)], K_, 6, r); X = [84, 330, 506, 682, 858, 1034, 1210]; Y = [214, 300, 400, 500, 600]; [wob(d, [(X[0], y), (X[-1], y + 3)], K_, 5, r) for y in Y]; [wob(d, [(x, Y[0]), (x + 2, Y[-1])], K_, 5, r) for x in X]
        [h(x + 34, Y[0] + 22, t, 40, B_, 5) for x, t in zip(X[1:], ("Mon", "Tue", "Wed", "Thu", "Fri"))]; [h(100, y + 28, t, 40, B_, 5) for y, t in zip(Y[1:], ("Tokyo", "Zurich", "New York"))]
        for i, row in enumerate((("JH", "JH", "Mei", "PK", "Mei"), ("RS", "Tom", "RS", "Tom", "RS"), ("PK", "Ana", "PK", "Ana", "???"))): [h(x + 44, Y[1 + i] + 28, t, 44, C_ if "?" in t else K_, 6) for x, t in zip(X[1:], row)]
        h(84, 690, "Phones stay on the desks during the drill!", 46, C_, 6); h(84, 780, "Close positions before 17:15", 46, K_, 6); h(84, 870, "Lift 2 is out - take stairs A", 46, K_, 6)
        d.rounded_rectangle([1340, 190, 1960, 860], 34, outline=C_, width=7); h(1400, 236, "Mei-Lin 30!", 66, C_, 8); h(1400, 344, "Fri 17:00 cake", 50, K_, 6); h(1400, 426, "at the high table", 50, K_, 6); h(1400, 508, "- she does not know", 42, B_, 5)
        wob(d, [(1480, 800), (1480, 690), (1820, 690), (1820, 800), (1480, 800)], K_, 7, r); d.line([(1480 + i * 24, 690 + 16 * math.sin(i * 1.6) + 14) for i in range(15)], fill=B_, width=7, joint="curve"); [(d.line([(x, 688), (x, 636)], fill=G_, width=8), d.ellipse([x - 8, 606, x + 8, 634], outline=C_, width=6)) for x in (1540, 1600, 1660, 1720, 1770)]
    board("l38_board_rota", ("rates 2.75", "call Oslo", "hedge?", "week 47", "JPY"), 11, draw)


def board_week():
    """Lounge in the north-west: what everybody was told about this Friday."""
    def draw(d, h, r):
        h(84, 60, "This week", 78, K_, 8); wob(d, [(84, 164), (560, 158)], K_, 6, r)
        for i, (a, t, c) in enumerate((("Mon", "Welcome Eva + Kofi (badges at security)", K_), ("Tue", "Carpet west wing - keep the aisles free", K_), ("Wed", "Auditors move into the team room. Be nice.", B_), ("Thu", "Archive closed from noon", K_), ("Fri", "Fire drill 17:30 - leave everything!", C_))): h(100, 224 + i * 96, a, 52, c, 7); h(290, 230 + i * 96, t, 42, c, 6)
        wob(d, [(280, 706), (1430, 700)], C_, 7, r); h(100, 780, "Wardens:  Jonas (west)   Ines (east)   Paul (upstairs)", 40, G_, 5); h(100, 860, "Meeting point: car park, Harbour Street", 40, G_, 5)
        d.rounded_rectangle([1560, 90, 1960, 470], 30, outline=B_, width=6); h(1604, 124, "Coffee fund", 46, B_, 6); [wob(d, [(1606 + i // 5 * 170 + i % 5 * 28, 220), (1602 + i // 5 * 170 + i % 5 * 28, 300)] if i % 5 < 4 else [(1590 + i // 5 * 170, 292), (1712 + i // 5 * 170, 230)], K_, 7, r) for i in range(9)]; h(1604, 350, "Paul owes 40", 40, C_, 5)
    board("l38_board_week", ("budget 26", "logo ideas", "who?", "Q4 plan", "team lunch"), 23, draw)


def board_audit():
    """Team room: the auditors were close."""
    def draw(d, h, r):
        h(84, 60, "Open points", 74, K_, 8); wob(d, [(84, 160), (690, 154)], K_, 6, r)
        for i, (t, c) in enumerate((("1. 61 m left SPV 7 - to whom?", K_), ("2. Badge 0412: server room 02:14", C_), ("3. Box 7 is not in the archive", K_), ("4. Ledger-7 has two versions", K_), ("5. M. Thorne \"on leave\" since the 14th", C_), ("6. Copy everything before Friday", B_))): h(100, 218 + i * 92, t.replace("\"", "'"), 46, c, 6)
        wob(d, [(84, 860), (1960, 852)], K_, 7, r); X = (150, 520, 900, 1290, 1720)
        for x, a, c in zip(X, ("11 Nov", "12 Nov", "14 Nov", "21 Nov", "28 Nov"), (K_, K_, C_, K_, C_)): d.line([(x, 832), (x, 882)], fill=c, width=8); h(x - 70, 900, a, 38, c, 5)
        [h(x - 70, 776, t, 34, B_, 5) for x, t in zip(X, ("14 m", "17 m", "30 m", "we ask", "drill?!"))]
        d.rounded_rectangle([1240, 80, 1960, 700], 30, outline=K_, width=6); h(1284, 112, "Who has a key to 3815?", 44, K_, 6); [h(1300, 200 + i * 74, t, 42, c, 6) for i, (t, c) in enumerate((("Facilities", K_), ("IT night shift", K_), ("M. Thorne", C_), ("Lindqvist", K_), ("security desk", K_), ("???", C_)))]
        for y in (222, 296, 444): wob(d, [(1290, y), (1640, y - 6)], K_, 6, r)
        d.ellipse([1280, 326, 1590, 414], outline=C_, width=7); tip(d, (1600, 370), (1760, 520), C_, 7, r); h(1740, 540, "0412", 52, C_, 7)
    board("l38_board_audit", ("sample 40", "invoice?", "ask bank", "3 of 12"), 37, draw)


def board_plan():
    """Meeting room 1: visitors were being shown the floor. The rooms come from the map itself, drawn by hand."""
    rooms = json.load(open(os.path.join(ROOT, "build/world/level38/map.json")))["rooms"]
    def draw(d, h, r):
        S = 25.2; P = lambda x, z: (90 + x * S, 82 + z * S); h(1440, 80, "Level 38", 78, K_, 8); wob(d, [(1440, 180), (1900, 174)], K_, 6, r)
        for q in rooms:
            if q["y0"] > .1 or q["id"] in ("mw", "me", "riser_w", "riser_e", "car", "recep_low", "print", "meet3", "cor_sw", "cor_e", "lobby_n"): continue
            (x0, y0), (x1, y1) = P(q["x0"], q["z0"]), P(q["x1"], q["z1"]); y0 = P(0, 26)[1] if q["id"] == "recep" else y0; wob(d, [(x0, y0), (x1, y0), (x1, y1), (x0, y1), (x0, y0)], K_, 5, r, 1.6)
        for x, z, t, s in ((2.6, 3.0, "A", 60), (42.6, 3.0, "B", 60), (3.2, 14.0, "Trading", 46), (36.6, 9.2, "Desks", 46), (18.6, 31.2, "Reception", 46), (37.4, 30.4, "Lounge", 46), (39.8, 23.4, "Pantry", 34), (16.0, 10.6, "Server", 32), (26.6, 10.6, "Archive", 32), (22.45, 18.8, "Lifts", 26), (9.3, 31.6, "here", 46), (.9, 24.0, "Office", 32), (.9, 28.4, "Office", 32), (.9, 33.0, "Office", 32)): h(*P(x, z), t, s, C_ if t == "here" else B_ if s > 40 else K_, 6 if s > 40 else 5)
        d.ellipse([*P(8.7, 30.8), *P(13.8, 34.4)], outline=C_, width=7); tip(d, P(24, 26.4), P(14.4, 31.4), C_, 7, r)
        for i, (t, c) in enumerate((("- 640 m2 of glass", K_), ("- 94 desks", K_), ("- board room is upstairs", K_), ("- two stairwells, A + B", G_), ("- west side: sun after 4!", B_), ("Tour: 1 lifts  2 trading", K_), ("  3 lounge  4 board room", K_))): h(1420, 260 + i * 88, t, 38, c, 5)
        tip(d, (1350, 980), (1350, 890), K_, 6, r); h(1376, 910, "N", 48, K_, 6)
    board("l38_board_plan", ("rent", "option B", "39F ?"), 51, draw)


# ---------------------------------------------------------------- security cameras
# name: where the camera hangs and where it looks; the two without a place have been switched off
EYES = {"reception": (15.4, 3.1, 29.4, 26.5, .3, 33.6), "lift lobby": (22.6, 2.8, 14.1, 24.6, .4, 24.0), "corridor north": (15.6, 2.5, 6.9, 27.0, .3, 8.2), "trading floor": (14.6, 3.5, 21.9, 5.0, .2, 12.4), "east wing": (33.5, 2.8, 8.0, 43.0, .2, 14.5), "lounge": (33.4, 2.8, 26.5, 43.0, .2, 32.5), "server room": None, "hub": (7.8, 2.8, 22.8, 13.2, .3, 28.4),
        "stairs A": (17.9, 6.9, 14.0, 16.3, 3.0, 18.8), "archive": None, "service west": (18.6, 2.45, 13.9, 19.3, .3, 21.0), "gallery": (15.4, 7.1, 26.4, 26.5, 4.4, 28.6), "plant room": (32.3, 7.4, 13.1, 22.0, 4.5, 6.0), "executive": (39.1, 7.1, 35.6, 35.0, 4.4, 27.0), "pantry": (47.6, 2.6, 23.2, 40.5, .3, 25.4), "lift 1": (21.8, 2.3, 22.0, 20.7, .5, 20.8)}
def eyes(): print("tools/gd tool -w res://qa/tools/level38_shots.gd --out=eyes --size=1280x720 '--views=" + ";".join(k.replace(" ", "_") + ":" + ",".join(str(q) for q in v) + ",84" for k, v in EYES.items() if v) + "'")
def stills():
    """Keeps small copies of these pictures beside this file."""
    for k, v in EYES.items(): Image.open(os.path.join(ROOT, "docs/qa/tmp/level38/eyes", k.replace(" ", "_") + ".jpg")).convert("L").resize((720, 405), Image.LANCZOS).save(os.path.join(H_, "cam_" + k.replace(" ", "_") + ".jpg"), quality=82) if v else None
def cctv():
    """What the cameras of the floor see: stills taken by the game itself (first eyes, the printed command, then stills), grey, noisy and a
    little soft. Cells are square, the screens stretch them to 16:9."""
    im = Image.new("RGB", (2048, 2048)); W, H, n = 910, 512, 512
    for i, (e, place) in enumerate(EYES.items()):
        r = np.random.default_rng(60 + i)
        if place is None: v = r.uniform(.02, .09, (H, W)) * (1 + .9 * (np.arange(H) % 78 < 5))[:, None]
        else:
            v = np.asarray(Image.open(os.path.join(H_, "cam_" + e.replace(" ", "_") + ".jpg")).convert("L").resize((W, H), Image.LANCZOS), float) / 255; lo, hi = np.percentile(v, (2, 99)); v = .04 + .80 * np.clip((v - lo) / max(.12, hi - lo), 0, 1.15) ** .80; Y, X = np.mgrid[0:H, 0:W]
            v = nd.gaussian_filter(v, .9) + nd.gaussian_filter(r.normal(0, .085, (H, W)), .7); v *= 1 - .34 * (((X / W - .5) * 2) ** 2 + ((Y / H - .5) * 2) ** 2) / 2; v *= (.94 + .06 * (np.arange(H) % 4 > 1))[:, None]
        c = Image.fromarray((np.clip(np.stack([v * .90, v, v * .93], -1), 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(c); F = (235, 238, 230)
        for xy, t, s, a in (((22, 14), f"38-{i + 1:02d}  {e.upper()}", 30, "la"), ((W - 20, H - 14), f"17:35:0{4 + i % 2}", 28, "rd")): d.text(xy, t, font=font(s, 500, True), fill=F, anchor=a, stroke_width=3, stroke_fill=(16, 18, 17))
        if place is None: text(d, (W / 2, H / 2), "NO SIGNAL", 52, F, 500, True, "mm")
        im.paste(c.resize((n, n), Image.LANCZOS), (i % 4 * n, i // 4 * n))
    save(im, "l38_cctv")


if __name__ == "__main__":
    for f in (eyes, stills):
        if f.__name__ in sys.argv[1:]: f()
    for f in (call, leaflet, phone, lift, icing, plate, direction, call_panel, cabin, board_rota, board_week, board_audit, board_plan, cctv):
        if not sys.argv[1:] or f.__name__ in sys.argv[1:]: f()
