"""Writes weapon geometry as raw arrays for game/qa/tools/weapons_build.gd.  tools/bl source/weapons/export.py <id|optics> <rawdir>
Flat (unbaked) variant: one surface per material. bake.py uses the same writer for the textured variant."""
import sys, os, importlib; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hs import *
from preview import shade
def v3(p): return [float(p[0]) / 1000, float(p[2]) / 1000, -float(p[1]) / 1000]
def d3(p): n = Vector(p).normalized(); return [n.x, n.z, -n.y]
def arrays(me, uv=None):
    """Per-corner arrays of a triangulated mesh in Godot axes (metres)."""
    nt = len(me.polygons); co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3); vi = np.empty(nt * 3, np.int32); me.loops.foreach_get("vertex_index", vi)
    n = np.empty(nt * 9, np.float32); me.corner_normals.foreach_get("vector", n); n = n.reshape(-1, 3); p = co[vi]; mi = np.empty(nt, np.int32); me.polygons.foreach_get("material_index", mi); sw = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1); out = dict(p=sw(p) / 1000, n=sw(n), m=mi)
    if uv:
        u = np.empty(nt * 6, np.float32); me.uv_layers[uv].uv.foreach_get("vector", u); u = u.reshape(-1, 2); out["u"] = np.stack([u[:, 0], 1 - u[:, 1]], 1); me.calc_tangents(uvmap=uv); t = np.empty(nt * 9, np.float32); me.loops.foreach_get("tangent", t); s = np.empty(nt * 3, np.float32); me.loops.foreach_get("bitangent_sign", s); out["t"] = np.concatenate([sw(t.reshape(-1, 3)), s[:, None]], 1)
    return out
def evaluated(o): dg = bpy.context.evaluated_depsgraph_get(); return bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
class Writer:
    def __init__(s): s.buf, s.off = [], 0
    def add(s, a):
        a = np.ascontiguousarray(a); b = a.tobytes(); r = [s.off, len(b)]; s.buf.append(b); s.off += len(b); return r
    def surface(s, d, sel, pivot, mat):
        c = np.repeat(sel, 3); keys = ["p", "n"] + (["u", "t"] if "u" in d else []); a = np.concatenate([d[k][c] for k in keys], 1).astype(np.float32); a[:, :3] -= np.array(v3(pivot), np.float32)
        q, inv = np.unique(np.round(a, 6), axis=0, return_inverse=True); idx = inv.reshape(-1, 3)[:, ::-1].astype(np.int32)   # Godot front faces are clockwise
        r = dict(mat=mat, verts=len(q), tris=len(idx), p=s.add(q[:, :3]), n=s.add(q[:, 3:6]), i=s.add(idx.ravel()))
        if "u" in d: r["u"] = s.add(q[:, 6:8]); r["t"] = s.add(q[:, 8:12])
        return r
def meta(w): return dict(id=w.id, length=w.length / 1000, meta=w.meta, attach=[dict(a, pos=v3(a["pos"])) for a in w.attach], markers={k: dict(pos=v3(m["pos"]), fwd=d3(m["fwd"]), up=d3(m["up"])) for k, m in w.markers.items()}, nodes=[])
def write(j, wr, path): open(path + ".bin", "wb").write(b"".join(wr.buf)); json.dump(j, open(path + ".json", "w"))
def flat(w, raw):
    wr, j = Writer(), meta(w); j["baked"] = False
    for n, d in w.nodes.items():
        shade(d["obj"]); a = arrays(evaluated(d["obj"])); j["nodes"].append(dict(name=n, pivot=v3(d["pivot"]), parent=d["parent"], surfaces=[wr.surface(a, a["m"] == k, d["pivot"], MATS[k]) for k in np.unique(a["m"])]))
    write(j, wr, os.path.join(raw, w.id)); print("EXPORTED", w.id, sum(s["tris"] for n in j["nodes"] for s in n["surfaces"]))
def optics_weapon():
    import optics; w = Weapon("optics", 60)
    for k, fn in optics.KINDS.items():
        parts, glass = fn(); w.node(k, parts)
        for n, g in glass: w.node(k + "|" + n, [g])
    return w
def load(wid): return optics_weapon() if wid == "optics" else importlib.import_module("w_" + wid).build()
if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]; os.makedirs(a[1], exist_ok=True)
    for wid in a[0].split(","): reset(); flat(load(wid), a[1])
