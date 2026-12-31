"""Catalogue pictures for the interface: side view, transparent ground, neutral light.
tools/bl source/weapons/studio.py <raw dir> <tex dir> <out dir> [samples] <id>...
A weapon comes from the raw export; flash, decoy and dressing are built by utilities_art.py."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hs import *
from preview import gpu
from look import read, mesh, textured, B
import utilities_art
W, MARGIN = 2400, 60
def studio(s, k):
    """Large soft sources scaled with the object, so that a pistol and a shotgun get the same light."""
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; bg = w.node_tree.nodes["Background"]; bg.inputs[0].default_value = (.40, .405, .41, 1); bg.inputs[1].default_value = .34
    def area(loc, sx, sy, e, tgt=(0, 0, 0)):
        l = bpy.data.lights.new("a", "AREA"); l.energy = e * k * k; l.shape = "RECTANGLE"; l.size = sx * k; l.size_y = sy * k; o = bpy.data.objects.new("a", l); s.collection.objects.link(o); o.location = Vector(loc) * k; o.rotation_euler = ((Vector(tgt) - Vector(loc)) * k).to_track_quat("-Z", "Y").to_euler()
    area((-1.1, .15, 2.1), 2.2, .45, 74); area((-2.2, -1.3, .45), .35, 1.7, 17); area((-2.0, 1.6, .2), .3, 1.6, 12); area((-.9, 0, -1.8), 2.2, .3, 7); area((1.4, .2, 1.4), 2.0, .4, 40)
def flat(n, c, r, m):
    k = bpy.data.materials.new(n); k.use_nodes = True; b = k.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = r; b.inputs["Metallic"].default_value = m; return k
def weapon(wid, raw, tex):
    cache = {}; out = []
    def mat(own):
        def f(k):
            t = own if k != "glass" else None; key = t or k
            if key not in cache: cache[key] = textured(t, tex) if t else flat("coat", (.05, .07, .08), .06, 0)
            return cache[key]
        return f
    j, b = read(raw, wid)
    for n in j["nodes"]:
        if n["name"] == "Shell": continue
        o = mesh(j, b, n, mat(wid)); o.location = B(n["pivot"]); out.append(o)
    jo, bo = read(raw, "optics")
    for t in j["attach"]:
        for n in jo["nodes"]:
            if n["name"] == t["src"] or n["name"].startswith(t["src"] + "|"): o = mesh(jo, bo, n, mat("optics")); o.location = B(t["pos"]); out.append(o)
    return out
def run(wid, raw, tex, out, smp):
    reset(); s = gpu(); small = wid in utilities_art.KINDS; objs = utilities_art.KINDS[wid]() if small else weapon(wid, raw, tex)
    if small:
        for o in objs: o.matrix_world = Matrix.Scale(.001, 4) @ o.matrix_world
    bpy.context.view_layer.update(); co = np.concatenate([np.array([o.matrix_world @ v.co for v in o.data.vertices]) for o in objs]); lo, hi = co.min(0), co.max(0); mid = (lo + hi) / 2; ly, lz = (hi - lo)[1], (hi - lo)[2]
    for o in objs: o.matrix_world = Matrix.Translation(-Vector(mid)) @ o.matrix_world
    H = 1200 if small else 1000; scale = max(ly / (W - 2 * MARGIN), lz / (H - 2 * MARGIN)); studio(s, max(ly, lz * 1.6))
    cam = bpy.data.cameras.new("c"); c = bpy.data.objects.new("c", cam); s.collection.objects.link(c); s.camera = c; cam.type = "ORTHO"; cam.sensor_fit = "HORIZONTAL"; cam.ortho_scale = scale * W; c.location = (-3, 0, 0); c.rotation_euler = Vector((-1, 0, 0)).to_track_quat("Z", "Y").to_euler(); cam.clip_end = 10
    s.render.film_transparent = True; s.cycles.samples = smp; s.cycles.use_denoising = True; s.view_settings.view_transform = "AgX"; s.view_settings.look = "AgX - Medium High Contrast"; s.view_settings.exposure = .15 if small else .40; s.render.resolution_x, s.render.resolution_y = W, H; s.render.image_settings.file_format = "PNG"; s.render.image_settings.color_mode = "RGBA"; s.render.image_settings.compression = 90; s.render.filepath = f"{out}/{wid}.png"; bpy.ops.render.render(write_still=True); print("STUDIO", wid, W, H)
if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]; os.makedirs(a[2], exist_ok=True); smp = int(a[3]) if a[3].isdigit() else 96
    for w in a[4 if a[3].isdigit() else 3:]: run(w, a[0], a[1], a[2], smp)
