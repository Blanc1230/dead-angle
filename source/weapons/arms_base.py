"""Loads the MakeHuman/MPFB base mesh (CC0), isolates the left hand, brings it to the hand frame used by the game and provides
the skeleton. Hand frame (metres): -z along the fingers, +y out of the back of the hand, origin at the wrist."""
from hs import *
MPFB = os.environ.get("MPFB_DIR", os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "downloads/weapons/mpfb"))
FINGERS = ["thumb", "index", "middle", "ring", "pinky"]
SHOULDER, UPPER, FORE = np.array([.215, -.215, .30]), .290, .262
UDIR, FDIR = np.array([.10, -.62, -.78]), np.array([-.10, .06, -.99])
LEN = .196     # wrist to middle fingertip of an adult male hand
def unit(v): v = np.asarray(v, float); return v / np.linalg.norm(v)
def read_obj():
    V, F, g = [], {}, None
    for l in open(os.path.join(MPFB, "base.obj")):
        if l.startswith("v "): V.append([float(x) for x in l.split()[1:4]])
        elif l.startswith("g "): g = l.split()[1]
        elif l.startswith("f "): F.setdefault(g, []).append([int(t.split("/")[0]) - 1 for t in l.split()[1:]])
    return np.array(V) * .1, F
class Hand:
    """verts (n,3) in the hand frame, quad faces, joints[finger] (4,3), weights (n, 17): forearm, hand, 15 finger bones. LEFT hand."""
    def __init__(s, cuff=.055):
        V, F = read_obj(); J = {k: V[np.unique(np.concatenate(f))].mean(0) for k, f in F.items() if k.startswith("joint-l-")}
        jo = np.array([[J[f"joint-l-finger-{i}-{k}"] for k in (1, 2, 3, 4)] for i in (1, 2, 3, 4, 5)]); w = J["joint-l-hand"]
        z = -unit(jo[2, 0] * .6 + jo[3, 0] * .4 - w); x = jo[1, 0] - jo[4, 0]; x = unit(x - z * (x @ z)); y = np.cross(z, x); R = np.stack([x, y, z]); k = LEN / np.linalg.norm(np.diff(np.vstack([w, jo[2]]), axis=0), axis=1).sum()
        T = lambda p: (np.asarray(p) - w) @ R.T * k
        W = json.load(open(os.path.join(MPFB, "weights.json")))["weights"]; names = ["lowerarm_l", "hand_l"] + [f"{f}_0{i}_l" for f in FINGERS for i in (1, 2, 3)]; full = np.zeros((len(V), 17))
        for j, n in enumerate(names):
            for i, q in W[n]: full[i, j] = q
        P0 = T(V); el = T(J["joint-l-elbow"]); fs = [f for f in F["body"] if V[f][:, 0].min() > .30 and P0[f][:, 2].max() < cuff]; ix = np.unique(np.concatenate(fs)); m = {a: i for i, a in enumerate(ix)}
        s.verts, s.faces, s.joints = P0[ix], [[m[a] for a in f] for f in fs], T(jo); s.weights = full[ix]; s.weights /= np.maximum(s.weights.sum(1, keepdims=True), 1e-9)
def skeleton():
    """Bones in Godot axes: name -> (parent, global rest basis (columns), global origin). Finger rests are parallel to the hand."""
    h = Hand(); out = {}
    for sd, sx in (("R", 1.0), ("L", -1.0)):
        m = np.array([sx, 1, 1]); sh = SHOULDER * m; u = unit(UDIR) * m; f = unit(FDIR) * m; el = sh + u * UPPER; wr = el + f * FORE; hinge = unit(np.cross(u, f)) * -1
        def basis_of(d, x): z = -d; x = unit(x - z * (x @ z)); return np.stack([x, np.cross(z, x), z], 1)
        side = hinge if hinge[0] * 1 > 0 else -hinge; out["upper_arm." + sd] = (None, basis_of(u, side), sh); out["forearm." + sd] = ("upper_arm." + sd, basis_of(f, side), el)
        back = unit(np.array([sx, .18, 0]) - f * (np.array([sx, .18, 0]) @ f)); hb = np.stack([np.cross(back, -f), back, -f], 1); out["hand." + sd] = ("forearm." + sd, hb, wr)
        for i, n in enumerate(FINGERS):
            for k in range(3): p = h.joints[i, k] * (np.array([-1, 1, 1]) if sd == "R" else 1); out[f"{n}.0{k + 1}.{sd}"] = (f"{n}.0{k}.{sd}" if k else "hand." + sd, hb, wr + hb @ p)
    return out
def flex_axes(joints):
    """Curl axis of every finger bone in the hand frame of the LEFT hand (a positive angle closes the finger)."""
    ax = np.zeros((5, 3, 3))
    for i in range(1, 5):
        d = unit(joints[i, 3] - joints[i, 0]); a = np.cross(d, [0, -1, 0]); ax[i, :] = unit(a)
    j = joints[0]; d = unit(j[3] - j[0]); a = np.cross(d, unit([-.75, -.65, -.1])); ax[0, :] = unit(a); return ax
