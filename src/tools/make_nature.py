"""M24c: write the island nature meshes, assets/models/nature.obj (+ .mtl). Stdlib only.
Usage: python -I make_nature.py
Units are studs, Y up. Each kind stands on its own spot along X with a tiny `<Kind>_Base`
marker at its ground point, so BuildDecor can place trunk and leaves together however the
importer turns the model. Leaves and rocks are faceted (low poly); trunks are smooth.
Objects: Oak_Base/Trunk/Leaves, Pine_Base/Trunk/Leaves, Birch_Base/Trunk/Leaves, Bush_Leaves,
Rock1, Rock2, Rock3.
"""
import math
import os
import random

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models")


def add(a, b): return (a[0] + b[0], a[1] + b[1], a[2] + b[2])
def sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def mul(a, s): return (a[0] * s, a[1] * s, a[2] * s)
def dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def norm(a):
    n = math.sqrt(dot(a, a))
    return mul(a, 1 / n) if n > 1e-12 else (0.0, 1.0, 0.0)


class Mesh:
    """Vertices, uvs and triangles; `pieces` remembers where each closed shell starts."""

    def __init__(self, faceted):
        self.v, self.uv, self.tris, self.faceted, self.pieces = [], [], [], faceted, []

    def begin(self):
        self.pieces.append(len(self.tris))

    def vert(self, p, uv=(0.0, 0.0)):
        self.v.append(p)
        self.uv.append(uv)
        return len(self.v) - 1

    def outward(self):
        """Turn the last closed shell outward by its signed volume."""
        start = self.pieces[-1]
        piece = self.tris[start:]
        vol = sum(dot(self.v[a], cross(self.v[b], self.v[c])) for a, b, c in piece)
        # volume about the shell's own centre, so a shell far from the origin is judged right
        ids = {i for t in piece for i in t}
        c0 = mul(sum_v([self.v[i] for i in ids]), 1 / len(ids))
        vol = sum(dot(sub(self.v[a], c0), cross(sub(self.v[b], c0), sub(self.v[c], c0))) for a, b, c in piece)
        if vol < 0:
            self.tris[start:] = [(a, c, b) for a, b, c in piece]
        assert abs(vol) > 1e-6


def sum_v(ps):
    s = (0.0, 0.0, 0.0)
    for p in ps:
        s = add(s, p)
    return s


def icosphere(level):
    t = (1 + math.sqrt(5)) / 2
    vs = [norm(p) for p in [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]]
    fs = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
          (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(level):
        mid = {}
        def m(a, b):
            k = (min(a, b), max(a, b))
            if k not in mid:
                vs.append(norm(mul(add(vs[a], vs[b]), 0.5)))
                mid[k] = len(vs) - 1
            return mid[k]
        nf = []
        for a, b, c in fs:
            ab, bc, ca = m(a, b), m(b, c), m(c, a)
            nf += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
        fs = nf
    return vs, fs


def wobble(rng, n=5):
    """A smooth random field: a few sine waves in random directions."""
    waves = [(norm((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))), rng.uniform(1.5, 3.5), rng.uniform(0, 6.3), rng.uniform(0.5, 1)) for _ in range(n)]
    total = sum(w[3] for w in waves)
    return lambda p: sum(a * math.sin(dot(d, p) * f + ph) for d, f, ph, a in waves) / total


def blob(mesh, centre, radii, rng, rough=0.22, level=2, flat_bottom=None):
    """A lumpy closed ball (leaf clump or rock)."""
    mesh.begin()
    vs, fs = icosphere(level)
    w = wobble(rng)
    ids = []
    for p in vs:
        k = 1 + rough * w(p)
        q = (p[0] * radii[0] * k, p[1] * radii[1] * k, p[2] * radii[2] * k)
        if flat_bottom is not None:
            q = (q[0], max(q[1], flat_bottom * radii[1]), q[2])
        ids.append(mesh.vert(add(centre, q), (0.5 + p[0] * 0.5, 0.5 + p[1] * 0.5)))
    mesh.tris += [(ids[a], ids[b], ids[c]) for a, b, c in fs]
    mesh.outward()


def tube(mesh, path, sides=8):
    """A closed tapered tube along `path` = [(point, radius)], capped at both ends."""
    mesh.begin()
    rings = []
    length = 0.0
    for i, (p, r) in enumerate(path):
        prev = path[max(i - 1, 0)][0]
        nxt = path[min(i + 1, len(path) - 1)][0]
        t = norm(sub(nxt, prev))
        ref = (1, 0, 0) if abs(t[0]) < 0.9 else (0, 0, 1)
        side = norm(cross(t, ref))
        up = cross(side, t)
        if i > 0:
            length += math.sqrt(dot(sub(p, path[i - 1][0]), sub(p, path[i - 1][0])))
        ring = []
        for k in range(sides + 1):  # the seam vertex is doubled for the uv wrap
            a = 2 * math.pi * k / sides
            ring.append(mesh.vert(add(p, add(mul(side, r * math.cos(a)), mul(up, r * math.sin(a)))), (k / sides * 2, length / 4)))
        rings.append(ring)
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(sides):
            a, b, c, d = r0[k], r0[k + 1], r1[k + 1], r1[k]
            mesh.tris += [(a, b, c), (a, c, d)]
    # a closed shell walks every edge once each way: the side strip walks the first ring
    # r0[k] -> r0[k+1] and the last ring r1[k+1] -> r1[k], so the caps go the other way
    c0, c1 = mesh.vert(path[0][0], (0.5, 0.5)), mesh.vert(path[-1][0], (0.5, 0.5))
    for k in range(sides):
        mesh.tris.append((c0, rings[0][k + 1], rings[0][k]))
        mesh.tris.append((c1, rings[-1][k], rings[-1][k + 1]))
    mesh.outward()


