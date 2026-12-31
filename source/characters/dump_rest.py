"""Blender: rest rotations of the Rocketbox bones in Godot axes -> npz"""
import bpy, sys, math, numpy as np
from mathutils import Matrix
A = sys.argv[sys.argv.index('--') + 1:]
G = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1))) @ Matrix.Rotation(math.pi, 4, 'Z')
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=A[1], use_anim=False); bpy.context.view_layer.update()
a = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
np.savez(A[0], names=np.array([b.name.replace('Bip01 ', '') for b in a.data.bones]), r=np.array([np.array((G @ a.matrix_world @ b.matrix_local).to_3x3().normalized()) for b in a.data.bones]))
