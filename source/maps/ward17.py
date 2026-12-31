"""tools/bl source/maps/ward17.py   writes build/world/ward17/{geometry.glb,map.json}"""
import os, sys
H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [H, os.path.join(H, "../kit")]
from archparts import switches
import archkit, ward17_parts as W, ward17_shell as S, ward17_fit as F, ward17_dress as D, ward17_play as P
k = archkit.Kit("ward17", texel=0.055)
S.build(k); F.build(k); D.build(k); P.build(k); k.build()
CORR = {r for r in k.rooms if r[:2] in ("mc", "uc", "sc") or r in ("aisle", "emerg", "lobby", "lobu", "link", "ver1", "ver2", "ver3", "prep")}
TILED = {"sluice", "wc", "linen", "iso", "bath", "scrub", "prep", "wcu", "theatre"}; DRY = {r["id"] for r in k.rooms.values() if not r["ext"] and r["y0"] > -1 and not r["id"].startswith(("sa", "sb"))}
W.trims(k, DRY - TILED, CORR - {"emerg", "prep"}, {"wardA", "wardB", "wardC", "wardD", "emerg", "exam1", "exam2", "exam3", "sc1", "sc2", "sc3", "link"}); W.corner_guards(k)
for o in k.openings:                                         # both sides of every way through a wall, for the lamp table
    if o["meta"].get("kind") in ("door", "passage", "hatch", "window") and o["y1"] - o["y0"] > 0.7:
        for s, f in o["pair"].items():
            for t in (0.15, 0.5, 0.85): a = o["a0"] + (o["a1"] - o["a0"]) * t; d = f["at"] + s * 0.32; y = max(o["y0"], k.rooms[f["g"]]["y0"] if f["g"] in k.rooms else o["y0"]) + (1.6 if o["y0"] - k.rooms.get(f["g"], {"y0": o["y0"]})["y0"] < 0.6 else 0.55); k.ent("ways", room=f["g"], pos=[a, y, d] if o["axis"] == "x" else [d, y, a])
switches(k, F.SWITCHED); k.ents["wall_switches"] = k.ents.pop("switches", [])      # placed by ward17_extra.gd, which knows the lamp bodies
k.export(os.path.join(H, "../../build/world/ward17"))
import json; M = os.path.join(H, "../../build/world/ward17/map.json"); D_ = json.load(open(M)); D_["floors"] = [0.0, 3.4, -3.4]; json.dump(D_, open(M, "w"), indent=0)
