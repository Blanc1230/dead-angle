"""tools/venv/bin/python source/kit/draw_plan.py <map> <out.png>   scaled plan of every storey, drawn from map.json"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."); mid, out = sys.argv[1], sys.argv[2]
D = json.load(open(f"{R}/build/world/{mid}/map.json")); S = 34; M = 60; INK, PAPER, GREY, AMB, GRN, BLU = (28, 29, 27), (243, 240, 232), (150, 148, 140), (201, 138, 43), (93, 107, 78), (70, 100, 130)
def font(s):
    for f in ("/System/Library/Fonts/Helvetica.ttc", "/System/Library/Fonts/HelveticaNeue.ttc"):
        if os.path.exists(f): return ImageFont.truetype(f, s)
    return ImageFont.load_default()
rooms = D["rooms"]; ents = D["entities"]; floors = D.get("floors") or sorted({round(r["y0"] + 0.05, 1) for r in rooms if not r["ext"]}); floors = [f for f in floors if any(abs(r["y0"] - f) < 0.3 and not r["ext"] for r in rooms)]
X0, X1, Z0, Z1 = min(r["x0"] for r in rooms), max(r["x1"] for r in rooms), min(r["z0"] for r in rooms), max(r["z1"] for r in rooms); W = int((X1 - X0) * S) + 2 * M; H = int((Z1 - Z0) * S) + 2 * M
sheet = Image.new("RGB", (W, (H + 70) * len(floors)), PAPER)
for fi, fy in enumerate(sorted(floors, key=lambda v: (v != 0.0 and abs(v) > 0.1, -v))):
    im = Image.new("RGB", (W, H + 70), PAPER); d = ImageDraw.Draw(im); X = lambda x: M + (x - X0) * S; Z = lambda z: 70 + M + (z - Z0) * S; cut = fy + 1.2
    for r in rooms:
        if abs(r["y0"] - fy) < 0.3 or (r["y0"] < fy - 0.3 and r["y1"] > cut + 0.4 and not r["ext"]):
            void = r["y0"] < fy - 0.3; d.rectangle([X(r["x0"]), Z(r["z0"]), X(r["x1"]), Z(r["z1"])], fill=(228, 232, 233) if r["ext"] else (232, 229, 220) if void else (250, 248, 243))
            if void: d.line([X(r["x0"]), Z(r["z0"]), X(r["x1"]), Z(r["z1"])], fill=(205, 202, 194)); d.line([X(r["x1"]), Z(r["z0"]), X(r["x0"]), Z(r["z1"])], fill=(205, 202, 194))
    for s in D["solids"]:
        lo, hi = s["lo"], s["hi"]
        if s["k"] == "floor" or not (lo[1] < cut < hi[1] or (lo[1] < fy + 0.6 < hi[1])): continue
        d.rectangle([X(lo[0]), Z(lo[2]), X(hi[0]), Z(hi[2])], fill=INK if lo[1] < cut < hi[1] and s["b"] or s["o"] else (176, 172, 160))
    for g in ents.get("glass", []):
        x, y, z = g["pos"]
        if y - g["h"] / 2 - 0.1 < cut < y + g["h"] / 2 + 0.1: a = g["w"] / 2; d.line([X(x - a), Z(z), X(x + a), Z(z)] if g["yaw"] % 180 == 0 else [X(x), Z(z - a), X(x), Z(z + a)], fill=BLU, width=3)
    for s in ents.get("stairs", []):
        if s["y0"] - 0.1 <= fy < s["y1"] - 0.1 or abs(s["y1"] - fy) < 0.2:
            for i in range(s["n"]):
                a = s["start"] + (s["end"] - s["start"]) * i / (s["n"] - 1); d.line([X(a), Z(s["c0"]), X(a), Z(s["c1"])] if s["axis"] == "x" else [X(s["c0"]), Z(a), X(s["c1"]), Z(a)], fill=GREY)
    for o in ents.get("doors", []):
        x, y, z = o["pos"]
        if abs(y - fy) < 0.3:
            a = o["w"] / 2; v = o["yaw"] % 180 == 0
            if v: d.line([X(x - a), Z(z), X(x + a), Z(z)], fill=AMB, width=4); d.arc([X(x - a) - 2 * a * S, Z(z) - 2 * a * S, X(x - a) + 2 * a * S, Z(z) + 2 * a * S], 270, 360, fill=AMB)
            else: d.line([X(x), Z(z - a), X(x), Z(z + a)], fill=AMB, width=4); d.arc([X(x) - 2 * a * S, Z(z - a) - 2 * a * S, X(x) + 2 * a * S, Z(z - a) + 2 * a * S], 0, 90, fill=AMB)
    for p in ents.get("props", []):
        x, y, z = p["pos"]
        if abs(y - fy) < 0.1: d.ellipse([X(x) - 3, Z(z) - 3, X(x) + 3, Z(z) + 3], outline=GREY)
    for kind, col in (("spawns", (142, 47, 38)), ("cover", GRN), ("starts", AMB), ("objectives", BLU)):
        for p in ents.get(kind, []):
            x, y, z = p["pos"]
            if abs(y - fy) < 0.5: r = 2 if kind == "cover" else 4; d.ellipse([X(x) - r, Z(z) - r, X(x) + r, Z(z) + r], fill=col)
    for p in ents.get("marks", []):                                   # named places: a pointer along -Z and the name
        import math
        x, y, z = p["pos"]; a = math.radians(p.get("yaw", 0.0)); dx, dz = -math.sin(a), -math.cos(a); les = p["name"].startswith("Lesson"); col = (142, 47, 38) if les else AMB
        if abs(y - fy) < 0.5:
            d.polygon([(X(x + dx * 0.7), Z(z + dz * 0.7)), (X(x - dz * 0.22), Z(z + dx * 0.22)), (X(x + dz * 0.22), Z(z - dx * 0.22))], outline=col, fill=PAPER if les else None)
            if les: d.text((X(x) + 7, Z(z) - 16), p["name"][7:], fill=col, font=font(12))
    for r in rooms:
        if abs(r["y0"] - fy) < 0.3: d.text((X((r["x0"] + r["x1"]) / 2), Z((r["z0"] + r["z1"]) / 2)), f"{r['id']}\n{r['x1'] - r['x0']:.1f} x {r['z1'] - r['z0']:.1f}", fill=(70, 70, 66), font=font(15), anchor="mm", align="center")
    d.text((M, 22), f"{mid.upper()}   level {fy:+.1f} m", fill=INK, font=font(26)); d.line([X(X1 - 10), 50, X(X1), 50], fill=INK, width=2); d.text((X(X1 - 5), 34), "10 m", fill=INK, font=font(16), anchor="mm"); d.text((X(X1 - 12), 34), "N up", fill=INK, font=font(16), anchor="mm"); sheet.paste(im, (0, (H + 70) * fi))
os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True); sheet.save(out, optimize=True); print(out, sheet.size)
