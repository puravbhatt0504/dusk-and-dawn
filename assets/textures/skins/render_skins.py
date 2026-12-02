"""Gun skin icons: one 512x512 transparent PNG per Gun item of src/shared/Shared.luau, rendered
from the real meshes (assets/models/portal_gun.obj, the Mythics' mythic_<key>.obj) with the
skin's colours and materials, a 3/4 view, the same lights, and a soft glow in the rarity's colour.
Usage: python -I assets/textures/skins/render_skins.py [--only ID] [--old OUTDIR | --check [--filled]]
  --only ID  renders just that Gun id (M46)
  --shots    the Shot effects instead: assets/textures/shots/<id>.png, drawn from each Shot's
             trail, core, sparkle and EXTRAS; with --check [--filled] checks those against
             Shared.ShotImages the same way
  (no flag)  writes assets/textures/skins/<id>.png for every Gun id
  --check    asserts every Gun id has a 512x512 RGBA <id>.png here and a Shared.SkinImages
             entry; with --filled, also that every entry is "rbxassetid://<number>"
  --old DIR  writes DIR/<id>.png the way the reel's ViewportFrame draws today (side-on, flat
             ambient, no glow, 110 px) for the before/after mockup
Needs numpy and Pillow. Re-run after adding a skin to Shared.Cosmetics.Gun.
"""
import json
import math
import os
import re
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
MODELS = os.path.join(ROOT, "assets", "models")
SIZE, SS = 512, 2  # output size, supersampling

# The base gun's parts as SetupPlace builds them from portal_gun.obj (colour, material), and the
# roles Shared.dressGun gives them.
BASE = {"Grip": ("2A2840", "Metal"), "Body": ("E8E2D4", "Metal"), "Shroud": ("33334A", "Metal"),
        "Barrel": ("4A4A55", "Metal"), "Prongs": ("E07A2E", "Metal"), "Rings": ("E07A2E", "Metal"),
        "Core": ("F2B53A", "Neon"), "Sight": ("1A1A22", "SmoothPlastic"), "Vents": ("3A3A44", "SmoothPlastic")}
BODY = {"Body", "Shroud", "Barrel", "Grip"}
ACCENT = {"Prongs", "Rings", "Sight"}
# material -> (diffuse, specular, shininess, specular tinted by the colour, fresnel rim)
MATS = {"SmoothPlastic": (1.0, 0.25, 40, False, 0.15), "Plastic": (1.0, 0.2, 30, False, 0.15),
        "Metal": (0.75, 0.7, 60, True, 0.2), "Foil": (0.7, 0.9, 90, True, 0.25),
        "DiamondPlate": (0.8, 0.5, 30, True, 0.2), "CorrodedMetal": (0.9, 0.3, 20, True, 0.15),
        "Marble": (1.0, 0.45, 60, False, 0.15), "Glass": (0.6, 1.0, 120, False, 0.5),
        "ForceField": (0.6, 1.0, 120, False, 0.6)}
NEUTRAL_GLOW = "C8D2DC"  # the free colours have no rarity


def hexrgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


VEC = r'Vector3\.new\((-?[\d.]+), (-?[\d.]+), (-?[\d.]+)\)'


def box(centre, size):
    """A box's (triangles [12,3,3], normals [12,3,3]), axis-aligned."""
    c, h = np.array(centre), np.array(size) / 2
    tris, norms = [], []
    for axis in range(3):
        for sign in (1, -1):
            n = np.zeros(3)
            n[axis] = sign
            u, w = np.zeros(3), np.zeros(3)
            u[(axis + 1) % 3], w[(axis + 2) % 3] = h[(axis + 1) % 3], h[(axis + 2) % 3]
            f = c + n * h[axis]
            quad = [f - u - w, f + u - w, f + u + w, f - u + w]
            for t in ((0, 1, 2), (0, 2, 3)):
                tri = [quad[i] for i in t]
                if np.dot(np.cross(tri[1] - tri[0], tri[2] - tri[0]), n) < 0:
                    tri = tri[::-1]
                tris.append(tri)
                norms.append([n, n, n])
    return np.array(tris), np.array(norms)


