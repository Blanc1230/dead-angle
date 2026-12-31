"""World versions for enemies and pickups: a coarse rebuild of the same model, textures baked down from the view model.
tools/bl source/weapons/world.py <id> <rawdir> <texdir>   writes <id>_world.json/.bin and <id>_world_{albedo,orm,normal}.png"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hs
from hs import *
from export import *
from preview import gpu
import uvmap, look
LIMIT, RES = 5900, 1024
def lite(w):
    """All parts and attachments as one mesh in weapon space (mm)."""
    import optics; hs.LITE = True; parts = []; wp = importlib.import_module("w_" + w).build()
    for n, d in wp.nodes.items():
        if n == "Shell": continue
        parts.append(d["obj"])
        if n in ("Magazine", "Round"): loose(d["obj"])
    for a in wp.attach:
        ps, gl = optics.KINDS[a["src"]]()
        if a["src"].startswith("iron"): ps = ps[:2]
        g = fuse(ps[0], *ps[1:]); parts.append(move(g, *a["pos"]))
        for _, q in gl[:1]: parts.append(paint(move(q, *a["pos"]), "lens", lambda c, n: True))
    hs.LITE = False; return wp, parts
def loose(o):
    """Marks the faces that leave the weapon as a node of their own; the slot survives joining and decimation."""
    m = bpy.data.materials.get("loose") or bpy.data.materials.new("loose"); o.data.materials.append(m); k = len(o.data.materials) - 1
    for f in o.data.polygons: f.material_index = k
def is_loose(o): k = [i for i, m in enumerate(o.data.materials) if m and m.name == "loose"]; a = np.empty(len(o.data.polygons), np.int32); o.data.polygons.foreach_get("material_index", a); return np.isin(a, k)
def join_simple(parts, limit):
    for o in parts: clean_lite(o)
    tot = sum(tris(o) for o in parts); print("LITE tris", tot, [tris(o) for o in parts]); o = parts[0]; bpy.ops.object.select_all(action="DESELECT")
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active = o; bpy.ops.object.join()
    if tot > limit: m = o.modifiers.new("d", "DECIMATE"); m.ratio = limit / tot; m.use_collapse_triangulate = True; bpy.ops.object.modifier_apply(modifier="d")
    t = o.modifiers.new("t", "TRIANGULATE"); bpy.ops.object.modifier_apply(modifier="t"); return o
def is_two(o): a = np.empty(len(o.data.polygons), np.int32); o.data.polygons.foreach_get("material_index", a); return a == 1
def clean_lite(o):
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.05); bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=.05); bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(2.5), verts=bm.verts, edges=bm.edges); bm.to_mesh(o.data); bm.free()
def finish(o, res):
    """Hard edges above 35 degrees, area-weighted normals, exact unfolding."""
    slot = is_loose(o); o.data.polygons.foreach_set("material_index", slot.astype(np.int32)); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_area() < 1e-4], context="FACES_ONLY"); bm.faces.ensure_lookup_table(); co = np.array([v.co for v in bm.verts]); bm.verts.index_update(); tri = np.array([[v.index for v in f.verts] for f in bm.faces]); nr0 = np.array([f.normal for f in bm.faces]); own = np.array([f.material_index for f in bm.faces]) == 1; vis = np.zeros(len(tri))
    for q in (own, ~own):       # each half is judged alone, because the magazine really comes out
        if q.any(): vis[q] = uvmap.exposure(co, tri[q], nr0[q], 24, 700)
    bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.nonzero(vis <= 0)[0]], context="FACES"); print("hidden removed", int((vis <= 0).sum()))
    hard = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(35)]; bmesh.ops.split_edges(bm, edges=hard); bm.normal_update(); nr = []
    for v in bm.verts: n = sum((f.normal * f.calc_area() for f in v.link_faces), Vector()); nr.append(n.normalized() if n.length > 1e-9 else Vector((0, 0, 1)))
    for f in bm.faces: f.smooth = True
    bm.to_mesh(o.data); bm.free(); me = o.data; me.normals_split_custom_set_from_vertices(nr); n = len(me.polygons); vi = np.empty(n * 3, np.int32); me.loops.foreach_get("vertex_index", vi); tri = vi.reshape(-1, 3); co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3); uv, ch = uvmap.unfold(co, tri, 500); uvmap.align(uv, ch); lo = np.full((ch.max() + 1, 2), 1e9); np.minimum.at(lo, np.repeat(ch, 3), uv.reshape(-1, 2)); sd = int(math.ceil(math.sqrt(ch.max() + 1))); uv += (np.stack([(ch % sd) * 700.0, (ch // sd) * 700.0], 1) - lo[ch])[:, None]
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    me.uv_layers.new(name="uv"); me.uv_layers["uv"].uv.foreach_set("vector", (uv.reshape(-1) * 1e-3).astype(np.float32)); bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.pack_islands(rotate=True, rotate_method="CARDINAL", margin_method="FRACTION", margin=3 / res, shape_method="CONCAVE"); bpy.ops.object.mode_set(mode="OBJECT"); return o
def run(wid, raw, tex):
    reset(); wp, parts = lite(wid); o = finish(join_simple(parts, LIMIT), RES); s = gpu(); cache = {}
    def mat(own):
        def f(k):
            t = own if k != "glass" else None; key = t or k
            if key not in cache: cache[key] = look.textured(t, tex) if t else bpy.data.materials["lens"]
            return cache[key]
        return f
    hi = []; j, b = look.read(raw, wid)
    for n in j["nodes"]:
        if n["name"] != "Shell": q = look.mesh(j, b, n, mat(wid)); q.location = look.B(n["pivot"]) * 1000; q.scale = (1000,) * 3; hi.append(q)
    jo, bo = look.read(raw, "optics")
    for t in j["attach"]:
        for n in jo["nodes"]:
            if n["name"] == t["src"] or n["name"].startswith(t["src"] + "|"): q = look.mesh(jo, bo, n, mat("optics")); q.location = look.B(t["pos"]) * 1000; q.scale = (1000,) * 3; hi.append(q)
    bk = bpy.data.materials.new("low"); bk.use_nodes = True; im = bk.node_tree.nodes.new("ShaderNodeTexImage"); bk.node_tree.nodes.active = im; keep = is_two(o); o.data.materials.clear(); o.data.materials.append(bk); o.data.materials.append(bk); o.data.polygons.foreach_set("material_index", keep.astype(np.int32)); s.cycles.samples = 16; s.cycles.use_denoising = False; s.render.bake.margin = 6; s.render.bake.use_selected_to_active = True; s.render.bake.cage_extrusion = 5.0; s.render.bake.max_ray_distance = 14.0
    bpy.ops.object.select_all(action="DESELECT"); [q.select_set(True) for q in hi]; o.select_set(True); bpy.context.view_layer.objects.active = o
    def store(name, kind):
        img = bpy.data.images.new(name, RES, RES, float_buffer=True, alpha=False); img.colorspace_settings.name = "Non-Color"; im.image = img; bpy.ops.object.bake(type=kind) if kind != "NORMAL" else bpy.ops.object.bake(type="NORMAL", normal_space="TANGENT"); a = np.empty(RES * RES * 4, np.float32); img.pixels.foreach_get(a); return a.reshape(RES, RES, 4)[..., :3]
    def emit_channel(ch):
        for m in cache.values():
            t = m.node_tree; b = t.nodes["Principled BSDF"]; out = next(x for x in t.nodes if x.type == "OUTPUT_MATERIAL"); e = t.nodes.get("E") or t.nodes.new("ShaderNodeEmission"); e.name = "E"; tn = [x for x in t.nodes if x.type == "TEX_IMAGE"]; src = next((x for x in tn if ch in x.image.name), None)
            if src: t.links.new(src.outputs[0], e.inputs[0])
            else: e.inputs[0].default_value = dict(albedo=(.02, .03, .035, 1), orm=(1, .06, 0, 1))[ch]
            t.links.new(e.outputs[0], out.inputs[0])
    N = store("n", "NORMAL"); emit_channel("albedo"); A = store("a", "EMIT"); emit_channel("orm"); O = store("o", "EMIT"); from_lin = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 1e-8) ** (1 / 2.4) - .055)
    for n, a in (("albedo", from_lin(A)), ("orm", O), ("normal", N)):
        i8 = bpy.data.images.new("out_" + n, RES, RES, alpha=False); i8.colorspace_settings.name = "Non-Color"; q = np.ones((RES, RES, 4), np.float32); q[..., :3] = np.clip(a, 0, 1); i8.pixels.foreach_set(q.ravel()); i8.filepath_raw = f"{tex}/{wid}_world_{n}.png"; i8.file_format = "PNG"; i8.save()
    wr = Writer(); a = arrays(o.data, "uv"); nt = len(o.data.polygons); jw = dict(id=wid + "_world", baked=True, meta=dict(), attach=[], markers={k: meta(wp)["markers"][k] for k in ("Muzzle", "GripL", "GripR", "Eject", "SightLine", "MagWell")}, nodes=[dict(name="Body", pivot=[0, 0, 0], parent=None, surfaces=[wr.surface(a, ~keep, (0, 0, 0), wid + "_world")])])
    if keep.any(): pv = wp.nodes["Magazine"]["pivot"]; jw["nodes"].append(dict(name="Magazine", pivot=v3(pv), parent=None, surfaces=[wr.surface(a, keep, pv, wid + "_world")]))
    write(jw, wr, os.path.join(raw, wid + "_world")); print("WORLD", wid, nt, "magazine", int(keep.sum()))
if __name__ == "__main__": a = sys.argv[sys.argv.index("--") + 1:]; run(*a[:3])
