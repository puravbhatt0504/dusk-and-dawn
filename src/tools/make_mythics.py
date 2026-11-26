"""M33: the six Mythic gun meshes, assets/models/mythic_<key>.obj (+ .mtl), and
assets/models/mythic_props.json (each object's colour, material, transparency and motion), and
src/tools/InstallSkinMeshes.luau (run once in Studio after the 3D import).
Usage: python -I src/tools/make_mythics.py

Drawn from the approved mockup outlines (design/cosmetics/mockup-src/skins.py, "Mythic v3") in
its units: 80 px to a stud, x forward, y down, s sideways. A point (x, y, s) lands in the gun's
Handle space at (s / 80, (grip.y - y) / 80, (grip.x - x) / 80), as Shared.skinPoint does, so the
muzzle is -Z and the origin is the grip. Outlines are extruded with a rounded bevel, round parts
are lathed, crystals are faceted, and fine gold work is tubes along paths. One OBJ object per
colour and motion; markers `Origin` (the grip) and `Muzzle` let the installer place each part.
"""
import json
import math
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import shapely  # noqa: E402
from shapely.geometry import LineString, Polygon, box  # noqa: E402
from shapely.geometry.polygon import orient  # noqa: E402
from make_gun import Shell, add, cross, dot, mul, norm, sub  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "assets", "models")
PX = 80.0
MAX_TRIS = 10000  # per object
MAX_REACH = 4.5  # studs from the Handle
X_AX, Y_AX, S_AX = (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)


class Gun:
    def __init__(self, gid, key, grip, muzzle):
        self.id, self.key, self.grip, self.muzzle = gid, key, grip, muzzle
        self.objects = {}

    def mat(self, name, colour, material, transparency=0.0, anim=None, smooth=50):
        self.objects[name] = dict(shell=Shell(), colour=colour, material=material, transparency=transparency, anim=anim, smooth=smooth)

    def sh(self, name):
        return self.objects[name]["shell"]

    def P(self, p):
        x, y, s = p
        return (s / PX, (self.grip[1] - y) / PX, (self.grip[0] - x) / PX)


def frange(a, b, step):
    n = max(1, int(round((b - a) / step)))
    return [a + (b - a) * k / n for k in range(n + 1)]


def lerp(table, x):
    """Piecewise-linear lookup in [(x, value), ...]."""
    for (x0, v0), (x1, v1) in zip(table, table[1:]):
        if x <= x1:
            return v0 + (v1 - v0) * (x - x0) / (x1 - x0)
    return table[-1][1]


# ---------------- outlines ----------------
def path_rings(d, steps=6):
    """Absolute M L H V Q C Z paths -> rings of (x, y), the closing point dropped."""
    toks = re.findall(r"[A-Za-z]|-?\d*\.?\d+", d)
    rings, ring, x, y, cmd, i = [], [], 0.0, 0.0, None, 0

    def num():
        nonlocal i
        i += 1
        return float(toks[i - 1])

    while i < len(toks):
        if toks[i].isalpha():
            cmd = toks[i]
            i += 1
            if cmd == "Z":
                rings.append(ring)
                ring = []
                continue
        if cmd == "M":
            if ring:
                rings.append(ring)
            x, y = num(), num()
            ring = [(x, y)]
            cmd = "L"
        elif cmd == "L":
            x, y = num(), num()
            ring.append((x, y))
        elif cmd == "H":
            x = num()
            ring.append((x, y))
        elif cmd == "V":
            y = num()
            ring.append((x, y))
        elif cmd == "Q":
            cx, cy, ex, ey = num(), num(), num(), num()
            for k in range(1, steps + 1):
                t = k / steps
                ring.append(((1 - t) ** 2 * x + 2 * (1 - t) * t * cx + t * t * ex, (1 - t) ** 2 * y + 2 * (1 - t) * t * cy + t * t * ey))
            x, y = ex, ey
        elif cmd == "C":
            c1x, c1y, c2x, c2y, ex, ey = (num() for _ in range(6))
            for k in range(1, 2 * steps + 1):
                t = k / (2 * steps)
                u = 1 - t
                ring.append((u ** 3 * x + 3 * u * u * t * c1x + 3 * u * t * t * c2x + t ** 3 * ex, u ** 3 * y + 3 * u * u * t * c1y + 3 * u * t * t * c2y + t ** 3 * ey))
            x, y = ex, ey
        else:
            raise ValueError(f"path command {cmd} in {d}")
    if ring:
        rings.append(ring)
    clean = []
    for r in rings:
        out = []
        for p in r:
            if not out or abs(p[0] - out[-1][0]) + abs(p[1] - out[-1][1]) > 1e-6:
                out.append(p)
        if len(out) > 2 and abs(out[0][0] - out[-1][0]) + abs(out[0][1] - out[-1][1]) < 1e-6:
            out.pop()
        clean.append(out)
    return clean


def outline(d):
    rings = path_rings(d)
    poly = Polygon(rings[0], rings[1:])
    assert poly.is_valid, d
    return orient(poly, 1.0)


def rect(x, y, w, h):
    return box(x, y, x + w, y + h)


def inset_ring(pts, d):
    """Each corner moved d into the material (on the left of every edge once oriented)."""
    out, n = [], len(pts)
    for k in range(n):
        (ax, ay), (bx, by), (cx, cy) = pts[k - 1], pts[k], pts[(k + 1) % n]
        l1, l2 = math.hypot(bx - ax, by - ay), math.hypot(cx - bx, cy - by)
        n1 = (-(by - ay) / l1, (bx - ax) / l1)
        n2 = (-(cy - by) / l2, (cx - bx) / l2)
        mx, my = n1[0] + n2[0], n1[1] + n2[1]
        ml = math.hypot(mx, my)
        if ml < 1e-9:
            mx, my, c = n1[0], n1[1], 1.0
        else:
            mx, my = mx / ml, my / ml
            c = max(mx * n1[0] + my * n1[1], 0.35)
        out.append((bx + mx * d / c, by + my * d / c))
    return out


def xfm(xf, p):
    return xf(*p) if xf else p


# ---------------- shapes ----------------
def fan(sh, centre, ring):
    for k in range(len(ring)):
        tri = (centre, ring[k], ring[(k + 1) % len(ring)])
        if len({sh.v[i] for i in tri}) == 3:
            sh.tris.append(tri)


