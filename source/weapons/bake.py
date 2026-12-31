"""UV layout and Cycles bakes of one weapon.  tools/bl source/weapons/bake.py <id> <rawdir> [res]
Writes <id>.json/.bin (geometry with UVs and tangents) and <id>_maps.npz: normal, masks (ao, convex, concave), position, ids."""
import sys, os, time; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hs import *
from export import *
from preview import gpu
import uvmap
STEP = 1500.0
def join(w):
    """One triangulated mesh with every moving group far from the others, so occlusion never leaks between parts that move."""
    P, N, T, M, G, O = [], [], [], [], [], []; off = 0
    for k, (n, d) in enumerate(w.nodes.items()):
        shade(d["obj"]); me = evaluated(d["obj"]); nv = len(me.vertices); co = np.empty(nv * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3); vi = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", vi); cn = np.empty(len(me.loops) * 3); me.corner_normals.foreach_get("vector", cn)
        mi = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get("material_index", mi); P.append(co); N.append(cn.reshape(-1, 3)); T.append(vi.reshape(-1, 3) + off); M.append(mi); G.append(np.full(len(mi), k)); O.append(np.full(nv, k * STEP)); off += nv
    P, N, T, M, G, O = map(np.concatenate, (P, N, T, M, G, O)); Q = P.copy(); Q[:, 0] += O; me = bpy.data.meshes.new("joined"); me.from_pydata(Q.tolist(), [], T.tolist())
    for m in MATS: me.materials.append(bpy.data.materials[m])
    me.polygons.foreach_set("material_index", M); me.polygons.foreach_set("use_smooth", np.ones(len(T), bool)); me.normals_split_custom_set(N.tolist())
    a = me.attributes.new("pos0", "FLOAT_VECTOR", "POINT"); a.data.foreach_set("vector", P.astype(np.float32).ravel()); a = me.attributes.new("ids", "FLOAT_VECTOR", "FACE"); a.data.foreach_set("vector", np.stack([M + 1, G + 1, np.zeros(len(M))], 1).astype(np.float32).ravel())
    o = bpy.data.objects.new("joined", me); bpy.context.scene.collection.objects.link(o); return o, M, G
def unwrap(o, w, M, G, res, margin=4):
    t0 = time.time(); me = o.data; n = len(me.polygons); vi = np.empty(n * 3, np.int32); me.loops.foreach_get("vertex_index", vi); tri = vi.reshape(-1, 3); co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3); p = co[tri]; cr = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); nr = cr / np.maximum(np.linalg.norm(cr, axis=1, keepdims=True), 1e-9)
    names = list(w.nodes); scale = np.array([w.nodes[k]["scale"] for k in names])[G]; vis = uvmap.exposure(co, tri, nr); uv, ch = uvmap.unfold(co, tri); uvmap.align(uv, ch); a3 = np.linalg.norm(cr, axis=1) / 2; cw = np.bincount(ch, a3) + 1e-9; cv = np.bincount(ch, a3 * vis) / cw; cs = np.bincount(ch, a3 * scale) / cw; k = (cs * np.clip(.12 + cv * 3.6, .12, 1))[ch]; cav = M == MI["cavity"]; k = np.where(np.bincount(ch, a3 * cav)[ch] / cw[ch] > .5, np.minimum(k, .3), k); uv *= k[:, None, None]
    me.uv_layers.new(name="uv"); me.uv_layers["uv"].uv.foreach_set("vector", (uv.reshape(-1) * 1e-3).astype(np.float32)); t1 = time.time(); bpy.context.view_layer.objects.active = o; o.select_set(True)
    # keep charts apart for the packer: neighbouring charts share vertices, so lay them out far from each other first
    side = int(math.ceil(math.sqrt(ch.max() + 1))); lo = np.full((ch.max() + 1, 2), 1e9); np.minimum.at(lo, np.repeat(ch, 3), uv.reshape(-1, 2)); uv -= lo[ch][:, None]; uv += np.stack([(ch % side) * 500.0, (ch // side) * 500.0], 1)[:, None]; me.uv_layers["uv"].uv.foreach_set("vector", (uv.reshape(-1) * 1e-3).astype(np.float32))
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.pack_islands(rotate=True, rotate_method="CARDINAL", scale=True, margin_method="FRACTION", margin=margin / res, shape_method="CONCAVE"); bpy.ops.object.mode_set(mode="OBJECT")
    q = np.empty(n * 6, np.float32); me.uv_layers["uv"].uv.foreach_get("vector", q); q = q.reshape(n, 3, 2); a2 = np.abs(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])) / 2; main = (k > .99) & (a3 > 1); flip = np.sum(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]) * vnormals(o)[tri[:, 0]], 1) < -1e-3
    d = math.sqrt(a2[main].sum() / a3[main].sum()) * res; print(f"UV charts {ch.max() + 1} fill {a2.sum():.2f} texel/mm {d:.2f} unfold {t1 - t0:.0f}s pack {time.time() - t1:.0f}s flipped {flip.sum()}")
    for i in np.nonzero(flip)[0][:12]: print("  FLIP", names[G[i]], MATS[M[i]], (p[i].mean(0) - [G[i] * STEP, 0, 0]).round(1), round(float(a3[i]), 2))
    return d
