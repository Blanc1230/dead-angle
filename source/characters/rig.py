"""The skeleton shared by all opponents and helpers to express Rocketbox weights and poses on it.
Every bone has an identity rest rotation in model space (Godot axes, facing -Z, right = +X), so a bone's model rotation
is simply its rotation away from the A-pose. Joint positions come from the avatar."""
import numpy as np
FINGERS = ('thumb', 'index', 'middle', 'ring', 'pinky')
# name, parent, Rocketbox bone that gives the joint position
BONES = [('hips', None, 'Pelvis'), ('spine1', 'hips', 'Spine'), ('spine2', 'spine1', 'Spine1'), ('spine3', 'spine2', 'Spine2'), ('neck', 'spine3', 'Neck'), ('head', 'neck', 'Head'),
         ('jaw', 'head', 'MJaw'), ('eye_l', 'head', 'LEye'), ('eye_r', 'head', 'REye'), ('lid_l', 'head', 'LEye'), ('lid_r', 'head', 'REye')]
for s, S in (('l', 'L'), ('r', 'R')):
    BONES += [(f'clav_{s}', 'spine3', f'{S} Clavicle'), (f'delt_{s}', f'clav_{s}', f'{S} UpperArm'), (f'arm_{s}', f'clav_{s}', f'{S} UpperArm'), (f'fore_{s}', f'arm_{s}', f'{S} Forearm'), (f'twist_{s}', f'fore_{s}', f'{S} Forearm'), (f'hand_{s}', f'fore_{s}', f'{S} Hand')]
    for k, f in enumerate(FINGERS):
        for j in range(3): BONES.append((f'{f}{j + 1}_{s}', f'{f}{j}_{s}' if j else f'hand_{s}', f'{S} Finger{k}' + (str(j) if j else '')))
    BONES += [(f'thigh_{s}', 'hips', f'{S} Thigh'), (f'calf_{s}', f'thigh_{s}', f'{S} Calf'), (f'foot_{s}', f'calf_{s}', f'{S} Foot'), (f'toe_{s}', f'foot_{s}', f'{S} Toe0')]
NAMES = [b[0] for b in BONES]; IX = {n: i for i, n in enumerate(NAMES)}; PARENT = np.array([IX[b[1]] if b[1] else -1 for b in BONES])
# Rocketbox bone -> our bone for weights (first match wins, everything else on the face goes to the head)
W = {'Pelvis': 'hips', 'Spine': 'spine1', 'Spine1': 'spine2', 'Spine2': 'spine3', 'Neck': 'neck', 'Head': 'head', 'MJaw': 'jaw', 'MBottomLip': 'jaw', 'MTongue': 'jaw', 'LMouthBottom': 'jaw', 'RMouthBottom': 'jaw',
     'LEye': 'eye_l', 'REye': 'eye_r', 'LEyeBlinkTop': 'lid_l', 'REyeBlinkTop': 'lid_r'}
for n, p, s in BONES[11:]:
    if n[:4] not in ('delt', 'twis'): W[s] = n
def joints(bones, heads):
    ix = {str(b).replace('Bip01 ', ''): i for i, b in enumerate(bones)}; J = np.array([heads[ix[b[2]]] for b in BONES], np.float64)
    for s in 'lr': J[IX[f'twist_{s}']] = 0.5 * (J[IX[f'fore_{s}']] + J[IX[f'hand_{s}']])
    return J
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def weights(bones, w, v, J):
    out = np.zeros((len(v), len(BONES)), np.float64)
    for i, b in enumerate(bones): out[:, IX[W.get(str(b).replace('Bip01 ', ''), 'head')]] += w[:, i]
    for s in 'lr':
        def along(a, b): d = J[IX[b]] - J[IX[a]]; return ((v - J[IX[a]]) @ d) / (d @ d)
        f, t = IX[f'fore_{s}'], IX[f'twist_{s}']; k = smooth(0.05, 0.95, along(f'fore_{s}', f'hand_{s}')); out[:, t] = out[:, f] * k; out[:, f] *= 1 - k
        a, d = IX[f'arm_{s}'], IX[f'delt_{s}']; k = 1 - smooth(0.05, 0.75, along(f'arm_{s}', f'fore_{s}')); out[:, d] = out[:, a] * k; out[:, a] *= 1 - k
    return limit(out)
def limit(w, n=4):
    idx = np.argsort(-w, axis=1)[:, n:]; w = w.copy(); np.put_along_axis(w, idx, 0, axis=1); s = w.sum(1, keepdims=True); s[s == 0] = 1; return w / s
