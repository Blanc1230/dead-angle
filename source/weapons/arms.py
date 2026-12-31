"""First-person arms: glove, cuff, simulated sleeve, UVs, bakes, skeleton and weights.
tools/bl source/weapons/arms.py <rawdir> <sleeve.npz> [res]   then arms_tex.py composes the textures."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hs import *
from glove import *
from bake import bake, attribute, geo_normal, emit, ao, vnormals
from preview import gpu
from export import Writer, arrays
import poses
AMATS = ["fabric", "tpr", "cuff", "strap", "sleeve", "scuff", "tab"]
def G2B(a): return np.stack([a[..., 0], -a[..., 2], a[..., 1]], -1) * 1000
def names(sd): return ["forearm." + sd, "hand." + sd] + [f"{f}.0{k}.{sd}" for f in FINGERS for k in (1, 2, 3)]
def mirrored(g, sx=-1): return g * np.array([sx, 1, 1])
class Soup:
    """Accumulates the canonical LEFT arm in skeleton space (metres) with everything the bake needs."""
    def __init__(s): s.v, s.f, s.w, s.p0, s.mat, s.fid, s.isl, s.n = [], [], [], [], [], [], [], 0
    def add(s, v, f, w, p0, mat, fid=None, isl=None):
        k = len(f); s.f += [[i + s.n for i in q] for q in f]; s.v.append(v); s.w.append(w); s.p0.append(p0); s.mat += [AMATS.index(mat)] * k; s.fid += list(np.full(k, 5) if fid is None else fid); s.isl += list(np.zeros(k, int) if isl is None else isl); s.n += len(v)
def ring_sleeve(npz, sk):
    """Simulated sleeve (right arm) as a mirrored grid, thinned, with weights along the path. The opening stays mostly with the
    forearm: a sleeve that turned with the hand would uncover the end of the glove when the wrist bends."""
    d = np.load(npz); p, t, L = d["p"][::2, ::2], d["t"][::2], float(d["L"]); nv, nu = p.shape[:2]; p = mirrored(p + (SHOULDER - d["S"])); st = np.linspace(-.055, float(d["tb"][-1]), nv) if False else d["tb"][::2]
    k = smooth01((st - UPPER + .06) / .12); h = smooth01((st - (L - .15)) / .12) * .30; W = np.zeros((nv, 3)); W[:, 0] = 1 - k; W[:, 1] = k * (1 - h); W[:, 2] = k * h; return p, t, np.repeat(W, nu, 0).reshape(nv, nu, 3), L
def smooth01(x): x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)
def build(npz):
    sk = skeleton(); g = Glove(); order = list(sk); B, O = sk["hand.L"][1], sk["hand.L"][2]; S = Soup(); S.thumb = [order.index(f"thumb.0{k}.L") for k in (1, 2, 3)]; nm = names("L"); put = lambda v: v / 1000 @ B.T + O
    def full(W, nn): r = np.zeros((len(W), len(order))); r[:, [order.index(n) for n in nn]] = W; return r
    fc = np.array([np.bincount(g.fid[f], minlength=6).argmax() for f in g.F]); cen = np.array([g.v[f].mean(0) for f in g.F]); t, c, sn, r = g.ch.coords(cen, fc); dor = np.where(fc < 5, c > math.cos(math.radians(84)), cen[:, 1] > ymid(cen[:, 2])); S.add(put(g.v), g.F, full(g.W, nm), g.v, "fabric", fc, dor.astype(int))
    for i, (v, f, w) in enumerate([g.knuckle_guard(), *g.finger_pads()]): S.add(put(v), f, full(w, nm), v, "tpr", None, np.full(len(f), 10 + i))
    v, f, w = g.ring(60, -1, 1.5, 48, 8); S.add(put(v), f, full(w, nm), v, "cuff", None, np.full(len(f), 60)); cv = np.vstack([v[:48], v[:48].mean(0)]); S.add(put(cv), [[48, k, (k + 1) % 48] for k in range(48)], full(np.vstack([w[:48], w[:48].mean(0)]), nm), cv, "tpr", None, np.full(48, 63)); v, f, w = g.ring(27, 4, 3.2, 48, 5); S.add(put(v), f, full(w, nm), v, "strap", None, np.full(len(f), 61))
    tab_rays, H = [], np.zeros((17, 9))
    for a in range(17):
        row = []; an = math.radians(-38 + 92 * a / 16); d = np.array([math.sin(an), math.cos(an), 0])
        for b in range(9): row.append((np.array([0, -7, 6.5 + 18.5 * b / 8]) + d * 70, -d)); e = min(ss(0, .10, 1 - abs(2 * a / 16 - 1)), ss(0, .18, 1 - abs(2 * b / 8 - 1))); H[a, b] = 3.0 + 2.0 * e
        tab_rays.append(row)
    v, f, w = g.patch(tab_rays, H, -1.5); S.add(put(v), f, full(w, nm), v, "tab", None, np.full(len(f), 62))
    p, tt, W, L = ring_sleeve(npz, sk); nv, nu = p.shape[:2]; ang = np.linspace(0, 1, nu, endpoint=False); girth = np.linalg.norm(np.diff(np.concatenate([p, p[:, :1]], 1), axis=1), axis=2).sum(1); grid = lambda a, b: a * nu + b % nu; fs = [[grid(i, j), grid(i + 1, j), grid(i + 1, j + 1), grid(i, j + 1)] for i in range(nv - 1) for j in range(nu)]
    sp = np.stack([np.repeat(ang[None], nv, 0) * 1000, np.repeat(tt[:, None] * 1000, nu, 1), np.repeat(girth[:, None] * 1000, nu, 1)], 2).reshape(-1, 3); S.add(p.reshape(-1, 3), fs, full(W.reshape(-1, 3), ["upper_arm.L", "forearm.L", "hand.L"]), sp, "sleeve", None, np.full(len(fs), 70))
    # turned hem: the last ring folds inwards so that the opening has thickness
    e = p[-1]; ce = e.mean(0); inn = [ce + (e - ce) * k + (p[-1] - p[-2]).mean(0) / np.linalg.norm((p[-1] - p[-2]).mean(0)) * z for k, z in ((1, 0), (.975, .0016), (.93, .001), (.90, -.012))]; hv = np.concatenate(inn); hf = [[a * nu + j, (a + 1) * nu + j, (a + 1) * nu + (j + 1) % nu, a * nu + (j + 1) % nu] for a in range(3) for j in range(nu)]; hp = np.stack([np.tile(ang * 1000, 4), np.repeat([tt[-1] * 1000 + q for q in (0, 2, 4, 16)], nu), np.full(4 * nu, girth[-1] * 1000)], 1); S.add(hv, hf, np.tile(full(W[-1], ["upper_arm.L", "forearm.L", "hand.L"]), (4, 1)), hp, "scuff", None, np.full(len(hf), 71))
    return sk, g, S, order
def ymid(z): return np.interp(z, [-110, -80, -50, -20, 0, 50], [0, -1.5, -4, -7, -8, -9])
def mesh_of(S, apart=0.0):
    """apart moves the sleeve away in millimetres, so that it does not darken the glove in the occlusion bake."""
    v = np.concatenate(S.v).copy(); me = bpy.data.meshes.new("arm"); q = G2B(v); sl = np.zeros(len(v), bool); [sl.__setitem__(f, True) for f, m in zip(S.f, S.mat) if m in (4, 5)]; q[sl, 2] += apart; me.from_pydata(q.tolist(), [], S.f); me.polygons.foreach_set("use_smooth", [True] * len(S.f)); a = me.attributes.new("pos0", "FLOAT_VECTOR", "POINT"); a.data.foreach_set("vector", np.concatenate(S.p0).astype(np.float32).ravel()); a = me.attributes.new("ids", "FLOAT_VECTOR", "FACE"); a.data.foreach_set("vector", np.stack([np.array(S.mat) + 1, np.array(S.fid) + 1, np.array(S.isl)], 1).astype(np.float32).ravel()); a = me.attributes.new("tw", "FLOAT", "POINT"); a.data.foreach_set("value", np.concatenate(S.w)[:, S.thumb].sum(1).astype(np.float32)); me.materials.append(bpy.data.materials["poly"]); o = bpy.data.objects.new("arm", me); bpy.context.scene.collection.objects.link(o); return o
def unwrap(o, S, res):
    """Glove panels are cut where a real glove has its side seams; the sleeve unrolls along its inner seam."""
    me = o.data; isl = np.array(S.isl); mat = np.array(S.mat); me.uv_layers.new(name="uv"); bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
    for e in bm.edges:
        f = e.link_faces
        if len(f) == 2 and (isl[f[0].index] != isl[f[1].index]): e.seam = True
    bm.to_mesh(me); bm.free(); bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.unwrap(method="ANGLE_BASED", margin=0); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.object.mode_set(mode="OBJECT")
    n = len(me.loops); u = np.empty(n * 2, np.float32); me.uv_layers["uv"].uv.foreach_get("vector", u); u = u.reshape(-1, 2); ls = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get("loop_start", ls); vi = np.empty(n, np.int32); me.loops.foreach_get("vertex_index", vi); p0 = np.concatenate(S.p0); fl = np.repeat(np.arange(len(ls)), np.diff(np.append(ls, n)))
    # tubes: unrolled from their own parameters (sleeve, hem) or by angle (cuff, strap)
    for m in ("sleeve", "scuff"): s = np.nonzero(mat[fl] == AMATS.index(m))[0]; q = p0[vi[s]]; a = q[:, 0] / 1000; first = a[(np.arange(len(s)) // 4) * 4]; a = np.where((a < .001) & (np.repeat(np.maximum.reduceat(a, np.arange(0, len(a), 4)), 4) > .5), 1.0, a); u[s] = np.stack([(a - .5) * q[:, 2], q[:, 1]], 1)
    for m in ("cuff", "strap"):
        s = np.nonzero(mat[fl] == AMATS.index(m))[0]; q = p0[vi[s]]; c = q.mean(0); a = np.arctan2(q[:, 0] - c[0], q[:, 1] - c[1]) / (2 * math.pi) + .5; mx = np.repeat(np.maximum.reduceat(a, np.arange(0, len(a), 4)), 4); a = np.where(mx - a > .5, a + 1, a); r = np.hypot(q[:, 0] - c[0], q[:, 1] - c[1]); u[s] = np.stack([a * 190, q[:, 2] + (r - r.max()) * .8 * np.sign(q[:, 2] - c[2])], 1)
    me.uv_layers["uv"].uv.foreach_set("vector", u.ravel()); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode="OBJECT"); me.uv_layers["uv"].uv.foreach_get("vector", (r2 := np.empty(n * 2, np.float32))); u = r2.reshape(-1, 2); k = np.ones(len(AMATS)); k[AMATS.index("sleeve")] = .66; k[AMATS.index("scuff")] = .66; u = u * k[mat][fl][:, None]; me.uv_layers["uv"].uv.foreach_set("vector", u.astype(np.float32).ravel())
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.pack_islands(rotate=True, rotate_method="CARDINAL", margin_method="FRACTION", margin=5 / res, shape_method="CONCAVE"); bpy.ops.object.mode_set(mode="OBJECT"); return fl
def thumb(t, out): a = t.nodes.new("ShaderNodeAttribute"); a.attribute_name = "tw"; emit(t, out, a.outputs["Fac"])
def masks(t, out): c = t.nodes.new("ShaderNodeCombineXYZ"); t.links.new(ao(t, 9), c.inputs[0]); t.links.new(ao(t, 1.4, True), c.inputs[1]); t.links.new(ao(t, 2.2), c.inputs[2]); emit(t, out, c.outputs[0])
def surfaces(o, S, order, wr, sel, side):
    """Raw surface of one mesh of one side; the right arm is the mirrored left one."""
    a = arrays(o.data, "uv"); vi = np.empty(len(o.data.loops), np.int32); o.data.loops.foreach_get("vertex_index", vi); W = np.concatenate(S.w); top = np.argsort(-W, 1)[:, :4]; ww = np.take_along_axis(W, top, 1); ww /= np.maximum(ww.sum(1, keepdims=True), 1e-9)
    c = np.repeat(sel, 3); q = np.concatenate([a[x][c] for x in "pnut"], 1).astype(np.float32); src = vi[c]; idx = np.arange(len(q)).reshape(-1, 3)[:, ::-1]
    if side == "R": q[:, [0, 3, 8]] *= -1; q[:, 11] *= -1; idx = idx[:, ::-1]; m = np.array([order.index(n.replace(".L", ".R")) if n.endswith(".L") else order.index(n) for n in order]); top = m[top]
    q, first, inv = np.unique(np.round(q, 6), axis=0, return_index=True, return_inverse=True); i = inv[idx.ravel()]; s = src[first]
    return dict(mat="arms", verts=len(q), tris=len(i) // 3, p=wr.add(q[:, :3]), n=wr.add(q[:, 3:6]), i=wr.add(i.astype(np.int32)), u=wr.add(q[:, 6:8]), t=wr.add(q[:, 8:12]), b=wr.add(top[s].astype(np.int32)), w=wr.add(ww[s].astype(np.float32)))
def palm_frame(g):
    J = g.ch.J; p = (J[2, 0] + J[3, 0]) * .5 * np.array([1, 0, .66]); near = g.v[(np.abs(g.v[:, 0] - p[0]) < 12) & (np.abs(g.v[:, 2] - p[2]) < 12)]; return np.array([p[0], near[:, 1].min(), p[2]]) / 1000
def run(raw, npz, res):
    reset(); sk, g, S, order = build(npz); o = mesh_of(S, 2000.0); unwrap(o, S, res); m = o.modifiers.new("t", "TRIANGULATE"); m.quad_method = "SHORTEST_DIAGONAL"; ntri = np.array([len(f) - 2 for f in S.f]); bpy.ops.object.modifier_apply(modifier="t"); fm = np.empty(len(o.data.polygons) * 3, np.float32); o.data.attributes["ids"].data.foreach_get("vector", fm); fm = np.rint(fm.reshape(-1, 3)[:, 0]).astype(int) - 1; gpu()
    maps = dict(masks=(np.clip(bake(o, "masks", res, masks, 24)[..., :3], 0, 1) * 255).astype(np.uint8)); ids = bake(o, "ids", res, attribute("ids"), 1); maps["pos"] = bake(o, "pos", res, attribute("pos0"), 1)[..., :3].astype(np.float32); maps["tw"] = bake(o, "tw", res, thumb, 1)[..., 0].astype(np.float16); maps["mat"] = np.rint(ids[..., 0]).astype(np.uint8); maps["fid"] = np.rint(ids[..., 1]).astype(np.uint8); maps["isl"] = np.rint(ids[..., 2]).astype(np.uint8)
    np.savez(os.path.join(raw, "arms_maps.npz"), J=g.ch.J, axes=g.axes, **maps); c = np.empty(len(o.data.vertices) * 3); o.data.vertices.foreach_get("co", c); c = c.reshape(-1, 3); c[c[:, 2] > 1000, 2] -= 2000.0; o.data.vertices.foreach_set("co", c.ravel()); o.data.update(); wr = Writer(); pc = palm_frame(g); sl = np.isin(fm, [AMATS.index("sleeve"), AMATS.index("scuff")]); np.savez(os.path.join(raw, "glove_rig.npz"), v=g.v, tri=g.tri, W=g.W, J=g.ch.J, axes=g.axes, fid=g.fid, palm=pc * 1000)
    j = dict(id="arms", baked=True, res=res, mats=AMATS, bones=[dict(name=n, parent=p or "", basis=np.asarray(b).T.ravel().tolist(), origin=np.asarray(q).tolist()) for n, (p, b, q) in sk.items()], palm_l=pc.tolist(), palm_r=(pc * [-1, 1, 1]).tolist(), nodes=[dict(name=f"{n}.{sd}", surfaces=[surfaces(o, S, order, wr, s, sd)]) for sd in "RL" for n, s in (("Glove", ~sl), ("Sleeve", sl))])
    open(os.path.join(raw, "arms.bin"), "wb").write(b"".join(wr.buf)); json.dump(j, open(os.path.join(raw, "arms.json"), "w")); print("ARMS", [(n["name"], n["surfaces"][0]["tris"]) for n in j["nodes"]], "palm", pc.round(4))
    if not os.path.exists(os.path.join(raw, "poses.json")): json.dump(poses.table(g.axes), open(os.path.join(raw, "poses.json"), "w"))
if __name__ == "__main__": a = sys.argv[sys.argv.index("--") + 1:]; run(a[0], a[1], int(a[2]) if len(a) > 2 else 4096)
