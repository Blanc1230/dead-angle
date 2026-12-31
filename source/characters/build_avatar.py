"""Rocketbox arrays + texture masters -> game meshes (build/<key>.bin) and textures (game/assets/characters/tex/<key>_*).
  python build_avatar.py [key ...] [--mesh] [--tex]"""
import json, os, sys, numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
import rig, meshio; np.seterr(all="ignore"); import warnings; warnings.filterwarnings("ignore")
from rig import IX, NAMES
H = os.path.dirname(os.path.abspath(__file__)); RAW = os.path.normpath(os.path.join(H, '../../downloads/characters')); B = f'{RAW}/build'; OUT = os.path.normpath(os.path.join(H, '../../game/assets/characters/tex'))
# key: (avatar, texture prefix, surfaces kept)
AV = {'jacket': ('Male_Adult_07', 'm013'), 'denim': ('Wood_Male_01', 'm110'), 'flannel': ('Delivery_Male_01', 'm112'), 'vest': ('Police_Male_06', 'm175'), 'outdoor': ('Male_Adult_05', 'm009'), 'hoodie': ('Male_Adult_18', 'm023'),
      'heavy': ('Police_Male_02', 'm158'), 'guard': ('Security_Female_01', 'f170'), 'trucker': ('Male_Adult_12', 'm007'), 'sweat': ('Male_Adult_20', 'm027'), 'suit': ('Business_Male_04', 'm015'), 'biker': ('Female_Adult_07', 'f007')}
BARE_ARMS = ('vest', 'sweat')
DOM = {'hand': 0, 'arm': 1, 'leg': 2, 'foot': 3, 'torso': 4, 'eye': 5, 'mouth': 6, 'face': 7}
def load(key):
    d = dict(np.load(f'{B}/npz/{AV[key][0]}.npz')); d['J'] = rig.joints(d['bones'], d['heads']); d['W'] = rig.weights(d['bones'], d['w'].astype(np.float64), d['v'].astype(np.float64), d['J']); d['part'] = np.array([str(m).split('_', 1)[1] for m in d['mats']])[d['m']]; return d
def dominant(d):
    """Body region of every triangle from the skin weights."""
    src = [str(b).replace('Bip01 ', '') for b in d['bones']]; g = np.zeros(len(src), int)
    for i, b in enumerate(src):
        g[i] = DOM['eye'] if b in ('LEye', 'REye') else DOM['mouth'] if b == 'MTongue' else DOM['hand'] if 'Hand' in b or 'Finger' in b else DOM['arm'] if 'Arm' in b or 'Forearm' in b else DOM['foot'] if 'Foot' in b or 'Toe' in b else DOM['leg'] if 'Thigh' in b or 'Calf' in b else DOM['torso'] if b in ('Pelvis', 'Spine', 'Spine1', 'Spine2', 'L Clavicle', 'R Clavicle') else DOM['face']
    s = np.zeros((len(d['v']), 8)); [np.add.at(s, (slice(None), g[i]), d['w'][:, i]) for i in range(len(src))]; return s[d['t']].sum(1).argmax(1)
def islands(d, sel):
    """Connected UV islands of the selected triangles."""
    t = d['t'][sel]; uv = np.round(d['uv'][sel] * 8192).astype(np.int64); key = np.concatenate([t.reshape(-1, 1), uv.reshape(-1, 2)], 1); _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.reshape(-1, 3); p = np.arange(inv.max() + 1)
    def find(a):
        while p[a] != a: p[a] = p[p[a]]; a = p[a]
        return a
    for a, b, c in inv: x, y, z = find(a), find(b), find(c); p[y] = x; p[find(z)] = x
    return np.array([find(a) for a in inv[:, 0]])
def raster(uvs, size, grow=3):
    im = Image.new('L', (size, size), 0); q = ImageDraw.Draw(im)
    for u in uvs: q.polygon([(float(x) * size, float(1 - y) * size) for x, y in u], fill=255)
    a = np.asarray(im) > 0; return nd.binary_dilation(a, iterations=grow) if grow else a