def slab(g, name, shape, thick, bevel, side=0.0, steps=3, xf=None):
    """An outline (path or shapely Polygon) extruded `thick` across, edges rounded by `bevel`."""
    poly = outline(shape) if isinstance(shape, str) else orient(shape, 1.0)
    sh = g.sh(name)
    half = thick / 2
    bevel = min(bevel, half)
    if bevel > 0:
        angles = [math.pi / 2 * k / steps for k in range(steps + 1)]
        prof = [(bevel * (1 - math.cos(a)), -(half - bevel + bevel * math.sin(a))) for a in reversed(angles)]
        prof += [(bevel * (1 - math.cos(a)), half - bevel + bevel * math.sin(a)) for a in angles]
    else:
        prof = [(0.0, -half), (0.0, half)]
    rings = [list(poly.exterior.coords)[:-1]] + [list(r.coords)[:-1] for r in poly.interiors]
    for ring in rings:
        layers = [[sh.vert(g.P(xfm(xf, (x, y, side + z))), (0.0, 0.0)) for x, y in inset_ring(ring, inset)] for inset, z in prof]
        sh.quad_strip(layers)
    cap = Polygon(inset_ring(rings[0], bevel), [inset_ring(r, bevel) for r in rings[1:]])
    assert cap.is_valid, ("bevel too big for the outline", g.id, name)
    tris = shapely.constrained_delaunay_triangles(cap)
    for z in (-half, half):
        idx = {}
        for t in tris.geoms:
            ids = []
            for x, y in list(t.exterior.coords)[:3]:
                if (x, y) not in idx:
                    idx[(x, y)] = sh.vert(g.P(xfm(xf, (x, y, side + z))), (0.0, 0.0))
                ids.append(idx[(x, y)])
            sh.tris.append(tuple(ids))


def basis(axis):
    a = norm(axis)
    t = (1.0, 0.0, 0.0) if abs(a[0]) < 0.9 else (0.0, 1.0, 0.0)
    u = norm(cross(a, t))
    return a, u, cross(a, u)


def revolve(g, name, profile, centre, axis, seg=32, loop=False):
    """profile: (radius, along) in px, turned round the line through `centre` along `axis`."""
    sh = g.sh(name)
    a, u, v = basis(axis)
    rings = []
    for r, t in profile:
        ring = []
        for k in range(seg):
            th = 2 * math.pi * k / seg
            p = add(add(centre, mul(a, t)), add(mul(u, r * math.cos(th)), mul(v, r * math.sin(th))))
            ring.append(sh.vert(g.P(p), (0.0, 0.0)))
        rings.append(ring)
    if loop:
        rings.append(rings[0])
    sh.quad_strip(rings)


def revolve_x(g, name, profile, cy, side=0.0, seg=32, loop=False):
    revolve(g, name, profile, (0.0, cy, side), X_AX, seg, loop)


def ring_profile(r_in, r_out, a0, a1, round_=0.6):
    """A band from radius r_in to r_out and along a0..a1, its outer edges rounded (closed loop)."""
    e = min(round_, (a1 - a0) / 3, (r_out - r_in) / 3)
    return [(r_in, a0), (r_out - e, a0), (r_out, a0 + e), (r_out, a1 - e), (r_out - e, a1), (r_in, a1)]


def torus(g, name, centre, axis, R, r, seg=48, minor=10):
    revolve(g, name, [(R + r * math.cos(2 * math.pi * k / minor), r * math.sin(2 * math.pi * k / minor)) for k in range(minor)], centre, axis, seg, loop=True)


def ball(g, name, c, r, seg=20):
    revolve(g, name, [(r * math.sin(math.pi * k / 10), -r * math.cos(math.pi * k / 10)) for k in range(11)], c, X_AX, seg)


def tube(g, name, path, radius, around=10):
    """A round tube along a px path; `radius` a number or one per point (0 closes it to a point)."""
    sh = g.sh(name)
    pts = [g.P(p) for p in path]
    n = len(pts)
    radii = list(radius) if isinstance(radius, (list, tuple)) else [radius] * n
    tang = [norm(sub(pts[min(i + 1, n - 1)], pts[max(i - 1, 0)])) for i in range(n)]
    ref = (1.0, 0.0, 0.0) if abs(tang[0][0]) < 0.9 else (0.0, 1.0, 0.0)
    nrm = norm(cross(tang[0], ref))
    rings = []
    for i in range(n):
        nrm = norm(sub(nrm, mul(tang[i], dot(nrm, tang[i]))))  # carried along without twisting
        bi = cross(tang[i], nrm)
        r = radii[i] / PX
        rings.append([sh.vert(add(pts[i], add(mul(nrm, r * math.cos(2 * math.pi * k / around)), mul(bi, r * math.sin(2 * math.pi * k / around)))), (0.0, 0.0)) for k in range(around)])
    sh.quad_strip(rings, closed=True)
    fan(sh, sh.vert(pts[0], (0.0, 0.0)), rings[0])
    fan(sh, sh.vert(pts[-1], (0.0, 0.0)), rings[-1])


def taper(n, r0, r1):
    return [r0 + (r1 - r0) * k / (n - 1) for k in range(n)]


def gem(g, name, outline_pts, depth, side=0.0, xf=None):
    """A bipyramid: the outline at `side`, two apexes `depth` off it (stars, shards)."""
    sh = g.sh(name)
    cx = sum(p[0] for p in outline_pts) / len(outline_pts)
    cy = sum(p[1] for p in outline_pts) / len(outline_pts)
    ring = [sh.vert(g.P(xfm(xf, (x, y, side))), (0.0, 0.0)) for x, y in outline_pts]
    for d in (depth, -depth):
        fan(sh, sh.vert(g.P(xfm(xf, (cx, cy, side + d))), (0.0, 0.0)), ring)


def facet(g, name, rim, inner, tris, edge, scale=1.0):
    """A cut crystal: `rim` {key: (x, y)} in ring order at s = +-edge, `inner` {key: (x, y, depth)},
    `tris` the facets ("ABP BCQ ...") on each side, the two sides joined by a band. `scale`
    shrinks it toward its middle (for the glowing core inside)."""
    sh = g.sh(name)
    cx = sum(p[0] for p in rim.values()) / len(rim)
    cy = sum(p[1] for p in rim.values()) / len(rim)
    band = []
    for sign in (1, -1):
        idx = {}
        for k, (x, y) in rim.items():
            idx[k] = sh.vert(g.P((cx + (x - cx) * scale, cy + (y - cy) * scale, sign * edge * scale)), (0.0, 0.0))
        for k, (x, y, d) in inner.items():
            idx[k] = sh.vert(g.P((cx + (x - cx) * scale, cy + (y - cy) * scale, sign * d * scale)), (0.0, 0.0))
        for t in tris.split():
            sh.tris.append(tuple(idx[c] for c in t))
        band.append([idx[k] for k in rim])
    sh.quad_strip(band, closed=True)


