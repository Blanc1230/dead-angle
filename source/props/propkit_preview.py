"""Quick EEVEE shape check of one propkit prop, used by --preview when the engine is locked by somebody else."""
import bpy, math, os, random
import numpy as np
from mathutils import Vector
from propkit import D, OUT, box, to_obj
_PV = {"walnut_dark": (.05, .035, .028), "walnut": (.12, .07, .04), "oak": (.35, .24, .15), "firewood": (.3, .2, .12), "marble_black": (.02, .02, .022), "marble_white": (.6, .59, .57), "metal_black": (.02, .02, .021), "metal": (.4, .41, .41), "steel": (.6, .6, .6), "alu": (.6, .6, .6), "brass": (.6, .4, .15), "fabric": (.2, .19, .18), "linen": (.45, .42, .38), "leather_cognac": (.3, .1, .04), "leather": (.03, .03, .03), "plastic_white": (.6, .6, .57), "plastic": (.05, .05, .05), "rubber": (.02, .02, .02), "ceramic_white": (.7, .7, .68), "curtain": (.2, .19, .17), "cardboard": (.4, .28, .16), "paper": (.7, .69, .65), "leaf": (.05, .12, .03), "foliage": (.05, .12, .03), "glass": (.8, .85, .85)}
def preview(p):
    """Quick shape check without the engine (it may be locked): one EEVEE picture per prop in build/props/preview/."""
    sc = bpy.context.scene; allp = [q for l in p.nodes.values() for q in l]; lo = np.min([q.v.min(0) for q in allp], 0); hi = np.max([q.v.max(0) for q in allp], 0); mats = {}
    for m in {m for q in allp for m in q.mats}:
        k = bpy.data.materials.new(m); k.use_nodes = True; b = k.node_tree.nodes["Principled BSDF"]; c = next((v for n, v in _PV.items() if m.startswith(n)), None); r = random.Random(m); c = c or (r.uniform(.1, .6), r.uniform(.1, .6), r.uniform(.1, .6)); b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = .2 if m.startswith(("glass", "steel", "ceramic", "marble")) else .55; b.inputs["Metallic"].default_value = float(m.startswith(("steel", "alu", "brass")))
        if m.startswith(("glass", "water", "liquid_water")): b.inputs["Alpha"].default_value = .25; k.surface_render_method = "BLENDED"
        if m.startswith(("light", "bulb", "led", "ember", "flame")): b.inputs["Emission Color"].default_value = (*c, 1); b.inputs["Emission Strength"].default_value = 2
        mats[m] = k
    for ang in sorted({q.angle for q in allp}):
        for q in [x for x in allp if x.angle == ang]:
            o = to_obj(q)
            for m in q.mats: o.data.materials.append(mats[m])
            if ang < 179: o.data.set_sharp_from_angle(angle=D(ang))
    sc.render.engine = "BLENDER_EEVEE"; sc.render.resolution_x, sc.render.resolution_y = 640, 480; sc.eevee.taa_render_samples = 16; w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.55, .56, .58, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .7
    c = Vector((lo + hi) / 2); r = max(.02, float(np.linalg.norm(hi - lo)) / 2); mount = p.k.get("mount", "floor"); a = lambda n, d, e: (lambda l, o: (setattr(l, "energy", e * 12 * r * r), setattr(l, "size", r * 1.5), bpy.context.scene.collection.objects.link(o), setattr(o, "location", c + Vector(d) * r * 3), setattr(o, "rotation_euler", (-Vector(d)).to_track_quat("-Z", "Y").to_euler())))(*(lambda l: (l, bpy.data.objects.new(n, l)))(bpy.data.lights.new(n, "AREA"))); a("k", (-.7, .7, 1), 9); a("f", (1, .6, .3), 3)
    if mount == "floor" or mount == "table": g = to_obj(box(r * 40, r * 40, .01, 0).at(0, 0, min(0, float(lo[2])) - .0102)); gm = bpy.data.materials.new("g"); gm.use_nodes = True; gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.35, .35, .34, 1); g.data.materials.append(gm)
    cd = bpy.data.cameras.new("c"); cam = bpy.data.objects.new("c", cd); sc.collection.objects.link(cam); sc.camera = cam; cd.lens = 60; cd.clip_start = r * .02; d = Vector((-.52, .82, -.2 if mount == "ceiling" else .34)).normalized(); cam.location = c + d * r * 3.9; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler(); sc.view_settings.view_transform = "AgX"; os.makedirs(OUT + "/preview", exist_ok=True); sc.render.filepath = OUT + f"/preview/{p.id}.png"; bpy.ops.render.render(write_still=True)
    for c_ in (bpy.data.materials, bpy.data.lights, bpy.data.cameras, bpy.data.worlds):
        for x in list(c_): c_.remove(x)