UNUSED = {'hoodie', 'outdoor'}                                        # only their variants are worn
VARIANTS = {'bala': ('heavy', ('head',)), 'hoodie_b': ('hoodie', ('body',)), 'jacket_b': ('jacket', ('body',)), 'heavy_b': ('heavy', ('body', 'head', 'equipment')), 'outdoor_c': ('outdoor', ('body', 'head')), 'sweat_c': ('sweat', ('body', 'head'))}
def hands(v, J):
    """1 on the hands, falling to 0 just above the wrist: the part a glove covers."""
    g = np.zeros(len(v))
    for s in 'lr': a, b = J[IX[f'fore_{s}']], J[IX[f'hand_{s}']]; d = b - a; g = np.maximum(g, rig.smooth(0.86, 0.90, ((v - a) @ d) / (d @ d)) * (np.sign(v[:, 0]) == np.sign(b[0])))
    return g
def cap_triangles():
    """The sewn cap that belongs to the head of the denim avatar."""
    d = load('denim'); sel = d['part'] == 'head'; dm = dominant(d)[sel]; isl = islands(d, sel); face = np.bincount(isl).argmax(); q = np.flatnonzero(sel)[(isl != face) & ~np.isin(dm, [DOM['eye'], DOM['mouth']])]; return d, q
def under_cap(d, v, scale):
    """Presses the hair of another head flat where the cap sits, so that nothing pokes through."""
    from build_gear import cast
    c0, q = cap_triangles(); c = d['J'][IX['head']] + [0, 0.115, 0.0]; tri = (c0['v'][c0['t'][q]].astype(float) - c) * scale + c; i = np.flatnonzero((v[:, 1] > c[1] - 0.04) & (d['W'][:, IX['head']] > 0.5)); r = v[i] - c; L = np.linalg.norm(r, axis=1); hit = cast(np.repeat(c[None], len(i), 0), r / L[:, None], tri); ok = np.isfinite(hit) & (L > hit - 0.007); v = v.copy(); v[i[ok]] = c + r[ok] / L[ok, None] * (hit[ok] - 0.007)[:, None]; return v
CAP_SCALE = {'outdoor': 1.03, 'sweat': 1.035}
def cap_mesh(who):
    d, q = cap_triangles(); c = d['J'][IX['head']] + [0, 0.115, 0.0]; v = (d['v'].astype(np.float64) - c) * CAP_SCALE[who] + c; t = d['t'][q]; w = np.zeros((len(v), len(NAMES))); w[:, IX['head']] = 1; vn = meshio.vertex_normals(v, d['t'][d['part'] == 'head']); uv = d['uv'][q].astype(np.float64); n = d['n'][q].astype(np.float64); m = np.zeros(len(t), int)
    lim = np.cos(np.radians(9)); v, t, uv, n, m, w, vn = meshio.tessellate(v, t, uv, n, m, w, vn, lambda i, j: ((vn[i] * vn[j]).sum(1) < lim) & (np.linalg.norm(v[i] - v[j], axis=1) > 0.004)); uv[..., 1] = 1 - uv[..., 1]; col = np.tile([0.0, 1, 0, 1], (len(v), 1))
    meshio.save(f'{B}/cap_{who}.bin', [('head', meshio.split(v, t, uv, n, w, col[t]))], dict(joints=d['J'].tolist(), bones=NAMES)); print('cap', who, len(t))