def star4(cx, cy, R, r, rot=0.0):
    pts = []
    for i in range(8):
        a = math.radians(rot + i * 45 - 90)
        rr = R if i % 2 == 0 else r
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    return pts


def marker(g, name, x, y):
    g.mat(name, "FFFFFF", "SmoothPlastic")
    slab(g, name, rect(x - 4, y - 4, 8, 8), 8, 0)


# ---------------- the six guns ----------------
def crown():
    g = Gun("GunCrown", "crown", (101, 150), (340, 62))
    g.mat("Lacquer", "1B1712", "Metal")
    g.mat("Grip", "221B14", "SmoothPlastic")
    g.mat("Gold", "FFC21A", "Metal")
    g.mat("Seam", "FFD24A", "Neon")
    g.mat("Ruby", "FF2E4D", "Neon")
    float_ = dict(pivot=(85, -6), spin=(0, 60, 0), bob=(0, 0.06, 0))
    g.mat("Crown", "FFD24A", "Metal", anim=float_)
    g.mat("CrownGems", "FF2E4D", "Neon", anim=float_)

    slab(g, "Lacquer", "M44 34H300L326 40L334 52V80H44L36 72V42Z", 22, 4)  # slide
    slab(g, "Lacquer", "M28 40L44 36V58L32 56Z", 10, 2)  # hammer
    slab(g, "Lacquer", "M172 104Q166 116 172 126L177 126Q173 115 178 104Z", 6, 1.2)  # trigger
    panel = outline("M100 110H142L128 190H66Z")
    slab(g, "Grip", "M92 98H152L134 196Q132 204 122 204H58Q48 204 50 194L72 106Z", 26, 5)
    slab(g, "Lacquer", panel, 28, 1)
    slab(g, "Gold", Polygon(panel.buffer(2.4, join_style="mitre").exterior.coords, [panel.exterior.coords]), 28.8, 0.5)  # panel rim
    slab(g, "Gold", "M60 28H318V34H60Z", 12, 2)  # top rail
    slab(g, "Gold", "M306 18H316L320 28H304Z", 6, 1.5)  # front sight
    slab(g, "Gold", "M50 18H66V28H48Z", 12, 2)  # rear sight
    slab(g, "Gold", "M86 80H316V94L302 102H206L200 98H150L124 104H92Z", 20, 3)  # frame
    slab(g, "Gold", "M150 98H202Q208 98 206 106L200 130Q198 138 188 138H160Q146 138 146 126ZM158 104H194L189 124Q187 130 181 130H165Q156 130 156 122Z", 12, 2.5)  # guard
    for k in range(6):  # slide serrations
        slab(g, "Gold", rect(55 + 6 * k, 44, 1.8, 30), 23.4, 0.5)
    port = rect(190, 45, 56, 13)
    slab(g, "Gold", Polygon(port.buffer(1.6, join_style="mitre").exterior.coords, [port.exterior.coords]), 22.8, 0.4)
    for sign in (1, -1):
        revolve(g, "Gold", [(0, 15.6 * sign), (11, 15.6 * sign), (12, 16.3 * sign), (14.6, 16.3 * sign), (15.4, 15.4 * sign), (15.4, 13.6 * sign), (0, 13.6 * sign)], (110, 150, 0), S_AX)  # medallion
        slab(g, "Gold", "M101 155L99 143L105 148L110 139L115 148L121 143L119 155Z", 1.4, 0.3, side=16.0 * sign)  # its crown
        ball(g, "Ruby", (110, 158.5, 16.0 * sign), 2.2)
        # gold arabesque on the slide: a vine with curls, before and after the port
        s = (11.2) * sign
        for x0, halves in ((92, 4), (250, 3)):
            period = 24
            tube(g, "Gold", [(x, 60 - 6 * math.sin(math.pi * (x - x0) / period), s) for x in frange(x0, x0 + period * halves, 2)], 0.9, around=8)
            for k in range(halves):
                xp, up = x0 + period * (k + 0.5), (-1 if k % 2 == 0 else 1)
                yp = 60 + 6 * up
                cy_ = yp + 4.5 * up
                th0 = math.atan2(yp - cy_, 0.0)
                turn = 1 if k % 2 == 0 else -1
                pts = []
                for j in range(19):
                    t = j / 18
                    r = 4.5 * (1 - 0.72 * t)
                    th = th0 + turn * 2 * math.pi * 1.25 * t
                    pts.append((xp + r * math.cos(th), cy_ + r * math.sin(th), s))
                tube(g, "Gold", pts, taper(len(pts), 0.9, 0.35), around=8)
    slab(g, "Seam", rect(44, 78.6, 290, 1.8), 22.6, 0.3)  # the glowing seam
    revolve_x(g, "Gold", ring_profile(6, 10.2, 333.8, 339), 62, loop=True)  # muzzle crown
    revolve_x(g, "Seam", [(0, 333), (6, 333), (6, 338.6), (0, 338.6)], 62)  # lit bore
    # the floating crown: a band, five pointed arches with pearls, gems between them
    revolve(g, "Crown", ring_profile(18.5, 22.3, 2, 10, 0.8), (85, 0, 0), Y_AX, seg=40, loop=True)
    for k in range(5):
        a = 2 * math.pi * k / 5 + math.pi / 10
        def xf(u, y, w, a=a):
            return (85 + (21 + w) * math.cos(a) - u * math.sin(a), y, (21 + w) * math.sin(a) + u * math.cos(a))
        slab(g, "Crown", "M-7.5 3L-4 -6L0 -18L4 -6L7.5 3Z", 2.4, 0.6, xf=xf)
        ball(g, "Crown", xf(0, -19.5, 0), 2.2, seg=12)
        b = a + math.pi / 5
        ball(g, "CrownGems", (85 + 22.4 * math.cos(b), 6, 22.4 * math.sin(b)), 2.4, seg=12)
    return g