def with_bits(objs, bits):
    """M46: the base gun plus each bit as a box, placed as Shared.dressGun places it (off from the
    centre of the `on` part's bounding box, size + its size * grow, mirror at -x)."""
    out = dict(objs)
    for i, bit in enumerate(bits):
        verts = objs[bit["on"]][0].reshape(-1, 3)
        lo, hi = verts.min(axis=0), verts.max(axis=0)
        size = np.array(bit["size"]) + (hi - lo) * np.array(bit["grow"])
        for side in ((1, -1) if bit["mirror"] else (1,)):
            off = np.array(bit["off"]) * [side, 1, 1]
            out["Bit%d_%d" % (i + 1, side)] = box((lo + hi) / 2 + off, size)
    return out


def read_shared():
    """(rarity colours {key: hex}, gun items [{id, rarity, body, bodyMaterial, accent, ...}])."""
    text = open(os.path.join(ROOT, "src", "shared", "Shared.luau"), encoding="utf-8").read()
    rarities = dict(re.findall(r'\{ key = "(\w+)", weight.*?color = Color3\.fromHex\("(\w+)"\)', text))
    block = text[text.index("\tGun = {"):text.index("\tShot = {")]
    items = []
    for line in block.splitlines():
        m = re.search(r'\{ id = "(\w+)"', line)
        if m:
            items.append({"id": m.group(1)})
        elif not items:
            continue
        item = items[-1]
        for key in ("rarity",):
            m = re.search(key + r' = "(\w+)"', line)
            if m:
                item[key] = m.group(1)
        for key in ("body", "accent"):
            m = re.search(r'\b' + key + r' = Color3\.fromHex\("(\w+)"\)', line)
            if m:
                item[key] = m.group(1)
            m = re.search(key + r'Material = Enum\.Material\.(\w+)', line)
            if m:
                item[key + "Material"] = m.group(1)
        for part, colour, material in re.findall(r'(\w+) = \{ color = Color3\.fromHex\("(\w+)"\), material = Enum\.Material\.(\w+) \}', line):
            item.setdefault("paint", {})[part] = (colour, material)  # M46: one part in its own colour
        m = re.search(r'\{ on = "(\w+)", off = ' + VEC + r', size = ' + VEC + r', grow = ' + VEC
                      + r', color = Color3\.fromHex\("(\w+)"\), material = Enum\.Material\.(\w+)(, mirror = true)?', line)
        if m:  # M46: a small block welded on (Shared.dressGun `bits`)
            g = m.groups()
            item.setdefault("bits", []).append({"on": g[0], "off": [float(x) for x in g[1:4]], "size": [float(x) for x in g[4:7]],
                                                "grow": [float(x) for x in g[7:10]], "colour": g[10], "material": g[11], "mirror": bool(g[12])})
        m = re.search(r'cycle = \{ Color3\.fromHex\("(\w+)"\).*cycleOn = "(\w+)"', line)
        if m:  # a cycling skin is drawn in its first colour
            item[m.group(2)] = m.group(1)
    return rarities, items


def read_obj(path):
    """{object name: (triangles [n,3,3], normals [n,3,3])}."""
    v, vn, objs, name = [], [], {}, None
    for line in open(path, encoding="utf-8"):
        if line.startswith("v "):
            v.append([float(x) for x in line.split()[1:4]])
        elif line.startswith("vn "):
            vn.append([float(x) for x in line.split()[1:4]])
        elif line.startswith("o "):
            name = line.split()[1]
            objs.setdefault(name, ([], []))
        elif line.startswith("f "):
            idx = [p.split("/") for p in line.split()[1:]]
            for k in range(1, len(idx) - 1):
                tri = (idx[0], idx[k], idx[k + 1])
                objs[name][0].append([int(t[0]) - 1 for t in tri])
                objs[name][1].append([int(t[2]) - 1 if len(t) > 2 and t[2] else -1 for t in tri])
    v, vn = np.array(v), np.array(vn) if vn else np.zeros((1, 3))
    out = {}
    for name, (f, n) in objs.items():
        if name in ("Origin", "Muzzle") or not f:
            continue
        f, n = np.array(f), np.array(n)
        tris = v[f]
        face = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
        normals = np.where((n >= 0)[..., None], vn[np.maximum(n, 0)], face[:, None, :])
        out[name] = (tris, normals)
    return out


def camera(old):
    """Right, up and forward vectors. New: a 3/4 hero view; old: the reel's side-on eye."""
    az, el = (math.radians(0), math.atan2(0.35, 2.1)) if old else (math.radians(28), math.radians(16))
    eye = np.array([math.cos(el) * math.cos(az), math.sin(el), -math.cos(el) * math.sin(az)])
    f = -eye
    r = np.cross(f, [0, 1, 0])
    r /= np.linalg.norm(r)
    return r, np.cross(r, f), f


