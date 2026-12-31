#!/usr/bin/env python3
"""Simulates colour vision deficiencies (Machado et al. 2009, full strength) for the signal colours in
game/ui/ui_style.gd and prints their distance (CIE76 delta E). Usage: tools/venv/bin/python source/ui/check_vision.py
Exit code 1 when focus and warning are closer than 60, or one of them is closer than 40 to the text colour."""
import os, re, sys
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
VISION = {"protan": [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]],
          "deutan": [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]],
          "tritan": [[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.303900]]}
XYZ = np.array([[.4124564, .3575761, .1804375], [.2126729, .7151522, .0721750], [.0193339, .1191920, .9503041]])
def lab(code, kind):
    c = np.array([int(code[i:i + 2], 16) for i in (0, 2, 4)]) / 255; c = np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
    x = XYZ @ np.clip(np.array(VISION[kind]) @ c, 0, 1) / np.array([.95047, 1, 1.08883]); f = np.where(x > .008856, np.cbrt(x), 7.787 * x + 16 / 116)
    return np.array([116 * f[1] - 16, 500 * (f[0] - f[1]), 200 * (f[1] - f[2])])
src = open(os.path.join(ROOT, "game/ui/ui_style.gd"), encoding="utf-8").read(); bad = 0
for kind in VISION:
    m = re.search(r'"%s": focus = Color\("(\w+)"\).*?danger_ink = Color\("(\w+)"\)' % kind, src); focus, warn, ink = (lab(c, kind) for c in (m.group(1), m.group(2), "E8E3D8")); d = lambda a, b: float(np.linalg.norm(a - b))
    row = d(focus, warn), d(focus, ink), d(warn, ink); ok = row[0] >= 60 and min(row[1:]) >= 40; bad += not ok; print("%s focus/warning %.0f, focus/text %.0f, warning/text %.0f %s" % (kind, *row, "ok" if ok else "TOO CLOSE"))
sys.exit(1 if bad else 0)