def starforged():
    g = Gun("GunStarforged", "starforged", (87, 100), (358, 100))
    g.mat("Navy", "1C3A7E", "SmoothPlastic")
    g.mat("Gold", "FFC21A", "Metal")
    g.mat("Orb", "4B8BFF", "Neon")
    g.mat("Glow", "8FD0FF", "Neon")
    star = dict(pivot=(358, 100), spin=(0, 120, 0))
    g.mat("Star", "FFFFFF", "Neon", anim=star, smooth=1)
    g.mat("StarGold", "FFD24A", "Neon", anim=star, smooth=1)
    g.mat("Orbit", "FFE9A8", "Neon", anim=dict(pivot=(358, 100), spin=(0, -240, 0)))

    shaft = [(127, 9), (160, 8.5), (220, 7), (280, 5), (320, 3.4)]
    revolve_x(g, "Navy", [(0, 44), (10, 44), (12.5, 45.5), (14.5, 50), (15.2, 60), (15, 72), (13.5, 92), (11, 112), (9.4, 126), (9, 129), (0, 129)], 100)  # handle
    revolve_x(g, "Navy", [(0, 127)] + [(r, x) for x, r in shaft] + [(1.5, 328), (0, 331)], 100)  # shaft
    revolve_x(g, "Gold", [(0, 34), (9.5, 34), (10.5, 35.5), (9, 46.5), (0, 46.5)], 100)  # collar
    for x0, x1, r in ((62, 67, 15.9), (96, 99, 14.6), (121, 128, 11)):  # bands
        revolve_x(g, "Gold", ring_profile(r - 1.5, r, x0, x1), 100, loop=True)
    for axis in (X_AX, Y_AX, S_AX):  # the cage round the pommel
        torus(g, "Gold", (24, 100, 0), axis, 16.5, 1.1, seg=40, minor=8)
    for phase, rad in ((0, 1.2), (math.pi, 0.7)):  # the gold spiral
        pts = []
        for x in frange(132, 316, 2):
            r = lerp(shaft, x) + 0.4
            th = (x - 128) / 8 + phase
            pts.append((x, 100 + r * math.cos(th), r * math.sin(th)))
        tube(g, "Gold", pts, rad, around=8)
    for k in range(4):  # claws holding nothing: the star floats ahead
        th = math.pi / 4 + k * math.pi / 2
        path = [(x, 100 + r * math.cos(th), r * math.sin(th)) for x, r in ((315, 3), (323, 6), (330, 9.5), (336, 11))]
        tube(g, "Gold", path, [2.2, 2, 1.6, 0], around=8)
    ball(g, "Orb", (24, 100, 0), 14, seg=28)
    for x, s in ((82, 14.2), (82, -14.2), (110, 12.6), (110, -12.6)):  # constellation studs
        ball(g, "Glow", (x, 100, s), 2.4, seg=12)
    pts = star4(358, 100, 17, 3.6)  # a star in two planes, so it reads from every side
    gem(g, "Star", pts, 4.5)
    gem(g, "Star", [(x, y) for x, y in pts], 4.5, xf=lambda x, y, s: (358 + s, y, x - 358))
    small = star4(358, 100, 9, 2.4, 45)
    gem(g, "StarGold", small, 3.2)
    gem(g, "StarGold", small, 3.2, xf=lambda x, y, s: (358 + s, y, x - 358))
    for k in range(4):
        a = k * math.pi / 2
        ball(g, "Orbit", (358 + 28 * math.cos(a), 100, 28 * math.sin(a)), 2.4, seg=12)
    return g


PZ_REAR = dict(A=(30, 60), B=(60, 48), C=(150, 52), D=(156, 80), E=(150, 110), F=(60, 112), G=(26, 92))
PZ_FRONT = dict(H=(190, 60), I=(300, 64), J=(338, 79), K=(300, 96), L=(190, 98), M=(182, 80))
PZ_GRIP = dict(N=(70, 112), O=(122, 110), T=(104, 196), U=(56, 192))


def prism():
    g = Gun("GunPrism", "prism", (88, 152), (338, 79))
    g.mat("Spine", "D8E0EA", "Metal")
    g.mat("Crystal", "8ED4FF", "Glass", transparency=0.3, smooth=1)  # Ice blue (owner, 26 Nov 2026)
    g.mat("CoreRear", "FFB89A", "Neon", transparency=0.2, smooth=1)
    spectrum = ["FF4D4D", "FF9A2A", "FFE066", "3EFFB0", "5CE1E6", "4B9BFF"]
    for k, c in enumerate(spectrum):
        g.mat(f"Spec{k + 1}", c, "Neon")
    float_ = dict(pivot=(168, 82), spin=(0, 90, 0), bob=(0, 0.05, 0))
    g.mat("Prism", "CDEBFF", "Glass", transparency=0.1, anim=float_, smooth=1)
    g.mat("PrismCore", "FFE08A", "Neon", anim=float_, smooth=1)
    g.mat("Beam", "FFFFFF", "Neon")

    slab(g, "Spine", "M40 42H300L310 48L300 52H40Z", 10, 2)
    rear = (PZ_REAR, dict(P=(90, 78, 22), Q=(126, 72, 19)), "ABP BCQ BQP CDQ DEQ QEP EFP FGP GAP", 6)
    front = (PZ_FRONT, dict(R=(240, 76, 15), S=(290, 80, 11)), "HIR IJS ISR JKS KLR KRS LMR MHR", 4)
    grip = (PZ_GRIP, dict(V=(88, 150, 15)), "NOV OTV TUV UNV", 6)
    for spec in (rear, front, grip):
        facet(g, "Crystal", *spec)
    facet(g, "CoreRear", *rear, scale=0.55)
    facet(g, "CoreRear", *grip, scale=0.5)
    inside = Polygon(list(PZ_FRONT.values())).buffer(-4)
    for k in range(6):  # the spectrum split down the barrel
        strip = Polygon([(182, 80), (338, 68 + 4 * k), (338, 72 + 4 * k)]).intersection(inside)
        if strip.geom_type != "Polygon":
            strip = max(strip.geoms, key=lambda p: p.area)
        slab(g, f"Spec{k + 1}", strip, 4, 0)
    slab(g, "Prism", "M168 58L188 96H148Z", 26, 1.5)  # the floating prism
    slab(g, "PrismCore", "M168 67L180 90H156Z", 12, 1)
    revolve_x(g, "Beam", [(0, 136), (1.3, 136), (1.3, 162), (0, 162)], 79, seg=12)
    ball(g, "Beam", (340, 79, 0), 4, seg=16)
    return g