def raster(objects, res, old):
    """G-buffers for the opaque and the see-through layer: object index, normal (camera space)."""
    r, u, f = camera(old)
    allv = np.concatenate([t.reshape(-1, 3) for t, _ in objects.values()])
    sx, sy = allv @ r, allv @ u
    span = max(sx.max() - sx.min(), sy.max() - sy.min())
    scale = res * (0.74 if not old else 0.86) / span
    cx, cy = (sx.max() + sx.min()) / 2, (sy.max() + sy.min()) / 2
    layers = []
    for see_through in (False, True):
        depth = np.full((res, res), np.inf)
        index = np.full((res, res), -1)
        normal = np.zeros((res, res, 3))
        layers.append((depth, index, normal))
    opaque_depth = layers[0][0]
    # opaque objects first, so the see-through layer is tested against the finished depth
    for oi, (name, (tris, norms)) in sorted(enumerate(objects.items()), key=lambda e: e[1][0] in see_through_names):
        depth, index, normal = layers[1 if name in see_through_names else 0]
        X = (tris @ r - cx) * scale + res / 2
        Y = res / 2 - (tris @ u - cy) * scale
        Z = tris @ f
        N = norms @ np.stack([r, u, f], axis=1)  # camera-space normals
        for t in range(len(tris)):
            x, y = X[t], Y[t]
            x0, x1 = max(int(x.min()), 0), min(int(x.max()) + 1, res - 1)
            y0, y1 = max(int(y.min()), 0), min(int(y.max()) + 1, res - 1)
            if x0 > x1 or y0 > y1:
                continue
            den = (y[1] - y[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (y[0] - y[2])
            if abs(den) < 1e-12:
                continue
            px, py = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
            a = ((y[1] - y[2]) * (px - x[2]) + (x[2] - x[1]) * (py - y[2])) / den
            b = ((y[2] - y[0]) * (px - x[2]) + (x[0] - x[2]) * (py - y[2])) / den
            c = 1 - a - b
            inside = (a >= 0) & (b >= 0) & (c >= 0)
            if not inside.any():
                continue
            z = a * Z[t, 0] + b * Z[t, 1] + c * Z[t, 2]
            win = depth[y0:y1 + 1, x0:x1 + 1]
            hit = inside & (z < win)
            if depth is not opaque_depth:
                hit &= z < opaque_depth[y0:y1 + 1, x0:x1 + 1]
            if not hit.any():
                continue
            win[hit] = z[hit]
            index[y0:y1 + 1, x0:x1 + 1][hit] = oi
            n = a[..., None] * N[t, 0] + b[..., None] * N[t, 1] + c[..., None] * N[t, 2]
            normal[y0:y1 + 1, x0:x1 + 1][hit] = n[hit]
    return layers


see_through_names = set()
RASTERS = {}


def shade(layer, looks, old):
    """Linear colour, glow (emissive) per pixel, and coverage, for one G-buffer layer."""
    _, index, normal = layer
    res = index.shape[0]
    n = normal / np.maximum(np.linalg.norm(normal, axis=2, keepdims=True), 1e-9)
    n = np.where(n[..., 2:3] > 0, -n, n)  # face the camera (camera space: +z is forward)
    view = np.array([0, 0, -1.0])
    colour = np.zeros((res, res, 3))
    glow = np.zeros((res, res, 3))
    if old:  # ViewportFrame: Ambient (170,170,180) plus one directional light, no specular
        light = np.array([0.55, 0.65, -0.5])
        light /= np.linalg.norm(light)
        lit = 0.62 + 0.5 * np.clip(n @ light, 0, 1)
    for oi, look in enumerate(looks):
        mask = index == oi
        if not mask.any():
            continue
        base = linear(hexrgb(look["colour"]))
        if look["material"] == "Neon":
            colour[mask] = base * (1.0 if old else 1.15)
            glow[mask] = base
            continue
        if old:
            colour[mask] = base * lit[mask][:, None]
            continue
        diff_k, spec_k, shin, tinted, rim_k = MATS.get(look["material"], MATS["SmoothPlastic"])
        nm = n[mask]
        total = np.zeros((len(nm), 3))
        for d, power, tint in (((-0.5, 0.75, -0.45), 1.0, (1.0, 0.97, 0.92)),  # key, upper left
                               ((0.7, 0.2, -0.3), 0.35, (0.75, 0.85, 1.0)),  # fill, right
                               ((0.2, 0.6, 0.8), 0.6, (1.0, 1.0, 1.0))):  # rim, behind
            d = np.array(d) / np.linalg.norm(d)
            ndl = np.clip(nm @ d, 0, 1)[:, None]
            h = d - view
            h /= np.linalg.norm(h)
            spec = np.clip(nm @ h, 0, 1)[:, None] ** shin * spec_k * (shin + 8) / 40
            spec_col = base if tinted else np.ones(3)
            total += (base * diff_k * ndl + spec * spec_col) * np.array(tint) * power
        hemi = 0.5 + 0.5 * nm[:, 1:2]  # sky above, ground below
        ambient = base * (0.12 + 0.18 * hemi)
        fres = (1 - np.abs(nm @ view))[:, None] ** 3 * rim_k
        colour[mask] = total + ambient + fres * np.array([0.85, 0.9, 1.0])
    return colour, glow, index >= 0


def blur(arr, sigma):
    """Separable Gaussian over the first two axes, edges padded with zeros."""
    r = int(sigma * 3)
    k = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2)
    k /= k.sum()
    for axis in (0, 1):
        pad = [(0, 0)] * arr.ndim
        pad[axis] = (r, r)
        p = np.pad(arr, pad)
        n = arr.shape[axis]
        arr = sum(w * np.take(p, range(i, i + n), axis=axis) for i, w in enumerate(k))
    return arr


def render(objects, looks, glow_hex, mesh, old=False):
    res = (110 if old else SIZE) * SS
    names = list(objects)
    see_through_names.clear()
    see_through_names.update(nm for nm, lk in zip(names, looks) if lk["transparency"] > 0)
    key = (mesh, old)  # the base gun is drawn once for all its colourways
    if key not in RASTERS:
        RASTERS[key] = raster(objects, res, old)
    layers = RASTERS[key]
    col_a, glow_a, cov_a = shade(layers[0], looks, old)
    col_b, glow_b, cov_b = shade(layers[1], looks, old)
    tr = np.zeros((res, res))
    for oi, lk in enumerate(looks):
        tr[layers[1][1] == oi] = lk["transparency"]
    keep = np.where(cov_b, tr, 1.0)[..., None]  # how much of the layer behind shows through
    colour = col_b * (1 - keep) + col_a * keep * cov_a[..., None]
    glow = glow_b * (1 - keep) + glow_a * keep
    alpha = np.where(cov_b, 1 - tr * (1 - cov_a), cov_a.astype(float))

    out = res // SS

    def down(arr):  # supersampled -> output size, box filter
        return arr.reshape(out, SS, out, SS, *arr.shape[2:]).mean(axis=(1, 3))

    a = down(alpha)
    premult = down(colour * alpha[..., None])
    g = down(glow)
    if old:
        rgb = srgb(premult / np.maximum(a[..., None], 1e-6))
        return Image.fromarray(np.dstack([rgb * 255, a * 255]).round().astype(np.uint8), "RGBA")

    return finish(premult, a, g, glow_hex)

def finish(premult, a, g, glow_hex):
    """Bloom on the glowing parts, a soft glow behind in `glow_hex`, the picture over it ->
    RGBA image. premult: linear colour * alpha; a: alpha; g: the glowing parts' colour."""
    out = a.shape[0]
    # bloom: the Neon parts bleed light
    bloom = blur(g, 6) * 0.9 + blur(g, 18) * 0.5
    bloom_a = np.clip(bloom.max(axis=2), 0, 1)
    # the backdrop: a soft round glow and a halo round the silhouette, in the rarity's colour
    tint = linear(hexrgb(glow_hex))
    yy, xx = np.mgrid[0:out, 0:out] / out - 0.5
    radial = np.clip(1 - np.sqrt(xx ** 2 + (yy * 1.25) ** 2) / 0.48, 0, 1) ** 2 * 0.42
    halo = blur(a, 22) * 0.75
    back_a = np.clip(radial + halo, 0, 0.85)
    # composite, premultiplied: backdrop, then bloom (added), then the gun over it
    rgb = tint * back_a[..., None]
    alpha_out = back_a
    rgb = rgb + bloom
    alpha_out = np.clip(alpha_out + bloom_a * (1 - alpha_out), 0, 1)
    rgb = premult + rgb * (1 - a[..., None])
    alpha_out = a + alpha_out * (1 - a)
    rgb = rgb + g * 0.25  # neon cores read hotter
    straight = srgb(rgb / np.maximum(alpha_out[..., None], 1e-6))
    return Image.fromarray(np.dstack([straight * 255, alpha_out * 255]).round().astype(np.uint8), "RGBA")



def looks_for(item, names, mythic):
    if mythic:
        return [{"colour": o["colour"], "material": o["material"], "transparency": o["transparency"]} for o in mythic]
    looks = []
    for name in names:
        colour, material = BASE.get(name, ("FFFFFF", "SmoothPlastic"))
        if name in BODY and "body" in item:
            colour, material = item["body"], item.get("bodyMaterial", material)
        elif name in ACCENT and "accent" in item:
            colour, material = item["accent"], item.get("accentMaterial", "Neon")
        if name in item.get("paint", {}):
            colour, material = item["paint"][name]
        for i, bit in enumerate(item.get("bits", [])):
            if name.startswith("Bit%d_" % (i + 1)):
                colour, material = bit["colour"], bit["material"]
        looks.append({"colour": colour, "material": material, "transparency": 0.0})
    return looks


# ---- Shot effects (M48 Shots) -----------------------------------------------------------------
SHOTS = os.path.normpath(os.path.join(HERE, "..", "shots"))
DAY = "F2B53A"  # Shared.C.PortalColor.Day: the bolt's core and the Default trail
HEXES = r'(?:Color3\.fromHex|hex)\("(\w+)"\)'


def read_shots():
    """[{id, rarity, trail, life, width, size, cycle, wave, sparkle, helix, rings, arcs, burst}]
    from Shared.Cosmetics.Shot and its EXTRAS, as Shared.drawBolt reads them."""
    text = open(os.path.join(ROOT, "src", "shared", "Shared.luau"), encoding="utf-8").read()
    block = text[text.index("\tShot = {"):]
    block = block[:block.index("\n\t},")]
    extras = text[text.index("local EXTRAS"):]
    extras = extras[:extras.index("\n}")]
    items = []
    for chunk in re.split(r'(?=\{ id = ")', block)[1:]:
        sid = re.match(r'\{ id = "(\w+)"', chunk).group(1)
        m = re.search(r'\n\t' + sid + r' = \{(.*?)(?=\n\t\w+ = \{|\n\t--|\Z)', extras, re.S)
        src = chunk + (m.group(1) if m else "")
        top = re.sub(r'= \{(?:[^{}]|\{[^{}]*\})*\}', "= {}", src[1:])  # without the nested tables

        def num(key, default):
            m = re.search(r'\b' + key + r' = (-?[\d.]+)', top)
            return float(m.group(1)) if m else default

        def colours(key):
            m = re.search(r'\b' + key + r' = \{([^{}]*)\}', src)
            return re.findall(HEXES, m.group(1)) if m else None

        r = re.search(r'rarity = "(\w+)"', src)
        item = {"id": sid, "rarity": r.group(1) if r else None, "trail": colours("trail") or [DAY, DAY],
                "life": num("life", 0.12), "width": num("width", 0.24), "size": num("size", 0.35),
                "cycle": colours("cycle"), "wave": num("wave", 0)}
        for key in ("sparkle", "helix", "rings", "burst", "arcs"):
            m = re.search(r'\b' + key + r' = \{((?:[^{}]|\{[^{}]*\})*)\}', src)
            if not m:
                continue
            body = m.group(1)
            sub = {"colors": re.findall(HEXES, body)}
            for k in ("rate", "size", "radius", "twist", "every", "flickers"):
                v = re.search(r'\b' + k + r' = ([\d.]+)', body)
                if v:
                    sub[k] = float(v.group(1))
            item[key] = sub
        items.append(item)
    return items


def draw_shot(item, glow_hex):
    """One bolt flying up and to the right (the guns' muzzle side): the trail fading from its head
    colour, then the item's helix, rings, sparkle, arcs and burst, and the bolt's core on top."""
    res = SIZE * SS
    rng = np.random.default_rng(sum(map(ord, item["id"])))
    yy, xx = (np.mgrid[0:res, 0:res] + 0.5) / res  # 0..1, y down
    ang = math.radians(20)
    ax = np.array([math.cos(ang), -math.sin(ang)])  # flight direction on screen
    perp = np.array([math.sin(ang), math.cos(ang)])
    length = min(0.45 + item["life"] * 0.8, 0.74)
    ahead = 0.2 if "arcs" in item else 0.06  # room past the head for the arcs or the core
    head = np.array([0.5, 0.52]) + ax * (length - ahead) / 2
    rel_x, rel_y = xx - head[0], yy - head[1]
    t = -(rel_x * ax[0] + rel_y * ax[1]) / length  # 0 at the head, 1 at the tail
    d = rel_x * perp[0] + rel_y * perp[1]
    half = 0.022 + item["width"] * 0.07
    rgb = np.zeros((res, res, 3))
    alpha = np.zeros((res, res))

    def over(colour, cover):  # colour: hex or a per-pixel linear array
        nonlocal rgb, alpha
        cover = np.clip(cover, 0, 1)[..., None]
        col = linear(hexrgb(colour)) if isinstance(colour, str) else colour
        rgb = col * cover + rgb * (1 - cover)
        alpha = cover[..., 0] + alpha * (1 - cover[..., 0])

    def soft(dist, radius, edge=0.004):
        return np.clip((radius - dist) / edge + 0.5, 0, 1)

    def gradient(cols, tt):  # the trail colour along t, through every stop
        stops = np.array([linear(hexrgb(c)) for c in cols])
        f = np.clip(tt, 0, 1) * (len(cols) - 1)
        i = np.minimum(f.astype(int), len(cols) - 2)
        w = (f - i)[..., None]
        return stops[i] * (1 - w) + stops[i + 1] * w

    inside = (t >= 0) & (t <= 1)
    wave = item["wave"] * 0.02 * np.sin(t * math.pi * 3) * inside
    taper = half * (1 - 0.75 * np.clip(t, 0, 1))
    fade = np.clip(1 - t, 0, 1) ** 0.8 * inside
    trail_col = gradient(item["cycle"] or item["trail"], t)
    off = np.abs(d - wave)
    over(trail_col, np.exp(-(off / (taper * 1.4)) ** 2) * fade * 0.5)  # a soft wide glow
    over(trail_col, soft(off, taper, taper * 0.5 + 0.002) * fade)  # the ribbon
    if "helix" in item:  # strands wound round the trail
        h = item["helix"]
        radius = 0.012 + h.get("radius", 0.5) * 0.05
        turns = 1.5 + h.get("twist", 0.8) * 2
        for k, colour in enumerate(h["colors"]):
            off = wave + radius * np.sin(2 * math.pi * turns * t + k * math.pi)
            over(colour, soft(np.abs(d - off), 0.009 * (1 - 0.5 * np.clip(t, 0, 1)), 0.004) * fade)
    if "rings" in item:  # shock rings across the trail, seen nearly edge-on
        g = item["rings"]
        for k in range(3):
            tk = 0.2 + k * 0.28
            centre = head - ax * length * tk
            ex, ey = xx - centre[0], yy - centre[1]
            u, v = ex * ax[0] + ey * ax[1], ex * perp[0] + ey * perp[1]
            r = 0.04 + g.get("size", 2) * 0.02 * (1 - tk * 0.5)
            over(g["colors"][0], soft(np.abs(np.sqrt((u / 0.32) ** 2 + v ** 2) - r), 0.007) * (1 - tk * 0.7))
    if "sparkle" in item:  # four-point glints scattered round the trail
        g = item["sparkle"]
        size = 0.006 + g.get("size", 0.2) * 0.03
        for k in range(int(min(8 + g.get("rate", 40) / 8, 26))):
            tk = rng.uniform(0.05, 0.95)
            p = head - ax * length * tk + perp * rng.normal(0, half * 2.2)
            ex, ey = np.abs(xx - p[0]), np.abs(yy - p[1])
            s = size * (1 - 0.6 * tk) * rng.uniform(0.6, 1.1)
            star = np.maximum(soft(ex * 6 + ey, s, 0.003), soft(ey * 6 + ex, s, 0.003))
            over(g["colors"][k % len(g["colors"])], star * (1 - 0.5 * tk))
    if "arcs" in item:  # jagged lightning ahead of the bolt
        for k, colour in enumerate(item["arcs"]["colors"]):
            pts = [head] + [head + ax * 0.035 * step + perp * rng.uniform(-0.035, 0.035) for step in range(1, 7)]
            dist = np.full((res, res), 9.0)
            for a0, a1 in zip(pts, pts[1:]):
                seg = a1 - a0
                q = np.clip(((xx - a0[0]) * seg[0] + (yy - a0[1]) * seg[1]) / seg.dot(seg), 0, 1)
                dist = np.minimum(dist, np.hypot(xx - a0[0] - q * seg[0], yy - a0[1] - q * seg[1]))
            over(colour, soft(dist, 0.004 - k * 0.0008, 0.003))
    dist = np.hypot(rel_x, rel_y)
    if "burst" in item:  # the impact flash: a soft star round the head
        g = item["burst"]
        r = 0.04 + g.get("size", 3) * 0.012
        spikes = np.abs(np.cos(np.arctan2(rel_y, rel_x) * 4)) ** 12 * r * 0.9
        over(g["colors"][0], np.clip(1 - dist / (r * 0.7 + spikes), 0, 1) ** 1.5 * 0.85)
    rc = 0.022 + item["size"] * 0.05  # the bolt: Day colour, white-hot centre
    over(DAY, soft(dist, rc))
    over("FFFFFF", soft(dist, rc * 0.5, 0.006) * 0.9)

    def down(arr):
        return arr.reshape(SIZE, SS, SIZE, SS, *arr.shape[2:]).mean(axis=(1, 3))

    a = down(alpha)
    premult = down(rgb * alpha[..., None])
    return finish(premult, a, premult * 0.6, glow_hex)


def check(filled, shots=False):
    items = read_shots() if shots else read_shared()[1]
    where, kind = (SHOTS, "shot effects") if shots else (HERE, "gun skins")
    text = open(os.path.join(ROOT, "src", "shared", "Shared.luau"), encoding="utf-8").read()
    table = "ShotImages" if shots else "SkinImages"
    block = text[text.index("Shared.%s = {" % table):]
    block = block[:block.index("\n}")]
    images = dict(re.findall(r'^\t(\w+) = "([^"]*)",', block, re.M))
    bad = []
    for item in items:
        path = os.path.join(where, item["id"] + ".png")
        if not os.path.exists(path) or Image.open(path).size != (SIZE, SIZE) or Image.open(path).mode != "RGBA":
            bad.append(item["id"] + ": no 512x512 RGBA png")
        if item["id"] not in images:
            bad.append(item["id"] + ": no Shared.%s entry" % table)
        elif filled and not re.fullmatch(r"rbxassetid://\d+", images[item["id"]]):
            bad.append(item["id"] + ": %s not filled" % table)
    print("\n".join(bad) or "ok: %d %s" % (len(items), kind))
    sys.exit(1 if bad else 0)


def main():
    if "--check" in sys.argv:
        check("--filled" in sys.argv, "--shots" in sys.argv)
    if "--shots" in sys.argv:
        rarities = read_shared()[0]
        os.makedirs(SHOTS, exist_ok=True)
        for item in read_shots():
            draw_shot(item, rarities.get(item["rarity"], NEUTRAL_GLOW)).save(os.path.join(SHOTS, item["id"] + ".png"))
            print(item["id"], item["rarity"] or "-")
        return
    old_dir = sys.argv[sys.argv.index("--old") + 1] if "--old" in sys.argv else None
    out_dir = old_dir or HERE
    os.makedirs(out_dir, exist_ok=True)
    rarities, items = read_shared()
    props = json.load(open(os.path.join(MODELS, "mythic_props.json"), encoding="utf-8"))
    base = read_obj(os.path.join(MODELS, "portal_gun.obj"))
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else None
    for item in items:
        if only and item["id"] != only:
            continue
        mythic = props.get(item["id"])
        if mythic:
            objs = read_obj(os.path.join(MODELS, "mythic_%s.obj" % mythic["key"]))
            order = [o["name"] for o in mythic["objects"] if o["name"] in objs]
            objs = {nm: objs[nm] for nm in order}
            mythic = [o for o in mythic["objects"] if o["name"] in objs]
        elif "bits" in item:
            objs = with_bits(base, item["bits"])
        else:
            objs = base
        mesh = props[item["id"]]["key"] if mythic else (item["id"] if "bits" in item else "base")
        img = render(objs, looks_for(item, list(objs), mythic), rarities.get(item.get("rarity"), NEUTRAL_GLOW), mesh, old=bool(old_dir))
        img.save(os.path.join(out_dir, item["id"] + ".png"))
        print(item["id"], item.get("rarity", "-"))


if __name__ == "__main__":
    main()
