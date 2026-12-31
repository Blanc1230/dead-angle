"""Composes albedo, occlusion/roughness/metallic and normal textures from the bakes.  tools/venv/bin/python source/weapons/compose.py <id> <rawdir> <outdir>
Everything is evaluated in object space from the baked position map, so patterns run across UV seams without a break."""
import sys, os, json, math, time, numpy as np
from scipy import ndimage as nd
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import strokes
np.seterr(all="ignore")
S = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def lin(h): c = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]); return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def srgb(c): return np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 1e-8) ** (1 / 2.4) - .055)
# linear albedo, roughness, metallic, height grain (mm), grain size (mm), bare colour when worn, wear amount
BASE = {
 "alu": ((.136, .142, .146), .41, .90, .0010, .22, (.52, .52, .51), .85), "alu2": ((.175, .172, .167), .36, .92, .0009, .22, (.55, .54, .52), .9), "steel": ((.165, .158, .150), .46, .90, .0016, .22, (.42, .40, .38), .8), "black": ((.066, .067, .070), .38, .88, .0008, .22, (.40, .39, .38), .7),
 "chrome": ((.50, .49, .47), .24, 1.0, .0010, .4, (.6, .6, .58), .3), "brass": ((.56, .39, .17), .43, 1.0, .002, .5, (.74, .54, .26), .3), "accent": ((.52, .20, .035), .40, 1.0, .003, .3, (.6, .55, .48), .8), "poly": ((.0275, .0285, .0285), .62, 0.0, .0075, .27, (.055, .056, .055), .55), "poly2": ((.080, .084, .066), .64, 0.0, .0075, .27, (.13, .135, .11), .5),
 "rubber": ((.0225, .0225, .0225), .86, 0.0, .006, .4, (.03, .03, .03), .3), "hull": ((.060, .075, .046), .46, 0.0, .006, 1.2, (.12, .14, .1), .3), "lens": ((.02, .022, .03), .06, 0.0, 0, 1, (.02, .02, .03), 0), "matte": ((.098, .102, .106), .60, .84, .0014, .22, (.44, .44, .43), .75), "cavity": ((.012, .012, .012), .72, .0, .004, .6, (.05, .05, .05), .1), "glass": ((.05, .08, .09), .04, 0.0, 0, 1, (.05, .08, .09), 0)}
SCHEME = {"graphite": {}, "fjord": {"alu": (.128, .140, .147), "poly": (.0290, .0312, .0312)}, "moss": {"alu": (.124, .128, .123)}, "slate": {"alu2": (.150, .154, .160)}, "black": {"steel": (.128, .125, .122), "poly": (.0400, .0408, .0408)}}
PAINT = {"white": lin("D9D3C4"), "accent": lin("C07A22"), "red": lin("8E2F26")}
class Noise:
    """Tiling smooth value noise, unit variance, sampled at positions in millimetres."""
    def __init__(s, n=96, seed=7):
        r = np.random.default_rng(seed); s.n = n; s.v = []
        for k in range(3): a = nd.gaussian_filter(r.normal(size=(n, n, n)).astype(np.float32), 1.0, mode="wrap"); s.v.append((a / a.std()).astype(np.float32))
    def __call__(s, p, size, k=0, stretch=(1, 1, 1)): c = (p * (np.array(stretch, np.float32) * 2.2 / size)).T + np.float32(11.3 * k); return nd.map_coordinates(s.v[k % 3], c, order=1, mode="grid-wrap")
def seg_dist(p, a, b): d = b - a; t = np.clip(((p - a) @ d) / max(d @ d, 1e-9), 0, 1); return np.linalg.norm(p - a - t[:, None] * d, axis=1)
def poly_sdf(p, q):
    """Signed distance to a polygon, negative inside."""
    d = np.full(len(p), 1e9); ins = np.zeros(len(p), bool)
    for i in range(len(q)): a, b = q[i], q[(i + 1) % len(q)]; d = np.minimum(d, seg_dist(p, a, b)); c = ((a[1] > p[:, 1]) != (b[1] > p[:, 1])); ins ^= c & (p[:, 0] < (b[0] - a[0]) * (p[:, 1] - a[1]) / (b[1] - a[1] if b[1] != a[1] else 1e-9) + a[0])
    return np.where(ins, -d, d)
def kant(uv, pitch):
    """House grip texture: leaning parallelogram pyramids, 0..1."""
    u = uv[:, 0] / pitch; v = uv[:, 1] / pitch; a = u - v * .577; r = np.floor(v); a = a + (r % 2) * .5; fu, fv = np.abs((a % 1) - .5) * 2, np.abs((v % 1) - .5) * 2; return np.clip(1.25 - 1.35 * np.maximum(fu, fv), 0, 1)