def void():
    g = Gun("GunVoid", "void", (82, 154), (352, 78))
    back, front = dict(bob=(0, 0, 0.04)), dict(bob=(0, 0, -0.04))
    for name, anim in (("Rear", back), ("Front", front)):
        g.mat("Plate" + name, "1A1418", "Metal", anim=anim)
        g.mat("Light" + name, "FF2E4D", "Neon", anim=anim)
    g.mat("Grip", "1A1418", "Metal")
    g.mat("LightGrip", "FF2E4D", "Neon")
    g.mat("ArcUp", "1A1418", "Metal", anim=dict(bob=(0, 0.04, 0)))
    g.mat("ArcDown", "1A1418", "Metal", anim=dict(bob=(0, -0.04, 0)))
    g.mat("Hole", "000000", "Neon")
    g.mat("Disc", "FF2E4D", "Neon", transparency=0.15)
    g.mat("DiscHot", "FFB020", "Neon")
    g.mat("Sparks", "FFB020", "Neon", anim=dict(pivot=(170, 80), spin=(0, 200, 0)))

    def rim(name, d, thick):
        slab(g, name, LineString(path_rings(d)[0]).buffer(1.4, cap_style="flat", join_style="mitre"), thick, 0.4)

    slab(g, "PlateRear", "M30 56L60 44H132L140 60V100L132 112H64L34 102Z", 30, 4.5)
    slab(g, "Grip", "M64 112H118L100 196H46Z", 26, 4)
    slab(g, "PlateFront", "M204 58L214 50H300L330 66V92L300 104H214L204 98Z", 28, 4.5)
    slab(g, "PlateFront", "M296 52L358 56L340 68L300 64Z", 18, 2.5)  # prongs
    slab(g, "PlateFront", "M296 104L358 100L340 88L300 92Z", 18, 2.5)
    slab(g, "ArcUp", "M118 40Q170 6 222 40L214 48Q170 20 126 48Z", 22, 3)
    slab(g, "ArcDown", "M126 118Q170 140 214 118L218 126Q170 152 122 126Z", 22, 3)
    for sign in (1, -1):  # red light lines on both faces
        for d in ("M48 62H96L104 70H124", "M48 98H92L100 90H124"):
            tube(g, "LightRear", [(x, y, 15.2 * sign) for x, y in path_rings(d)[0]], 1.1, around=8)
        for d in ("M220 62H256L264 70H296", "M220 96H250L258 88H296"):
            tube(g, "LightFront", [(x, y, 14.2 * sign) for x, y in path_rings(d)[0]], 1.1, around=8)
        tube(g, "LightGrip", [(x, y, 13.2 * sign) for x, y in path_rings("M70 120L64 160L70 176")[0]], 1.1, around=8)
    rim("LightRear", "M132 46L140 60V100L132 112", 27)  # lit edges facing the hole
    rim("LightFront", "M214 50L204 58V98L214 104", 25)
    ball(g, "LightFront", (342, 78, 0), 5, seg=16)
    ball(g, "Hole", (170, 80, 0), 20, seg=28)
    tilt = math.radians(12)
    axis = (-math.sin(tilt), -math.cos(tilt), 0.0)
    revolve(g, "Disc", [(24, -1.2), (50, -0.5), (50, 0.5), (24, 1.2)], (170, 80, 0), axis, seg=48, loop=True)  # accretion disc
    torus(g, "DiscHot", (170, 80, 0), axis, 22.5, 1.8, seg=40, minor=8)
    for k in range(4):
        a = k * math.pi / 2
        ball(g, "Sparks", (170 + 40 * math.cos(a), 80, 40 * math.sin(a)), 2, seg=10)
    return g


def solar():
    g = Gun("GunSolarFlare", "solar", (88, 150), (350, 76))
    g.mat("Ceramic", "F3EEE6", "SmoothPlastic")
    g.mat("Enamel", "FF7A1A", "SmoothPlastic")
    g.mat("Gold", "FFC21A", "Metal")
    g.mat("Fins", "2A1A10", "SmoothPlastic")
    g.mat("FinGlow", "FF8A1F", "Neon")
    g.mat("Sun", "FFB020", "Neon")
    g.mat("Flare", "FFF2B0", "Neon", transparency=0.1)
    g.mat("Gyro", "FFD24A", "Metal", anim=dict(pivot=(112, 74), spin=(0, 90, 0)))
    g.mat("GyroGlow", "FFE9A8", "Neon", anim=dict(pivot=(112, 74), spin=(0, -60, 0)))

    body = outline("M30 62Q34 46 52 44H200L232 54V98L200 108H52Q34 106 30 92Z")
    slab(g, "Ceramic", body, 34, 6)
    slab(g, "Enamel", body.intersection(box(20, 89, 240, 120)), 34.8, 1.5)  # enamel underside
    slab(g, "Gold", body.intersection(rect(20, 87.4, 230, 1.6)), 35.2, 0.4)  # pinstripe
    revolve_x(g, "Ceramic", [(0, 228), (25, 228), (26, 230), (26, 236), (22, 239), (22, 318), (24, 320), (24, 334), (21, 337), (0, 337)], 76)  # barrel
    revolve_x(g, "Enamel", ring_profile(23, 25.4, 322.5, 332.5), 76, loop=True)  # muzzle cuff
    revolve_x(g, "Sun", [(0, 336), (12, 336), (12, 338), (0, 338)], 76)  # lit bore
    for x in range(244, 316, 12):  # heat fins with glowing rims
        revolve_x(g, "Fins", [(21, x), (30.5, x + 0.6), (30.5, x + 6.4), (21, x + 7)], 76, loop=True)
        revolve_x(g, "FinGlow", [(21, x + 2.6), (31.6, x + 2.8), (31.6, x + 4.2), (21, x + 4.4)], 76, loop=True)
    grip = outline("M60 106H122L106 196H48Z")
    slab(g, "Ceramic", grip, 28, 5)
    slab(g, "Enamel", "M70 116H114L102 186H60Z", 28.8, 1)
    slab(g, "Gold", "M138 44L148 30H212L222 44Z", 14, 3)  # top fin
    ball(g, "Sun", (112, 74, 0), 20.5, seg=32)
    inner = body.buffer(-7)
    for sign in (1, -1):
        revolve(g, "Gold", [(20.6, 16.4 * sign), (26.5, 16.4 * sign), (27.6, 17.6 * sign), (27.6, 18.8 * sign), (26.4, 19.8 * sign), (21.2, 19.8 * sign), (20.6, 19 * sign)], (112, 74, 0), S_AX, seg=40, loop=True)  # bezel
    for k in range(24):  # engraved rays round the window
        a = 2 * math.pi * k / 24
        r2 = 34 if k % 2 == 0 else 31.5
        ca, sa = math.cos(a), math.sin(a)
        ray = Polygon([(112 + 29.5 * ca - 1.1 * sa, 74 + 29.5 * sa + 1.1 * ca), (112 + r2 * ca, 74 + r2 * sa), (112 + 29.5 * ca + 1.1 * sa, 74 + 29.5 * sa - 1.1 * ca)])
        if ray.within(inner):
            slab(g, "Gold", ray, 34.9, 0.25)
    for k in range(3):  # muzzle claws
        th = math.pi / 2 + k * 2 * math.pi / 3
        tube(g, "Gold", [(x, 76 + r * math.cos(th), r * math.sin(th)) for x, r in ((330, 20), (340, 24), (348, 22), (354, 17))], [3, 2.6, 2, 0], around=8)
    for d, s in (("M96 50C92 24 124 22 122 48", 7), ("M118 52C122 34 144 34 140 56", -7)):  # plasma loops
        pts = path_rings(d, steps=8)[0]
        tube(g, "Flare", [(x, y, s) for x, y in pts], [1.2] + [2.2] * (len(pts) - 2) + [1.2], around=10)
    torus(g, "Gyro", (112, 74, 0), S_AX, 33, 1.6, seg=56, minor=8)
    torus(g, "GyroGlow", (112, 74, 0), X_AX, 37.5, 1.1, seg=56, minor=8)
    return g


