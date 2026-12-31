"""tools/bl source/maps/residence.py   writes build/world/residence/{geometry.glb,map.json}"""
import os, sys
H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [H, os.path.join(H, "../kit")]
from archparts import switches
import archkit, residence_shell as S, residence_fit as F, residence_dress as D, residence_play as P
k = archkit.Kit("residence", texel=0.05)
S.rooms(k); S.openings(k); S.glass(k); S.stairs(k); S.gallery_edge(k); S.facades(k); F.build(k)
D.build(k); P.build(k); k.build(); switches(k, F.SWITCHED); k.export(os.path.join(H, "../../build/world/residence"))
