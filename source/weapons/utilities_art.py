"""Catalogue models of the three utilities, the same designs as game/weapons/utility_models.gd at picture quality (millimetres).
Each function returns objects seen by studio.py from -x, with the long axis along y."""
from hs import *
import strokes
from mathutils import Vector, Matrix
def material(name, c, r, m, wear=None, grain=.0, scale=1.0, weave=0.0, var=.12):
    """Painted, turned or woven surface: colour and roughness vary slowly, edges lose their finish (rounded-normal trick)."""
    k = bpy.data.materials.new(name); k.use_nodes = True; t = k.node_tree; b = t.nodes["Principled BSDF"]; N, L = t.nodes.new, t.links.new; co = N("ShaderNodeTexCoord")
    n1 = N("ShaderNodeTexNoise"); n1.inputs["Scale"].default_value = .09 * scale; n1.inputs["Detail"].default_value = 6; L(co.outputs["Object"], n1.inputs["Vector"]); n2 = N("ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = 2.6 * scale; n2.inputs["Detail"].default_value = 3; L(co.outputs["Object"], n2.inputs["Vector"])
    mx = N("ShaderNodeMix"); mx.data_type = "RGBA"; mx.inputs[6].default_value = (*[q * (1 - var) for q in c], 1); mx.inputs[7].default_value = (*[q * (1 + var) for q in c], 1); L(n1.outputs[0], mx.inputs[0]); col = mx.outputs[2]; rg = N("ShaderNodeMapRange"); rg.inputs[3].default_value = r - .07; rg.inputs[4].default_value = r + .07; L(n1.outputs[0], rg.inputs[0]); rough = rg.outputs[0]
    if wear:
        bv = N("ShaderNodeBevel"); bv.samples = 8; bv.inputs[0].default_value = .0007; g = N("ShaderNodeNewGeometry"); dp = N("ShaderNodeVectorMath"); dp.operation = "DOT_PRODUCT"; L(bv.outputs[0], dp.inputs[0]); L(g.outputs["Normal"], dp.inputs[1]); mr = N("ShaderNodeMapRange"); mr.inputs[1].default_value = .985; mr.inputs[2].default_value = .90; L(dp.outputs["Value"], mr.inputs[0]); ml = N("ShaderNodeMath"); ml.operation = "MULTIPLY"; L(mr.outputs[0], ml.inputs[0]); L(n1.outputs[0], ml.inputs[1])
        ed = N("ShaderNodeMix"); ed.data_type = "RGBA"; L(ml.outputs[0], ed.inputs[0]); L(col, ed.inputs[6]); ed.inputs[7].default_value = (*wear, 1); col = ed.outputs[2]
    if grain or weave:
        bp = N("ShaderNodeBump"); bp.inputs["Distance"].default_value = .0002; bp.inputs["Strength"].default_value = grain or weave; h = n2.outputs[0]
        if weave:       # plain weave on the cylinder: threads around and along
            sp = N("ShaderNodeSeparateXYZ"); L(co.outputs["Object"], sp.inputs[0]); at = N("ShaderNodeMath"); at.operation = "ARCTAN2"; L(sp.outputs[0], at.inputs[0]); L(sp.outputs[2], at.inputs[1]); w = []
            for src, f in ((at.outputs[0], 130.0), (sp.outputs[1], 5.6)): q = N("ShaderNodeMath"); q.operation = "MULTIPLY"; q.inputs[1].default_value = f; L(src, q.inputs[0]); s = N("ShaderNodeMath"); s.operation = "SINE"; L(q.outputs[0], s.inputs[0]); w.append(s.outputs[0])
            mm = N("ShaderNodeMath"); mm.operation = "MAXIMUM"; L(w[0], mm.inputs[0]); L(w[1], mm.inputs[1]); ad = N("ShaderNodeMath"); ad.operation = "ADD"; L(mm.outputs[0], ad.inputs[0]); L(n2.outputs[0], ad.inputs[1]); h = ad.outputs[0]
        L(h, bp.inputs["Height"]); L(bp.outputs[0], b.inputs["Normal"])
    L(col, b.inputs["Base Color"]); L(rough, b.inputs["Roughness"]); b.inputs["Metallic"].default_value = m; return k
def dress(o, m, smooth=32):
    """One material, hard edges above `smooth` degrees."""
    o.data.materials.clear(); o.data.materials.append(m); o.data.polygons.foreach_set("material_index", [0] * len(o.data.polygons)); bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.shade_smooth_by_angle(angle=math.radians(smooth)); return o
def turned(prof, n=192, d=(0, 1, 0), o=(0, 0, 0)):
    u, v, d = (np.array(k) for k in basis(d)); o = np.array(o, float); t = np.arange(n) * 2 * math.pi / n; return rings([o + d * s + np.outer(np.cos(t), u) * q + np.outer(np.sin(t), v) * q for s, q in prof], "alu", prof[0][1] > 0, prof[-1][1] > 0)
def rim(p, r=.5, k=4):
    """Rounds the corners of a profile [(t, r)]."""
    q = [p[0]]
    for i in range(1, len(p) - 1):
        a, b, c = (np.array(p[j], float) for j in (i - 1, i, i + 1)); la, lc = np.linalg.norm(a - b), np.linalg.norm(c - b); e = min(r, la * .45, lc * .45); s, f = b + (a - b) / la * e, b + (c - b) / lc * e
        q += [tuple((1 - u) ** 2 * s + 2 * u * (1 - u) * b + u * u * f) for u in np.linspace(0, 1, k + 1)]
    return q + [p[-1]]
def lettering(txt, h, place, w=.42):
    """House alphabet as raised strokes; place(x, y) -> (point, normal, along) puts it on the surface."""
    out = []; lines, width = strokes.layout(txt)
    for ln in lines:
        pts = [((x - width / 2) * h, (y - .5) * h) for x, y in ln]; fine = []
        for a, b in zip(pts, pts[1:]): fine += [tuple(np.array(a) + (np.array(b) - a) * u) for u in np.linspace(0, 1, 6)[:-1]]
        fine.append(pts[-1]); L, R = [], []
        for i, p in enumerate(fine):
            a, b = np.array(fine[max(i - 1, 0)]), np.array(fine[min(i + 1, len(fine) - 1)]); d = (b - a) / max(np.linalg.norm(b - a), 1e-9); n = np.array([-d[1], d[0]]) * w / 2; L.append(place(*(np.array(p) + n))); R.append(place(*(np.array(p) - n)))
        k = len(fine); out.append(obj(L + R, [(i, i + 1, k + i + 1, k + i) for i in range(k - 1)]))
    return out
def ring_wire(o, n, R, r, k=96): u, v, d = (np.array(q) for q in basis(n)); t = np.arange(k) * 2 * math.pi / k; c = np.arange(16) * 2 * math.pi / 16; pts = [np.array(o) + (np.outer(np.cos(c) * r + R, np.cos(a) * u + np.sin(a) * v)) + np.outer(np.sin(c) * r, d) for a in t]; m = 16; return obj(np.concatenate(pts), [(i * m + j, i * m + (j + 1) % m, ((i + 1) % k) * m + (j + 1) % m, ((i + 1) % k) * m + j) for i in range(k) for j in range(m)])
def strip(path, w, th):
    r = []
    for i, p in enumerate(path):
        d = np.array(path[min(i + 1, len(path) - 1)], float) - path[max(i - 1, 0)]; d /= np.linalg.norm(d); n = np.array([0, -d[1], d[0]]); q = np.array([0, *p]); r.append(np.array([q + [-w / 2, 0, 0], q + [w / 2, 0, 0], q + [w / 2, 0, 0] + n * th, q + [-w / 2, 0, 0] + n * th]))
    return rings(r, "alu")
def flash():
    olive = material("olive", (.050, .056, .036), .58, .1, (.34, .33, .30), .10); zinc = material("zinc", (.36, .36, .345), .40, 1.0, (.6, .6, .57), .06, 1.0); dark = material("dark", (.010, .010, .010), .75, .2); band = material("band", (.36, .18, .03), .5, .0, (.5, .4, .25)); white = material("white", (.62, .58, .48), .6, 0)
    b = turned(rim([(-58, 0), (-58, 15.6), (-55.6, 18.5), (-46, 18.5), (-44.4, 17.2), (32.5, 17.2), (34, 18.5), (44, 18.5), (46.4, 16), (48, 9), (50, 9), (50, 0)], .7))
    for r in range(3):
        for i in range(6): a = math.radians(60 * i + (30 if r % 2 else 0) + 12); dr = Vector((math.cos(a), 0, math.sin(a))); y = -28 + 22 * r; cut(b, turned([(9.5, 4.6), (16.35, 4.6), (17.3, 5.6), (22, 5.6)], 48, dr, (0, y, 0)))
    parts = [dress(b, olive), dress(turned([(-52, 9.3), (40, 9.3)], 64), dark), dress(turned(rim([(24.5, 17.1), (24.5, 19.0), (28.5, 19.0), (28.5, 17.1)], .3)), band)]
    parts.append(dress(turned(rim([(50, 0), (50, 7.8), (51.5, 8.2), (63, 8.2), (66, 6.8), (66, 0)], .5)), zinc)); parts.append(dress(turned([(53, 8.35), (53.4, 8.6), (60.6, 8.6), (61, 8.35)], 24), zinc, 10))
    c = [(66.9, 3), (66.8, 11), (61, 17.8), (50, 21.0), (30, 21.4), (4, 21.2), (-18, 22.6), (-34, 26.0)]; f = [c[0]]
    for i in range(1, len(c) - 1): a, m, e = (np.array(c[j], float) for j in (i - 1, i, i + 1)); f += [tuple((1 - u) ** 2 * (a + m) / 2 + 2 * u * (1 - u) * m + u * u * (m + e) / 2) for u in np.linspace(0, 1, 9)]
    lever = strip(f + [c[-1]], 9.2, 1.2); parts.append(dress(lever, zinc)); parts.append(dress(ring_wire((-10.5, 56.5, -9), (-1, .25, .1), 11.0, 1.0), zinc)); parts.append(dress(cyl((-13, 56.5, 0), (1, 0, 0), 26, 1.3, .2, 32), zinc))
    for q in lettering("< NORDKANT", 3.4, lambda x, y: (-18.62 * math.cos(x / 18.62), 39 - y, -18.62 * math.sin(x / 18.62))): parts.append(dress(q, white))
    return parts
def decoy():
    pol = material("pol", (.040, .042, .041), .52, 0, (.10, .10, .098), .16); gr = material("gr", (.085, .086, .088), .38, .85, (.45, .45, .44)); rub = material("rub", (.016, .016, .016), .82, 0, None, .3); cav = material("cav", (.004, .004, .004), .9, 0); led = material("led", (.30, .085, .01), .16, 0); white = material("white", (.62, .58, .48), .6, 0); ax = (-1, 0, 0)
    b = turned(rim([(-13.5, 0), (-13.5, 26), (-11, 29.6), (-8, 31.5), (-2.2, 31.5), (-1.4, 30.4), (1.4, 30.4), (2.2, 31.5), (8, 31.5), (11.2, 29.2), (13.5, 24.6), (13.5, 20.2), (11.6, 19.4), (11.6, 0)], .6), 224, ax); parts = [b]
    plate_ = turned(rim([(10.0, 0), (10.0, 19.0), (12.9, 19.0), (13.3, 18.4), (13.3, 0)], .3), 192, ax)
    for r0 in (4.2, 7.8, 11.4, 15.0):      # concentric slots, bridged by three spokes
        ring = turned([(11.2, r0), (11.2, r0 + 1.9), (16, r0 + 1.9), (16, r0)], 192, ax); ring2 = ring
        m = bpy.data.meshes.new("x"); v = []; fcs = []; k = 180
        for s in range(3):
            a0, a1 = math.radians(120 * s + 10 + 30 / r0 * 4), math.radians(120 * s + 110 - 30 / r0 * 4); n = 48; base = len(v)
            for i in range(n + 1):
                a = a0 + (a1 - a0) * i / n
                for t, r in ((11.2, r0), (16, r0), (16, r0 + 1.9), (11.2, r0 + 1.9)): v.append((-t, r * math.cos(a), r * math.sin(a)))
            for i in range(n):
                for j in range(4): fcs.append((base + i * 4 + j, base + i * 4 + (j + 1) % 4, base + i * 4 + 4 + (j + 1) % 4, base + i * 4 + 4 + j))
            fcs += [(base, base + 1, base + 2, base + 3), tuple(base + n * 4 + j for j in (3, 2, 1, 0))]
        kill(ring); cut(plate_, obj(v, fcs))
    parts.append(dress(plate_, gr)); parts.append(dress(turned([(9, 0), (9, 18.8), (10.4, 18.8), (10.4, 0)], 64, ax), cav)); dress(b, pol)
    for i in range(24):
        a = 2 * math.pi * i / 24; g = ext(csec(4.6, -7.4, 7.4, 1.2, 1.2), 0, 2.6, .8, "rubber", 3); m = Matrix(((0, 0, -1, 0), (-math.sin(a), math.cos(a), 0, 0), (math.cos(a), math.sin(a), 0, 0), (0, 0, 0, 1))) @ Matrix.Translation((0, 30.9, 0)); parts.append(dress(xf(g, m), rub))
    parts.append(dress(turned(rim([(11.0, 0), (11.0, 1.7), (13.7, 1.7), (14.2, 1.45), (14.55, .9), (14.7, 0)], .2), 64, ax, (0, 0, 22.4)), led)); R = 22.6
    for txt, mid in (("< NORDKANT", -math.pi / 2),):
        for q in lettering(txt, 2.5, lambda x, y: (-13.62, -(R - y) * math.cos(mid + x / R) * 1.0, (R - y) * math.sin(mid + x / R)), .32): parts.append(dress(q, white))
    turn = Matrix.Rotation(math.radians(-26), 4, "Y") @ Matrix.Rotation(math.radians(24), 4, "Z")
    for o in parts: o.matrix_world = turn
    return parts
def dressing():
    ga = material("gauze", (.60, .565, .48), .93, 0, None, 0, 1.0, .85, .06); edge = material("edge", (.52, .49, .41), .95, 0, None, .8, .6, 0, .10); clip = material("clip", (.40, .40, .385), .36, 1.0, (.6, .6, .58)); rng = np.random.default_rng(2)
    # the wound end: a spiral of layers, slightly uneven
    n, turns, r0, step = 3000, 17, 4.6, 1.12; t = np.linspace(0, turns * 2 * math.pi, n); r = r0 + step * t / (2 * math.pi); off = np.interp(t, np.linspace(0, t[-1], 60), rng.normal(size=60) * .28); H = 35.0; v, f = [], []
    for i in range(n):
        c, s = math.cos(t[i]), math.sin(t[i])
        for rr, y in ((r[i], -H + off[i]), (r[i] + .82, -H + .15 + off[i]), (r[i] + .82, H + off[i]), (r[i], H - .15 + off[i])): v.append((rr * c, y, rr * s))
    for i in range(n - 1):
        for j in range(4): f.append((i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j))
    f += [(0, 1, 2, 3), tuple((n - 1) * 4 + j for j in (3, 2, 1, 0))]; roll = dress(obj(v, f), ga, 60); core = dress(turned([(-33.5, 5.0), (33.5, 5.0)], 48), edge); R = r[-1] + .82
    # loose end lying on the ground in front, with two metal clips
    p = [(R * math.sin(a), -R * math.cos(a)) for a in np.linspace(0, .9, 14)]; tail = [(-x * 1.0, z) for x, z in [(0, -R)]]; pts = [np.array([-R * math.sin(a), -R * math.cos(a)]) for a in np.linspace(.75, 0, 16)] + [np.array([k, -R - .05 + .9 * math.sin(k * .16)]) for k in np.linspace(4, 34, 18)]; rs = []
    for i, q in enumerate(pts): d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]; d /= np.linalg.norm(d); m = np.array([d[1], -d[0]]) * .8; rs.append(np.array([[q[0], -H, q[1]], [q[0], H, q[1]], [q[0] + m[0], H, q[1] + m[1]], [q[0] + m[0], -H, q[1] + m[1]]]))
    tl = dress(rings(rs, "alu"), ga, 60); parts = [roll, core, tl]
    for y in (-17, 17):
        a0 = 2.35; q = [np.array([(R + .5) * math.cos(a), (R + .5) * math.sin(a)]) for a in np.linspace(a0, a0 + .62, 16)]; parts.append(dress(rings([np.array([[c[0], y - 3.2, c[1]], [c[0], y + 3.2, c[1]], [c[0] * 1.035, y + 3.2, c[1] * 1.035], [c[0] * 1.035, y - 3.2, c[1] * 1.035]]) for c in q], "alu"), clip))
    for o in parts: o.matrix_world = Matrix.Rotation(math.radians(-14), 4, "Y") @ Matrix.Rotation(math.radians(-36), 4, "Z")
    return parts
KINDS = dict(flash=flash, decoy=decoy, dressing=dressing)