def eclipse():
    g = Gun("GunEclipse", "eclipse", (97, 140), (346, 77))
    g.mat("Blade", "141414", "Metal", smooth=20)
    g.mat("Gold", "FFC21A", "Metal")
    g.mat("Edge", "FFD24A", "Neon")
    g.mat("Moon", "000000", "Neon")
    corona = dict(pivot=(346, 77), spin=(0, 0, 40))
    g.mat("Corona", "FFC21A", "Neon", anim=corona)
    g.mat("Flash", "FFFFFF", "Neon", anim=corona)
    g.mat("Halo", "FFC21A", "Neon", transparency=0.8)
    for k in range(3):
        g.mat(f"Shard{k + 1}", "FFD24A", "Neon", anim=dict(spin=(0, 60, 0), bob=(0, 0.05, 0), phase=2 * (k + 1)), smooth=1)

    # the blade: a diamond section lofted along the outline (half heights and half thicknesses)
    blade = [(24, 0.6, 0.6), (60, 19, 6), (250, 23, 7), (302, 13, 4.5), (322, 0.6, 0.6)]
    n = 1.15
    sh = g.sh("Blade")
    rings = []
    for x, hh, hw in blade:
        ring = []
        for k in range(24):
            t = 2 * math.pi * k / 24
            c, s = math.cos(t), math.sin(t)
            ring.append(sh.vert(g.P((x, 77 + math.copysign(abs(s) ** (2 / n), s) * hh, math.copysign(abs(c) ** (2 / n), c) * hw)), (0.0, 0.0)))
        rings.append(ring)
    sh.quad_strip(rings)
    fan(sh, sh.vert(g.P((22, 77, 0)), (0.0, 0.0)), rings[0])
    fan(sh, sh.vert(g.P((324, 77, 0)), (0.0, 0.0)), rings[-1])

    def face(x, y):  # the blade's side surface at (x, y)
        hh = lerp([(b[0], b[1]) for b in blade], x)
        hw = lerp([(b[0], b[2]) for b in blade], x)
        return hw * max(0.0, 1 - abs((y - 77) / hh) ** n) ** (1 / n)

    for sign in (1, -1):
        for y0, up in ((66, -1), (88, 1)):  # gold filigree waves
            pts = []
            for x in frange(70, 238, 2):
                y = y0 + up * 6 * math.sin(math.pi * (x - 70) / 28)
                pts.append((x, y, sign * (face(x, y) + 0.35)))
            tube(g, "Gold", pts, 0.9, around=8)
        tube(g, "Edge", [(x, 77, sign * (face(x, 77) + 0.1)) for x in frange(60, 304, 4)], 1.0, around=8)  # lit ridge
        tube(g, "Gold", [(x, y + 0.4, 4.2 * sign) for x, y in path_rings("M92 58L128 34H204L244 56")[0]], 1.1, around=8)  # spine piping
        for y0 in (122, 142):  # lattice on the grip
            for xa, xb in ((82, 110), (110, 82)):
                tube(g, "Gold", [(xa, y0, 9.15 * sign), (xb, y0 + 16, 9.15 * sign)], 0.7, around=6)
        ball(g, "Blade", (97, 189, 7.2 * sign), 3.2, seg=12)
        ball(g, "Gold", (96, 100, 23.5 * sign), 6, seg=16)  # quillon ends
    slab(g, "Blade", "M92 58L128 34H204L244 56Z", 10, 2)  # spine
    grip = outline("M76 106H118L110 168Q108 174 102 174H82Q76 174 76 168Z")
    slab(g, "Blade", grip, 18, 3.5)
    for y0 in (119, 139, 159):  # gold wraps
        slab(g, "Gold", grip.buffer(0.8).intersection(rect(60, y0, 80, 2.6)), 19.4, 0.6)
    slab(g, "Gold", "M62 94H130L138 106H54Z", 44, 5)  # crossguard
    slab(g, "Gold", "M86 174H108V182H86Z", 18, 2)
    ball(g, "Gold", (97, 189, 0), 8, seg=20)  # pommel
    revolve_x(g, "Moon", [(0, 342), (18, 342.6), (27, 344.6), (27, 346.4), (18, 348.4), (0, 349)], 77, seg=40)
    revolve_x(g, "Halo", [(0, 345.2), (42, 345.6), (42, 346.4), (0, 346.8)], 77, seg=40)
    torus(g, "Corona", (346, 77, 0), X_AX, 34, 2.2, seg=56, minor=8)
    for k in range(20):  # corona rays
        a = 2 * math.pi * k / 20
        r2 = 58 if k % 2 == 0 else 46
        pts = [(346, 77 + r * math.cos(a), r * math.sin(a)) for r in frange(36.5, r2, (r2 - 36.5) / 4)]
        tube(g, "Corona", pts, taper(len(pts), 1.4, 0), around=6)
    a = math.pi / 4
    ball(g, "Flash", (346, 77 - 34 * math.cos(a), 34 * math.sin(a)), 4.5, seg=14)
    for k, x in enumerate((124, 156, 188)):
        gem(g, f"Shard{k + 1}", [(x, 24), (x + 6, 4), (x + 12, 24), (x + 6, 30)], 4)
    return g


