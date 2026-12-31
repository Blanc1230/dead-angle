"""tools/bl source/maps/training.py   writes build/world/training/{geometry.glb,map.json}"""
import os, sys
H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [H, os.path.join(H, "../kit")]
from archparts import switches
import archkit, training_shell as S, training_fit as F, training_play as P
k = archkit.Kit("training", texel=0.06)
S.rooms(k); S.openings(k); S.partitions(k); S.structure(k); F.build(k); P.build(k)
k.build(); switches(k, F.SWITCHED); k.export(os.path.join(H, "../../build/world/training"))
