"""Quick Cycles preview of a weapon script:  tools/bl source/weapons/preview.py <id> <outdir> [views] [samples]"""
import sys, os, importlib; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hs import *
def gpu():
    p = bpy.context.preferences.addons["cycles"].preferences; p.compute_device_type = "METAL"; p.get_devices()
    for d in p.devices: d.use = d.type == "METAL"
    s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.device = "GPU"; return s
def shade(o):
    clean(o); t = o.modifiers.new("t", "TRIANGULATE"); t.keep_custom_normals = True; t.ngon_method = "BEAUTY"
def studio(s):
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.32, .34, .36, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .5
    def area(loc, tgt, sz, e, c=(1, 1, 1)):
        l = bpy.data.lights.new("a", "AREA"); l.energy = e; l.size = sz; l.shape = "RECTANGLE"; l.size_y = sz * .3; l.color = c; o = bpy.data.objects.new("a", l); s.collection.objects.link(o); o.location = loc; o.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    area((.5, .1, 1.1), (0, .1, 0), 1.6, 16); area((-1.1, -.5, .5), (0, .1, 0), 1.2, 9, (1, .95, .88)); area((1.2, .9, .25), (0, .1, 0), 1.0, 9, (.88, .94, 1)); area((0, .1, -1.1), (0, .1, 0), 1.4, 3)
VIEWS = {"left": ((-1, 0, .0), 1, 0), "right": ((1, 0, .0), 1, 0), "top": ((0, 0, 1), 1, 0), "q": ((-.62, -.62, .48), .75, 1), "qr": ((.7, .55, .35), .75, 1), "fp": None, "under": ((-.5, .4, -.7), .75, 1)}
def shoot(s, w, view, out, res=(1600, 800), focus=None, zoom=1.0):
    cam = bpy.data.cameras.new("c"); o = bpy.data.objects.new("c", cam); s.collection.objects.link(o); s.camera = o; cam.clip_start = .005; L = w.length / 1000; lo = min(min(v.co.y for v in n["obj"].data.vertices) for n in w.nodes.values()); hi = max(max(v.co.y for v in n["obj"].data.vertices) for n in w.nodes.values()); mid = focus or (0, (lo + hi) / 2000, .045)
    if view == "fp": o.location = (-.115, -.30, .235); o.rotation_euler = (Vector((-.0, .35, .06)) - o.location).to_track_quat("-Z", "Y").to_euler(); cam.angle = math.radians(65)
    else:
        d, k, persp = VIEWS[view]; d = Vector(d).normalized(); o.location = Vector(mid) + d * (2.0 * k); o.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        if view == "top": o.rotation_euler = (0, 0, math.pi / 2)
        if persp: cam.lens = 72 * zoom * (.62 / L) ** .6
        else: cam.type = "ORTHO"; cam.ortho_scale = L * 1.08 / zoom
    s.render.resolution_x, s.render.resolution_y = res; s.render.filepath = out; bpy.ops.render.render(write_still=True)
if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]; wid, out = a[0], a[1]; views = (a[2] if len(a) > 2 else "left,right,q,fp").split(","); smp = int(a[3]) if len(a) > 3 else 48
    reset(); w = importlib.import_module("w_" + wid).build(); tot = 0
    for n, d in w.nodes.items(): shade(d["obj"]); t = tris(d["obj"]); tot += t; print("NODE", n, t)
    print("TRIS", tot); s = gpu(); s.cycles.samples = smp; s.cycles.use_denoising = True; s.view_settings.view_transform = "AgX"; studio(s)
    try:
        import optics; optics.place(w)
    except ImportError: pass
    for d in w.nodes.values(): d["obj"].scale = (.001,) * 3
    for v in views: shoot(s, w, v, os.path.join(out, f"{wid}_{v}.png"))
