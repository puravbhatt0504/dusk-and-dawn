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
from make_mythics import OUT, Y_AX, Gun, ball, frange, marker, props, revolve, ring_profile, slab, tube, write, write_installer  # noqa: E402
from shapely.geometry import Polygon  # noqa: E402

INSTALL_HEADER = """-- InstallLanternMesh (PLAN.md M39), written by src/tools/make_lantern.py: do not edit by hand.
-- After File > Import 3D of assets/models/lantern_keeper.obj or lantern_extras.obj (M41) (units
-- studs, one Model, left in Workspace), paste into the Command Bar (Edit mode). The Model becomes
-- ReplicatedStorage.SkinMeshes.Lantern or .LanternExtras: its MeshParts anchored, coloured, with
-- attribute Rest (the CFrame from the lantern's Body centre, found from the Origin and Muzzle
-- markers, which are then removed). Then the four looks are built from those (M41). Prints one
-- [Install] line per model and per look.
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


def extras():
    """M41: the two pieces the Keeper's lantern lacks, in the same frame: Petals (Sunflower), two
    rings of 12 cupped up round the roof and chimney, and Gears (Clockwork), the bail's two hinges."""
    g = Gun("LanternExtras", "extras", (0, 0), (40, 0))
    g.mat("Petals", "F2B53A", "SmoothPlastic")
    g.mat("Gears", "E07A2E", "Metal")
    L, W = 44, 11  # petal length and half width, px
    leaf = Polygon([(L * k / 6, W * math.sin(math.pi * k / 6) ** 0.7) for k in range(7)] + [(L * k / 6, -W * math.sin(math.pi * k / 6) ** 0.7) for k in range(5, 0, -1)])
    for ring, (r0, y0, tilt) in enumerate(((36, -60, 40), (38, -50, 24))):
        for k in range(12):
            th, t = 2 * math.pi * (k + 0.5 + ring / 2) / 12, math.radians(tilt)
            R, T = (-math.sin(th), 0, -math.cos(th)), (-math.cos(th), 0, math.sin(th))
            D = (R[0] * math.cos(t), -math.sin(t), R[2] * math.cos(t))  # out and up (y is down)
            N = (R[0] * math.sin(t), math.cos(t), R[2] * math.sin(t))
            base = at(r0, th, y0)

            def xf(u, v, s, base=base, D=D, T=T, N=N):
                return tuple(base[j] + u * D[j] + v * T[j] + s * N[j] for j in range(3))

            slab(g, "Petals", leaf, 5, 1.5, steps=1, xf=xf)
    teeth = []
    for k in range(40):  # 10 teeth, root 16, tip 21
        a, r = 2 * math.pi * k / 40, 21 if k % 4 in (1, 2) else 16
        teeth.append((r * math.cos(a), -50 + r * math.sin(a)))
    for sign in (1, -1):
        slab(g, "Gears", Polygon(teeth, [[(6 * math.cos(2 * math.pi * k / 12), -50 + 6 * math.sin(2 * math.pi * k / 12)) for k in range(12)]]), 6, 0.8, side=sign * 57, steps=1)
    return g


# M41: the four Lantern cosmetics (design/art-audio.md section 10), each the Keeper's four meshes
# recoloured (a part not named keeps the Keeper's look) plus at most one LanternExtras piece.
LOOKS = {
    "LanternMoonglass": dict(extra=None, parts=dict(Brass=("E8F0FF", "Metal", 0), Copper=("4DA3FF", "Metal", 0), Glass=("E8F0FF", "Glass", 0.3), Flame=("5CE1E6", "Neon", 0))),
    "LanternPaper": dict(extra=None, parts=dict(Brass=("E07A2E", "Wood", 0), Copper=("E07A2E", "Wood", 0), Glass=("FFF4D6", "Fabric", 0.2))),
    "LanternSunflower": dict(extra="Petals", parts=dict(Copper=("E07A2E", "SmoothPlastic", 0))),
    "LanternClockwork": dict(extra="Gears", parts=dict(Copper=("F2B53A", "Metal", 0))),
}


