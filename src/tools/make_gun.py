"""M23: write the portal gun mesh, assets/models/portal_gun.obj (+ .mtl). Stdlib only.
Usage: python -I make_gun.py
Units are studs, Y up, the muzzle points -Z, the origin is the top of the grip. One OBJ object
per part (PLAN.md M23): Grip, Body, Barrel, Shroud, Prongs, Core, Rings, Sight, Vents. Shapes are
lofts of rounded-rectangle (superellipse) sections along a path, and lathes around the barrel
axis; every closed shell is turned outward by its signed volume, and normals are smoothed.
"""
import math
import os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models")
AXIS_Y = 0.45  # barrel axis height above the grip top
AROUND = 24


def add(a, b): return (a[0] + b[0], a[1] + b[1], a[2] + b[2])
def sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def mul(a, s): return (a[0] * s, a[1] * s, a[2] * s)
def dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def norm(a):
    n = math.sqrt(dot(a, a))
    return mul(a, 1 / n) if n > 1e-12 else (0.0, 0.0, 0.0)


class Shell:
    """Vertices (position, uv) and triangles; caps get their own vertices so they stay flat."""

    def __init__(self):
        self.v, self.uv, self.tris, self.flat = [], [], [], set()

    def vert(self, p, uv, flat=False):
        self.v.append(p)
        self.uv.append(uv)
        if flat:
            self.flat.add(len(self.v) - 1)
        return len(self.v) - 1

    def quad_strip(self, rings, closed=True):
        n = len(rings[0])
        for r in range(len(rings) - 1):
            for k in range(n if closed else n - 1):
                a, b = rings[r][k], rings[r][(k + 1) % n]
                c, d = rings[r + 1][(k + 1) % n], rings[r + 1][k]
                for tri in ((a, b, c), (a, c, d)):
                    if len({self.v[i] for i in tri}) == 3:  # no zero-area triangles at a lathe's axis
                        self.tris.append(tri)

    def cap(self, points, reverse=False, uv_scale=1.0):
        centre = mul(points[0], 0)
        for p in points:
            centre = add(centre, p)
        centre = mul(centre, 1 / len(points))
        c = self.vert(centre, (0.5, 0.5), True)
        idx = [self.vert(p, (0.5 + (p[0] - centre[0]) * uv_scale, 0.5 + (p[1] - centre[1]) * uv_scale), True) for p in points]
        for k in range(len(idx)):
            a, b = idx[k], idx[(k + 1) % len(idx)]
            self.tris.append((c, b, a) if reverse else (c, a, b))

    def outward(self, start=0):
        """Turn the triangles from `start` on (one closed piece) outward; returns its volume."""
        piece = self.tris[start:]
        vol = sum(dot(self.v[a], cross(self.v[b], self.v[c])) for a, b, c in piece)
        if vol < 0:
            self.tris[start:] = [(a, c, b) for a, b, c in piece]
        return abs(vol) / 6


def superellipse(w, h, n, count=AROUND):
    pts = []
    for k in range(count):
        t = 2 * math.pi * k / count
        c, s = math.cos(t), math.sin(t)
        pts.append((math.copysign(abs(c) ** (2 / n), c) * w / 2, math.copysign(abs(s) ** (2 / n), s) * h / 2))
    return pts


def loft(shell, sections, ref=(0, 1, 0), n=4.0):
    """sections: (centre, width, height[, ref]) along a path; width lies along side = T x ref."""
    start = len(shell.tris)
    rings, caps = [], []
    dist = 0.0
    for i, sec in enumerate(sections):
        centre, w, h = sec[0], sec[1], sec[2]
        up_ref = sec[3] if len(sec) > 3 else ref
        prev = sections[max(i - 1, 0)][0]
        nxt = sections[min(i + 1, len(sections) - 1)][0]
        t = norm(sub(nxt, prev))
        side = norm(cross(t, up_ref))
        up = cross(side, t)
        if i > 0:
            dist += math.sqrt(dot(sub(centre, sections[i - 1][0]), sub(centre, sections[i - 1][0])))
        pts = [add(centre, add(mul(side, x), mul(up, y))) for x, y in superellipse(w, h, n)]
        rings.append([shell.vert(p, (k / AROUND, dist)) for k, p in enumerate(pts)])
        if i == 0 or i == len(sections) - 1:
            caps.append((pts, i == 0))  # the start cap runs against the side strip's first ring
    shell.quad_strip(rings)
    for pts, reverse in caps:
        shell.cap(pts, reverse)
    assert shell.outward(start) > 1e-6


