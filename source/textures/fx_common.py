"""Shared numpy helpers for the effect and hardware textures (fx_*.py). Everything is generated, nothing is sampled."""
import os, numpy as np
from PIL import Image
from scipy import ndimage as ndi
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FX = os.path.join(ROOT, "game/fx/tex"); IX = os.path.join(ROOT, "game/interact/tex")
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="{res}"

[params]

compress/mode={mode}
compress/high_quality={hq}
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map={nrm}
compress/channel_pack={pack}
mipmaps/generate={mip}
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/fix_alpha_border={fix}
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""
def noise(n, beta=2.0, seed=0, stretch=(1.0, 1.0), lo=0.0, hi=1e9, m=None):
    """Tileable spectral noise, zero mean, unit variance. stretch > 1 elongates features along (y, x)."""
    m = m or n; r = np.random.default_rng(seed)
    fy = np.fft.fftfreq(n)[:, None] * n * stretch[0]; fx = np.fft.rfftfreq(m)[None] * m * stretch[1]
    f = np.sqrt(fy * fy + fx * fx); f[0, 0] = 1
    a = f ** (-beta / 2) * (f >= lo) * (f <= hi); a[0, 0] = 0
    s = np.fft.rfft2(r.standard_normal((n, m))) * a
    x = np.fft.irfft2(s, s=(n, m)); return (x - x.mean()) / (x.std() + 1e-9)
def sat(x): return np.clip(x, 0, 1)
def smooth(a, b, x):
    t = sat((x - a) / (b - a)); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * t
def lay(rgb, colour, t):
    return mix(rgb, np.asarray(colour, float), t[..., None])
def normal(h, strength, wrap=False):
    """h in pixels of height; OpenGL convention (+Y up), as Godot expects."""
    mode = "wrap" if wrap else "nearest"
    dx = ndi.convolve1d(h, [0.5, 0, -0.5], axis=1, mode=mode); dy = ndi.convolve1d(h, [0.5, 0, -0.5], axis=0, mode=mode)
    n = np.dstack([-dx * strength, dy * strength, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True); return n * 0.5 + 0.5
def cells(n, count, seed, m=None, wrap=False, jitter=None):
    """Voronoi: returns nearest index, d1, d2 and the seeds (pixels)."""
    from scipy.spatial import cKDTree
    m = m or n; r = np.random.default_rng(seed); p = jitter if jitter is not None else r.random((count, 2)) * [n, m]
    q = p
    if wrap: q = np.vstack([p + [i * n, j * m] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    yy, xx = np.mgrid[0:n, 0:m]; d, i = cKDTree(q).query(np.dstack([yy, xx]).reshape(-1, 2), k=2)
    return (i[:, 0] % len(p)).reshape(n, m), d[:, 0].reshape(n, m), d[:, 1].reshape(n, m), p
def save(path, a, normal_map=False, vram=True, mip=True, fix=True, hq=True):
    a = np.asarray(a)
    if a.dtype != np.uint8: a = (sat(a) * 255 + 0.5).astype(np.uint8)
    os.makedirs(os.path.dirname(path), exist_ok=True); Image.fromarray(a).save(path, optimize=True)
    b = lambda v: "true" if v else "false"
    imp = path + ".import"
    if not os.path.exists(imp):   # the engine rewrites this file after the first import; keep its uid
        open(imp, "w").write(IMPORT.format(res="res://" + os.path.relpath(path, os.path.join(ROOT, "game")), mode=2 if vram else 0, hq=b(hq), nrm=1 if normal_map else 2, pack=0, mip=b(mip), fix=b(fix)))
def srgb(x): x = sat(x); return np.where(x <= 0.0031308, x * 12.92, 1.055 * x ** (1 / 2.4) - 0.055)
def sheet(images, cols, path, bg=(0.35, 0.34, 0.32)):
    """Contact sheet over a grey background, for looking at results."""
    ims = []
    for im in images:
        im = np.asarray(im, float); im = im if im.ndim == 3 else np.dstack([im] * 3)
        if im.shape[2] == 4: im = mix(np.array(bg), im[..., :3], im[..., 3:4])
        ims.append(im)
    h, w = ims[0].shape[:2]; rows = -(-len(ims) // cols); out = np.zeros((rows * h, cols * w, 3))
    for i, im in enumerate(ims): out[i // cols * h:(i // cols + 1) * h, i % cols * w:(i % cols + 1) * w] = im[:h, :w]
    os.makedirs(os.path.dirname(path), exist_ok=True); Image.fromarray((sat(out) * 255).astype(np.uint8)).save(path)
def shade(alb, nrm, orm, bg=(0.35, 0.34, 0.32), light=(-0.6, 0.6, 0.55)):
    """Cheap lit preview so relief can be judged without the engine."""
    n = nrm * 2 - 1; l = np.array(light) / np.linalg.norm(light); a = alb[..., 3:4]
    n = mix(np.array([0, 0, 1.0]), n, a); n /= np.linalg.norm(n, axis=2, keepdims=True)
    d = sat(n @ l)[..., None]; h = l + [0, 0, 1]; h /= np.linalg.norm(h); s = sat(n @ h)[..., None] ** 40 * a * (1 - orm[..., 1:2]) * 0.8
    c = mix(np.array(bg) ** 2.2, alb[..., :3] ** 2.2, a) * mix(1.0, orm[..., 0:1], a)
    return srgb(c * (d * 1.5 + 0.18) + s)