def vnormals(o):
    me = o.data; c = np.empty(len(me.loops) * 3, np.float32); me.corner_normals.foreach_get("vector", c); vi = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", vi); r = np.zeros((len(me.vertices), 3)); r[vi] = c.reshape(-1, 3); return r
def shader(o, build):
    """Emission or normal shader on every slot."""
    m = bpy.data.materials.new("bake"); m.use_nodes = True; t = m.node_tree; t.nodes.clear(); out = t.nodes.new("ShaderNodeOutputMaterial"); build(t, out); img = t.nodes.new("ShaderNodeTexImage"); t.nodes.active = img
    for i in range(len(o.data.materials)): o.data.materials[i] = m
    return img
def bake(o, name, res, build, samples, normal=False):
    t0 = time.time(); img = bpy.data.images.new(name, res, res, float_buffer=True, alpha=True); img.colorspace_settings.name = "Non-Color"; img.generated_color = (0, 0, 0, 0); n = shader(o, build); n.image = img; s = bpy.context.scene; s.cycles.samples = samples; s.cycles.use_denoising = False; s.cycles.use_adaptive_sampling = False; s.render.bake.margin = 0; s.render.bake.use_clear = True
    bpy.ops.object.bake(type="NORMAL" if normal else "EMIT", normal_space="TANGENT") if normal else bpy.ops.object.bake(type="EMIT"); a = np.empty(res * res * 4, np.float32); img.pixels.foreach_get(a); bpy.data.images.remove(img); print(f"BAKE {name} {time.time() - t0:.1f}s"); return a.reshape(res, res, 4)
def emit(t, out, sock): e = t.nodes.new("ShaderNodeEmission"); t.links.new(sock, e.inputs[0]); t.links.new(e.outputs[0], out.inputs[0])
def ao(t, dist, inside=False, samples=8):
    n = t.nodes.new("ShaderNodeAmbientOcclusion"); n.samples = samples; n.inside = inside; n.only_local = True; n.inputs["Distance"].default_value = dist; return n.outputs["AO"]
def masks(t, out, big=35.0, edge=1.5, cav=2.6):
    c = t.nodes.new("ShaderNodeCombineXYZ"); t.links.new(ao(t, big), c.inputs[0]); t.links.new(ao(t, edge, True), c.inputs[1]); t.links.new(ao(t, cav), c.inputs[2]); emit(t, out, c.outputs[0])
def attribute(name):
    def f(t, out): a = t.nodes.new("ShaderNodeAttribute"); a.attribute_name = name; emit(t, out, a.outputs["Vector"])
    return f
def bevel_normal(r):
    def f(t, out): b = t.nodes.new("ShaderNodeBevel"); b.samples = 8; b.inputs["Radius"].default_value = r; d = t.nodes.new("ShaderNodeBsdfDiffuse"); t.links.new(b.outputs[0], d.inputs["Normal"]); t.links.new(d.outputs[0], out.inputs[0])
    return f
def geo_normal(t, out): g = t.nodes.new("ShaderNodeNewGeometry"); emit(t, out, g.outputs["Normal"])
def run(wid, raw, res):
    reset(); w = load(wid); o, M, G = join(w); dens = unwrap(o, w, M, G, res); s = gpu(); names = list(w.nodes); wr, j = Writer(), meta(w); j.update(baked=True, res=res, density=dens, decals=w.decals, wear=w.wear, mats=MATS, names=names); a = arrays(o.data, "uv"); p0 = a["p"].copy(); off = np.repeat(G, 3) * STEP / 1000; a["p"][:, 0] = p0[:, 0] - off
    for k, n in enumerate(names):
        d = w.nodes[n]; ig = G == k; glass = MI["glass"]; surf = []
        for lab, sel in ((wid, ig & (M != glass)), ("glass", ig & (M == glass))):
            if sel.any(): surf.append(wr.surface(a, sel, d["pivot"], lab))
        j["nodes"].append(dict(name=n, pivot=v3(d["pivot"]), parent=d["parent"], surfaces=surf))
    write(j, wr, os.path.join(raw, wid)); radius = .32 if wid in ("lode9", "optics") else .5
    maps = dict(normal=bake(o, "normal", res, bevel_normal(radius), 24, True)[..., :3], masks=bake(o, "masks", res, masks, 24)[..., :3]); ids = bake(o, "ids", res, attribute("ids"), 1); maps["pos"] = bake(o, "pos", res, attribute("pos0"), 1)[..., :3]; maps["geo"] = bake(o, "geo", res, geo_normal, 1)[..., :3]
    maps["mat"] = np.rint(ids[..., 0]).astype(np.uint8); maps["node"] = np.rint(ids[..., 1]).astype(np.uint8); maps["normal"] = maps["normal"].astype(np.float16); maps["masks"] = np.clip(maps["masks"] * 255, 0, 255).astype(np.uint8); maps["pos"] = maps["pos"].astype(np.float32); maps["geo"] = maps["geo"].astype(np.float16)
    np.savez(os.path.join(raw, wid + "_maps.npz"), **maps); print("BAKED", wid, "tris", sum(s["tris"] for n in j["nodes"] for s in n["surfaces"]))
if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]; run(a[0], a[1], int(a[2]) if len(a) > 2 else 4096)
