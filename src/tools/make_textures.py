"""make_textures.py: the M20 texture sets (PLAN.md M20), drawn by code, no downloads.

Run from the project folder:  python -I src/tools/make_textures.py
Writes 8 PNGs of 1024 x 1024 to assets/textures/ (never the C drive):
  cube_color, cube_normal, cube_roughness, cube_metalness  one cube face per tile: a metal
      frame with corner rivets round a dark crystal panel etched with a sun-and-moon mark
  lens_color, lens_normal, lens_roughness, lens_metalness  brushed metal with two knurled bands
Colour maps are near-neutral on purpose: Roblox multiplies them by the part's Color, so the
Day cube comes out gold and the Night cube cyan from the same images.
Normal maps are tangent space, OpenGL style (green up), as Roblox expects.
"""
from pathlib import Path

import numpy as np
from PIL import Image

N = 1024
OUT = Path(__file__).resolve().parents[2] / "assets" / "textures"
rng = np.random.default_rng(20261120)
v, u = np.mgrid[0:N, 0:N] / (N - 1)  # u across, v down, 0..1


def blur(a, r):
    """Box blur of radius r (wraps around, so tiles stay seamless)."""
    k = 2 * r + 1
    c = np.cumsum(np.pad(a, ((r + 1, r), (0, 0)), mode="wrap"), axis=0)
    a = (c[k:] - c[:-k]) / k
    c = np.cumsum(np.pad(a, ((0, 0), (r + 1, r)), mode="wrap"), axis=1)
    return (c[:, k:] - c[:, :-k]) / k


def noise(scale):
    """Smooth value noise, roughly `scale` pixels per bump."""
    return blur(rng.random((N, N)), max(1, scale // 2))


def normal_from_height(h, strength):
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * strength
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(h)])  # +dy: image rows go down, OpenGL green is up
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * 0.5 + 0.5


def save(name, a):
    a = np.clip(a, 0, 1)
    img = Image.fromarray((a * 255 + 0.5).astype(np.uint8), "RGB" if a.ndim == 3 else "L")
    path = OUT / f"{name}.png"
    img.save(path)
    return path


def cube():
    d = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v))  # distance to the tile edge
    frame = d < 0.13
    bevel = np.clip((0.13 - d) / 0.025, 0, 1) * np.clip(d / 0.02, 0, 1)
    # Rivets: one disc in each corner of the frame.
    rivet = np.zeros((N, N))
    for cu in (0.065, 0.935):
        for cv in (0.065, 0.935):
            r = np.hypot(u - cu, v - cv)
            rivet = np.maximum(rivet, np.clip(1 - r / 0.03, 0, 1) ** 0.5)
    # The etched mark: a sun ring with 8 rays and a crescent moon inside it.
    cu, cv = u - 0.5, v - 0.5
    r = np.hypot(cu, cv)
    ang = np.arctan2(cv, cu)
    line = np.abs(r - 0.26) < 0.008
    line |= (np.abs(np.sin(ang * 4)) < 0.035) & (r > 0.29) & (r < 0.34)
    moon = (r < 0.17) & (np.hypot(cu - 0.07, cv + 0.04) > 0.15)
    line |= moon & (np.abs(r - 0.17) < 0.01)
    line |= moon & (np.abs(np.hypot(cu - 0.07, cv + 0.04) - 0.15) < 0.01)
    line &= ~frame
    grain = noise(6)
    height = np.where(frame, 0.55 + 0.45 * bevel, 0.35) + rivet * 0.35 - line * 0.25 + grain * 0.03
    panel_glint = 0.12 + 0.08 * noise(90)
    color = np.where(frame, 0.78 + 0.12 * (grain - 0.5) + 0.1 * rivet, panel_glint)
    color = np.where(line, 0.85, color)
    rough = np.where(frame, 0.38 + 0.15 * noise(4), 0.12 + 0.05 * noise(40))
    rough = np.where(line, 0.6, rough)
    metal = np.where(frame, 1.0, 0.25)
    metal = np.where(line, 0.0, metal)
    rgb = np.dstack([color, color * 0.97, color * 0.92])
    return {
        "cube_color": rgb,
        "cube_normal": normal_from_height(blur(height, 1), 6.0),
        "cube_roughness": rough,
        "cube_metalness": metal,
    }


def lens():
    streak = blur(rng.random((N, N)), 1)
    streak = blur(np.repeat(streak[:, :1], N, axis=1) * 0.6 + streak * 0.4, 0)  # brushed along u
    band = ((v > 0.12) & (v < 0.24)) | ((v > 0.76) & (v < 0.88))
    knurl = (np.abs(np.sin((u + v) * np.pi * 48)) * np.abs(np.sin((u - v) * np.pi * 48))) ** 0.6
    edge = ((np.abs(v - 0.12) < 0.006) | (np.abs(v - 0.24) < 0.006) | (np.abs(v - 0.76) < 0.006) | (np.abs(v - 0.88) < 0.006))
    height = np.where(band, 0.4 + 0.35 * knurl, 0.6 + 0.04 * streak) - edge * 0.3
    color = np.where(band, 0.62 + 0.15 * knurl, 0.8 + 0.08 * (streak - 0.5))
    rough = np.where(band, 0.5 + 0.1 * knurl, 0.28 + 0.1 * streak)
    metal = np.ones((N, N))
    return {
        "lens_color": np.dstack([color, color * 0.95, color * 0.88]),
        "lens_normal": normal_from_height(blur(height, 1), 5.0),
        "lens_roughness": rough,
        "lens_metalness": metal,
    }


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    written = []
    for maps in (cube(), lens()):
        for name, a in maps.items():
            written.append(save(name, a))
    assert len(written) == 8
    for path in written:
        with Image.open(path) as img:
            assert img.size == (N, N), (path, img.size)
        print("wrote", path.relative_to(OUT.parents[1]))
