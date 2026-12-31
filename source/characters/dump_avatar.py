"""Blender: Rocketbox FBX -> plain arrays (npz). The character is turned to face +Y so that it faces -Z in Godot.
  tools/bl dump_avatar.py out_dir a.fbx b.fbx ..."""
import bpy, sys, os, math
import numpy as np
from mathutils import Matrix
A = sys.argv[sys.argv.index('--') + 1:]; out = A[0]; os.makedirs(out, exist_ok=True)
G = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1))) @ Matrix.Rotation(math.pi, 4, 'Z')   # Blender -> Godot axes
for path in A[1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=path, use_anim=False); bpy.context.view_layer.update()
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); names = [b.name for b in arm.data.bones]; ix = {n: i for i, n in enumerate(names)}
    heads = np.array([(G @ arm.matrix_world @ b.head_local)[:] for b in arm.data.bones]); parent = [ix.get(b.parent.name, -1) if b.parent else -1 for b in arm.data.bones]
    V = []; T = []; UV = []; N = []; M = []; W = []; mats = []; base = 0
    for o in [o for o in bpy.data.objects if o.type == 'MESH']:
        me = o.data; me.calc_loop_triangles(); X = G @ o.matrix_world; R = X.to_3x3().inverted().transposed(); nv = len(me.vertices)
        V.append(np.array([(X @ v.co)[:] for v in me.vertices])); w = np.zeros((nv, len(names)), np.float32); gn = [ix.get(g.name, -1) for g in o.vertex_groups]
        for v in me.vertices:
            for g in v.groups:
                if gn[g.group] >= 0: w[v.index, gn[g.group]] = g.weight
        W.append(w); uv = me.uv_layers[0].data; cn = me.corner_normals; m0 = len(mats); mats += [s.material.name for s in o.material_slots]
        for t in me.loop_triangles:
            T.append([base + i for i in t.vertices]); UV.append([uv[l].uv[:] for l in t.loops]); N.append([(R @ cn[l].vector).normalized()[:] for l in t.loops]); M.append(m0 + t.material_index)
        base += nv
    np.savez_compressed(os.path.join(out, os.path.basename(path)[:-4] + '.npz'), v=np.concatenate(V).astype(np.float32), t=np.array(T, np.int32), uv=np.array(UV, np.float32), n=np.array(N, np.float32), m=np.array(M, np.int32), w=np.concatenate(W), bones=np.array(names), heads=heads.astype(np.float32), parent=np.array(parent), mats=np.array(mats))
    print('DUMP', os.path.basename(path), base, len(T), mats)
