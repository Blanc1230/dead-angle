#!/usr/bin/env python3
"""Original pictures for LEVEL 38: screens, documents, notes, whiteboard, labels, panels. All companies, people and figures are invented.
tools/venv/bin/python source/props/office/make_textures.py [name ...]"""
import sys, os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from texkit import *
A = {}; CO = "ORREN VALE CAPITAL"; R = random.Random(38)
def art(f): A[f.__name__] = f; return f
def walk(n, v0, vol, drift=0., r=R):
    o = [v0]
    for _ in range(n - 1): o.append(max(.1, o[-1] * (1 + drift + r.gauss(0, vol))))
    return o
def plot(d, box, ys, color, width=2, lo=None, hi=None, fill=None):
    x0, y0, x1, y1 = box; lo = min(ys) if lo is None else lo; hi = max(ys) if hi is None else hi; P = [(x0 + (x1 - x0) * i / (len(ys) - 1), y1 - (y1 - y0) * (v - lo) / (hi - lo + 1e-9)) for i, v in enumerate(ys)]
    if fill: d.polygon(P + [(x1, y1), (x0, y1)], fill=fill)
    d.line(P, fill=color, width=width, joint="curve"); return lo, hi
def grid(d, box, nx, ny, c):
    x0, y0, x1, y1 = box; [d.line([(x0, y0 + (y1 - y0) * i / ny), (x1, y0 + (y1 - y0) * i / ny)], fill=c) for i in range(ny + 1)]; [d.line([(x0 + (x1 - x0) * i / nx, y0), (x0 + (x1 - x0) * i / nx, y1)], fill=c) for i in range(nx + 1)]
def candles(d, box, n, v0, r):
    x0, y0, x1, y1 = box; o = []; v = v0
    for _ in range(n): c = v * (1 + r.gauss(.0004, .011)); h = max(v, c) * (1 + abs(r.gauss(0, .005))); l = min(v, c) * (1 - abs(r.gauss(0, .005))); o.append((v, c, h, l)); v = c
    lo = min(q[3] for q in o); hi = max(q[2] for q in o); Y = lambda q: y1 - (y1 - y0) * (q - lo) / (hi - lo); w = (x1 - x0) / n
    for i, (a, b, h, l) in enumerate(o): x = x0 + w * (i + .5); c = (92, 160, 118) if b >= a else (196, 82, 68); d.line([(x, Y(h)), (x, Y(l))], fill=c); d.rectangle([x - w * .32, min(Y(a), Y(b)), x + w * .32, max(Y(a), Y(b)) + 1], fill=c)
    ma = [sum(q[1] for q in o[max(0, i - 11):i + 1]) / min(12, i + 1) for i in range(n)]; plot(d, box, ma, (214, 168, 84), 2, lo, hi); return lo, hi, o
SYM = "AXR BLN CTV DRO ELM FNO GTA HLX IVR JUN KOR LMN MRO NVS OPL PRX QUA RDL STV TRN".split()
def topbar(d, w, title, bg=(32, 34, 36), fg=(205, 203, 196), t="17:35"):
    d.rectangle([0, 0, w, 30], fill=bg); text(d, (14, 15), title, 14, fg, 500, anchor="lm"); text(d, (w - 14, 15), t, 13, fg, 400, True, "rm")