# ---------------- checks and output ----------------
def key(sh, i):
    return tuple(round(c, 4) for c in sh.v[i])


def fix_winding(sh):
    """Turns every face of each closed piece the same way round, then the piece outward."""
    tris = [t for t in sh.tris if len({key(sh, i) for i in t}) == 3]
    K = [tuple(key(sh, i) for i in t) for t in tris]
    edges = {}
    for t, (a, b, c) in enumerate(K):
        for u, w in ((a, b), (b, c), (c, a)):
            edges.setdefault(frozenset((u, w)), []).append(t)
    flip = [None] * len(tris)
    out = []
    for seed in range(len(tris)):
        if flip[seed] is not None:
            continue
        flip[seed] = False
        comp, stack = [seed], [seed]
        while stack:
            t = stack.pop()
            a, b, c = K[t]
            if flip[t]:
                b, c = c, b
            for u, w in ((a, b), (b, c), (c, a)):
                for o in edges[frozenset((u, w))]:
                    if flip[o] is None:
                        oa, ob, oc = K[o]
                        flip[o] = (u, w) in ((oa, ob), (ob, oc), (oc, oa))
                        comp.append(o)
                        stack.append(o)
        piece = [(tris[t][0], tris[t][2], tris[t][1]) if flip[t] else tris[t] for t in comp]
        if sum(dot(sh.v[a], cross(sh.v[b], sh.v[c])) for a, b, c in piece) < 0:
            piece = [(a, c, b) for a, b, c in piece]
        out += piece
    sh.tris = out


def check_closed(gid, name, sh):
    """Every edge walked exactly once each way: closed, and no face turned against its neighbours."""
    seen = {}
    for t in sh.tris:
        for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
            e = (key(sh, a), key(sh, b))
            seen[e] = seen.get(e, 0) + 1
    bad = [e for e, n in seen.items() if n != 1 or seen.get((e[1], e[0])) != 1]
    assert not bad, (gid, name, len(bad), "edges not walked once each way")


def write(g, stem=None, header=None):
    stem = stem or f"mythic_{g.key}"
    lines = [header or f"# Dusk & Dawn Mythic {g.id} (PLAN.md M33), made by src/tools/make_mythics.py. Studs, -Z forward, origin at the grip.",
             f"mtllib {stem}.mtl"]
    vb = tb = nb = 1
    total, reach = 0, 0.0
    for name, o in g.objects.items():
        sh = o["shell"]
        fix_winding(sh)
        check_closed(g.id, name, sh)
        assert 0 < len(sh.tris) <= MAX_TRIS, (g.id, name, len(sh.tris))
        used = sorted({i for t in sh.tris for i in t})
        remap = {i: k for k, i in enumerate(used)}
        fn = [cross(sub(sh.v[b], sh.v[a]), sub(sh.v[c], sh.v[a])) for a, b, c in sh.tris]
        un = [norm(n) for n in fn]
        around = {}
        for f, t in enumerate(sh.tris):
            for i in t:
                around.setdefault(key(sh, i), []).append(f)
        limit = math.cos(math.radians(o["smooth"]))
        normals, nidx, uvs, tidx, faces = [], {}, [], {}, []
        for f, t in enumerate(sh.tris):
            corner = []
            axis = max(range(3), key=lambda j: abs(un[f][j]))
            for i in t:
                s = (0.0, 0.0, 0.0)
                for h in around[key(sh, i)]:
                    if dot(un[h], un[f]) >= limit:
                        s = add(s, fn[h])
                nk = tuple(round(c, 4) for c in (norm(s) if dot(s, s) > 0 else un[f]))
                p = sh.v[i]
                uv = (p[2], p[1]) if axis == 0 else (p[0], p[2]) if axis == 1 else (p[0], p[1])
                uk = (round(uv[0] / 2, 4), round(uv[1] / 2, 4))
                if nk not in nidx:
                    nidx[nk] = len(normals)
                    normals.append(nk)
                if uk not in tidx:
                    tidx[uk] = len(uvs)
                    uvs.append(uk)
                corner.append((remap[i], tidx[uk], nidx[nk]))
            faces.append(corner)
        lines += [f"o {name}", f"g {name}", f"usemtl {name}"]
        lines += ["v %.5f %.5f %.5f" % sh.v[i] for i in used]
        lines += ["vt %.4f %.4f" % uv for uv in uvs]
        lines += ["vn %.4f %.4f %.4f" % n for n in normals]
        lines += ["f " + " ".join(f"{vb + v}/{tb + t}/{nb + n}" for v, t, n in c) for c in faces]
        vb, tb, nb = vb + len(used), tb + len(uvs), nb + len(normals)
        total += len(sh.tris)
        reach = max(reach, max(math.sqrt(dot(sh.v[i], sh.v[i])) for i in used))
    assert reach <= MAX_REACH, (g.id, reach)
    open(os.path.join(OUT, f"{stem}.obj"), "w", newline="\n").write("\n".join(lines) + "\n")
    mtl = []
    for name, o in g.objects.items():
        r, gg, b = (int(o["colour"][k:k + 2], 16) / 255 for k in (0, 2, 4))
        mtl += [f"newmtl {name}", f"Kd {r:.3f} {gg:.3f} {b:.3f}", f"d {1 - o['transparency']:.2f}", ""]
    open(os.path.join(OUT, f"{stem}.mtl"), "w", newline="\n").write("\n".join(mtl))
    print(f"[Mythics] {g.id}: {len(g.objects)} objects, {total} triangles, reach {reach:.2f} studs")
    return total