def mesh(key, parts=('body', 'head', 'opacity', 'hat', 'helmet', 'equipment')):
    out = key; key, parts = VARIANTS.get(key, (key, parts)); d = load(key); v = d['v'].astype(np.float64); v = under_cap(d, v, CAP_SCALE[key]) if out.endswith('_c') else v; t = d['t']; vn = meshio.vertex_normals(v, t); uv = d['uv'].astype(np.float64); n = d['n'].astype(np.float64); part = d['part']; names = [p for p in parts if (part == p).any()]; keep = np.isin(part, names); m = np.array([names.index(p) if p in names else -1 for p in part])
    # only curved areas are subdivided; hair cards and the inside of the mouth stay as they are
    t, uv, n, m, dom = t[keep], uv[keep], n[keep], m[keep], dominant(d)[keep]; flat = np.zeros(len(v), bool); flat[t[(dom == DOM['mouth']) | np.isin(m, [names.index(p) for p in ('opacity', 'equipment') if p in names])]] = True; w = d['W']
    lim = np.cos(np.radians(9)); want = lambda i, j: ((vn[i] * vn[j]).sum(1) < lim) & ~flat[i] & ~flat[j] & (np.linalg.norm(v[i] - v[j], axis=1) > 0.004)
    n0 = len(t); v, t, uv, n, m, w, vn = meshio.tessellate(v, t, uv, n, m, w, vn, want); w = rig.limit(w); uv = uv.copy(); uv[..., 1] = 1 - uv[..., 1]
    ren = {'opacity': 'hair', 'equipment': 'gear', 'helmet': 'helmet', 'hat': 'hat'}
    if out == 'bala':                                                    # the mask reaches down into the collar
        e = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1); u, c = np.unique(e, axis=0, return_counts=True); rim = {tuple(x) for x in u[c == 1] if v[x, 1].max() < 1.60}; ax = v[[i for x in rim for i in x]].mean(0); T, U, N, M = [], [], [], []; nv = len(v); idx = {}
        for f in range(len(t)):
            for k in range(3):
                a, b = t[f, k], t[f, (k + 1) % 3]
                if (min(a, b), max(a, b)) not in rim: continue
                for i in (a, b):
                    if i not in idx: idx[i] = nv + len(idx)
                q, w_ = idx[a], idx[b]; T += [(b, a, q), (b, q, w_)]; ua, ub = uv[f, k], uv[f, (k + 1) % 3]; na, nb = n[f, k], n[f, (k + 1) % 3]; U += [(ub, ua, ua), (ub, ua, ub)]; N += [(nb, na, na), (nb, na, nb)]; M += [m[f]] * 2
        old = np.array(list(idx)); low = v[old].copy(); low[:, [0, 2]] = ax[[0, 2]] + (low[:, [0, 2]] - ax[[0, 2]]) * 1.04; low[:, 1] -= 0.085; lw = np.zeros((len(old), w.shape[1])); lw[:, IX['neck']] = 0.4; lw[:, IX['spine3']] = 0.6; v = np.concatenate([v, low]); w = np.concatenate([w, lw]); t = np.concatenate([t, np.array(T)]); uv = np.concatenate([uv, np.array(U)]); n = np.concatenate([n, np.array(N)]); m = np.concatenate([m, np.array(M)])
    g = hands(v, d['J']); col = np.stack([g, np.ones(len(v)), np.zeros(len(v)), np.ones(len(v))], -1)
    if 'opacity' in names: q = names.index('opacity'); c = d['J'][IX['head']] + [0, 0.10, 0.0]; n[m == q] = meshio.norm(v[t[m == q]] - c)          # hair cards are lit like the skull below them
    s = [(ren.get(p, p), meshio.split(v, t[m == k], uv[m == k], n[m == k], w, col[t[m == k]])) for k, p in enumerate(names)]; meshio.save(f'{B}/{out}.bin', s, dict(joints=d['J'].tolist(), bones=NAMES)); print(out, 'tris', n0, '->', len(t), {a: len(b['v']) for a, b in s}, flush=True)
# ---------------------------------------------------------------- textures
def master(pre, part, kind, mode='RGB'): p = f'{RAW}/masters/{pre}_{part}_{kind}.webp'; return Image.open(p).convert(mode) if os.path.exists(p) else None
def cover(c, n, sp, op):
    """Removes a marking from colour, normal and specular (2048 px coordinates): "text" inks over lettering that is brighter than its patch, "copy" clones cloth."""
    x0, y0, x1, y1 = op[1:5]; C = np.asarray(c).astype(np.float32); m = np.zeros(C.shape[:2], bool)
    if op[0] == 'text':
        r = C[y0:y1, x0:x1]; med = np.median(r.reshape(-1, 3), 0); q = (np.abs(r - med).max(-1) > 22) & (r.max(-1) > med.max() + 14); q = nd.binary_opening(q, iterations=1); m[y0:y1, x0:x1] = nd.binary_dilation(q, iterations=6)
        rng = np.random.default_rng(5); out = []
        for im, amp in ((C, 5.0), (np.asarray(n).astype(np.float32), 0), (np.asarray(sp).astype(np.float32), 0)):
            w = (~m).astype(np.float32); w[:max(y0 - 4, 0)] = 0; w[y1 + 4:] = 0; w[:, :max(x0 - 4, 0)] = 0; w[:, x1 + 4:] = 0; f = np.stack([nd.gaussian_filter(im[..., k] * w, 14) for k in range(3)], -1) / np.maximum(nd.gaussian_filter(w, 14), 1e-4)[..., None]
            if amp: f = f + (nd.gaussian_filter(rng.normal(0, 1, m.shape), 0.8) * amp * 1.6)[..., None]
            s = nd.gaussian_filter(m.astype(np.float32), 1.2)[..., None]; out.append(Image.fromarray(np.clip(im * (1 - s) + f * s, 0, 255).astype(np.uint8)))
        return out
    dx, dy = op[5:7]; m[y0:y1, x0:x1] = True; s = nd.gaussian_filter(m.astype(np.float32), 5)[..., None]; s[y0 + 12:y1 - 12, x0 + 12:x1 - 12] = 1; s[:max(y0, 0) + 1 if y0 == 0 else 0] *= 1
    return [Image.fromarray(np.clip(a * (1 - s) + np.roll(a, (-dy, -dx), (0, 1)) * s, 0, 255).astype(np.uint8)) for a in (np.asarray(i).astype(np.float32) for i in (c, n, sp))]
