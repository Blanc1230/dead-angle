"""Blender: animation sources -> npz with rest and per-frame model-space joint matrices in Godot axes (facing -Z).
  tools/bl dump_motion.py out_dir files...   (.fbx = Rocketbox clip, .blend = Mesh2Motion clip)"""
import bpy, sys, os, math
import numpy as np
from mathutils import Matrix
A = sys.argv[sys.argv.index('--') + 1:]; out = A[0]; os.makedirs(out, exist_ok=True)
G = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1))) @ Matrix.Rotation(math.pi, 4, 'Z')
for path in A[1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; name = os.path.basename(path).replace('.max.fbx', '').replace('.blend', '').replace('animation-human-', '')
    if path.endswith('.fbx'):
        bpy.ops.import_scene.fbx(filepath=path, use_anim=True); arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); fps = sc.render.fps / sc.render.fps_base
    else:
        with bpy.data.libraries.load(path, link=False) as (a, b): b.objects = [n for n in a.objects if n == 'Armature']; b.scenes = a.scenes[:1]
        arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); sc.collection.objects.link(arm); fps = 24.0
        if bpy.data.scenes: fps = next((s.render.fps / s.render.fps_base for s in bpy.data.scenes if s != sc), 24.0)
    act = arm.animation_data.action; f0, f1 = (int(round(x)) for x in act.frame_range)
    if path.endswith('.blend'): f0 = max(f0, 0)
    bones = [b.name for b in arm.data.bones]; keep = [b for b in bones if not b.startswith(('MCH', 'ORG', 'CTRL', 'IK', 'VIS'))]
    bpy.context.view_layer.update(); mw = G @ arm.matrix_world; s = mw.to_scale()[0]
    R = lambda M: np.array(M.to_3x3().normalized())
    rest_p = np.array([(mw @ arm.data.bones[b].head_local)[:] for b in keep]); rest_r = np.array([R(mw @ arm.data.bones[b].matrix_local) for b in keep]); P = []; Q = []
    for f in range(f0, f1 + 1):
        sc.frame_set(f); e = arm.evaluated_get(bpy.context.evaluated_depsgraph_get()); m = G @ e.matrix_world; pb = e.pose.bones
        M = [m @ pb[b].matrix for b in keep]; P.append([x.to_translation()[:] for x in M]); Q.append([R(x) for x in M])
    np.savez_compressed(os.path.join(out, name + '.npz'), names=np.array(keep), rest_p=rest_p, rest_r=rest_r, p=np.array(P, np.float32), r=np.array(Q, np.float32), fps=fps)
    print('DUMP', name, 'bones', len(keep), 'frames', len(P), 'fps', fps, 'scale', round(s, 4))
