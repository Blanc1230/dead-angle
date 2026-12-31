"""Textured studio renders of the raw export in Cycles (no engine lock needed).
tools/bl source/weapons/look.py <id> <rawdir> <texdir> <outdir> <views> [samples] [WxH]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hs import *
from preview import gpu
CLOSE = dict(c_left=((-.22, .14, .10), (0, .06, -.06), 38), c_right=((.24, .13, -.02), (0, .07, -.08), 38), c_grip=((-.2, .04, .16), (0, .01, 0), 38), c_front=((-.22, .16, -.18), (0, .07, -.33), 40), c_muzzle=((-.16, .12, -.62), (0, .078, -.42), 40), c_rear=((-.10, .19, .22), (0, .07, -.06), 45), c_mag=((-.2, .02, -.05), (0, .03, -.12), 38), c_stock=((-.3, .2, .42), (0, .05, .2), 38), hip=((-.135, .165, .33), (-.135, .165, -1), 57.0), ads=None, c_top=((-.05, .26, .06), (0, .09, -.08), 40), c_under=((-.18, -.12, -.2), (0, .03, -.12), 45),
    left=((-1, .0, 0), 1), right=((1, 0, 0), 1), q=((-.62, .48, .62), 0), qr=((.7, .35, -.55), 0), rq=((.6, .45, .65), 0), under=((-.5, -.7, -.3), 0), qf=((-.7, .3, -.6), 0))
B = lambda p: Vector((p[0], -p[2], p[1]))
def read(raw, wid): j = json.load(open(f"{raw}/{wid}.json")); return j, open(f"{raw}/{wid}.bin", "rb").read()
def mesh(j, b, n, mats):
    P, N, U, T, M = [], [], [], [], []; off = 0
    for s in n["surfaces"]:
        g = lambda k, t=np.float32, w=3: np.frombuffer(b, t, s[k][1] // 4, s[k][0]).reshape(-1, w); p = g("p"); P.append(p); N.append(g("n")); U.append(g("u", w=2) if "u" in s else np.zeros((len(p), 2))); i = g("i", np.int32)[:, ::-1] + off; T.append(i); M += [mats(s["mat"])] * len(i); off += len(p)
    P, N, U, T = map(np.concatenate, (P, N, U, T)); sw = lambda a: np.stack([a[:, 0], -a[:, 2], a[:, 1]], 1); me = bpy.data.meshes.new(n["name"]); me.from_pydata(sw(P).tolist(), [], T.tolist()); used = list(dict.fromkeys(M)); [me.materials.append(m) for m in used]; me.polygons.foreach_set("material_index", [used.index(m) for m in M]); me.polygons.foreach_set("use_smooth", [True] * len(T)); me.normals_split_custom_set_from_vertices(sw(N).tolist()); uv = me.uv_layers.new(name="uv"); q = U[T.ravel()].copy(); q[:, 1] = 1 - q[:, 1]; uv.uv.foreach_set("vector", q.astype(np.float32).ravel()); o = bpy.data.objects.new(n["name"], me); bpy.context.scene.collection.objects.link(o); return o
def textured(wid, tex):
    m = bpy.data.materials.new(wid); m.use_nodes = True; t = m.node_tree; b = t.nodes["Principled BSDF"]
    def img(n, cs): i = t.nodes.new("ShaderNodeTexImage"); i.image = bpy.data.images.load(f"{tex}/{wid}_{n}.png"); i.image.colorspace_settings.name = cs; return i
    a, o, n = img("albedo", "sRGB"), img("orm", "Non-Color"), img("normal", "Non-Color"); sp = t.nodes.new("ShaderNodeSeparateColor"); t.links.new(o.outputs[0], sp.inputs[0]); mx = t.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"; mx.inputs[0].default_value = .35; t.links.new(a.outputs[0], mx.inputs[6]); t.links.new(sp.outputs[0], mx.inputs[7]); t.links.new(mx.outputs[2], b.inputs["Base Color"]); t.links.new(sp.outputs[1], b.inputs["Roughness"]); t.links.new(sp.outputs[2], b.inputs["Metallic"]); nm = t.nodes.new("ShaderNodeNormalMap"); t.links.new(n.outputs[0], nm.inputs[1]); t.links.new(nm.outputs[0], b.inputs["Normal"]); return m
HIP = dict(tern9=(.12, -.155, -.30), halden6=(.135, -.165, -.33), kitec=(.125, -.16, -.27), orsk12=(.135, -.165, -.34), lode9=(.09, -.15, -.38)); EYE = dict(tern9=.17, halden6=.18, kitec=.17, orsk12=.22, lode9=.42)
U = lambda v: np.asarray(v, float) / np.linalg.norm(v)
def qm(q): x, y, z, w = q; return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
def perp(v, a): p = v - a * (v @ a); return U(p) if p @ p > 1e-6 else U(np.cross(a, [1, 0, 0]))
def fr(d, p): z = U(d); y = perp(np.asarray(p, float), z); return np.stack([np.cross(y, z), y, z], 1)
def pose_arms(raw, wid, j, off):
    """Same two-bone solution as weapons/arms_rig.gd, in weapon space; off = weapon origin in camera space."""
    a, b = read(raw, "arms"); P = json.load(open(f"{raw}/poses.json")); gp = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "grips.json"))).get(wid, {}); R = {x["name"]: (np.array(x["basis"]).reshape(3, 3).T, np.array(x["origin"])) for x in a["bones"]}; par = {x["name"]: x["parent"] for x in a["bones"]}; G = {}; off = np.array(off)
    for sd, sg in (("R", 1.0), ("L", -1.0)):
        m = gp.get("Grip" + sd, j["markers"]["Grip" + sd]); z = -U(m["fwd"]); x = U(np.cross(m["up"], z)); HB = np.stack([x, np.cross(z, x), z], 1); wr = np.array(m["pos"]) + off - HB @ np.array(a["palm_r" if sd == "R" else "palm_l"]); (Bu, S), (Bf, E), (Bh, W) = (R[n + sd] for n in ("upper_arm.", "forearm.", "hand.")); l1, l2 = np.linalg.norm(E - S), np.linalg.norm(W - E); al = U(W - S); bend = U((E - S) - al * ((E - S) @ al)); pole = np.array([.55 * sg, -1, .25]); sh = S.copy(); v = wr - sh; d = np.linalg.norm(v); reach = (l1 + l2) * .985
        if d > reach: sh = sh + v / d * (d - reach); d = reach
        D = U(wr - sh); t = (l1 * l1 - l2 * l2 + d * d) / (2 * d); pl = perp(pole, D); el = sh + D * t + pl * math.sqrt(max(l1 * l1 - t * t, 0)); ub = fr(el - sh, pl) @ fr(E - S, bend).T @ Bu; fb = fr(wr - el, pl) @ fr(W - E, bend).T @ Bf; fd = U(wr - el); nat = fb @ Bf.T @ Bh; q = Matrix((HB @ nat.T).tolist()).to_quaternion(); tw = 2 * math.atan2(np.array([q.x, q.y, q.z]) @ fd, q.w); tw = (tw + math.pi) % (2 * math.pi) - math.pi; fb = np.array(Matrix.Rotation(tw * .55, 3, Vector(fd))) @ fb; G["upper_arm." + sd] = (ub, sh); G["forearm." + sd] = (fb, el); G["hand." + sd] = (HB, wr); ps = P[gp.get("hand_pose_l", j["meta"]["hand_pose_l"]) if sd == "L" else j["meta"]["hand_pose_r"]]
        for n in R:
            if n.endswith("." + sd) and n not in G: pb, po = G[par[n]]; rb, ro = R[par[n]]; G[n] = (pb @ qm(ps[n]), po + pb @ rb.T @ (R[n][1] - ro))
    order = [x["name"] for x in a["bones"]]; M = np.array([G[n][0] @ R[n][0].T for n in order]); T = np.array([G[n][1] - G[n][0] @ R[n][0].T @ R[n][1] for n in order]); buf = bytearray(b)
    for n in a["nodes"]:
        for s in n["surfaces"]:
            g = lambda k, t, w: np.frombuffer(b, t, s[k][1] // 4, s[k][0]).reshape(-1, w); p, nn, bi, w = g("p", np.float32, 3), g("n", np.float32, 3), g("b", np.int32, 4), g("w", np.float32, 4); q = np.einsum("vk,vkij,vj->vi", w, M[bi], p) + np.einsum("vk,vki->vi", w, T[bi]) - off; nn = np.einsum("vk,vkij,vj->vi", w, M[bi], nn); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9); buf[s["p"][0]:s["p"][0] + s["p"][1]] = q.astype(np.float32).tobytes(); buf[s["n"][0]:s["n"][0] + s["n"][1]] = nn.astype(np.float32).tobytes()
    return a, bytes(buf)
def studio(s):
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; bg = w.node_tree.nodes["Background"]; bg.inputs[0].default_value = (.36, .37, .39, 1); bg.inputs[1].default_value = .55
    def area(loc, tgt, sx, sy, e, c=(1, 1, 1)):
        l = bpy.data.lights.new("a", "AREA"); l.energy = e; l.shape = "RECTANGLE"; l.size = sx; l.size_y = sy; l.color = c; o = bpy.data.objects.new("a", l); s.collection.objects.link(o); o.location = loc; o.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    area((-.35, .2, 1.3), (0, .15, 0), 1.6, .35, 24); area((-1.3, -.4, .55), (0, .1, .03), .5, 1.3, 13, (1, .94, .86)); area((1.3, .5, .5), (0, .1, .03), .45, 1.3, 13, (.86, .93, 1)); area((.1, -1.2, .7), (0, 0, .05), 1.0, .4, 6)
if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]; wid, raw, tex, out, views = a[:5]; smp = int(a[5]) if len(a) > 5 else 64; rx, ry = map(int, (a[6] if len(a) > 6 else "1500x844").split("x")); reset(); s = gpu(); cache = {}; os.makedirs(out, exist_ok=True)
    def mat(own):
        def f(k):
            t = own if os.path.exists(f"{tex}/{own}_albedo.png") and k != "glass" else None; key = t or k
            if key not in cache: cache[key] = textured(t, tex) if t else bpy.data.materials.get(k)
            return cache[key]
        return f
    j, b = read(raw, wid); piv = {}; objs = []
    for n in j["nodes"]: o = mesh(j, b, n, mat(wid)); o.location = B(n["pivot"]); piv[n["name"]] = n["pivot"]; objs.append(o)
    if os.environ.get("OPEN"):      # moving parts at the end of their travel
        tr = j["meta"]; back = dict(Bolt=(0, -tr.get("bolt_travel", 0), 0), Slide=(0, -tr.get("bolt_travel", 0), 0), ChargingHandle=(0, -tr.get("bolt_travel", 0), 0), Pump=(0, -tr.get("pump_travel", 0), 0), Magazine=(0, 0, -.13))
        for n, o in zip(j["nodes"], objs):
            if n["name"] in back: o.location += Vector(back[n["name"]])
            if n["name"] == "Trigger": o.rotation_euler.x = math.radians(tr["trigger_deg"])
    if wid != "optics" and j["attach"]:
        jo, bo = read(raw, "optics")
        for t in j["attach"]:
            for n in jo["nodes"]:
                if n["name"] == t["src"] or n["name"].startswith(t["src"] + "|"): o = mesh(jo, bo, n, mat("optics")); o.location = B(t["pos"])
    studio(s); s.cycles.samples = smp; s.cycles.use_denoising = True; s.view_settings.view_transform = "AgX"; s.view_settings.exposure = .35; s.render.resolution_x, s.render.resolution_y = rx, ry; cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); s.collection.objects.link(co); s.camera = co; cam.clip_start = .004; cam.sensor_fit = "VERTICAL"; L = max(j["length"], .2)
    if wid == "optics": 
        for i, o in enumerate(objs): o.location.x += [n["name"].split("|")[0] for n in jnodes].index(o.name.split("|")[0]) * .07 if (jnodes := j["nodes"]) else 0
    CLOSE.update(h_left=((-.26, .12, -.05), (0, .04, -.25), 46), h_right=((.24, .14, .10), (0, .01, .0), 46), h_under=((-.16, -.2, -.06), (0, .02, -.17), 60), h_grip=((-.22, .03, -.10), (0, .02, 0), 42), h_front=((.16, .16, -.55), (0, .04, -.25), 45), h_back=((.10, .12, .24), (.01, .01, 0), 48)); shown = []
    for v in views.split(","):
        if wid != "optics" and (v in ("hip", "ads") or v.startswith("h_")):
            sl = j["markers"]["SightLine"]["pos"]; off = HIP[wid] if v != "ads" else (-sl[0], -sl[1], -sl[2] - EYE[wid]); [bpy.data.objects.remove(o) for o in shown]; ja, ba = pose_arms(raw, wid, j, off); shown = [mesh(ja, ba, n, mat("arms")) for n in ja["nodes"]]; CLOSE["hip"] = ((-off[0], -off[1], -off[2]), (-off[0], -off[1], -9), 57)
        elif shown: [bpy.data.objects.remove(o) for o in shown]; shown = []
        c = CLOSE[v]; cam.type = "PERSP"
        if v == "ads": sl = j["markers"]["SightLine"]["pos"]; e = {"tern9": .17, "halden6": .18, "kitec": .17, "orsk12": .22, "lode9": .42}[wid]; c = ((sl[0], sl[1], sl[2] + e), (sl[0], sl[1], -2), 45)
        if len(c) == 2:
            d = B(c[0]).normalized(); mz = j["markers"].get("Muzzle", dict(pos=[0, .05, -.03]))["pos"]; mid = B((0, .045, mz[2] + L / 2)) if wid != "optics" else Vector((.17, 0, .02)); L2 = L if wid != "optics" else .42; co.location = mid + d * L2 * 1.75
            if c[1]: cam.type = "ORTHO"; cam.ortho_scale = L2 * 1.06 * ry / rx
            else: cam.angle = math.radians(21)
        else:
            k = .6 if wid == "lode9" and v.startswith("c_") else .62 if wid == "lode9" and v[:2] == "h_" else 1; co.location = B([q * k for q in c[0]]) if v not in ("ads", "hip") else B(c[0]); d = (co.location - B(c[1] if v in ("ads", "hip") else [q * k for q in c[1]])).normalized(); cam.angle = math.radians(c[2])
        co.rotation_euler = d.to_track_quat("Z", "Y").to_euler(); s.render.filepath = f"{out}/{wid}_{v}.jpg"; s.render.image_settings.file_format = "JPEG"; s.render.image_settings.quality = 92; bpy.ops.render.render(write_still=True)