def screen(k):
    W, H = 1024, 576; r = random.Random(100 + k); im = Image.new("RGB", (W, H), (18, 20, 22)); d = ImageDraw.Draw(im); G = (44, 48, 50); F = (198, 196, 188); M = (128, 130, 126)
    if k == 0:
        topbar(d, W, "OV Terminal   ·   Asia-Pacific Equity"); lo, hi, o = candles(d, (16, 62, 690, 372), 84, 142., r); grid(d, (16, 62, 690, 372), 7, 5, (30, 34, 36)); candles(d, (16, 62, 690, 372), 84, 142., random.Random(100 + k)); text(d, (18, 38), "PRX  Praxis Holdings", 16, F, 600); text(d, (690, 38), f"{o[-1][1]:.2f}", 16, (92, 160, 118), 600, True, "ra")
        for i in range(84): h = r.uniform(8, 66); d.rectangle([16 + i * 8.02, 452 - h, 16 + i * 8.02 + 5, 452], fill=(70, 86, 92))
        for i in range(6): text(d, (697, 62 + i * 62), f"{hi - (hi - lo) * i / 5:.1f}", 12, M, 400, True, "lm")
        d.rectangle([752, 38, 1010, 560], outline=G); text(d, (762, 44), "WATCHLIST", 13, M, 600)
        for i in range(20): y = 68 + i * 24.2; c = r.gauss(0, 1.4); q = (92, 160, 118) if c > 0 else (196, 82, 68); text(d, (762, y), SYM[i], 14, F, 500, True); text(d, (900, y), f"{r.uniform(8, 480):.2f}", 14, F, 400, True, "ra"); text(d, (1000, y), f"{c:+.2f}%", 14, q, 400, True, "ra")
        for i in range(4): y = 474 + i * 22; text(d, (18, y), ("17:34:52", "17:34:49", "17:34:31", "17:34:08")[i], 13, M, 400, True); text(d, (110, y), ("BUY  1,200 PRX @ 148.20   FILLED", "SELL   400 KOR @ 61.05    PARTIAL", "BUY  5,000 TRN @ 9.82     FILLED", "CANCELLED  order 88214-C")[i], 13, F, 400, True)
    if k == 1:
        d.rectangle([0, 0, W, H], fill=(236, 235, 231)); d.rectangle([0, 0, W, 30], fill=(56, 78, 66)); text(d, (14, 15), "Q4_consolidation_v17_FINAL (2)", 14, (240, 238, 230), 500, anchor="lm"); d.rectangle([0, 30, W, 78], fill=(222, 220, 214)); [d.rectangle([14 + i * 34, 42, 14 + i * 34 + 22, 64], fill=(190, 188, 180)) for i in range(18)]; text(d, (30, 89), "fx   =SUM(D6:D31)/COUNT(D6:D31)", 13, (60, 60, 58), 400, True, "lm")
        cw = [34, 150] + [84] * 10; x = 0; hd = ["", "Entity", "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "YTD"]; EN = "Kestrel Fund I|Kestrel Fund II|Harrow Credit|Tamsin Property|Vale Logistics|Oru Shipping|Lindqvist Energy|Pell Street REIT|Nakhoda Ports|Ashgrove Notes".split("|")
        for j, w in enumerate(cw):
            d.rectangle([x, 102, x + w, 122], fill=(206, 204, 197)); text(d, (x + w / 2, 112), hd[j], 13, (50, 50, 48), 600, anchor="mm")
            for i in range(21):
                y = 122 + i * 21; d.rectangle([x, y, x + w, y + 21], outline=(205, 203, 197), fill=(236, 235, 231) if i % 2 else (243, 242, 239)); v = r.gauss(420, 260)
                if j == 0: text(d, (x + w / 2, y + 10), str(i + 5), 11, (120, 120, 115), 400, anchor="mm")
                elif j == 1: text(d, (x + 6, y + 10), EN[i % 10] if i % 7 != 6 else "Subtotal", 12, (40, 40, 38), 700 if i % 7 == 6 else 400, anchor="lm")
                else: text(d, (x + w - 5, y + 10), f"{v:,.1f}" if v > 0 else f"({-v:,.1f})", 12, (40, 40, 38) if v > 0 else (170, 40, 30), 700 if i % 7 == 6 else 400, True, "rm")
            x += w
        d.rectangle([184 + 84 * 3, 122 + 21 * 6, 184 + 84 * 4, 122 + 21 * 7], outline=(40, 110, 76), width=3); d.rectangle([184 + 84 * 9, 143, 184 + 84 * 10, 206], fill=(232, 206, 116)); text(d, (184 + 84 * 9 + 6, 160), "check??", 13, (120, 30, 20), 600, anchor="lm")
    if k in (2, 5):
        d.rectangle([0, 0, W, H], fill=(92, 92, 90) if k == 2 else (40, 41, 42)); topbar(d, W, "Memorandum to the Board — draft 4.docx" if k == 2 else "Project Lantern — steering group.pptx", (46, 62, 88) if k == 2 else (120, 62, 40))
        if k == 2:
            d.rectangle([240, 48, 784, H], fill=(246, 245, 241)); text(d, (300, 84), CO, 13, (90, 90, 88), 600); text(d, (300, 112), "Memorandum", 30, (30, 30, 30), 700); y = 166
            for p, t in ((1, "Subject: exposure of the Lantern vehicle"), (0, "The position was unwound in three tranches between 11 and 14 November. Counterparties were not informed of the underlying collateral shortfall until the final settlement."), (0, "Internal audit has asked for the complete correspondence. We recommend that the archive on level 38 remains closed to external parties until counsel has completed the review."), (1, "Figure 1. Collateral coverage"), (2, ""), (0, "Any copy of the ledger outside this floor must be regarded as compromised.")):
                if p == 2: plot(d, (310, y + 4, 710, y + 90), walk(40, 100, .03, -.012, r), (150, 50, 36), 3); d.line([(310, y + 92), (710, y + 92)], fill=(120, 120, 118)); y += 108; continue
                f = font(15, 600 if p else 400)
                for l in wrap(d, t, f, 424): d.text((300, y), l, font=f, fill=(40, 40, 40)); y += 22
                y += 10
            d.line([(520, 252), (520, 270)], fill=(20, 20, 20), width=2)
        else:
            [d.rectangle([18, 46 + i * 88, 150, 122 + i * 88], fill=(228, 226, 219), outline=(200, 110, 60) if i == 1 else None, width=3) for i in range(6)]; d.rectangle([178, 52, 1004, 516], fill=(238, 236, 229)); text(d, (222, 84), "Where the value sits", 38, (34, 34, 34), 700); text(d, (222, 138), "Share of net asset value by holding, percent", 18, (110, 110, 106), 400)
            for i, (n, v) in enumerate((("Ports", 34), ("Energy", 27), ("Property", 18), ("Credit", 13), ("Other", 8))): y = 190 + i * 58; text(d, (222, y + 18), n, 20, (50, 50, 50), 500, anchor="lm"); d.rectangle([340, y, 340 + v * 15, y + 36], fill=(150, 84, 48) if i == 0 else (120, 128, 118)); text(d, (352 + v * 15, y + 18), str(v), 20, (50, 50, 50), 600, anchor="lm")
            text(d, (222, 490), CO + "  ·  confidential", 13, (140, 140, 136), 400)
    if k == 3:
        d.rectangle([0, 0, W, H], fill=(238, 237, 233)); topbar(d, W, "Mail — Inbox (3)", (52, 58, 66)); d.rectangle([0, 30, 170, H], fill=(218, 217, 211)); [text(d, (16, 52 + i * 30), s, 15, (60, 60, 58), 600 if i == 0 else 400) for i, s in enumerate(("Inbox   3", "Sent", "Drafts   1", "Archive", "Legal hold", "Travel", "Deleted"))]
        S_ = (("Facilities", "Lift 2 out of service this evening", "Please use the east core until further notice."), ("H. Lindqvist", "RE: Lantern – do not forward", "I would rather discuss this in person."), ("IT Service Desk", "Password expires in 2 days", "Your password will expire."), ("M. Tanaka", "Numbers for Friday", "Attached, still missing row 31."), ("Building Security", "Access after 18:00", "All badges are logged from now on."), ("P. Osei", "Lunch?", "Same place as last week."), ("Audit Committee", "Request for documents", "Deadline Monday, 09:00."), ("E. Marsh", "Leaving early", "Hand-over notes are on my desk."))
        for i, (a, s, b) in enumerate(S_): y = 34 + i * 67; d.rectangle([171, y, 512, y + 66], fill=(204, 212, 218) if i == 1 else (240, 239, 236), outline=(214, 213, 208)); text(d, (186, y + 8), a, 15, (36, 36, 36), 700 if i in (0, 1, 4) else 400); text(d, (500, y + 8), f"{17 - i // 3}:{(31 - i * 7) % 60:02d}", 12, (120, 120, 116), 400, True, "ra"); text(d, (186, y + 28), s, 14, (54, 54, 52), 600 if i in (0, 1, 4) else 400); text(d, (186, y + 47), b, 12, (120, 120, 116))
        text(d, (540, 52), "RE: Lantern – do not forward", 23, (30, 30, 30), 700); text(d, (540, 88), "H. Lindqvist   to me", 14, (110, 110, 106)); d.line([(540, 114), (1004, 114)], fill=(205, 204, 198)); y = 132
        for t in ("I would rather discuss this in person. The copy in the server room is the only one that still shows the original transfers.", "Do not print it. Do not leave it on the desk.", "I am on the floor until six.", "H."):
            for l in wrap(d, t, font(16), 450): text(d, (540, y), l, 16, (44, 44, 44)); y += 24
            y += 12
    if k == 4:
        topbar(d, W, "Risk Monitor — intraday"); cs = ((206, 142, 66), (110, 142, 156), (138, 158, 110), (178, 92, 76))
        for i, n in enumerate(("Net exposure, m", "Value at risk, m", "Liquidity coverage, %", "Funding spread, bp")):
            x, y = 16 + i % 2 * 506, 44 + i // 2 * 264; d.rectangle([x, y, x + 488, y + 250], outline=G); text(d, (x + 14, y + 10), n, 16, F, 600); b = (x + 14, y + 54, x + 420, y + 226); grid(d, b, 6, 4, (32, 35, 37)); ys = walk(110, 100, .013, (.002, .0025, -.0035, .003)[i], r); lo, hi = plot(d, b, ys, cs[i], 3, fill=tuple(int(18 + c * .16) for c in cs[i])); [text(d, (x + 427, b[1] + (b[3] - b[1]) * j / 4), f"{hi - (hi - lo) * j / 4:.0f}", 12, M, 400, True, "lm") for j in range(5)]; text(d, (x + 474, y + 10), f"{ys[-1]:.1f}", 18, cs[i], 600, True, "ra")
            if i == 2: yy = b[1] + 90; d.line([(b[0], yy), (b[2], yy)], fill=(196, 82, 68), width=1); text(d, (b[0] + 4, yy - 16), "limit", 12, (196, 82, 68))
    if k == 6:
        topbar(d, W, "ops@ov38-core: ~", (28, 28, 30)); y = 42; L = ["$ tail -f /var/log/archive/sync.log", "17:32:07 INFO  replica ov38-b   lag 0.4 s", "17:32:37 INFO  replica ov38-b   lag 0.4 s", "17:33:02 WARN  volume LEDGER-7 opened by svc_audit (badge 0412)", "17:33:04 WARN  1 204 files marked for deletion", "17:33:05 ERROR retention policy OVERRIDDEN by user hlindqvist", "17:33:41 INFO  snapshot 2231 created", "17:34:12 INFO  door 38-SR forced / controller offline", "17:34:12 ERROR camera 38-07 no signal", "17:34:13 ERROR camera 38-09 no signal", "17:34:40 INFO  retry 1/5", "17:34:55 INFO  retry 2/5", "", "$ df -h | grep LEDGER", "/dev/mapper/LEDGER-7   7.3T  6.9T  412G  95%  /mnt/ledger", "$ who", "ops      pts/0   17:02", "svc_audit pts/3  17:31  (10.38.4.12)", "$ "]
        for l in L: c = (196, 82, 68) if "ERROR" in l else (214, 168, 84) if "WARN" in l else (226, 224, 214) if l.startswith("$") else (152, 168, 152); text(d, (18, y), l, 17, c, 400, True); y += 27
        d.rectangle([40, y - 25, 50, y - 6], fill=(200, 200, 192))
    if k == 7:
        a = np.zeros((H, W, 3)); Y = np.linspace(0, 1, H)[:, None]; a[:] = mixc((.17, .19, .24), (.50, .33, .22), np.repeat(Y ** 1.6, W, 1)); 
        for i in range(3): e = .52 + i * .13 + (fbm(W, 8, 2.1, 700 + i)[0] - .5) * .22; a = mixc(a, np.array(((.20, .19, .22), (.12, .12, .15), (.06, .065, .08))[i]), ss(0, .004, Y - e[None]))
        im = Image.fromarray((a * 255).astype(np.uint8)); d = ImageDraw.Draw(im); text(d, (W / 2, 190), "17:35", 92, (236, 233, 224), 300, anchor="mm"); text(d, (W / 2, 254), "Friday, 28 November", 22, (222, 218, 208), 400, anchor="mm"); d.ellipse([W / 2 - 34, 316, W / 2 + 34, 384], fill=(196, 190, 178)); text(d, (W / 2, 408), "e.marsh", 20, (236, 233, 224), 500, anchor="mm"); d.rectangle([W / 2 - 130, 432, W / 2 + 130, 464], fill=(40, 42, 46), outline=(120, 118, 112)); text(d, (W / 2 - 118, 448), "Password", 15, (140, 138, 132), 400, anchor="lm"); text(d, (18, 552), CO, 13, (190, 186, 176), 500, anchor="lm")
    return im
@art
def screens():
    im = Image.new("RGB", (2048, 2304)); [im.paste(screen(k), (k % 2 * 1024, k // 2 * 576)) for k in range(8)]; save(im, "screens", True)
@art
def presentation():
    im = Image.new("RGB", (1024, 576), (240, 238, 231)); d = ImageDraw.Draw(im); text(d, (64, 56), "Project Lantern", 52, (32, 32, 32), 700); text(d, (66, 128), "Coverage falls below the covenant in week 47", 24, (100, 100, 96)); b = (72, 190, 960, 500); grid(d, b, 12, 4, (214, 212, 204)); ys = walk(60, 142, .012, -.0078, random.Random(5)); lo, hi = plot(d, b, ys, (150, 60, 40), 5, 70, 150); y = 500 - 310 * (100 - 70) / 80; d.line([(72, y), (960, y)], fill=(60, 60, 58), width=2); text(d, (78, y - 24), "covenant 100 %", 16, (60, 60, 58), 500); [text(d, (72 + i * 74, 512), f"w{36 + i}", 15, (120, 120, 116), 400, anchor="ma") for i in range(13)]; text(d, (64, 546), CO + "   ·   7", 13, (140, 140, 136)); save(im, "presentation")
@art
def keys():
    """Planar picture for the keyboard: 0.44 x 0.132 m."""
    W, H = 1024, 307; a = np.ones((H, W, 3)) * .045 * (.85 + .3 * fbm(W, H, .8, 1)[..., None]); im = Image.fromarray((a * 255).astype(np.uint8)); d = ImageDraw.Draw(im); s = .436 / 22.6; X0, Y0 = -.213, .035
    rows = ((3.2, [(0, 1, "Esc")] + [(2 + i + .5 * (i // 4), 1, f"F{i + 1}") for i in range(12)] + [(15.25, 1, "Prt"), (16.25, 1, "Scr"), (17.25, 1, "Brk")]), (2., [(i, 1, c) for i, c in enumerate("`1234567890-=")] + [(13, 2, "Backspace"), (15.25, 1, "Ins"), (16.25, 1, "Home"), (17.25, 1, "PgUp"), (18.5, 1, "Num"), (19.5, 1, "/"), (20.5, 1, "*"), (21.5, 1, "-")]), (1., [(0, 1.5, "Tab")] + [(1.5 + i, 1, c) for i, c in enumerate("QWERTYUIOP[]")] + [(13.5, 1.5, "\\"), (15.25, 1, "Del"), (16.25, 1, "End"), (17.25, 1, "PgDn"), (18.5, 1, "7"), (19.5, 1, "8"), (20.5, 1, "9"), (21.5, 1, "+")]), (0., [(0, 1.75, "Caps")] + [(1.75 + i, 1, c) for i, c in enumerate("ASDFGHJKL;'")] + [(12.75, 2.25, "Enter"), (18.5, 1, "4"), (19.5, 1, "5"), (20.5, 1, "6")]), (-1., [(0, 2.25, "Shift")] + [(2.25 + i, 1, c) for i, c in enumerate("ZXCVBNM,./")] + [(12.25, 2.75, "Shift"), (16.25, 1, "^"), (18.5, 1, "1"), (19.5, 1, "2"), (20.5, 1, "3"), (21.5, 1, "Ent")]), (-2., [(0, 1.25, "Ctrl"), (1.25, 1.25, "Fn"), (2.5, 1.25, "Alt"), (10, 1.25, "Alt"), (11.25, 1.25, "Fn"), (12.5, 1.25, "Menu"), (13.75, 1.25, "Ctrl"), (15.25, 1, "<"), (16.25, 1, "v"), (17.25, 1, ">"), (18.5, 2, "0"), (20.5, 1, ".")]))
    for r, ks in rows:
        for x, w, t in ks: cx, cy = X0 + (x + .5) * s - .004, Y0 - .040 + r * .0188 + .0025; px, py = (cx + .22) / .44 * W, (.066 - cy) / .132 * H; text(d, (px, py), t, 15 if len(t) < 2 else 9, (205, 205, 198), 500, anchor="lm" if len(t) > 1 else "mm")
    save(im, "keys", True); im = Image.new("RGB", (768, 302), (150, 151, 153)); d = ImageDraw.Draw(im)
    for r, (n, row) in enumerate(((14, "`1234567890-=<"), (14, ">QWERTYUIOP[]\\"), (13, "^ASDFGHJKL;'<"), (12, "^ZXCVBNM,./^"), (0, ""))):
        y = 8 + r * 58
        if n: w = 752 / n; [d.rounded_rectangle([8 + i * w + 2, y, 8 + (i + 1) * w - 3, y + 50], 6, fill=(24, 24, 26)) for i in range(n)]; [text(d, (8 + (i + .5) * w, y + 25), c, 18, (210, 210, 204), 400, anchor="mm") for i, c in enumerate(row)]
        else: [d.rounded_rectangle([a, y, b, y + 50], 6, fill=(24, 24, 26)) for a, b in ((10, 60), (65, 115), (120, 175), (180, 560), (565, 620), (625, 670), (675, 758))]
    save(im, "laptop_keys")
@art
def documents():
    """4 x 2 A4 pages."""
    w, h = 384, 543; im = Image.new("RGB", (w * 4, h * 2)); r = random.Random(21); LOR = "the committee notes that settlement of the position was delayed and that the custodian has not yet confirmed receipt of the original certificates pending review by counsel the remaining balance is carried forward under item four of the agreement without prejudice to any later claim".split()
    def para(d, x, y, wd, n, s=9):
        for i in range(n):
            t = ""
            while d.textlength(t, font=font(s)) < wd * (1 if i < n - 1 else r.uniform(.3, .8)) - 24: t += r.choice(LOR) + " "
            text(d, (x, y), t.strip(), s, (60, 60, 60)); y += s * 1.45
        return y + 6
    for k in range(8):
        p = Image.new("RGB", (w, h), (242, 241, 236)); d = ImageDraw.Draw(p); text(d, (34, 26), CO, 8, (120, 120, 118), 600); d.line([(34, 40), (w - 34, 40)], fill=(170, 170, 166)); T = ("Quarterly Review", "Memorandum", "Counterparty List", "Access Log, Level 38", "Balance Sheet", "Term Sheet — Lantern", "Minutes of the Meeting", "Floor Plan, East Wing")[k]; text(d, (34, 50), T, 19, (30, 30, 30), 700); y = 86
        if k == 0: y = para(d, 34, y, w - 68, 5); [d.rectangle([48 + i * 36, 300 - v, 70 + i * 36, 300], fill=(140, 74, 46) if i == 6 else (120, 126, 122)) for i, v in enumerate((60, 74, 82, 70, 96, 110, 142, 90))]; d.line([(40, 300), (344, 300)], fill=(60, 60, 60)); y = para(d, 34, 320, w - 68, 12)
        if k in (1, 6): 
            for _ in range(4): y = para(d, 34, y, w - 68, r.randint(4, 8))
            hand(d, 230, y + 14, "H. Lindq", 17, (30, 44, 100), 2)
        if k in (2, 3, 4):
            for i in range(27): 
                if i % 2: d.rectangle([34, y - 1, w - 34, y + 13], fill=(230, 229, 223))
                a = (("Harrow Credit AB", "Oru Shipping Ltd", "Tamsin Property", "Nakhoda Ports", "Pell Street REIT")[i % 5], f"17:{r.randint(0, 34):02d}:{r.randint(0, 59):02d}  38-{r.choice(('SR', 'EL', 'AR', 'CR'))}", ("Cash", "Receivables", "Investments", "Goodwill", "Payables", "Provisions")[i % 6])[k - 2]; text(d, (40, y), a, 9, (50, 50, 50), 400, k == 3); text(d, (w - 42, y), (f"{r.uniform(1, 900):,.2f}", f"badge {r.randint(100, 999):04d}", f"{r.uniform(-90, 900):,.1f}")[k - 2], 9, (50, 50, 50), 400, True, "ra"); y += 15.5
            if k == 3: d.ellipse([28, 208, w - 26, 232], outline=(180, 40, 30), width=2)
        if k == 5: 
            for i in range(9): text(d, (34, y), f"{i + 1}.", 9, (40, 40, 40), 700); y = para(d, 52, y, w - 86, r.randint(2, 4))
        if k == 7: [d.rectangle(b, outline=(60, 60, 60), width=2) for b in ((44, 100, 340, 420), (44, 100, 150, 200), (150, 100, 250, 170), (250, 100, 340, 230), (44, 200, 120, 420), (180, 260, 260, 340), (260, 230, 340, 420))]; text(d, (190, 295), "CORE", 10, (60, 60, 60), 600); text(d, (264, 300), "SERVER", 9, (160, 40, 30), 600); [d.line([(262 + i * 8, 232), (262 + i * 8, 418)], fill=(210, 170, 160)) for i in range(10)]; para(d, 34, 440, w - 68, 4)
        a = np.asarray(p, float) / 255 * (.95 + .07 * fbm(w, h, 1.6, 800 + k)[..., None]); im.paste(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)), (k % 4 * w, k // 4 * h))
    save(im, "documents", True)
@art
def notes():
    im = Image.new("RGB", (1024, 256)); 
    for i, (bg, t) in enumerate((("d9be4a", "CALL\nLINDQVIST\nbefore 6!"), ("d98a6a", "door code\nchanged:\nask security"), ("9fb88a", "row 31\nstill wrong"), ("8fb0bd", "DON'T TOUCH\nthis one"))): 
        c = Image.new("RGB", (256, 256), col(bg)); d = ImageDraw.Draw(c); [hand(d, 22, 38 + j * 62, l, 30 if len(l) < 9 else 23, (28, 30, 44), 4, random.Random(i * 9 + j)) for j, l in enumerate(t.split("\n"))]; a = np.asarray(c, float) / 255 * (np.linspace(.90, 1.04, 256)[:, None, None]); im.paste(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)), (i * 256, 0))
    save(im, "sticky"); im = Image.new("RGB", (1024, 722), (238, 234, 222)); d = ImageDraw.Draw(im); [d.line([(0, 60 + i * 30), (1024, 60 + i * 30)], fill=(206, 210, 212)) for i in range(22)]; [hand(d, x, 66 + i * 60, l, 25, (26, 32, 66), 3, random.Random(i + x)) for x, L in ((40, ("Mon 24 / steering", "- numbers don't match", "- ask M.T. for row 31", "- who opened ledger-7 ?", "", "badge 0412 =", "   NOT audit", "", "tell Eva", "NOT by mail")), (560, ("Fri", "17:30 server room", "bring the drive", "", "lift 2 is dead", "-> east stairs", "", "if late: 38-AR", "third shelf, box 7"))) for i, l in enumerate(L)]; d.line([(556, 540), (840, 536)], fill=(26, 32, 66), width=3); a = np.asarray(im, float) / 255; x = np.abs(np.linspace(-1, 1, 1024)); a *= (1 - .28 * np.exp(-x / .04))[None, :, None]; save(a, "notebook_page")
@art
def whiteboard():
    W, H = 2048, 1024; a = np.ones((H, W, 3)) * (.90, .905, .90); g = fbm(W, H, 1.8, 900, 3, 1); a = a * (1 - .05 * ss(.45, .9, g))[..., None]; im = Image.fromarray((a * 255).astype(np.uint8)); gh = Image.new("L", (W, H), 0); dg = ImageDraw.Draw(gh); [hand(dg, 120 + (i % 3) * 620, 160 + i * 95, t, 52, 30, 9, random.Random(i)) for i, t in enumerate(("Q3 targets", "headcount", "onboarding", "OKR review", "margin 14%", "roadmap", "backlog"))]
    im = Image.composite(Image.new("RGB", (W, H), (150, 160, 175)), im, gh.filter(ImageFilter.GaussianBlur(3))); d = ImageDraw.Draw(im); K, B, C, Gc = (34, 36, 42), (30, 66, 150), (176, 40, 34), (30, 110, 70); h = lambda x, y, t, s, c, w=6, sd=0: hand(d, x, y, t, s, c, w, random.Random(sd + int(x + y)))
    h(90, 70, "LANTERN  - unwind", 74, K, 8); d.line([(88, 166), (930, 160)], fill=K, width=6)
    for i, (x, y, t) in enumerate(((120, 250, "Fund II"), (560, 250, "Oru"), (340, 470, "SPV 7"), (120, 700, "Harrow"), (640, 690, "???"))): w = 250 if i != 4 else 190; d.rounded_rectangle([x, y, x + w, y + 118], 26, outline=(B, B, C, B, C)[i], width=7); h(x + 34, y + 36, t, 46, (B, B, C, B, C)[i])
    def arrow(a, b, c=K): d.line([a, b], fill=c, width=6); t = math.atan2(b[1] - a[1], b[0] - a[0]); [d.line([b, (b[0] - 34 * math.cos(t + s * .45), b[1] - 34 * math.sin(t + s * .45))], fill=c, width=6) for s in (-1, 1)]
    arrow((375, 310), (552, 308)); arrow((250, 372), (400, 462)); arrow((640, 372), (540, 462)); arrow((430, 592), (290, 692)); arrow((520, 592), (690, 684), C); h(420, 262, "42 m", 34, K, 5); h(630, 420, "17 m", 34, K, 5); h(640, 606, "61 m ?", 40, C, 6)
    b = (1080, 210, 1900, 560); d.line([(b[0], b[1]), (b[0], b[3]), (b[2], b[3])], fill=K, width=6); r = random.Random(4); P = [(b[0] + i * 41, b[1] + 40 + i * 9 + (i > 9) * (i - 9) * 16 + r.gauss(0, 8)) for i in range(20)]; d.line(P, fill=B, width=7, joint="curve"); d.line([(b[0], 420), (b[2], 416)], fill=C, width=4); h(1700, 366, "covenant", 34, C, 5); h(1090, 580, "w36        w40        w44        w48", 32, K, 5)
    for i, t in enumerate(("1. stop transfers", "2. ledger -> server room only", "3. nobody leaves with a copy", "4. Fri 18:00")): h(1080, 680 + i * 76, t, 44, (K, K, C, K)[i], 6)
    d.line([(1084, 966), (1420, 962)], fill=C, width=7); a = np.asarray(im, float) / 255; sm = fbm(W, H, 1.5, 905, 1, 4); save(np.clip(a + (.90 - a) * (.10 * sm)[..., None], 0, 1), "whiteboard", True)
@art
def mesh_tiles():
    """Tiling alpha pictures: chair mesh and perforated sheet."""
    n = 256; Y, X = np.mgrid[0:n, 0:n] / n; a = np.zeros((n, n)); k = 16; u, v = X * k, Y * k; o = np.maximum(ss(.62, .72, np.abs((u % 1) - .5) * 2), ss(.50, .62, np.abs(((v + .5 * (np.floor(u) % 2)) % 1) - .5) * 2)); t = .75 + .25 * np.sin(v * 25.13) * np.sin(u * 12.57); save(np.dstack([np.ones((n, n, 3)) * (.055 * t)[..., None], o]), "chair_mesh")
    n = 256; k = 8; X, Y = X * k, Y * k; q = np.minimum(np.hypot((X % 1) - .5, (Y % 1) - .5), np.hypot(((X + .5) % 1) - .5, ((Y + .5) % 1) - .5)); o = ss(.27, .31, q); save(np.dstack([np.ones((n, n, 3)) * .05 * (.8 + .4 * ss(.27, .4, q))[..., None], o]), "perforated")
@art
def panels():
    """Faces of machines: copier touch panel, lift panel, vending front, patch panel, server fronts, box labels, signs."""
    im = Image.new("RGB", (512, 320), (28, 34, 40)); d = ImageDraw.Draw(im); text(d, (18, 14), "Ready to copy", 24, (226, 226, 220), 600); text(d, (494, 14), "1", 24, (226, 226, 220), 600, anchor="ra"); [(d.rounded_rectangle([18 + i % 4 * 121, 60 + i // 4 * 122, 126 + i % 4 * 121, 170 + i // 4 * 122], 8, fill=(58, 74, 84) if i else (92, 112, 84)), text(d, (72 + i % 4 * 121, 150 + i // 4 * 122), ("Copy", "Scan", "Fax", "Print", "A4", "2-sided", "Tray 2", "Settings")[i], 16, (226, 226, 220), 500, anchor="mm")) for i in range(8)]; save(im, "panel_copier")
    im = Image.new("RGB", (256, 128), (4, 4, 5)); d = ImageDraw.Draw(im); d.polygon([(38, 84), (66, 84), (52, 44)], fill=(255, 150, 50)); text(d, (156, 64), "38", 84, (255, 150, 50), 500, True, "mm"); save(im, "panel_lift")
    W, H = 512, 1024; im = Image.new("RGB", (W, H), (30, 34, 38)); d = ImageDraw.Draw(im); r = random.Random(6); C_ = ["8c3a23", "c98a2b", "2d4550", "5d6b4e", "d9d1bf", "6b2430", "3f5063", "a5583a", "e6e0d2", "232425"]
    for i in range(6):
        y = 30 + i * 160; d.rectangle([20, y, W - 20, y + 146], fill=(210, 214, 212)); d.rectangle([20, y + 122, W - 20, y + 146], fill=(60, 62, 64)); x = 30
        while x < W - 70:
            w = r.choice((40, 46, 58)) if i < 3 else 38; h = r.randint(74, 104); c = col(r.choice(C_)); f = tuple(min(255, int(q * 1.5 + 30)) for q in c); 
            if i < 3: d.rounded_rectangle([x, y + 120 - h, x + w, y + 120], 5, fill=c); d.rectangle([x + 6, y + 120 - h * .62, x + w - 6, y + 120 - h * .38], fill=f)
            else: d.rounded_rectangle([x + 3, y + 120 - h, x + w - 3, y + 120], 9, fill=c); d.rectangle([x + 3, y + 120 - h * .6, x + w - 3, y + 120 - h * .25], fill=f); d.rectangle([x + 12, y + 112 - h, x + w - 12, y + 122 - h], fill=(235, 235, 230))
            text(d, (x + w / 2, y + 134), f"{r.randint(20, 55)}", 13, (240, 220, 150), 500, True, "mm"); x += w + r.randint(8, 14)
    a = np.asarray(im, float) / 255; a *= (1.12 - .35 * np.abs(np.linspace(-1, 1, W)) ** 2)[None, :, None]; save(np.clip(a, 0, 1), "vending_front")
    im = Image.new("RGB", (1024, 96), (20, 20, 21)); d = ImageDraw.Draw(im)
    for i in range(24): x = 62 + i * 38; d.rectangle([x, 40, x + 28, 70], fill=(4, 4, 4), outline=(60, 60, 62)); d.rectangle([x + 9, 34, x + 19, 41], fill=(4, 4, 4)); text(d, (x + 14, 22), str(i + 1), 13, (180, 180, 176), 500, anchor="mm"); [d.line([(x + 5 + j * 3, 64), (x + 5 + j * 3, 69)], fill=(190, 150, 70)) for j in range(7)]
    text(d, (30, 54), "A1", 15, (180, 180, 176), 600, anchor="mm"); save(im, "patch_panel", True)
    im = Image.new("RGB", (512, 256), (188, 150, 108)); 
    for i, (a_, b_) in enumerate((("ARCHIVE 38", "Box 7  2016-18"), ("LEGAL HOLD", "do not destroy"), ("PERSONNEL", "A - K"), ("ACCOUNTS", "Q3 / Q4"))): c = Image.new("RGB", (256, 128), (236, 233, 222)); d = ImageDraw.Draw(c); d.rectangle([4, 4, 252, 124], outline=(40, 40, 40), width=2); text(d, (128, 38), a_, 27, (30, 30, 30), 700, anchor="mm"); hand(d, 30, 68, b_, 25, (30, 40, 90), 3); im.paste(c, (i % 2 * 256, i // 2 * 128))
    save(im, "box_labels")
    im = Image.new("RGB", (512, 256), (20, 92, 60)); d = ImageDraw.Draw(im); w_ = (236, 244, 238); d.ellipse([92, 40, 126, 74], fill=w_); d.line([(110, 78), (128, 128), (108, 168), (74, 196)], fill=w_, width=20, joint="curve"); d.line([(128, 126), (158, 160), (150, 206)], fill=w_, width=20, joint="curve"); d.line([(114, 88), (76, 108), (62, 140)], fill=w_, width=15, joint="curve"); d.line([(116, 90), (152, 112), (180, 102)], fill=w_, width=15, joint="curve"); d.line([(260, 128), (450, 128)], fill=w_, width=26); d.polygon([(480, 128), (408, 76), (408, 180)], fill=w_); save(im, "sign_exit")
    im = Image.new("RGB", (512, 512), (150, 22, 18)); d = ImageDraw.Draw(im); w_ = (240, 236, 228); d.rectangle([20, 20, 492, 492], outline=w_, width=8); d.ellipse([150, 120, 360, 330], outline=w_, width=26); d.ellipse([222, 192, 288, 258], fill=w_); d.line([(350, 270), (420, 360), (330, 400)], fill=w_, width=26, joint="curve"); text(d, (256, 446), "消防栓  HYDRANT", 34, w_, 600, anchor="mm"); save(im, "sign_hydrant")
    im = Image.new("RGB", (1024, 256), (26, 26, 27)); d = ImageDraw.Draw(im); [text(d, (128 + i * 256, 128), t, s, (222, 216, 202), 500, anchor="mm") for i, (t, s) in enumerate((("38", 170), ("三十八樓", 56), ("ARCHIVE\n檔案室", 40), ("SERVER\n機房", 40)))]; save(im, "signs")
@art
def vending_price():
    """Display of the vending machine: what the chosen drink costs."""
    im = Image.new("RGB", (256, 128), (4, 4, 5)); d = ImageDraw.Draw(im); text(d, (34, 58), "NT$", 34, (255, 150, 50), 500, True, "lm"); text(d, (226, 62), "35", 84, (255, 150, 50), 500, True, "rm"); save(im, "panel_vending")
@art
def cctv():
    """4 x 4 camera pictures: empty corridors, lobby, garage; two without signal."""
    im = Image.new("RGB", (1024, 1024)); 
    for i in range(16):
        r = np.random.default_rng(60 + i); n = 256; Y, X = np.mgrid[0:n, 0:n] / n - .5; vx, vy = r.uniform(-.2, .2), r.uniform(-.16, .02); w, h1, h2 = r.uniform(.3, .6), r.uniform(.25, .4), r.uniform(.3, .5); dx, dy = X - vx, Y - vy; q = np.maximum(np.maximum(np.abs(dx) / w, dy / h2), -dy / h1) + 1e-4; z = 1 / np.maximum(q, .09); fl = dy / h2 >= q - 2e-4; ce = -dy / h1 >= q - 2e-4; v = np.where(fl, .34, np.where(ce, .50, .42)) * (1 - ss(2, 11, z) * .55); L = np.exp(-(((z * 1.3) % 2.2 - 1.1) / .35) ** 2); v += np.where(ce & (np.abs(dx / q) < .22), L * .5, L * .10); v += np.where(fl, np.exp(-((dx / q) / .35) ** 2) * L * .16, 0); side = ~fl & ~ce; v = np.where(side & (((z * .9) % 1.6) < .55) & (dy / q > -h1 * .62), v * .45, v); v = np.where(q < .094, .10 if i % 3 else .75, v); v = nd.gaussian_filter(v, 1.0) + r.normal(0, .035, (n, n)); v *= 1 - .5 * (np.hypot(X, Y) * 1.3) ** 2; v = v * (.92 + .08 * (np.arange(n) % 3 > 0))[:, None]
        if i in (6, 9): v = r.uniform(.02, .10, (n, n)) * (1 + (np.arange(n) % 40 < 3))[:, None]
        a = np.stack([v * .90, v * 1.0, v * .93], -1); c = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(c); text(d, (8, 6), f"38-{i + 1:02d}", 14, (235, 238, 230), 500, True); text(d, (248, 236), "17:35:0" + str(i % 10), 12, (235, 238, 230), 400, True, "ra"); text(d, (128, 128), "NO SIGNAL", 20, (225, 228, 220), 500, True, "mm") if i in (6, 9) else None; im.paste(c, (i % 4 * 256, i // 4 * 256))
    save(im, "cctv")
if __name__ == "__main__":
    for n in (sys.argv[1:] or A): A[n]()