def lathe(shell, profile, centre=(0.0, AXIS_Y), segments=32, closed_loop=False):
    """profile: (radius, z) points revolved round the line x = centre[0], y = centre[1] along Z."""
    start = len(shell.tris)
    rings = []
    for j, (r, z) in enumerate(profile):
        ring = []
        for k in range(segments):
            t = 2 * math.pi * k / segments
            ring.append(shell.vert((centre[0] + r * math.cos(t), centre[1] + r * math.sin(t), z), (k / segments, j / max(len(profile) - 1, 1))))
        rings.append(ring)
    if closed_loop:
        rings.append(rings[0])
    shell.quad_strip(rings)
    assert shell.outward(start) > 1e-6


def build():
    parts = {}

    grip = Shell()  # leans back 20 degrees, wider front to back than side to side
    loft(grip, [((0, 0.05, 0.62), 0.36, 0.56), ((0, -0.35, 0.72), 0.38, 0.6), ((0, -0.75, 0.84), 0.36, 0.56), ((0, -1.05, 0.93), 0.32, 0.5)], ref=(0, 0, 1), n=3.2)
    # trigger guard: a loop from under the body down and back to the front of the grip
    guard = [(0, 0.04, 0.0), (0, -0.2, -0.02), (0, -0.4, 0.12), (0, -0.44, 0.32), (0, -0.36, 0.48)]
    loft(grip, [(p, 0.12, 0.06, (1, 0, 0)) for p in guard], ref=(1, 0, 0), n=3)
    loft(grip, [((0, 0.02, 0.3), 0.08, 0.07, (1, 0, 0)), ((0, -0.12, 0.24), 0.08, 0.07, (1, 0, 0)), ((0, -0.24, 0.28), 0.07, 0.06, (1, 0, 0))], ref=(1, 0, 0), n=3)  # trigger
    parts["Grip"] = grip

    body = Shell()  # main housing, tapering to the barrel at the front
    secs = [(1.3, 0.46, 0.5), (1.18, 0.64, 0.7), (0.7, 0.72, 0.8), (0.0, 0.74, 0.82), (-0.55, 0.66, 0.7), (-0.88, 0.5, 0.52)]
    loft(body, [((0, AXIS_Y, z), w, h) for z, w, h in secs], n=4.5)
    parts["Body"] = body

    shroud = Shell()  # raised spine on top of the body
    loft(shroud, [((0, 0.84, 1.0), 0.34, 0.16), ((0, 0.9, 0.6), 0.5, 0.26), ((0, 0.9, -0.3), 0.5, 0.26), ((0, 0.83, -0.7), 0.3, 0.14)], n=2.6)
    parts["Shroud"] = shroud

    barrel = Shell()
    lathe(barrel, [(0.0, -0.8), (0.27, -0.8), (0.25, -0.9), (0.2, -1.0), (0.2, -1.9), (0.24, -1.95), (0.24, -2.06), (0.17, -2.1), (0.0, -2.1)])
    parts["Barrel"] = barrel

    rings = Shell()
    for zc in (-1.15, -1.4, -1.65):
        lathe(rings, [(0.205, zc + 0.05), (0.3, zc + 0.04), (0.31, zc), (0.3, zc - 0.04), (0.205, zc - 0.05)], closed_loop=True)
    parts["Rings"] = rings

    prongs = Shell()  # three claws round the muzzle, at 120 degrees
    for deg in (90, 210, 330):
        a = math.radians(deg)
        radial = (math.cos(a), math.sin(a), 0)
        path = [(0.2, -1.92, 0.12), (0.33, -2.12, 0.12), (0.38, -2.32, 0.1), (0.33, -2.52, 0.08), (0.24, -2.66, 0.05)]
        loft(prongs, [((r * radial[0], AXIS_Y + r * radial[1], z), w, w * 1.3, radial) for r, z, w in path], n=2.4)
    parts["Prongs"] = prongs

    core = Shell()  # the glowing orb between the prongs and two glow strips on the body sides
    steps = 10
    lathe(core, [(0.0 if j in (0, steps) else 0.16 * math.sin(math.pi * j / steps), -2.38 + 0.16 * math.cos(math.pi * j / steps)) for j in range(steps + 1)], segments=24)
    for x in (-0.372, 0.372):
        loft(core, [((x, AXIS_Y, 0.55), 0.035, 0.12, (1, 0, 0)), ((x, AXIS_Y, -0.45), 0.035, 0.12, (1, 0, 0))], ref=(0, 1, 0), n=8)
    parts["Core"] = core

    sight = Shell()
    loft(sight, [((0, 1.06, 0.25), 0.1, 0.1), ((0, 1.06, -0.35), 0.1, 0.1)], n=8)
    loft(sight, [((0, 1.12, -0.3), 0.04, 0.1), ((0, 1.12, -0.36), 0.04, 0.1)], n=8)
    parts["Sight"] = sight

    vents = Shell()  # cooling fins on both sides at the back
    for x in (-0.37, 0.37):
        for z in (0.72, 0.84, 0.96, 1.08):
            loft(vents, [((x * 1.07, AXIS_Y, z + 0.025), 0.06, 0.5), ((x * 1.07, AXIS_Y, z - 0.025), 0.06, 0.5)], n=8)
    parts["Vents"] = vents
    return parts


