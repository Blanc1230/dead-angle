"""Jacket sleeve: cloth simulated over the arm in the bind pose so that the folds are real.  tools/bl source/weapons/sleeve.py <out.npz> [frames]
Result: grid (rings, around, 3) in skeleton space (metres, RIGHT arm) and the path parameter of every ring."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hs import *
from arms_base import *
G2B = lambda a: np.stack([a[..., 0], -a[..., 2], a[..., 1]], -1)
def path(sk, sd="R"):
    S, E, W = (sk[n + sd][2] for n in ("upper_arm.", "forearm.", "hand.")); u, f = unit(E - S), unit(W - E); side = unit(np.cross(u, f)); L = UPPER + FORE; c = .055
    def at(t):
        if t < UPPER - c: return S + u * t, u
        if t > UPPER + c: return E + f * (t - UPPER), f
        h = (t - UPPER + c) / (2 * c); a, b = E - u * c, E + f * c; return (1 - h) ** 2 * a + 2 * h * (1 - h) * E + h * h * b, unit((1 - h) * (E - a) + h * (b - E))
    return at, side, L
ARM = ([-.05, .06, .20, UPPER, UPPER + .06, UPPER + .14, UPPER + .22, UPPER + FORE + .035], [.058, .056, .049, .044, .046, .040, .0325, .0315])
def tube(at, side, ts, rad, nu, squash=1.0):
    out = np.zeros((len(ts), nu, 3)); q = np.arange(nu) * 2 * math.pi / nu
    for i, t in enumerate(ts): p, d = at(t); v = np.cross(d, side); out[i] = p + rad[i] * (np.outer(np.cos(q), side) * squash + np.outer(np.sin(q), v) / squash)
    return out
def grid_mesh(name, g):
    n, m = g.shape[:2]; f = [[i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j] for i in range(n - 1) for j in range(m)]; me = bpy.data.meshes.new(name); me.from_pydata(G2B(g).reshape(-1, 3).tolist(), [], f); me.polygons.foreach_set("use_smooth", [True] * len(f)); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o
def simulate(out, frames=64, bend=14.0, nu=96, nv=196, slide=.058):
    reset(); sk = skeleton(); at, side, L = path(sk); s = bpy.context.scene; s.frame_start, s.frame_end = 1, frames
    ta = np.linspace(-.06, L + .04, 90); arm = grid_mesh("arm", tube(at, side, ta, np.interp(ta, *ARM), 40)); arm.modifiers.new("c", "COLLISION"); arm.collision.thickness_outer = .0012; arm.collision.cloth_friction = 9
    E1 = L + .031; ts = np.linspace(-.055, E1, nv); r = np.interp(ts, [-.055, .10, UPPER - .03, UPPER + .06, E1 - .13, E1 - .055, E1 - .034, E1], [.074, .070, .062, .060, .052, .0455, .0392, .0385]); rest = tube(at, side, ts, r, nu, 1.03); cl = grid_mesh("cloth", rest)
    # shortened path: the wrist end slides 52 mm up the arm, which makes the cloth buckle into folds
    tb = ts - slide * np.clip((ts - .02) / (L - .02), 0, 1) ** 1.25; pressed = tube(at, side, tb, r, nu, 1.03); rng = np.random.default_rng(3); jit = rng.normal(size=(nv, nu)); from numpy.fft import rfft2, irfft2
    k0 = np.fft.fftfreq(nv)[:, None] * nv; k1 = np.fft.rfftfreq(nu)[None] * nu; jit = irfft2(rfft2(jit) * np.exp(-((k0 / 11) ** 2 + (k1 / 3) ** 2)), s=(nv, nu)); jit /= jit.std(); c = rest.mean(1, keepdims=True); d = rest - c; d /= np.linalg.norm(d, axis=2, keepdims=True); env = np.clip((ts - 0) / .05, 0, 1) * np.clip((E1 - .045 - ts) / .03, 0, 1); start = rest + d * (jit * .0024 * env[:, None])[..., None]
    cl.data.vertices.foreach_set("co", G2B(start).astype(np.float32).ravel()); cl.shape_key_add(name="b"); k = cl.shape_key_add(name="p"); k.data.foreach_set("co", G2B(pressed).astype(np.float32).ravel()); k.value = 0; k.keyframe_insert("value", frame=1); k.value = 1; k.keyframe_insert("value", frame=int(frames * .62))
    g = cl.vertex_groups.new(name="pin"); top = list(range(nu * 4)); g.add(top, 1, "REPLACE"); cuff = [i * nu + j for i in range(nv) if ts[i] > E1 - .034 for j in range(nu)]; g.add(cuff, 1, "REPLACE")
    m = cl.modifiers.new("cloth", "CLOTH"); q = m.settings; q.quality = 9; q.mass = .32; q.tension_stiffness = 30; q.compression_stiffness = 30; q.shear_stiffness = 12; q.bending_stiffness = bend; q.tension_damping = 14; q.compression_damping = 14; q.air_damping = 2; q.vertex_group_mass = "pin"; q.effector_weights.gravity = .55; m.collision_settings.collision_quality = 4; m.collision_settings.distance_min = .0012; m.collision_settings.use_self_collision = True; m.collision_settings.self_distance_min = .0014; m.collision_settings.self_friction = 6; m.point_cache.frame_start = 1; m.point_cache.frame_end = frames
    for f in range(1, frames + 1): s.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get(); e = cl.evaluated_get(dg).to_mesh(); p = np.empty(len(e.vertices) * 3); e.vertices.foreach_get("co", p); p = p.reshape(nv, nu, 3); p = np.stack([p[..., 0], p[..., 2], -p[..., 1]], -1); print("SLEEVE moved", np.linalg.norm(p - rest, axis=2).max(), "nan", np.isnan(p).any()); np.savez(out, p=p, t=ts, tb=tb, L=L, S=SHOULDER)
if __name__ == "__main__": a = sys.argv[sys.argv.index("--") + 1:]; simulate(a[0], int(a[1]) if len(a) > 1 else 64, *map(float, a[2:3]))