FIX = json.load(open(f'{H}/marks.json')) if os.path.exists(f'{H}/marks.json') else {}
def save(im, name, lossy=False): os.makedirs(OUT, exist_ok=True); im.save(f'{OUT}/{name}.webp', **(dict(quality=93, method=5) if lossy else dict(lossless=True, quality=60, method=4, exact=True)))
def textures(key):
    d = load(key); pre = AV[key][1]; dom = dominant(d); S = 1024
    for part in ('body', 'head', 'hat', 'helmet', 'equipment'):
        if (key, part) == ('hoodie', 'head'): continue
        c, n, sp = (master(pre, part, k) for k in ('color', 'normal', 'specular'))
        if c is None: continue
        for op in FIX.get(f'{key}_{part}', []): c, n, sp = cover(c, n, sp, op)
        sel = d['part'] == part; uv = d['uv'][sel]; dm = dom[sel]; col = np.asarray(c.resize((S, S), Image.LANCZOS)).astype(np.float32) / 255; spec = np.asarray(sp.resize((S, S), Image.LANCZOS)).astype(np.float32)[..., 0] / 255
        skin = np.zeros((S, S), np.float32); A = np.zeros_like(skin); T = np.zeros_like(skin)
        if part == 'body':
            isl = islands(d, sel); area = np.abs(np.cross(uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0])) + 1e-9; bottom = np.zeros(len(uv), bool); hand = raster(uv[dm == DOM['hand']], S, 0)
            shoes = np.zeros(len(uv), bool)
            for i in np.unique(isl):
                q = isl == i; f = np.bincount(dm[q], area[q], 8) / area[q].sum()
                if f[DOM['foot']] > 0.5 or (f[DOM['foot']] + f[DOM['leg']] > 0.97 and uv[q, :, 1].mean() < 0.3 and key != 'biker'): shoes |= q
                elif f[DOM['leg']] > 0.35: bottom |= q
            T = raster(uv[bottom & ~shoes], S).astype(np.float32); A = raster(uv[~bottom & ~shoes & (dm != DOM['hand'])], S).astype(np.float32) * (1 - T)
            lab = to_lab(col); px = lab[hand]; ok = is_skin(col)[hand]; cand = raster(uv[np.isin(dm, [DOM['hand'], DOM['arm']] if key in BARE_ARMS else [DOM['hand']])], S)
            if ok.mean() > 0.25:
                mu, cv = px[ok].mean(0), np.cov(px[ok].T) + np.diag([30, 6, 6]); q = lab - mu; dist = np.sqrt(np.einsum('...i,ij,...j->...', q, np.linalg.inv(cv), q)); skin = (np.clip((3.6 - dist) / 0.8, 0, 1) * is_skin(col) * cand).astype(np.float32); skin = nd.median_filter(skin, 9); skin = np.maximum(skin, nd.binary_closing(skin > 0.5, iterations=6).astype(np.float32))
            A *= 1 - np.clip(skin, 0, 1); skin = nd.gaussian_filter(skin, 1.0)
            rough = np.clip(0.95 - 0.8 * np.sqrt(np.clip(spec - 0.02, 0, 1)), 0.45 if key in ('biker', 'heavy') else 0.74, 1); sr = np.clip(0.64 - 0.36 * np.sqrt(spec), 0.42, 1); rough = rough * (1 - skin) + sr * skin; leather = raster(uv[shoes], S); rough = np.where(leather, np.clip(rough - 0.22, 0.3, 1), rough)
        elif part == 'head':
            eye = raster(uv[dm == DOM['eye']], S, 1); mouth = raster(uv[dm == DOM['mouth']], S, 1); face = raster(uv[(dm != DOM['eye'])], S)
            lab = to_lab(col); sk = is_skin(col); lum = col @ [0.3, 0.59, 0.11]; fc = nd.binary_erosion(raster(uv[np.isin(dm, [DOM['face']])], S, 0), iterations=20) & sk; yy, xx = np.mgrid[0:S, 0:S]; fc &= (np.abs(xx - S / 2) < S * 0.12) & (yy > S * 0.2) & (yy < S * 0.42); px = lab[fc]; mu = np.median(px, 0); q = (lab - mu) / [22, 11, 12]; sk &= (q ** 2).sum(-1) < 2.6 ** 2; soft = nd.gaussian_filter((sk & (lum > 0.10)).astype(np.float32), 2.0); skin = np.clip((soft - 0.45) / 0.35, 0, 1) * face * (1 - eye); skin = skin.astype(np.float32); T = eye.astype(np.float32)
            rough = np.clip(0.66 - 0.36 * np.sqrt(spec), 0.40, 1) * skin + np.clip(0.72 - 0.35 * np.sqrt(spec), 0.35, 1) * (1 - skin); rough = np.where(eye, 0.07, rough); rough = np.where(mouth, 0.35, rough)
            if key in ('denim', 'flannel', 'heavy'): A = cap_mask(key, S, d, sel, dm, skin) * (1 - eye); rough = rough * (1 - A) + 0.94 * A; skin *= 1 - A
        else: rough = np.clip(0.8 - 0.8 * np.sqrt(spec), 0.2, 1); A[:] = 1
        q = np.stack([rough, skin, A, T], -1); save(Image.fromarray((np.clip(q, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGBA'), f'{key}_{part}_m'); save(c, f'{key}_{part}_c', True); save(n, f'{key}_{part}_n')
    o = master(pre, 'opacity', 'color', 'RGBA')
    if o is not None and key != 'outdoor':
        if o.width > 1024: o = o.resize((1024, 1024), Image.LANCZOS)
        a = np.asarray(o).astype(np.float32); al = a[..., 3]; solid = al > 160; i = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True); rgb = a[..., :3][i[0], i[1]]; save(Image.fromarray(np.concatenate([rgb, al[..., None]], -1).astype(np.uint8), 'RGBA'), f'{key}_hair_c')
    print(key, 'textures', flush=True)
def cap_mask(key, S, d, sel, dm, skin):
    """Knitted or sewn headwear that is part of the head texture, so that it can be tinted."""
    if key == 'heavy': return 1 - nd.gaussian_filter((nd.binary_dilation(nd.binary_opening(skin > 0.5, iterations=3), iterations=5)).astype(np.float32), 1.5)
    if key == 'denim':
        isl = islands(d, sel); face = np.bincount(isl).argmax(); return raster(d['uv'][sel][(isl != face) & ~np.isin(dm, [DOM['eye'], DOM['mouth']])], S).astype(np.float32)
    im = Image.new('L', (S, S), 0); ImageDraw.Draw(im).polygon([(x / 2048 * S, y / 2048 * S) for x, y in ((0, 0), (2048, 0), (2048, 748), (1580, 748), (1450, 640), (1318, 470), (1180, 392), (1024, 366), (868, 392), (730, 470), (598, 640), (468, 748), (0, 748))], fill=255); return nd.gaussian_filter(np.asarray(im).astype(np.float32) / 255, 1.5)
def to_lab(c):
    l = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92) @ np.array([[0.4124, 0.2126, 0.0193], [0.3576, 0.7152, 0.1192], [0.1805, 0.0722, 0.9505]]) / [0.95, 1.0, 1.09]; f = np.where(l > 0.00886, np.cbrt(l), 7.787 * l + 0.138); return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)
def is_skin(c): L = to_lab(c); h = np.degrees(np.arctan2(L[..., 2], L[..., 1])); s = np.hypot(L[..., 1], L[..., 2]); return (h > 18) & (h < 82) & (s > 9) & (s < 60) & (L[..., 0] > 12)
if __name__ == '__main__':
    a = [x for x in sys.argv[1:] if not x.startswith('--')] or [x for x in list(AV) + list(VARIANTS)]; both = not ({'--mesh', '--tex'} & set(sys.argv))
    for k in a:
        if both or '--mesh' in sys.argv:
            if k not in UNUSED: mesh(k)
            if k.endswith('_c'): cap_mesh(k[:-2])
        if (both or '--tex' in sys.argv) and k in AV: textures(k)