COLOURS = {"Grip": (0.16, 0.15, 0.2), "Body": (0.85, 0.84, 0.8), "Barrel": (0.3, 0.3, 0.33), "Shroud": (0.2, 0.2, 0.24),
           "Prongs": (0.88, 0.48, 0.18), "Core": (0.95, 0.71, 0.23), "Rings": (0.88, 0.48, 0.18), "Sight": (0.1, 0.1, 0.1), "Vents": (0.25, 0.25, 0.28)}


def write(parts):
    os.makedirs(OUT, exist_ok=True)
    obj = ["# Dusk & Dawn portal gun (PLAN.md M23), made by src/tools/make_gun.py. Studs, -Z forward.", "mtllib portal_gun.mtl"]
    base = 1
    total = 0
    lo, hi = [1e9] * 3, [-1e9] * 3
    for name, shell in parts.items():
        normals = [(0.0, 0.0, 0.0)] * len(shell.v)
        for a, b, c in shell.tris:
            fn = cross(sub(shell.v[b], shell.v[a]), sub(shell.v[c], shell.v[a]))
            for i in (a, b, c):
                normals[i] = add(normals[i], fn)
        # every edge must be walked once each way (by position): no face wound against its neighbours
        seen = {}
        key = lambda i: tuple(round(x, 4) for x in shell.v[i])
        for tri in shell.tris:
            for a, b in ((tri[0], tri[1]), (tri[1], tri[2]), (tri[2], tri[0])):
                if key(a) != key(b):
                    seen[(key(a), key(b))] = seen.get((key(a), key(b)), 0) + 1
        clash = sum(1 for n in seen.values() if n > 1)
        assert clash == 0, (name, clash, "edges walked twice the same way: a face is turned inside out")
        obj += [f"o {name}", f"g {name}", f"usemtl {name}"]
        for p in shell.v:
            obj.append("v %.5f %.5f %.5f" % p)
            lo = [min(lo[i], p[i]) for i in range(3)]
            hi = [max(hi[i], p[i]) for i in range(3)]
        obj += ["vt %.5f %.5f" % uv for uv in shell.uv]
        obj += ["vn %.5f %.5f %.5f" % norm(n) for n in normals]
        for tri in shell.tris:
            assert all(0 <= i < len(shell.v) for i in tri), name
            obj.append("f " + " ".join(f"{base + i}/{base + i}/{base + i}" for i in tri))
        base += len(shell.v)
        total += len(shell.tris)
    open(os.path.join(OUT, "portal_gun.obj"), "w", newline="\n").write("\n".join(obj) + "\n")
    mtl = []
    for name, (r, g, b) in COLOURS.items():
        mtl += [f"newmtl {name}", f"Kd {r} {g} {b}", "Ka 0 0 0", "Ks 0.3 0.3 0.3", "Ns 60", ""]
    open(os.path.join(OUT, "portal_gun.mtl"), "w", newline="\n").write("\n".join(mtl))
    size = [hi[i] - lo[i] for i in range(3)]
    assert len(parts) == 9 and total < 10000, (len(parts), total)
    print(f"[Gun] {len(parts)} objects, {total} triangles, size %.2f x %.2f x %.2f" % tuple(size))
    print("[Gun] bounds", ["%.2f" % x for x in lo], ["%.2f" % x for x in hi])


if __name__ == "__main__":
    write(build())
