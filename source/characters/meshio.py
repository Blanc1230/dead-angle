"""Mesh helpers on plain arrays: curved (Phong) tessellation, vertex splitting and the exchange format read by game/qa/tools/characters_build.gd."""
import json, numpy as np
def norm(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)
def vertex_normals(v, t):
    n = np.zeros_like(v); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); [np.add.at(n, t[:, k], f) for k in range(3)]; return norm(n)
def tessellate(v, t, uv, n, m, w, vn, want, alpha=0.75):
    """Splits every edge for which want(i, j) is true and pulls the new point onto the curved surface given by the vertex normals."""
    e = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1); u, inv = np.unique(e, axis=0, return_inverse=True); inv = inv.reshape(3, -1).T
    split = want(u[:, 0], u[:, 1]); mid = np.full(len(u), -1); mid[split] = len(v) + np.arange(split.sum()); a, b = u[split, 0], u[split, 1]
    p = (v[a] + v[b]) / 2; pa = p - ((p - v[a]) * vn[a]).sum(1, keepdims=True) * vn[a]; pb = p - ((p - v[b]) * vn[b]).sum(1, keepdims=True) * vn[b]
    v2 = np.concatenate([v, p * (1 - alpha) + alpha * (pa + pb) / 2]); w2 = np.concatenate([w, (w[a] + w[b]) / 2]); vn2 = np.concatenate([vn, norm(vn[a] + vn[b])])
    T, U, N, M = [], [], [], []
    for f in range(len(t)):
        q = [mid[inv[f, k]] for k in range(3)]; c = list(t[f]) + q; cu = list(uv[f]) + [(uv[f, k] + uv[f, (k + 1) % 3]) / 2 for k in range(3)]; cn = list(n[f]) + [norm(n[f, k] + n[f, (k + 1) % 3]) for k in range(3)]
        s = [k for k in range(3) if q[k] >= 0]
        if len(s) == 0: tri = [(0, 1, 2)]
        elif len(s) == 3: tri = [(0, 3, 5), (3, 1, 4), (5, 4, 2), (3, 4, 5)]
        elif len(s) == 1: k = s[0]; tri = [(k, 3 + k, (k + 2) % 3), (3 + k, (k + 1) % 3, (k + 2) % 3)]
        else:
            k = next(k for k in range(3) if q[k] < 0); a0, a1, a2 = k, (k + 1) % 3, (k + 2) % 3; tri = [(3 + a1, a2, 3 + a2), (a0, a1, 3 + a1), (a0, 3 + a1, 3 + a2)]
        for x in tri: T.append([c[i] for i in x]); U.append([cu[i] for i in x]); N.append([cn[i] for i in x]); M.append(m[f])
    return v2, np.array(T), np.array(U), np.array(N), np.array(M), w2, vn2
def split(v, t, uv, n, w, col=None):
    """Corner attributes -> unique render vertices."""
    c = t.reshape(-1); U = uv.reshape(-1, 2); N = n.reshape(-1, 3); key = np.concatenate([c[:, None], np.round(U * 16384), np.round(N * 512)], 1).astype(np.int64)
    if col is not None: col = col.reshape(-1, col.shape[-1]); key = np.concatenate([key, np.round(col * 255).astype(np.int64)], 1)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); c = c[first]; o = np.argsort(-w[c], axis=1)[:, :4]; ww = np.take_along_axis(w[c], o, 1); ww = ww / ww.sum(1, keepdims=True)
    r = dict(v=v[c].astype('<f4'), n=N[first].astype('<f4'), uv=U[first].astype('<f4'), bi=o.astype('<i4'), bw=ww.astype('<f4'), i=inv.reshape(-1).astype('<i4'))
    if col is not None: r['c'] = col[first].astype('<f4')
    return r
def save(path, surfaces, meta):
    """surfaces: [(name, dict of arrays)]; file = json header line + raw little-endian blocks."""
    h = {'meta': meta, 'surfaces': []}; blob = b''
    for name, s in surfaces:
        d = {'name': name}
        for k, a in s.items(): d[k] = [len(blob), a.nbytes, str(a.dtype)]; blob += a.tobytes()
        h['surfaces'].append(d)
    j = json.dumps(h).encode(); open(path, 'wb').write(len(j).to_bytes(4, 'little') + j + blob)