def run(wid, raw, out, ext=None):
    t0 = time.time(); j = json.load(open(f"{raw}/{wid}.json")); m = np.load(f"{raw}/{wid}_maps.npz"); R = j["res"]; mat = m["mat"]; ok = mat > 0; iy, ix = np.nonzero(ok); P = m["pos"][ok].astype(np.float32); N = m["geo"][ok].astype(np.float32); M = mat[ok] - 1; K = m["node"][ok] - 1; mk = m["masks"][ok].astype(np.float32) / 255; tex = 1 / j["density"]; nz = Noise(); names = j["names"]; mats = j["mats"]; sch = SCHEME.get(j["meta"].get("colour_scheme", "graphite"), {}); n = len(P)
    ao, conv, conc = mk[:, 0], np.clip((1 - mk[:, 1]) * 1.9 - .06, 0, 1), np.clip((1 - mk[:, 2]) * 1.25 - .08, 0, 1)
    alb = np.zeros((n, 3), np.float32); rough = np.zeros(n, np.float32); metal = np.zeros(n, np.float32); bare = np.zeros((n, 3), np.float32); weark = np.zeros(n, np.float32); h = np.zeros(n, np.float32); poly = np.zeros(n, np.float32)
    big, mid, fine = nz(P, 55, 0), nz(P, 13, 1), nz(P, 2.6, 2)
    for i in np.unique(M):
        k = mats[i]; q = M == i; b = BASE[k]; alb[q] = sch.get(k, b[0]); rough[q] = b[1]; metal[q] = b[2]; bare[q] = b[5]; weark[q] = b[6]
        if b[3]: g = nz(P[q], b[4], 1); h[q] += b[3] * (g + .15 * nz(P[q], b[4] * 2.6, 2)); rough[q] += .02 * g
        if k in ("poly", "poly2"): poly[q] = 1
    keep = np.zeros(n, np.float32); flat = np.zeros(n, np.float32); paint = np.zeros(n, np.float32); pcol = np.zeros((n, 3), np.float32)
    for d in j["decals"]:
        kn = names.index(d["node"])
        for sd in d["side"]:
            ax = {"L": (0, -1), "R": (0, 1), "T": (2, 1), "B": (2, -1)}[sd]; q = np.nonzero((K == kn) & (N[:, ax[0]] * ax[1] > (.55 if d["t"] == "stipple" else .82)))[0]
            if not len(q): continue
            uv = P[q][:, [1, 2]] if sd in "LR" else P[q][:, [1, 0]]
            if d["t"] == "text":
                if not d["s"]: continue
                ln, w = strokes.layout(d["s"]); H = d["h"]; w *= H; s = uv - np.array(d["at"], float)
                if sd == "L": s = np.stack([w - s[:, 0], s[:, 1]], 1)
                if sd == "T": s = np.stack([P[q][:, 0] - d["at"][0] + w / 2, P[q][:, 1] - d["at"][1]], 1)
                near = np.nonzero((s[:, 0] > -.5) & (s[:, 0] < w + .5) & (s[:, 1] > -.4 * H) & (s[:, 1] < 1.4 * H))[0]; e = np.full(len(near), 1e9)
                for l in ln:
                    for a, b in zip(l[:-1], l[1:]): e = np.minimum(e, seg_dist(s[near], np.array(a) * H, np.array(b) * H))
                hw = max(.075 * H, .17); c = 1 - S(hw - .07, hw + .07, e); f = q[near]; h[f] -= d["depth"] * c; col = PAINT.get(d["fill"])
                if col is not None: a = c * np.clip(1.05 - .25 * np.maximum(0, fine[f] - .8), 0, 1); paint[f] = np.maximum(paint[f], a); pcol[f] = np.where(a[:, None] > .02, col, pcol[f])
                else: rough[f] += .08 * c; alb[f] *= (1 - .35 * c)[:, None]
            elif d["t"] == "stipple":
                e = poly_sdf(uv, np.array(d["poly"])); near = np.nonzero(e < d["border"] + .6)[0]; f = q[near]; e = e[near]; a = 1 - S(-.5, 0, e + .1); ring = np.exp(-((e - d["border"] * .5) / .28) ** 2); h[f] += a * d["depth"] * (kant(uv[near], d["pitch"]) - .35) - ring * .22; rough[f] += .05 * a; flat[f] = np.maximum(flat[f], a); keep[f] = np.maximum(keep[f], ring)
            elif d["t"] == "groove":
                pts = np.array(d["pts"], float); pts = np.vstack([pts, pts[:1]]) if d["closed"] else pts; e = np.full(len(q), 1e9)
                for a, b in zip(pts[:-1], pts[1:]): e = np.minimum(e, seg_dist(uv, a, b))
                c = 1 - S(d["w"] * .28, d["w"] * .62, e); h[q] -= d["depth"] * c; alb[q] *= (1 - .45 * c)[:, None]; rough[q] += .1 * c; ao[q] *= 1 - .5 * c
            elif d["t"] == "fill": e = poly_sdf(uv, np.array(d["poly"])); a = 1 - S(-.06, .06, e); paint[q] = np.maximum(paint[q], a); pcol[q] = np.where(a[:, None] > .02, PAINT[d["fill"]], pcol[q]); h[q] -= d["depth"] * a
    # ---- surface history: handling polish, edge wear, dust in recesses, smudges, hairlines
    zone = np.full(n, .30, np.float32)
    for w in j.get("wear", []): zone = np.maximum(zone, w[4] * np.exp(-(np.linalg.norm((P - np.array(w[:3], np.float32)), axis=1) / w[3]) ** 2))
    edge = conv * (.62 + .42 * mid + .30 * fine + .18 * big); wear = S(.24, .60, edge + (zone - .30) * .55 * S(.05, .3, conv)) * weark * (1 - flat); wear *= np.clip(.50 + zone * .9, 0, 1); rub = S(.16, .6, conv + .10 * mid) * (.35 + zone)
    metalish = metal > .5; alb = alb * (1 + .035 * big + .018 * mid)[:, None]; alb += (bare - alb) * (np.where(metalish, wear, wear * .7))[:, None]; rough = np.where(metalish, rough - .10 * wear - .05 * rub, rough - .12 * rub - .06 * wear)
    smudge = S(.35, 1.4, nz(P, 34, 1) + .5 * nz(P, 9, 0)); rough += np.where(metalish, -.035, -.055) * smudge + .010 * mid; line = nz(P, 1.0, 0, (4.5, .05, 4.5)); hair = S(2.35, 3.1, line + .25 * big) * (1 - flat); rough += .05 * hair; alb *= (1 + np.where(metalish, .35, .25) * hair * .5)[:, None]
    dust = np.clip(conc * 1.1 + S(.55, .1, ao) * .35, 0, 1) * (.55 + .30 * mid) * (1 - .5 * wear); dust = np.clip(dust, 0, 1); up = np.clip(N[:, 2], 0, 1) * .022 * S(-.5, 2.2, big + mid * .25); dirt = lin("5A5347"); a = np.clip(dust * .22 + up, 0, .4) * np.where([mats[i] in ("lens", "glass", "brass") for i in range(len(mats))], 0, 1)[M]; alb = alb * (1 - a[:, None]) + dirt * .55 * a[:, None]; rough = rough + (.82 - rough) * np.clip(a * 1.6, 0, 1); metal = metal * (1 - a * .8)
    p2 = np.clip(paint * (1 - .85 * S(.75, 1.2, wear + .0)), 0, 1); alb = alb * (1 - p2[:, None]) + pcol * .78 * p2[:, None]; rough = rough * (1 - p2) + .55 * p2; metal = metal * (1 - p2)
    ao2 = np.clip(ao ** .85 * (1 - .35 * conc), 0, 1); alb *= (1 - .30 * conc)[:, None]
    # ---- normal: baked bevel plus height gradient, one-sided at chart borders
    H = np.zeros((R, R), np.float32); H[ok] = h; g = []
    for axis in (1, 0): f, b = np.roll(H, -1, axis), np.roll(H, 1, axis); of, ob = np.roll(ok, -1, axis), np.roll(ok, 1, axis); d1, d0 = np.where(of, f - H, 0), np.where(ob, H - b, 0); g.append(((d1 + d0) / np.maximum(of.astype(np.float32) + ob, 1) / tex)[ok])
    nb = m["normal"][ok].astype(np.float32) * 2 - 1; bad = nb[:, 2] < .05; nb[bad] = (0, 0, 1); z = np.maximum(nb[:, 2], .15); nx, ny = nb[:, 0] / z - g[0], nb[:, 1] / z - g[1]; l = np.sqrt(nx * nx + ny * ny + 1); NT = np.stack([nx / l, ny / l, 1 / l], 1) * .5 + .5
    idx = nd.distance_transform_edt(~ok, return_distances=False, return_indices=True); os.makedirs(out, exist_ok=True)
    def save(name, a, q=None):
        im = np.zeros((R, R, 3), np.uint8); im[ok] = np.clip(np.rint(a * 255), 0, 255).astype(np.uint8); im = im[idx[0], idx[1]][::-1]; Image.fromarray(im).save(f"{out}/{wid}_{name}.png", compress_level=6)
    save("albedo", srgb(np.clip(alb, 0, 1))); save("orm", np.stack([ao2, np.clip(rough, .03, 1), np.clip(metal, 0, 1)], 1)); save("normal", NT); print(f"COMPOSED {wid} {R}px bad {bad.mean():.4f} {time.time() - t0:.0f}s")
if __name__ == "__main__": run(*sys.argv[1:4])