def cone_tier(mesh, y0, height, radius, rng, points=10):
    """A pine tier: a jagged drooping cone over a slightly dished underside."""
    mesh.begin()
    tip = mesh.vert((0, y0 + height, 0))
    under = mesh.vert((0, y0 + height * 0.25, 0))
    rim = []
    for k in range(points * 2):
        a = math.pi * k / points + rng.uniform(-0.08, 0.08)
        r = radius * (1 if k % 2 == 0 else 0.72) * rng.uniform(0.92, 1.08)
        rim.append(mesh.vert((r * math.cos(a), y0 - (0.5 if k % 2 == 0 else 0.1) * radius * 0.25, r * math.sin(a))))
    n = len(rim)
    for k in range(n):
        a, b = rim[k], rim[(k + 1) % n]
        mesh.tris.append((tip, b, a))
        mesh.tris.append((under, a, b))
    mesh.outward()


def oak(rng, at):
    trunk, leaves = Mesh(False), Mesh(True)
    path = [(add(at, (rng.uniform(-0.3, 0.3) * y / 12, y, rng.uniform(-0.3, 0.3) * y / 12)), r) for y, r in [(-0.5, 1.7), (0.6, 1.2), (3, 1.0), (6, 0.9), (9, 0.75), (12, 0.6), (14, 0.4)]]
    tube(trunk, path)
    tops = []
    for k in range(3):
        a = k * 2.1 + rng.uniform(-0.3, 0.3)
        start = add(at, (0, 8 + k * 1.2, 0))
        end = add(at, (5 * math.cos(a), 13 + k, 5 * math.sin(a)))
        tube(trunk, [(start, 0.45), (mul(add(start, end), 0.5), 0.35), (end, 0.22)], sides=6)
        tops.append(end)
    clumps = [(add(at, (0, 17.5, 0)), 4.6)] + [(add(t, (0, 1.2, 0)), 3.6) for t in tops]
    for _ in range(8):
        a, d = rng.uniform(0, 6.3), rng.uniform(2.5, 6)
        clumps.append((add(at, (d * math.cos(a), rng.uniform(13, 18.5), d * math.sin(a))), rng.uniform(2.6, 3.6)))
    for c, r in clumps:
        blob(leaves, c, (r, r * 0.8, r), rng, rough=0.3, level=1)
    return trunk, leaves


def pine(rng, at):
    trunk, leaves = Mesh(False), Mesh(True)
    tube(trunk, [(add(at, (0, y, 0)), r) for y, r in [(-0.5, 1.0), (1, 0.7), (8, 0.55), (16, 0.35), (22, 0.15)]], sides=7)
    for t in range(6):
        y0 = 4 + t * 3.2
        cone_tier(leaves, y0, 6.5 - t * 0.4, 6.2 * (1 - t / 7.2), rng)
    for k in range(len(leaves.v)):
        leaves.v[k] = add(leaves.v[k], at)
    return trunk, leaves


def birch(rng, at):
    trunk, leaves = Mesh(False), Mesh(True)
    tube(trunk, [(add(at, (rng.uniform(-0.4, 0.4) * y / 16, y, rng.uniform(-0.4, 0.4) * y / 16)), r) for y, r in [(-0.5, 0.75), (1, 0.55), (6, 0.5), (12, 0.4), (17, 0.25)]], sides=7)
    for c, r in [((0, 17, 0), 2.6), ((1.8, 14.5, 1), 2.4), ((-1.7, 13.5, -0.8), 2.3), ((0.4, 11.5, -1.6), 2.1), ((-0.6, 15.5, 1.6), 2.2), ((1.2, 12, -0.4), 1.9)]:
        blob(leaves, add(at, c), (r * 0.9, r * 1.3, r * 0.9), rng, rough=0.3, level=1)
    return trunk, leaves


def bush(rng, at):
    leaves = Mesh(True)
    for c, r in [((0, 1.6, 0), 2.2), ((1.6, 1.2, 0.8), 1.7), ((-1.4, 1.1, -0.9), 1.6), ((0.3, 1.0, -1.7), 1.4)]:
        blob(leaves, add(at, c), (r, r * 0.8, r), rng, rough=0.3, level=1, flat_bottom=-0.5)
    return leaves


def rock(rng, at, radii):
    m = Mesh(True)
    blob(m, at, radii, rng, rough=0.32, level=2, flat_bottom=-0.45)
    # box-projected uvs (the rock material's photo texture needs them)
    for i, p in enumerate(m.v):
        q = sub(p, at)
        m.uv[i] = ((q[0] + q[2]) / 6, (q[1] + q[2] * 0.5) / 6)
    return m


