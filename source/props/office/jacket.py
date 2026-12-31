"""A suit jacket hung over the backrest of an office chair. It is cut like a real one (back with a vent, two open fronts, sleeves set into the
armholes), put round the backrest with air on every side and let go in the cloth solver, so it lies on the chair and nothing pierces it. Collar,
lapels, flaps, hems and buttons are laid on the settled cloth afterwards."""
import sys, os; sys.path += [os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")]
from propkit import *
AIR = .010                      # the solver keeps this much between cloth and chair
NW, SW, SD = .076, .226, .042   # half the neck, half the shoulders, fall of the shoulder
L, AH, ROLL = .70, .235, .31    # length from the neck, depth of the armhole, length of the lapel line
MS, MN, K, S = 9, 10, 42, 30    # cells: shoulder, neck, length of the body, length of the sleeve
N = 2 * MS + MN; JA = round(K * AH / (L - SD)); JV = round(K * .69)          # columns of the back, row of the underarm, row where the vent begins
PAD = 6                         # rows that the padding of the shoulders reaches


def _cut(rest, rim, floor_z):
    """Vertices and quads of the open jacket round the backrest. rest(x, z) = y of the backrest, rim(x) = height of its upper edge."""
    v, F, uv, id = [], [], [], {}; ZT = rim(NW) + AIR + .004
    def top(x): return ZT - SD * smooth(max(0., abs(x) - .10) / (SW - .10))
    def wide(q): return lerp(SW, .246, smooth(q / AH)) - .008 * math.exp(-((q - .42) / .10) ** 2) + .014 * smooth((q - .5) / .2)
    def bow(q): return math.sqrt(max(0., 1 - (1 - min(1., q / .085)) ** 2))          # the shoulder rounds off within 85 mm
    def side(c): return max(0., 1 - abs(c) ** 3.2) ** .5
    def put(key, p, t):
        if key not in id: id[key] = len(v); v.append(p); uv.append(t)
        return id[key]
    def B(i, j, h=0):                               # back: columns from left to right, rows from the top; h = side of the vent
        x0 = lerp(-SW, -NW, i / MS) if i <= MS else lerp(-NW, NW, (i - MS) / MN) if i <= MS + MN else lerp(NW, SW, (i - MS - MN) / MS); c = x0 / SW; neck = abs(x0) < NW - 1e-6; zt = top(x0) - (.012 * (1 - (x0 / NW) ** 2) if neck else 0.); z = lerp(zt, ZT - L + .012 * c * c, j / K); q = zt - z; x = c * wide(q); y0 = rest(x, z); vent = h if i == N // 2 and j > JV else 0
        if abs(c) > .999 and 0 < j < JA: y = y0 - .050 * math.sin(math.pi * j / JA)
        else: y = y0 - max(.074, y0 + .356) * bow(q) * side(c) - (.022 * (1 - (x0 / NW) ** 2) ** .5 * (1 - bow(q)) if neck else 0.)
        k = smooth((j - JV) / 5) if vent else 0; return put(("s" if j == 0 and not neck or abs(c) > .999 and j >= JA else "b", i, j) + ((vent,) if vent else ()), (x + .010 * k * vent, y - .004 * k * vent, z), (x0, q))
    def E(s, k, j):                                 # front of side s: columns from its edge to the side seam
        x0 = lerp(NW, SW, k / MS); zt = top(x0); z = lerp(zt, max(floor_z, ZT - L) + .012 * (x0 / SW) ** 2, j / K); q = zt - z; e = lerp(NW, .030, smooth(q / ROLL)) + .042 * smooth((q - .50) / .22) ** 1.6; x = lerp(e, wide(q), k / MS); y0 = rest(x, z)
        y = y0 + (.050 * math.sin(math.pi * j / JA) if k == MS and 0 < j < JA else .080 * bow(q) * side(lerp(.2, 1, k / MS)))
        return put(("s", MS + MN + k if s > 0 else MS - k, j) if j == 0 or k == MS and j >= JA else ("f", s, k, j), (s * x, y, z), (s * (.5 - x0), q))
    def quad(a, b, c, d, turn): F.append((a, b, c, d) if turn else (d, c, b, a))
    for i in range(N):
        for j in range(K): l, r = (1 if i == N // 2 else 0), (-1 if i == N // 2 - 1 else 0); quad(B(i, j, l), B(i + 1, j, r), B(i + 1, j + 1, r), B(i, j + 1, l), False)
    for s in (-1, 1):
        for k in range(MS):
            for j in range(K): quad(E(s, k, j), E(s, k + 1, j), E(s, k + 1, j + 1), E(s, k, j + 1), s > 0)
    cuffs, caps = [], []
    for s in (-1, 1):                               # the sleeve grows out of the ring of the armhole and bends down
        I = N if s > 0 else 0; ring = [B(I, j) for j in range(JA + 1)] + [E(s, MS, j) for j in range(JA - 1, 0, -1)]; P = [Vector(v[a]) for a in ring]; n = len(ring); c = Vector(((P[0].x + P[JA].x) / 2, sum(p.y for p in P) / n, (P[0].z + P[JA].z) / 2)); last = ring; h = .61 / S
        for m in range(1, S + 1):
            t = m / S; al = D(87) * smooth(t / .17); out = Vector((s * math.cos(al), 0, -math.sin(al))); up = Vector((s * math.sin(al), 0, math.cos(al))); c = c + out * h; w = smooth(t / .15); r1 = lerp(.118, lerp(.046, .032, t), w); r2 = lerp(.050, lerp(.088, .064, t), w); ring = []
            for a in range(n):
                q = 2 * math.pi * a / n; w2 = 1 + .30 * math.exp(-((t - .52) / .20) ** 2) * nz(t * 15 + 9 * s, math.cos(q) * 1.1, math.sin(q) * .9) + .10 * nz(t * 4, math.cos(q) * 1.6 + 5 * s, math.sin(q) * 1.6)          # wearing it has left creases round the elbow
                p = (c + up * (r1 * w2 * math.cos(q)) - Vector((0, r2 * w2 * math.sin(q), 0))).lerp(P[a] + out * (h * m), .6 * smooth(1 - t / .08)); ring.append(len(v)); v.append(tuple(p)); uv.append((q * .07, t * .61 + .3)); up_ = max(0., math.cos(q)) ** 2 * .75 * (1 - m / 6); caps += [(ring[-1], up_)] if up_ > .03 else []
            for a in range(n): b = (a + 1) % n; quad(last[a], last[b], ring[b], ring[a], s > 0)
            last = ring
        cuffs.append(last)
    pin = {}                                        # canvas and pads keep shoulders and neck in shape, further down the cloth is free
    for key, a in id.items():
        x, j = abs(v[a][0]), key[3] if key[0] == "f" else key[2]; w = lerp(1., .8, smooth((x - .11) / (SW - .11))) * max(0., 1 - j / PAD) ** 1.5
        if w > .02: pin[a] = w
    for a, w in caps: pin[a] = w
    return v, F, uv, id, pin, cuffs


def _drop(o, hard, frames, pins, mass=.03, stiff=45., bend=2.5, air=2.):
    sc = bpy.context.scene; sc.gravity = (0, 0, -9.81); sc.use_gravity = True; sc.frame_start = 1; sc.frame_end = frames; ks = []
    for q in hard: k = to_obj(q); k.modifiers.new("c", "COLLISION"); c = k.collision; c.thickness_outer = AIR; c.cloth_friction = 12.; c.damping = .9; c.use_culling = False; ks.append(k)
    g = o.vertex_groups.new(name="pin"); [g.add([int(k)], w, "REPLACE") for k, w in pins.items()]
    m = o.modifiers.new("cloth", "CLOTH"); s = m.settings; s.quality = 12; s.mass = mass; s.air_damping = air; s.tension_stiffness = s.compression_stiffness = stiff; s.shear_stiffness = stiff * .5; s.bending_stiffness = bend; s.tension_damping = s.compression_damping = 20; s.shear_damping = 15; s.bending_damping = 1.; s.vertex_group_mass = "pin"; s.pin_stiffness = 3.
    c = m.collision_settings; c.use_collision = True; c.distance_min = AIR; c.collision_quality = 4; c.use_self_collision = False; m.point_cache.frame_start = 1; m.point_cache.frame_end = frames
    for f in range(1, frames + 1): sc.frame_set(f)
    return ks


def _grid(P, mat, flip=False):
    """Quads over a grid of points; UV in metres."""
    P = np.array(P, np.float64); a, b = P.shape[:2]; return surf(lambda u, v: tuple(P[round(u * (a - 1)), round(v * (b - 1))]), a - 1, b - 1, mat).flip() if flip else surf(lambda u, v: tuple(P[round(u * (a - 1)), round(v * (b - 1))]), a - 1, b - 1, mat)
def _stick(part, p, n): return part.m(Matrix.Translation(p) @ Vector(n).to_track_quat("Z", "Y").to_matrix().to_4x4())


def _finish(q, id, cuffs, mat):
    """Everything that is sewn on. q = the settled cloth."""
    V = [Vector(p) for p in q.v]; fn = q.normals(); vn = np.zeros_like(q.v); np.add.at(vn, q.lv, np.repeat(fn, q.ln, 0)); vn /= np.maximum(1e-9, np.linalg.norm(vn, axis=1))[:, None]; NO = [Vector(p) for p in vn]; g = Group()
    def at(*key): return id[("s", *key)] if ("s", *key) in id else id[("b", *key)]
    def fr(s, k, j): return id[("f", s, k, j)] if ("f", s, k, j) in id else id[("s", MS + MN + k if s > 0 else MS - k, j)]
    def on(s, d, t, up=0.):                         # point of a front: d metres from its edge, t metres below the shoulder, up = lift
        jf = min(K - 1e-4, t / (L - .01) * K); j = int(jf); row = [V[fr(s, k, j)].lerp(V[fr(s, k, j + 1)], jf - j) for k in range(MS + 1)]; nr = [NO[fr(s, k, j)].lerp(NO[fr(s, k, j + 1)], jf - j) for k in range(MS + 1)]; k = 0
        while k < MS - 1 and d > (l := (row[k + 1] - row[k]).length): d -= l; k += 1
        w = d / (row[k + 1] - row[k]).length; n = nr[k].lerp(nr[k + 1], min(1, max(0, w))).normalized(); return row[k].lerp(row[k + 1], w) + n * up, n
    for s in (-1, 1):
        A, C = 15, 6; P = []                        # lapel: a soft roll at the fold, then flat on the chest, notch above
        for a in range(A + 1):
            t = a / A; w = .084 * (1 - t ** 1.5) + .002; t0, t1 = lerp(.030, ROLL, t), lerp(.074, ROLL + .004, t ** .9); P.append([on(s, w * c / C, lerp(t0, t1, c / C), .0045 + .0065 * math.exp(-((c / C - .16) / .16) ** 2) * (1 - t * .6) - (.004 if c == 0 else 0))[0] for c in range(C + 1)] + [on(s, w, t1, .0004)[0]])
        g.append(_grid(P, mat, s < 0)); cap = [P[0], [p - NO[fr(s, 0, 2)] * .004 for p in P[0]]]; g.append(_grid(cap, mat, s > 0))
        P = [[on(s, lerp(.072, .205, a / 6), .455 + .010 * a / 6 + .046 * b / 3, .0042 if b < 3 else .0036)[0] for b in range(4)] for a in range(7)]; P = [[on(s, .072, .455 + .046 * b / 3, .0003)[0] for b in range(4)]] + P + [[on(s, .205, .465 + .046 * b / 3, .0003)[0] for b in range(4)]]; P = [[on(s, lerp(.072, .205, min(1, max(0, (a - 1) / 6))), .453 + .010 * min(1, max(0, (a - 1) / 6)), .0003)[0]] + r + [on(s, lerp(.072, .205, min(1, max(0, (a - 1) / 6))), .502 + .010 * min(1, max(0, (a - 1) / 6)), .0003)[0]] for a, r in enumerate(P)]; g.append(_grid(P, mat, s < 0).soft(50))          # flap of the pocket
    P = [[on(1, lerp(.100, .195, a / 5), .205 - .012 * a / 5 + .022 * b / 3, (.0003, .003, .003, .0003)[b])[0] for b in range(4)] for a in range(6)]; g.append(_grid(P, mat).soft(50))          # breast pocket
    rim = [(fr(1, 0, j), "f", 1) for j in range(4, 0, -1)] + [(at(MS + MN, 0), "t", 1)] + [(at(i, 0), "b", 0) for i in range(MS + MN - 1, MS, -1)] + [(at(MS, 0), "t", -1)] + [(fr(-1, 0, j), "f", -1) for j in range(1, 5)]; R = []
    for m, (a, kind, s) in enumerate(rim):          # collar: stands up round the neck and falls back over it
        e = abs(2 * m / (len(rim) - 1) - 1); p, n = V[a], NO[a]; d = {"b": Vector((p.x / NW * .8, -.25, -1)), "t": Vector((s, -.2, -.3)), "f": Vector((s, 0, -.12))}[kind]; n = Vector((0, -1, .15)) if kind == "b" else Vector((s * .15, .2, 1)) if kind == "t" else n; d = (d - n * d.dot(n)).normalized(); hs = .031 * (1 - smooth((e - .50) / .5)); hf = lerp(.045, .052, e)
        R.append([p + d * x + n * y for x, y in ((.003, .0005), (-hs * .55, .0015), (-hs - .001, .0045), (-hs - .003, .0085), (-hs * .55, .0125), ((hf - hs) * .5, .0125), (hf - hs, .0100), (hf - hs - .002, .0062))])
    R = np.array(R); w = R.copy()
    for _ in range(2): w[1:-1] = (w[:-2] + 2 * w[1:-1] + w[2:]) / 4
    g.append(_grid(w, mat, True)); [g.append(_grid([[Vector(p) for p in w[e]], [Vector(w[e][0]).lerp(Vector(w[e][6]), t) for t in np.linspace(0, 1, 8)]], mat, e == 0)) for e in (0, -1)]
    def hem(path, inward, closed=False):            # the edge is turned in, which gives the cloth its thickness
        P = []
        for m, a in enumerate(path): t = inward(m, a); t = (t - NO[a] * t.dot(NO[a])).normalized(); P.append([V[a], V[a] - NO[a] * .0034, V[a] - NO[a] * .0056 + t * .016])
        if closed: P.append(P[0])
        g.append(_grid(P, mat).soft(60))
    UP = Vector((0, 0, 1)); half = N // 2
    for s in (-1, 1):
        hem([fr(s, 0, j) for j in range(12, K + 1)], lambda m, a, s=s: Vector((s, 0, .0))); hem([fr(s, k, K) for k in range(MS + 1)], lambda m, a: UP); hem([at(half, j, s) for j in range(JV + 1, K + 1)], lambda m, a, s=s: Vector((s, 0, 0)))
        hem([at(i, K, *((s,) if i == half else ())) for i in (range(half, N + 1) if s > 0 else range(0, half + 1))], lambda m, a: UP); c = cuffs[(s + 1) // 2]; hem(c, lambda m, a: UP, True)
        for b in range(3): a = c[7]; p = V[a] + UP * (.030 + b * .017); g.append(_stick(cyl(.0062, .0030, .0008, 12, "plastic_black"), p + NO[a] * .0002, NO[a]))
    for b in range(2): p, n = on(-1, .020, .335 + b * .105, -.0005); g.append(_stick(cyl(.0098, .0036, .001, 16, "plastic_black"), p, n))
    return g


def hang(chair, rest, rim, mat="suit_wool", frames=70, seed=3, floor_z=.505, test=None, **kw):
    """chair: the parts of the chair that the cloth can touch. Returns the parts of the jacket."""
    v, F, uv, id, pins, cuffs = _cut(rest, rim, floor_z); p = Part(v, [4] * len(F), [i for f in F for i in f], [uv[i] for f in F for i in f], mat, None, 180.)
    p.v = p.v + np.array([[.0035 * nz(*q, 11. + seed), .0050 * nz(*q[::-1], 9. + seed), 0] for q in p.v])
    if test == "cut": return group(p, *_finish(p, id, cuffs, mat))
    ob = to_obj(p); ks = _drop(ob, chair, frames, pins, **kw); q = from_obj(ob, mat, 180.)
    for k in ks: me = k.data; bpy.data.objects.remove(k); bpy.data.meshes.remove(me)
    q.uv = p.uv; e = np.cumsum(q.ln); nx = np.arange(len(q.lv)) + 1; nx[e - 1] = e - q.ln; a, b = q.lv, q.lv[nx]          # one pass of ironing takes out what the solver crumpled
    n = np.maximum(1, np.bincount(a, minlength=len(q.v)) + np.bincount(b, minlength=len(q.v)))[:, None]; m = np.stack([np.bincount(a, q.v[b, i], len(q.v)) + np.bincount(b, q.v[a, i], len(q.v)) for i in range(3)], 1) / n; q.v = q.v * .6 + m * .4; return group(q, *_finish(q, id, cuffs, mat))
