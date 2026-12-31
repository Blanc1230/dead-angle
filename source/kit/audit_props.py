"""tools/venv/bin/python source/kit/audit_props.py <map> [tolerance m]   props that stand inside each other, inside walls or in front of doors.
Works from map.json and the collision boxes of the prop scenes, so it needs no engine. Things on tables, rugs and decals are skipped."""
import functools, json, math, os, re, sys
import numpy as np
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."); mid = sys.argv[1]; tol = float(sys.argv[2]) if len(sys.argv) > 2 else 0.03
D = json.load(open(f"{R}/build/world/{mid}/map.json")); num = r"-?[\d.]+(?:e-?\d+)?"


@functools.lru_cache(None)
def boxes(i):
    p = f"{R}/game/assets/models/{i}/{i}.tscn"
    if not os.path.exists(p): return ()
    t = open(p).read(); size = {}; out = []
    for m in re.finditer(r'\[sub_resource type="BoxShape3D" id="([^"]+)"\]\s*size = Vector3\(([^)]*)\)', t): size[m[1]] = [float(v) for v in m[2].split(",")]
    for m in re.finditer(r'\[node name="[^"]*" type="CollisionShape3D"[^\]]*\]\s*((?:[a-z_/]+ = .*\n)*)', t):
        s = re.search(r'shape = SubResource\("([^"]+)"\)', m[1]); f = re.search(r"transform = Transform3D\(([^)]*)\)", m[1])
        if s and s[1] in size: q = [float(v) for v in f[1].split(",")] if f else [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0]; out.append((np.array(q[:9]).reshape(3, 3), np.array(q[9:]), np.array(size[s[1]])))
    return tuple(out)


def rot(yaw, pitch=0, roll=0):
    y, p, r = map(math.radians, (yaw, pitch, roll)); cy, sy, cp, sp, cr, sr = math.cos(y), math.sin(y), math.cos(p), math.sin(p), math.cos(r), math.sin(r)
    return np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cp, -sp], [0, sp, cp]]) @ np.array([[cr, -sr, 0], [sr, cr, 0], [0, 0, 1]])


def depth(a, b):
    """Penetration of two oriented boxes along the best separating axis (negative: apart)."""
    (Ca, Ra, ha), (Cb, Rb, hb) = a, b; best = 1e9; d = Cb - Ca
    for ax in [*Ra.T, *Rb.T]:
        r = np.abs(ax @ Ra) @ ha + np.abs(ax @ Rb) @ hb; g = r - abs(ax @ d); best = min(best, g)
        if g < 0: return g
    return best


P = []
for e in D["entities"].get("props", []):
    i = e["id"] if isinstance(e["id"], str) else e["id"][0]; M = rot(e.get("yaw", 0), e.get("pitch", 0), e.get("roll", 0)); s = e.get("scale", 1.0); o = np.array(e["pos"], float)
    if i.startswith(("rug_", "decal")): continue
    P.append((i, o, [(o + M @ (t * s), M @ B, z * s / 2) for B, t, z in boxes(i)], e))
W = [(s["s"], (np.array(s["lo"]) + np.array(s["hi"])) / 2, np.eye(3), (np.array(s["hi"]) - np.array(s["lo"])) / 2) for s in D["solids"] if s["k"] != "floor"]; bad = 0
for a in range(len(P)):
    for b in range(a + 1, len(P)):
        if np.linalg.norm(P[a][1] - P[b][1]) > 5: continue
        g = max((depth(x, y) for x in P[a][2] for y in P[b][2]), default=-1)
        if g > tol: bad += 1; print("OVERLAP %.2f m  %s %s  |  %s %s" % (g, P[a][0], np.round(P[a][1], 2), P[b][0], np.round(P[b][1], 2)))
    g = max((depth(x, y) for x in P[a][2] for w, *y in W if not (w == "wood" and P[a][3].get("free"))), default=-1)
    if g > tol + 0.02: bad += 1; print("IN WALL %.2f m  %s %s" % (g, P[a][0], np.round(P[a][1], 2)))
    for d in D["entities"].get("doors", []):                       # 0.85 m in front of both sides of every doorway stays free
        c = np.array(d["pos"], float) + [0, 1.0, 0]; g = max((depth(x, (c, rot(d["yaw"]), np.array([d["w"] / 2 - 0.05, 0.8, 0.85]))) for x in P[a][2]), default=-1)
        if g > 0.02: bad += 1; print("AT DOOR %.2f m  %s %s  door %s %s" % (g, P[a][0], np.round(P[a][1], 2), d["rooms"], np.round(d["pos"], 2)))
print(f"AUDIT {mid}: {len(P)} props, {bad} to look at")
