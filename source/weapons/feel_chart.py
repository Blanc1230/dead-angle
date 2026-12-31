"""Chart of the traces written by game/qa/tools/weapons_feel.gd.  tools/venv/bin/python source/weapons/feel_chart.py <feel.json> <out.png>"""
import sys, json; from PIL import Image, ImageDraw, ImageFont
D = json.load(open(sys.argv[1])); W, H, G = 620, 300, 46; names = list(D); cols = [("shot", 1, "muzzle rise, deg", 1.0, 1000), ("shot", 3, "travel back, mm", 1.0, 1000), ("string", 1, "muzzle in 1 s of fire, deg", 1.0, 1000), ("turn", 0, "muzzle behind a 60 deg turn, deg", 1.2, 1200), ("walk", None, "walk: grip path, mm", 0, 0), ("rest", None, "standing: bore, deg", 0, 0)]
INK, RULE, LINE = (232, 227, 216), (60, 62, 60), (201, 138, 43); f = ImageFont.truetype("/System/Library/Fonts/Helvetica.ttc", 20); im = Image.new("RGB", (W * len(cols), H * len(names) + 40), (20, 22, 20)); d = ImageDraw.Draw(im)
for c, (key, i, title, span, ms) in enumerate(cols):
    d.text((c * W + G, 8), title, INK, f)
    if i is not None: allv = [r[i] for n in names for r in D[n][key]]; lo, hi = min(allv + [0]), max(allv + [0])
    else: r = max(max(abs(q[k] - sum(p[k] for p in D[n][key]) / len(D[n][key])) for q in D[n][key]) for n in names for k in (0, 1))
    for y, n in enumerate(names):
        x0, y0 = c * W + G, y * H + 40 + 12; w, h = W - G - 20, H - 30; v = D[n][key]
        if i is not None:
            Y = lambda q: y0 + h - (q - lo) / (hi - lo) * h; d.line([(x0, Y(0)), (x0 + w, Y(0))], RULE, 1)
            for t in range(0, int(ms) + 1, 100): X = x0 + t / ms * w; d.line([(X, y0 + h - 5), (X, y0 + h)], RULE, 1)
            d.line([(x0 + k / (len(v) - 1) * w, Y(q[i])) for k, q in enumerate(v)], LINE, 3); peak = max(v, key=lambda q: abs(q[i]))[i]; d.text((x0 + w - 90, y0), f"{peak:.2f}", INK, f)
        else:
            mx, my = (sum(q[k] for q in v) / len(v) for k in (0, 1)); s = min(w, h) / 2 / r; cx, cy = x0 + w / 2, y0 + h / 2; d.line([(cx + (q[0] - mx) * s, cy - (q[1] - my) * s) for q in v], LINE, 2)
        d.text((x0, y0), n, INK, f)
im.save(sys.argv[2])