def marker(at):
    m = Mesh(True)
    m.begin()
    s = 0.15
    ids = [m.vert(add(at, p)) for p in [(s, 0, 0), (-s, 0, s), (-s, 0, -s), (0, s * 2, 0)]]
    a, b, c, d = ids
    m.tris += [(a, b, c), (a, d, b), (b, d, c), (c, d, a)]
    m.outward()
    return m


def build():
    rng = random.Random(24)
    parts = {}
    for kind, fn, x in (("Oak", oak, 0), ("Pine", pine, 40), ("Birch", birch, 80)):
        at = (x, 0, 0)
        trunk, leaves = fn(rng, at)
        parts[kind + "_Base"] = marker(at)
        parts[kind + "_Trunk"] = trunk
        parts[kind + "_Leaves"] = leaves
    parts["Bush_Leaves"] = bush(rng, (120, 0, 0))
    parts["Rock1"] = rock(rng, (140, 0, 0), (4, 2.6, 3.2))
    parts["Rock2"] = rock(rng, (160, 0, 0), (3, 3.2, 2.8))
    parts["Rock3"] = rock(rng, (180, 0, 0), (5, 1.8, 3.5))
    return parts


COLOURS = {"Trunk": (0.42, 0.31, 0.22), "Leaves": (0.37, 0.49, 0.2), "Rock": (0.55, 0.53, 0.5), "Base": (1, 0, 1)}


def write(parts):
    os.makedirs(OUT, exist_ok=True)
    obj = ["# Dusk & Dawn island nature (PLAN.md M24c), made by src/tools/make_nature.py. Studs, Y up.", "mtllib nature.mtl"]
    vbase, nbase = 1, 1
    total = 0
    for name, m in parts.items():
        # every edge of each closed shell is walked once each way: no face turned inside out
        bounds = m.pieces + [len(m.tris)]
        for s, e in zip(bounds, bounds[1:]):
            seen = {}
            key = lambda i: tuple(round(x, 4) for x in m.v[i])
            for tri in m.tris[s:e]:
                for a, b in ((tri[0], tri[1]), (tri[1], tri[2]), (tri[2], tri[0])):
                    if key(a) != key(b):
                        seen[(key(a), key(b))] = seen.get((key(a), key(b)), 0) + 1
            assert all(n == 1 for n in seen.values()), (name, "a face is turned inside out")
            assert all((b, a) in seen for a, b in seen), (name, "a shell is not closed")
        mat = "Base" if name.endswith("_Base") else ("Rock" if name.startswith("Rock") else name.split("_")[1])
        obj += [f"o {name}", f"g {name}", f"usemtl {mat}"]
        obj += ["v %.4f %.4f %.4f" % p for p in m.v]
        obj += ["vt %.4f %.4f" % uv for uv in m.uv]
        if m.faceted:
            for a, b, c in m.tris:
                fn = norm(cross(sub(m.v[b], m.v[a]), sub(m.v[c], m.v[a])))
                obj.append("vn %.4f %.4f %.4f" % fn)
            for k, (a, b, c) in enumerate(m.tris):
                obj.append("f " + " ".join(f"{vbase + i}/{vbase + i}/{nbase + k}" for i in (a, b, c)))
            nbase += len(m.tris)
        else:
            normals = [(0.0, 0.0, 0.0)] * len(m.v)
            for a, b, c in m.tris:
                fn = cross(sub(m.v[b], m.v[a]), sub(m.v[c], m.v[a]))
                for i in (a, b, c):
                    normals[i] = add(normals[i], fn)
            obj += ["vn %.4f %.4f %.4f" % norm(n) for n in normals]
            for a, b, c in m.tris:
                obj.append("f " + " ".join(f"{vbase + i}/{vbase + i}/{nbase + i}" for i in (a, b, c)))
            nbase += len(m.v)
        for tri in m.tris:
            assert all(0 <= i < len(m.v) for i in tri), name
        vbase += len(m.v)
        total += len(m.tris)
        assert len(m.tris) < 5000, (name, len(m.tris))
        lo = [min(p[i] for p in m.v) for i in range(3)]
        hi = [max(p[i] for p in m.v) for i in range(3)]
        print(f"[Nature] {name}: {len(m.tris)} triangles, size %.1f x %.1f x %.1f" % tuple(hi[i] - lo[i] for i in range(3)))
    open(os.path.join(OUT, "nature.obj"), "w", newline="\n").write("\n".join(obj) + "\n")
    mtl = []
    for name, (r, g, b) in COLOURS.items():
        mtl += [f"newmtl {name}", f"Kd {r} {g} {b}", "Ka 0 0 0", "Ks 0 0 0", "Ns 1", ""]
    open(os.path.join(OUT, "nature.mtl"), "w", newline="\n").write("\n".join(mtl))
    assert len(parts) == 13 and total < 20000, (len(parts), total)
    print(f"[Nature] {len(parts)} objects, {total} triangles")


if __name__ == "__main__":
    write(build())