def looks_lua():
    rows = []
    for gid, look in LOOKS.items():
        parts = ", ".join('%s = { colour = "%s", material = "%s", transparency = %s }' % (n, c, m, t) for n, (c, m, t) in look["parts"].items())
        rows.append('\t%s = { extra = %s, parts = { %s } },' % (gid, '"%s"' % look["extra"] if look["extra"] else "nil", parts))
    return """
-- M41: the four Lantern looks, copies of SkinMeshes.Lantern's MeshParts recoloured (a part not
-- named keeps the Keeper's look) plus one MeshPart of SkinMeshes.LanternExtras. Copies, so no upload.
local LOOKS = {
%s
}
local base, extras = store:FindFirstChild("Lantern"), store:FindFirstChild("LanternExtras")
assert(base, "no SkinMeshes.Lantern: import lantern_keeper.obj first")
for id, look in LOOKS do
	local out = Instance.new("Model")
	out.Name = id
	for _, mesh in base:GetChildren() do
		local part = mesh:Clone()
		local p = look.parts[part.Name]
		if p then
			part.Color, part.Material, part.Transparency = Color3.fromHex(p.colour), (Enum.Material :: any)[p.material], p.transparency
		end
		part.Parent = out
	end
	if look.extra then
		local extra = extras and extras:FindFirstChild(look.extra)
		assert(extra, id .. ": no SkinMeshes.LanternExtras." .. look.extra .. ": import lantern_extras.obj first")
		extra:Clone().Parent = out
	end
	local old = store:FindFirstChild(id)
	if old then
		old:Destroy()
	end
	out.Parent = store
	print(string.format("[Install] SkinMeshes %%s: %%d MeshParts", id, #out:GetChildren()))
end
""" % "\n".join(rows)


def bounds(g):
    pts = [p for o in g.objects.values() for p in o["shell"].v]
    return min(p[1] for p in pts), max(p[1] for p in pts), max(max(abs(p[0]), abs(p[2])) for p in pts)


def main():
    os.makedirs(OUT, exist_ok=True)
    g = keeper()
    marker(g, "Origin", 0, 0)
    marker(g, "Muzzle", 40, 0)
    assert g.P((0, 120, 0)) == (0, -1.5, 0) and g.P((40, 0, 0)) == (0, 0, -0.5)
    write(g, stem="lantern_keeper", header="# Dusk & Dawn lantern (PLAN.md M39), made by src/tools/make_lantern.py. Studs, origin at the Body centre.")
    lo, hi, side = bounds(g)
    assert abs(lo + 1.5) < 1e-6 and hi <= 2.0 and side <= 1.0, (lo, hi, side)
    e = extras()
    marker(e, "Origin", 0, 0)
    marker(e, "Muzzle", 40, 0)
    write(e, stem="lantern_extras", header="# Dusk & Dawn lantern extras (PLAN.md M41), made by src/tools/make_lantern.py. Studs, origin at the Body centre.")
    elo, ehi, eside = bounds(e)
    assert elo > -1.5 and ehi <= 2.0 and eside <= 1.0, (elo, ehi, eside)  # inside the Keeper's own box
    data = {"Lantern": props(g), "LanternExtras": props(e)}
    assert [o["name"] for o in data["Lantern"]["objects"]] == ["Brass", "Copper", "Glass", "Flame"]
    assert [o["name"] for o in data["LanternExtras"]["objects"]] == ["Petals", "Gears"]
    assert all(set(look["parts"]) <= {"Brass", "Copper", "Glass", "Flame"} and look["extra"] in (None, "Petals", "Gears") for look in LOOKS.values())
    looks = {gid: dict(extra=look["extra"], parts={n: dict(colour=c, material=m, transparency=t) for n, (c, m, t) in look["parts"].items()}) for gid, look in LOOKS.items()}
    json.dump({**data, "Looks": looks}, open(os.path.join(OUT, "lantern_props.json"), "w"), indent=1)
    write_installer(data, script="InstallLanternMesh", prefix="lantern_", header=INSTALL_HEADER, footer=looks_lua())
    print("[Lantern] wrote lantern_keeper.obj + .mtl, lantern_extras.obj + .mtl, lantern_props.json and src/tools/InstallLanternMesh.luau")


if __name__ == "__main__":
    main()
