"""tools/bl source/maps/level38.py   writes build/world/level38/{geometry.glb,map.json}"""
import os, sys
H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [H, os.path.join(H, "../kit")]
import archkit, level38_shell as S, level38_play as P
archkit.SURFACE.update(l38_fireproof="concrete", l38_raised="metal", l38_blind="fabric", bronze="metal", felt="fabric", light_panel="plastic")
k = archkit.Kit("level38", texel=0.06)
S.build(k)
for m in ("level38_fit", "level38_dress"):
    if os.path.exists(os.path.join(H, m + ".py")): __import__(m).build(k)
P.build(k); k.build(); P.after(k); k.export(os.path.join(H, "../../build/world/level38"))
