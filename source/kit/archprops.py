"""Larger one-off pieces that belong to a building rather than to the prop library."""
import math


def piano(k, group, pos, yaw, open_deg=33):
    """Grand piano, 1.88 m, lid on the long stick. Local origin on the floor under the middle of the keyboard; the player sits on -Z."""
    d = group + "~"; L = "arch_lacquer_black"
    ctl = [(0.75, 1.55), (0.745, 1.72), (0.66, 1.84), (0.50, 1.885), (0.34, 1.85), (0.21, 1.73), (0.09, 1.53), (-0.05, 1.29), (-0.25, 1.09), (-0.47, 0.95), (-0.65, 0.79), (-0.74, 0.58), (-0.75, 0.40)]; cur = []
    for i in range(len(ctl) - 1):                                    # Catmull-Rom through the control points
        p0, p1, p2, p3 = ctl[max(i - 1, 0)], ctl[i], ctl[i + 1], ctl[min(i + 2, len(ctl) - 1)]
        for t in (0, 0.25, 0.5, 0.75): cur.append(tuple(0.5 * (2 * p1[k] + (p2[k] - p0[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t * t + (3 * p1[k] - p0[k] - 3 * p2[k] + p3[k]) * t ** 3) for k in (0, 1)))
    cur.append(ctl[-1]); body = [(0.75, 0.30)] + cur + [(-0.75, 0.30)]; n = len(body); out = body; inn = []
    for i, (x, z) in enumerate(body):
        a, b = body[max(i - 1, 0)], body[min(i + 1, n - 1)]; tx, tz = b[0] - a[0], b[1] - a[1]; l = math.hypot(tx, tz); inn.append((x + tz / l * -0.036, z - tx / l * -0.036))
    with k.at(pos, yaw):
        k.prism(group, L, body, "xz", 0.66, 0.955, b=0.004, skip_caps=(1,)); k.prism(group, "brass_aged", inn, "xz", 0.90, 0.955, b=0.0, skip_caps=(-1,), skip_edges=range(n))
        acc = 0.0; ch = k.chart(group, 5.0, 0.2)
        for i in range(n - 1):                                       # rim: outside, rounded top and inside
            (x0, z0), (x1, z1), (u0, w0), (u1, w1) = body[i], body[i + 1], inn[i], inn[i + 1]; l = math.hypot(x1 - x0, z1 - z0)
            def nr(q): a, b = body[max(q - 1, 0)], body[min(q + 1, n - 1)]; t = (b[0] - a[0], b[1] - a[1]); m = math.hypot(*t); return (t[1] / m, 0, -t[0] / m)
            N0, N1 = nr(i), nr(i + 1); N0, N1 = [tuple(-v for v in N) if (N[0] * (P[0] - 0.1) + N[2] * (P[1] - 0.9)) < 0 else N for N, P in ((N0, body[i]), (N1, body[i + 1]))]; UP = (0, 1, 0); I0, I1 = tuple(-v for v in N0), tuple(-v for v in N1); S = [(acc, 0), (acc + l, 0), (acc + l, 0.05), (acc, 0.05)]
            k.poly(group, L, [(x0, 0.955, z0), (x1, 0.955, z1), (x1, 0.996, z1), (x0, 0.996, z0)], [N0, N1, N1, N0], S, ch, S); k.poly(group, L, [(x0, 0.996, z0), (x1, 0.996, z1), (x1 * 0.995 + u1 * 0.005, 1.0, z1 * 0.995 + w1 * 0.005), (x0 * 0.995 + u0 * 0.005, 1.0, z0 * 0.995 + w0 * 0.005)], [N0, N1, UP, UP], S, ch, [(a, 0.055) for a, _ in S])
            k.poly(group, L, [(x0, 1.0, z0), (x1, 1.0, z1), (u1, 1.0, w1), (u0, 1.0, w0)], UP, S, ch, [(a, 0.06 + b * 0.6) for a, b in S]); k.poly(group, L, [(u0, 1.0, w0), (u1, 1.0, w1), (u1, 0.95, w1), (u0, 0.95, w0)], [I0, I1, I1, I0], S, ch, [(a, 0.1 + b) for a, b in S]); acc += l
        k.box(group, L, (-0.75, 0.60, 0.0), (0.75, 0.665, 0.30), b=0.004); k.box(group, L, (0.63, 0.66, 0.0), (0.75, 0.80, 0.30), b=0.006); k.box(group, L, (-0.75, 0.66, 0.0), (-0.63, 0.80, 0.30), b=0.006); k.box(group, L, (-0.75, 0.66, 0.17), (0.75, 0.996, 0.31), b=0.004)
        w = 1.24 / 52
        for i in range(52): x = -0.62 + i * w; k.box(d, "arch_ivory", (x + 0.0006, 0.665, 0.02), (x + w - 0.0006, 0.685, 0.17), b=0.0012, skip="-y+z")
        for i in range(52):
            if (51 - i) % 7 in (1, 4): continue                            # no black key after B and E
            x = -0.62 + (i + 1) * w if i < 51 else None
            if x: k.box(d, L, (x - 0.0055, 0.685, 0.065), (x + 0.0055, 0.697, 0.17), b=0.002, skip="-y")
        k.box(d, L, (-0.60, 0.985, 0.34), (0.60, 0.997, 0.50), b=0.002)
        with k.at((0, 0.997, 0.47), 0, 14): k.box(d, L, (-0.36, 0, -0.007), (0.36, 0.24, 0.007), b=0.003); k.box(d, "paper", (-0.23, 0.012, -0.011), (-0.012, 0.29, -0.008), b=0.0004); k.box(d, "paper", (-0.008, 0.012, -0.0105), (0.21, 0.29, -0.0075), b=0.0004)
        a = math.radians(open_deg); hx = 0.75                             # lid hinged on the bass side
        with k.at((hx, 1.004, 0), 0, 0, -open_deg): k.prism(group, L, [(x * 1.008 - hx, z * 1.004) for x, z in [(0.75, 0.52)] + cur[:-1] + [(-0.74, 0.52)]], "xz", 0.0, 0.018, b=0.003)
        px = -0.40; reach = hx - px; k.tube(d, L, [(px, 0.99, 0.86), (hx - (reach - 0.10) * math.cos(a), 1.004 + (reach - 0.10) * math.sin(a), 0.86)], 0.009, 8)
        for x, z in ((0.60, 0.20), (-0.60, 0.20), (0.36, 1.55)):
            k.lathe(group, L, (x, 0, z), [(0.0, 0.035), (0.028, 0.035), (0.034, 0.09), (0.052, 0.60), (0.066, 0.63), (0.066, 0.662), (0, 0.662)], 16); k.lathe(d, "brass_aged", (x, 0, z), [(0.0, 0.0), (0.016, 0.0), (0.02, 0.018), (0.016, 0.036), (0, 0.036)], 12)
        k.box(d, L, (-0.13, 0.10, 0.30), (0.13, 0.14, 0.36), b=0.003); [k.box(d, L, (s * 0.08 - 0.012, 0.13, 0.32), (s * 0.08 + 0.012, 0.61, 0.345), b=0.003) for s in (-1, 1)]; [k.box(d, "brass_aged", (x - 0.013, 0.075, 0.20), (x + 0.013, 0.083, 0.31), b=0.003) for x in (-0.07, 0, 0.07)]
        with k.at((0.12, 0, -0.42), 8): k.box(group, "leather_black", (-0.38, 0.42, -0.17), (0.38, 0.49, 0.17), b=0.018); [k.box(group, L, (sx * 0.34 - 0.02, 0, sz * 0.13 - 0.02), (sx * 0.34 + 0.02, 0.42, sz * 0.13 + 0.02), b=0.004, skip="-y+y") for sx in (-1, 1) for sz in (-1, 1)]; k.solid((-0.38, 0, -0.17), (0.38, 0.49, 0.17), "wood")
        k.solid((-0.75, 0.0, 0.0), (0.75, 1.0, 1.0), "wood"); k.solid((0.0, 0.0, 1.0), (0.75, 1.0, 1.86), "wood")
