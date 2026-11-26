"""M39: the carried lantern's mesh, the Keeper's lantern (option A of design/cosmetics/lantern-options.html,
picked by the owner 26 Nov 2026): assets/models/lantern_keeper.obj (+ .mtl),
assets/models/lantern_props.json and src/tools/InstallLanternMesh.luau (run once in Studio after the
3D import). Usage: python -I src/tools/make_lantern.py

Built with the M33 helpers (make_mythics.py) in their units: 80 px to a stud, x forward, y down,
s sideways, so a point (x, y, s) lands at (s / 80, -y / 80, -x / 80) from the lantern's Body
centre (the Model's PrimaryPart, 2 x 3 x 2). The foot's underside is y 120 (1.5 studs down, the
Body's underside, so the lantern still stands where it did) and the bail's top y -154, under the
holder's hand (C.LanternHandOffset 2 studs). Nothing reaches more than 80 px sideways.
Markers `Origin` (the Body centre) and `Muzzle` (0.5 studs in front) let the installer place it.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_mythics import OUT, Y_AX, Gun, ball, frange, marker, props, revolve, ring_profile, tube, write, write_installer  # noqa: E402

INSTALL_HEADER = """-- InstallLanternMesh (PLAN.md M39), written by src/tools/make_lantern.py: do not edit by hand.
-- After File > Import 3D of assets/models/lantern_keeper.obj (units studs, one Model, left in
-- Workspace), paste into the Command Bar (Edit mode). The Model becomes
-- ReplicatedStorage.SkinMeshes.Lantern: its MeshParts anchored, coloured, with attribute Rest
-- (the CFrame from the lantern's Body centre, found from the Origin and Muzzle markers, which are
-- then removed). Prints one [Install] line.
"""


def at(r, th, y):
    """The point at radius r, angle th round the upright axis, height y (revolve's own frame,
    so th = 2 pi k / 6 is a corner of a 6-sided lathe)."""
    return (-r * math.sin(th), y, -r * math.cos(th))


def keeper():
    g = Gun("Lantern", "keeper", (0, 0), (40, 0))
    g.mat("Brass", "F2B53A", "Metal")  # SolaraGold and SolaraEmber Metal read as brass and copper
    g.mat("Copper", "E07A2E", "Metal")
    g.mat("Glass", "FFE2A0", "Glass", transparency=0.35, smooth=1)
    g.mat("Flame", "FFC94A", "Neon")
    O = (0, 0, 0)
    revolve(g, "Brass", [(0, 120), (66, 120), (68, 116), (68, 110), (62, 106), (56, 104), (56, 98), (60, 96), (60, 90), (0, 90)], O, Y_AX, seg=6)  # foot
    for a0, a1 in ((82, 92), (-40, -30)):  # bands
        revolve(g, "Brass", ring_profile(44, 54, a0, a1), O, Y_AX, seg=6, loop=True)
    for k in range(6):  # posts on the corners
        tube(g, "Brass", [at(51, 2 * math.pi * k / 6, y) for y in (86, -36)], 3.5, around=8)
    revolve(g, "Glass", [(0, 92), (46, 92), (48, 88), (48, -34), (46, -38), (0, -38)], O, Y_AX, seg=6)
    revolve(g, "Copper", [(0, -36), (62, -36), (64, -40), (62, -44), (40, -62), (24, -72), (20, -74), (0, -74)], O, Y_AX, seg=6)  # roof
    revolve(g, "Brass", [(0, -72), (16, -72), (16, -86), (20, -88), (20, -94), (16, -96), (0, -96)], O, Y_AX, seg=16)  # chimney
    revolve(g, "Brass", [(0, 92), (18, 92), (18, 70), (22, 66), (22, 62), (0, 62)], O, Y_AX, seg=16)  # wick cup
    revolve(g, "Flame", [(0, 60), (10, 58), (16, 52), (19, 42), (18, 30), (14, 18), (9, 6), (4, -6), (0, -14)], O, Y_AX, seg=20)
    for sign in (1, -1):  # bail lugs on the roof
        ball(g, "Brass", (0, -50, sign * 50), 7, seg=12)
    tube(g, "Brass", [(0, -50 - 104 * math.sin(p), 50 * math.cos(p)) for p in frange(0, math.pi, math.pi / 40)], 4.5, around=10)  # bail
    return g


def main():
    os.makedirs(OUT, exist_ok=True)
    g = keeper()
    marker(g, "Origin", 0, 0)
    marker(g, "Muzzle", 40, 0)
    assert g.P((0, 120, 0)) == (0, -1.5, 0) and g.P((40, 0, 0)) == (0, 0, -0.5)
    write(g, stem="lantern_keeper", header="# Dusk & Dawn lantern (PLAN.md M39), made by src/tools/make_lantern.py. Studs, origin at the Body centre.")
    pts = [p for o in g.objects.values() for p in o["shell"].v]
    lo, hi = min(p[1] for p in pts), max(p[1] for p in pts)
    side = max(max(abs(p[0]), abs(p[2])) for p in pts)
    assert abs(lo + 1.5) < 1e-6 and hi <= 2.0 and side <= 1.0, (lo, hi, side)
    data = {"Lantern": props(g)}
    assert [o["name"] for o in data["Lantern"]["objects"]] == ["Brass", "Copper", "Glass", "Flame"]
    json.dump(data, open(os.path.join(OUT, "lantern_props.json"), "w"), indent=1)
    write_installer(data, script="InstallLanternMesh", prefix="lantern_", header=INSTALL_HEADER)
    print("[Lantern] wrote lantern_keeper.obj + .mtl, lantern_props.json and src/tools/InstallLanternMesh.luau")


if __name__ == "__main__":
    main()
