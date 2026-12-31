"""Finger poses. CURL holds flexion and spread per joint in degrees; solve.py refines them on the real weapon models."""
import json, math, numpy as np
FINGERS = ["thumb", "index", "middle", "ring", "pinky"]
CURL = {
 "rifle_grip": dict(thumb=(18, 22, 18), index=(14, 26, 18), middle=(58, 72, 40), ring=(62, 74, 42), pinky=(64, 72, 40)), "pistol_grip": dict(thumb=(8, 12, 10), index=(12, 24, 18), middle=(60, 74, 42), ring=(64, 76, 42), pinky=(64, 74, 40)),
 "handguard": dict(thumb=(10, 24, 24), index=(34, 48, 30), middle=(36, 50, 30), ring=(38, 50, 30), pinky=(38, 48, 28)), "c_clamp": dict(thumb=(4, 14, 16), index=(30, 46, 28), middle=(36, 50, 30), ring=(40, 52, 30), pinky=(42, 50, 28)),
 "pistol_support": dict(thumb=(6, 10, 8), index=(44, 58, 34), middle=(48, 60, 34), ring=(50, 60, 34), pinky=(50, 58, 32)), "pump": dict(thumb=(12, 24, 22), index=(36, 50, 30), middle=(38, 52, 30), ring=(40, 52, 30), pinky=(40, 50, 28)),
 "mag_hold": dict(thumb=(16, 22, 18), index=(22, 34, 22), middle=(40, 50, 30), ring=(44, 52, 30), pinky=(44, 50, 28)), "shell_hold": dict(thumb=(28, 34, 26), index=(40, 44, 26), middle=(44, 48, 28), ring=(54, 60, 34), pinky=(58, 62, 36)),
 "open": dict(thumb=(2, 6, 6), index=(6, 10, 6), middle=(8, 10, 6), ring=(10, 12, 8), pinky=(10, 12, 8)), "relaxed": dict(thumb=(12, 16, 12), index=(20, 28, 16), middle=(26, 34, 20), ring=(30, 38, 22), pinky=(32, 38, 22)), "flat": dict(thumb=(0, 0, 0), index=(0, 2, 2), middle=(0, 2, 2), ring=(0, 2, 2), pinky=(0, 2, 2)),
}
def quat(axis, deg): a = math.radians(deg) / 2; v = np.asarray(axis) * math.sin(a); return np.array([v[0], v[1], v[2], math.cos(a)])
def mul(a, b): x, y, z, w = a; X, Y, Z, W = b; return np.array([w * X + x * W + y * Z - z * Y, w * Y - x * Z + y * W + z * X, w * Z + x * Y - y * X + z * W, w * W - x * X - y * Y - z * Z])
def mirror(q): return np.array([q[0], -q[1], -q[2], q[3]])     # reflection through x = 0
def table(axes, curls=CURL):
    """Local rotations for both hands; axes are those of the left hand."""
    out = {}
    for p, c in curls.items():
        d = {}
        for i, f in enumerate(FINGERS):
            for k in range(3): q = quat(axes[i, k], c[f][k]); d[f"{f}.0{k + 1}.L"] = [round(float(v), 5) for v in q]; d[f"{f}.0{k + 1}.R"] = [round(float(v), 5) for v in mirror(q)]
        out[p] = d
    return out