def props(g):
    objects = []
    for name, o in g.objects.items():
        if name in ("Origin", "Muzzle"):
            continue
        anim = o["anim"]
        if anim:
            anim = dict(spin=list(anim.get("spin", (0, 0, 0))), bob=list(anim.get("bob", (0, 0, 0))), phase=anim.get("phase", 0),
                        pivot=list(g.P((anim["pivot"][0], anim["pivot"][1], 0))) if anim.get("pivot") else None)
        objects.append(dict(name=name, colour=o["colour"], material=o["material"], transparency=o["transparency"], anim=anim))
    return dict(key=g.key, muzzle=list(g.P((g.muzzle[0], g.muzzle[1], 0))), objects=objects)


def lua_vec(v):
    return "Vector3.new(%s)" % ", ".join("%.4f" % c for c in v)


INSTALL_HEADER = """-- InstallSkinMeshes (PLAN.md M33), written by src/tools/make_mythics.py: do not edit by hand.
-- After File > Import 3D of assets/models/mythic_<key>.obj (units studs, one Model each, left in
-- Workspace), paste into the Command Bar (Edit mode). Each Model becomes
-- ReplicatedStorage.SkinMeshes.<GunId>: its MeshParts anchored, coloured, with attribute Rest
-- (the CFrame from the Handle, found from the Origin and Muzzle markers, which are then removed)
-- and, for moving pieces, Spin, Bob, Phase and SpinPivot. Prints one [Install] line per gun.
"""


def write_installer(data, script="InstallSkinMeshes", prefix="mythic_", header=INSTALL_HEADER, footer=""):
    """src/tools/<script>.luau: after File > Import 3D of each <prefix><key>.obj (studs, one
    Model each, left in Workspace), it files them as ReplicatedStorage.SkinMeshes.<id>.
    `footer` is Luau run after that (M41's lantern looks)."""
    rows = []
    for gid, d in data.items():
        objs = []
        for o in d["objects"]:
            a = o["anim"]
            anim = "nil" if not a else "{ spin = %s, bob = %s, phase = %s, pivot = %s }" % (
                lua_vec(a["spin"]), lua_vec(a["bob"]), a["phase"], lua_vec(a["pivot"]) if a["pivot"] else "nil")
            objs.append('\t\t\t%s = { colour = "%s", material = "%s", transparency = %s, anim = %s },' % (o["name"], o["colour"], o["material"], o["transparency"], anim))
        rows.append('\t%s = { model = "%s%s", muzzle = %s, parts = {\n%s\n\t\t} },' % (gid, prefix, d["key"], lua_vec(d["muzzle"]), "\n".join(objs)))
    src = header + """local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SPEC = {
%s
}
local store = ReplicatedStorage:FindFirstChild("SkinMeshes") or Instance.new("Folder")
store.Name = "SkinMeshes"
store.Parent = ReplicatedStorage
for gunId, spec in SPEC do
	local model = workspace:FindFirstChild(spec.model, true)
	if not model then
		print("[Install] SkinMeshes " .. gunId .. ": no " .. spec.model .. " in Workspace, skipped")
		continue
	end
	local origin, muzzle = model:FindFirstChild("Origin", true), model:FindFirstChild("Muzzle", true)
	assert(origin and muzzle, gunId .. ": the Origin and Muzzle markers are missing")
	-- the importer may turn the model round (M23 did): pick the turn that puts the muzzle in front
	local fix = CFrame.new()
	if (origin.CFrame:ToObjectSpace(muzzle.CFrame).Position - spec.muzzle).Magnitude > 0.05 then
		fix = CFrame.Angles(0, math.pi, 0)
	end
	local miss = (fix * origin.CFrame:ToObjectSpace(muzzle.CFrame)).Position - spec.muzzle
	assert(miss.Magnitude < 0.05, gunId .. ": the muzzle marker is " .. tostring(miss) .. " off after the turn")
	local old = store:FindFirstChild(gunId)
	if old then
		old:Destroy()
	end
	local out = Instance.new("Model")
	out.Name = gunId
	local count = 0
	for name, part in spec.parts do
		local mesh = model:FindFirstChild(name, true)
		assert(mesh and mesh:IsA("MeshPart"), gunId .. ": no MeshPart " .. name)
		mesh.Color = Color3.fromHex(part.colour)
		mesh.Material = (Enum.Material :: any)[part.material]
		mesh.Transparency = part.transparency
		mesh.Anchored, mesh.CanCollide, mesh.CanQuery, mesh.CanTouch, mesh.CastShadow, mesh.Massless = true, false, false, false, false, true
		mesh:SetAttribute("Rest", fix * origin.CFrame:ToObjectSpace(mesh.CFrame))
		if part.anim then
			mesh:SetAttribute("Spin", part.anim.spin)
			mesh:SetAttribute("Bob", part.anim.bob)
			mesh:SetAttribute("Phase", part.anim.phase)
			mesh:SetAttribute("SpinPivot", part.anim.pivot or mesh:GetAttribute("Rest").Position)
		end
		mesh.Parent = out
		count += 1
	end
	out.Parent = store
	model:Destroy()
	print(string.format("[Install] SkinMeshes %%s: %%d MeshParts%%s", gunId, count, if fix == CFrame.new() then "" else ", turned round"))
end
""" % "\n".join(rows) + footer
    open(os.path.join(ROOT, "src", "tools", f"{script}.luau"), "w", newline="\n").write(src)


def main():
    os.makedirs(OUT, exist_ok=True)
    data = {}
    for build in (crown, starforged, prism, void, solar, eclipse):
        g = build()
        marker(g, "Origin", g.grip[0], g.grip[1])
        marker(g, "Muzzle", g.muzzle[0], g.muzzle[1])
        assert max(abs(c) for c in g.P((g.grip[0], g.grip[1], 0))) < 1e-9
        write(g)
        data[g.id] = props(g)
    assert len(data) == 6 and all(len(d["objects"]) >= 5 for d in data.values()), {k: len(d["objects"]) for k, d in data.items()}
    json.dump(data, open(os.path.join(OUT, "mythic_props.json"), "w"), indent=1)
    write_installer(data)
    print("[Mythics] wrote 6 OBJ + MTL, mythic_props.json and src/tools/InstallSkinMeshes.luau")


if __name__ == "__main__":
    main()
