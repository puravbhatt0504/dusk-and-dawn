-- BuildLobbyDecor (PLAN.md M37): paste the whole file into the Command Bar in Edit mode, after
-- BuildLevels and SetupPlace. Replaces Workspace.LobbyDecor with the dressing from
-- design/lobby/lobby-mockup.html (the "Dressed" view). Workspace.Lobby and Workspace.Boards are
-- not touched. Lobby-local studs: x east, y up, z south (towards the spawn), floor top y 0.
-- HUDClient turns the LobbySpin models and draws the wheel on WheelScreen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local V, CF = Vector3.new, CFrame.new
local M = Enum.Material
local HEX = Color3.fromHex
local CYLINDER = Enum.PartType.Cylinder
local LO = V(-400, 0, 0)
local UP = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder's axis (local X) stood upright
local FACE_Z = CFrame.Angles(0, math.pi / 2, 0) -- a cylinder's axis along Z: a disc facing south
local CREAM, SAND, MOON, STONE, ROCK = HEX("F3EEE6"), HEX("E6D3A8"), HEX("9AA8C4"), HEX("D8CFBF"), HEX("6B6F78")
local GOLD, CYAN, INK, SLATE, WOOD, BARK = HEX("F2B53A"), HEX("5CE1E6"), HEX("15171C"), HEX("3A404B"), HEX("8A5A3B"), HEX("6B4A33")
local LEAF_DAY, LEAF_NIGHT, MYTHIC, PALE = HEX("5E9E4A"), HEX("3C7A86"), HEX("FF4F7A"), HEX("D8F6FF")
local EMBER = HEX("E07A2E") -- M43: the PvP colour
local MYTHICS = { "GunCrown", "GunStarforged", "GunPrism", "GunVoid", "GunSolarFlare", "GunEclipse" }

local old = workspace:FindFirstChild("LobbyDecor")
if old then
	old.Parent = nil -- undo can bring it back
end
local decor = Instance.new("Folder")
decor.Name = "LobbyDecor"
decor.Parent = workspace
local function group(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = decor
	return m
end

-- A part at lobby-local `at`. Solid parts collide and take queries; the rest do neither.
local function part(parent: Instance, name: string, size: Vector3, at: CFrame | Vector3, color: Color3, material: Enum.Material, solid: boolean?, shape: Enum.PartType?): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = CF(LO) * (if typeof(at) == "CFrame" then at else CF(at))
	p.Color = color
	p.Material = material
	p.Anchored, p.CanTouch = true, false
	p.CanCollide, p.CanQuery = solid == true, solid == true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function cyl(parent: Instance, name: string, r: number, h: number, at: CFrame, color: Color3, material: Enum.Material, solid: boolean?): BasePart
	return part(parent, name, V(h, 2 * r, 2 * r), at * UP, color, material, solid, CYLINDER)
end
local function light(parent: Instance, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, false
	l.Parent = parent
end

-- `base` minus `cutters`, as one union with base's name, colour and collision. If the union
-- fails, base stays whole (and a warning says so).
local function cut(base: BasePart, cutters: { BasePart }): BasePart
	local ok, union = pcall(base.SubtractAsync, base, cutters)
	for _, c in cutters do
		c:Destroy()
	end
	if not ok then
		warn("[BuildLobbyDecor] SubtractAsync failed for " .. base.Name .. ": " .. tostring(union))
		return base
	end
	union.Name, union.UsePartColor, union.Color, union.Material = base.Name, true, base.Color, base.Material
	union.Anchored, union.CanTouch, union.CanCollide, union.CanQuery = true, false, base.CanCollide, base.CanQuery
	union.Parent = base.Parent
	base:Destroy()
	return union
end
-- A ring: a cylinder of radius rOut minus one of rIn. `at` sets the axis (UP for a flat ring).
local function ring(parent: Instance, name: string, rIn: number, rOut: number, h: number, at: CFrame, color: Color3, material: Enum.Material, solid: boolean?): BasePart
	local outer = part(parent, name, V(h, 2 * rOut, 2 * rOut), at, color, material, solid, CYLINDER)
	return cut(outer, { part(parent, "Cut", V(h + 1, 2 * rIn, 2 * rIn), at, color, material, false, CYLINDER) })
end
-- Half a disc: the half on the `keep` side (a lobby-local direction) of a cylinder at `at`.
local function half(parent: Instance, name: string, r: number, h: number, at: CFrame, keep: Vector3, color: Color3, material: Enum.Material): BasePart
	local disc = part(parent, name, V(h, 2 * r, 2 * r), at, color, material, false, CYLINDER)
	local s = 2 * r + 2
	return cut(disc, { part(parent, "Cut", V(s, s, s), at.Position - keep * (r + 1), color, material) })
end
-- A model that HUDClient turns about `centre` (world) at `rate` rad/s.
local function spin(model: Model, centre: CFrame, rate: number)
	model:SetAttribute("SpinCentre", centre)
	model:SetAttribute("SpinOffset", centre:ToObjectSpace(model:GetPivot()))
	model:SetAttribute("SpinRate", rate)
	model:AddTag("LobbySpin")
end
-- A dark board with a title and a smaller line on its `face`.
local function board(parent: Instance, name: string, size: Vector3, at: CFrame, face: Enum.NormalId, title: string, sub: string, fg: Color3): BasePart
	local b = part(parent, name, size, at, INK, M.SmoothPlastic)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = b
	for i, line in { { title, 0.04, 0.56, Enum.Font.FredokaOne }, { sub, 0.6, 0.32, Enum.Font.GothamMedium } } do
		local t = Instance.new("TextLabel")
		t.Name = if i == 1 then "Title" else "Sub"
		t.BackgroundTransparency = 1
		t.Position = UDim2.new(0.04, 0, line[2], 0)
		t.Size = UDim2.new(0.92, 0, line[3], 0)
		t.Font = line[4]
		t.Text = line[1]
		t.TextColor3 = fg
		t.TextScaled = true
		t.Parent = gui
	end
	return b
end
-- An uploaded nature mesh (as BuildDecor's mesh): `base` is a world CFrame.
local NATURE = ServerStorage:FindFirstChild("NatureMeshes")
local function mesh(parent: Instance, name: string, marker: string?, base: CFrame, scale: number, color: Color3, material: Enum.Material, sink: number?)
	local src = (NATURE :: Instance):FindFirstChild(name, true) :: BasePart
	local rel = if marker
		then ((NATURE :: Instance):FindFirstChild(marker, true) :: BasePart).CFrame:ToObjectSpace(src.CFrame)
		else src.CFrame.Rotation + V(0, src.Size.Y * (0.5 - (sink or 0)), 0)
	local p = src:Clone()
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, true
	p.Size = src.Size * scale
	p.CFrame = base * CF(rel.Position * scale) * rel.Rotation
	p.Color, p.Material, p.CastShadow = color, material, true
	p.Parent = parent
end
local hasOak = NATURE ~= nil and NATURE:FindFirstChild("Oak_Trunk", true) ~= nil
local hasBush = NATURE ~= nil and NATURE:FindFirstChild("Bush_Leaves", true) ~= nil

-- Day and night floor halves, the paths and the seam strips.
local paths = group("Paths")
part(paths, "FloorDay", V(48, 0.2, 96), V(-24, 0.1, 0), SAND, M.Sandstone, true)
part(paths, "FloorNight", V(48, 0.2, 96), V(24, 0.1, 0), MOON, M.Slate, true)
part(paths, "PathSpawn", V(6, 0.1, 17), V(0, 0.25, 18), CREAM, M.Limestone)
ring(paths, "PathRing", 7.4, 10.6, 0.1, CF(0, 0.23, 2) * UP, CREAM, M.Limestone) -- a hair lower: no flicker where paths meet
for i, b in { { -7, -5, -18, -14 }, { 7, -5, 18, -14 }, { 2, -8.5, 10, -38 } } do
	local from, to = V(b[1], 0.25, b[2]), V(b[3], 0.25, b[4])
	part(paths, "PathBranch" .. i, V(5, 0.1, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), CREAM, M.Limestone)
end
part(paths, "SeamDay", V(0.3, 0.12, 17), V(-3.2, 0.26, 18), GOLD, M.Neon)
part(paths, "SeamNight", V(0.3, 0.12, 17), V(3.2, 0.26, 18), CYAN, M.Neon)

-- The Sun and Moon Fountain at (0, 2), and its turning disc.
local FC = V(0, 0, 2)
local fountain = group("Fountain")
ring(fountain, "BasinWall", 6.7, 7.3, 1.4, CF(FC + V(0, 0.7, 0)) * UP, STONE, M.Limestone, true)
ring(fountain, "BasinCap", 6.55, 7.45, 0.25, CF(FC + V(0, 1.525, 0)) * UP, CREAM, M.Limestone, true)
cyl(fountain, "BasinFloor", 6.8, 0.8, CF(FC + V(0, 0.4, 0)), STONE, M.Limestone, true)
for _, w in { { "WaterDay", -1, HEX("E9B44C") }, { "WaterNight", 1, HEX("4FC9D6") } } do
	local water = half(fountain, w[1], 6.7, 0.1, CF(FC + V(0, 1.15, 0)) * UP, V(w[2], 0, 0), w[3], M.Glass)
	water.Transparency, water.CastShadow = 0.2, false
end
cyl(fountain, "Plinth", 1.4, 4.1, CF(FC + V(0, 2.85, 0)), STONE, M.Limestone, true)
cyl(fountain, "PlinthCap", 1.6, 0.5, CF(FC + V(0, 5.15, 0)), CREAM, M.Limestone, true)
for k = 0, 5 do
	local a = k * math.pi / 3
	local jet = cyl(fountain, "Jet", 0.18, 2.4, CF(FC + V(math.cos(a) * 4.2, 2.35, math.sin(a) * 4.2)), Color3.new(1, 1, 1), M.Glass)
	jet.Transparency, jet.CastShadow = 0.5, false
end
local disc = group("FountainDisc")
local DC = FC + V(0, 8, 0)
light(half(disc, "Sun", 2.2, 0.2, CF(DC) * FACE_Z, V(1, 0, 0), GOLD, M.Neon), GOLD, 16, 1.5)
half(disc, "Moon", 2.2, 0.2, CF(DC) * FACE_Z, V(-1, 0, 0), PALE, M.Neon)
ring(disc, "Ring", 2.27, 2.63, 0.36, CF(DC) * FACE_Z, GOLD, M.Metal)
spin(disc, CF(LO + DC), 0.5)

-- Four benches facing the fountain (a CFrame.lookAt bench: -Z to the fountain, back on +Z).
for i, at in { V(-12.5, 0, 2), V(12.5, 0, 2), V(-11, 0, 9), V(11, 0, 9) } do
	local bench = group("Bench" .. i)
	local base = CFrame.lookAt(at, FC)
	part(bench, "Seat", V(6, 0.4, 1.8), base * CF(0, 1.4, 0), WOOD, M.Wood, true)
	part(bench, "Back", V(6, 1.4, 0.3), base * CF(0, 2.3, 0.85), WOOD, M.Wood, true)
	for _, s in { -2.4, 2.4 } do
		part(bench, "Leg", V(0.5, 1.2, 1.6), base * CF(s, 0.6, 0), SLATE, M.Slate, true)
	end
end

-- The Solo and Duo gates behind the pads (M43: and the two PvP gates), and a light column over
-- each pad. `C` is the gate's foot; its +Z side faces the pad.
local function gate(name: string, C: CFrame, width: number, tone: Color3, crest: (Model, CFrame) -> ())
	local g = group(name)
	for _, s in { -1, 1 } do
		part(g, "Pillar", V(2.2, 14, 2.2), C * CF(s * width / 2, 7, 0), STONE, M.Limestone, true)
		part(g, "Strip", V(0.35, 11, 0.1), C * CF(s * width / 2, 7, 1.15), tone, M.Neon)
		part(g, "PillarBase", V(2.8, 0.8, 2.8), C * CF(s * width / 2, 0.4, 0), CREAM, M.Limestone, true)
	end
	part(g, "Lintel", V(width + 3.4, 2.4, 2.6), C * CF(0, 15.2, 0), STONE, M.Limestone)
	part(g, "LintelStrip", V(width + 1, 0.3, 0.1), C * CF(0, 14.1, 1.35), tone, M.Neon)
	local beam = cyl(g, "Beam", 4.6, 12, C * CF(0, 7, 7.5), tone, M.Neon)
	beam.Transparency, beam.CastShadow = 0.9, false
	crest(g, C * CF(0, 18.4, 0.2))
end
gate("SoloGate", CF(-20, 0, -27.5), 14, GOLD, function(g, at)
	part(g, "Sun", V(0.2, 3.6, 3.6), at * FACE_Z, GOLD, M.Neon, false, CYLINDER)
	for k = 0, 7 do
		local a = k * math.pi / 4
		part(g, "Ray", V(0.3, 1, 0.1), at * CF(math.cos(a) * 2.5, math.sin(a) * 2.5, 0) * CFrame.Angles(0, 0, a - math.pi / 2), GOLD, M.Neon)
	end
end)
gate("DuoGate", CF(20, 0, -27.5), 18, CYAN, function(g, at)
	part(g, "Sun", V(0.2, 3.2, 3.2), at * CF(-1.3, 0, 0) * FACE_Z, GOLD, M.Neon, false, CYLINDER)
	local moon = part(g, "Moon", V(0.2, 3.2, 3.2), at * CF(1.4, 0, 0.05) * FACE_Z, PALE, M.Neon, false, CYLINDER)
	cut(moon, { part(g, "Cut", V(1, 2.7, 2.7), at * CF(1.95, 0.3, 0.05) * FACE_Z, PALE, M.Neon, false, CYLINDER) })
end)
-- M43: the PvP gates south of their pads, facing north; crest: two crossed blades of light.
local function blades(g: Model, at: CFrame)
	for _, s in { -1, 1 } do
		local tilt = at * CFrame.Angles(0, 0, s * math.pi / 4)
		part(g, "Blade", V(0.35, 4.6, 0.15), tilt * CF(0, 0.5, 0), EMBER, M.Neon)
		part(g, "Hilt", V(1.5, 0.3, 0.2), tilt * CF(0, -1.9, 0), GOLD, M.Neon)
	end
end
gate("PvpFriendGate", CF(-24, 0, 43.5) * CFrame.Angles(0, math.pi, 0), 18, EMBER, blades)
gate("PvpRandomGate", CF(24, 0, 43.5) * CFrame.Angles(0, math.pi, 0), 14, EMBER, blades)

-- The Mythic Armory on the west side: the six Mythic guns turning on pedestals.
local armory = group("MythicArmory")
local A = CF(-40, 0, 13)
part(armory, "Platform", V(10, 0.4, 25), A * CF(0, 0.4, 0), STONE, M.Limestone, true)
for _, xz in { { -4.5, -12 }, { 4.5, -12 }, { -4.5, 12 }, { 4.5, 12 } } do
	part(armory, "Post", V(0.9, 9, 0.9), A * CF(xz[1], 4.5, xz[2]), CREAM, M.Marble, true)
end
part(armory, "BackWall", V(1, 4, 25), A * CF(-4.6, 2, 0), SLATE, M.Slate, true)
part(armory, "Roof", V(12, 0.9, 27), A * CF(0, 9.4, 0), SLATE, M.Slate)
part(armory, "RoofTrim", V(0.15, 0.3, 27), A * CF(6.05, 9.4, 0), GOLD, M.Neon)
board(armory, "ArmorySign", V(0.4, 2.2, 12), A * CF(6.15, 7.8, 0), Enum.NormalId.Right, "MYTHIC ARMORY", "F at a gun: rent it. G: browse all skins", HEX("FFD24A"))
local template = ReplicatedStorage:FindFirstChild("GunPreview") :: Model?
local Shared
do -- a fresh copy, so the Command Bar never runs a cached old Shared
	local copy = ReplicatedStorage.Shared:Clone()
	copy.Parent = ServerStorage
	Shared = require(copy) :: any
	copy:Destroy()
end
local guns = 0
for i, id in MYTHICS do
	local z = -10 + (i - 1) * 4
	cyl(armory, "Pedestal", 1, 3, A * CF(0.5, 2.1, z), CREAM, M.Marble, true)
	cyl(armory, "PedestalRing", 1.15, 0.12, A * CF(0.5, 3.66, z), MYTHIC, M.Neon)
	if template then
		local gun = template:Clone()
		gun.Name = "ArmoryGun_" .. id
		gun.Parent = armory
		Shared.dressGun(gun, id)
		for _, p in gun:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			end
		end
		local box = gun:GetBoundingBox()
		local centre = CF(LO) * A * CF(0.5, 4.8, z) * CFrame.Angles(0, (i - 1) * 0.9, 0)
		gun:PivotTo(centre * box:ToObjectSpace(gun:GetPivot()))
		spin(gun, centre, 0.6)
		guns += 1
	end
end
if not template then
	warn("[BuildLobbyDecor] no ReplicatedStorage.GunPreview: run SetupPlace first, then this again")
end

-- The Spin Wheel on the east side, facing the plaza (west). HUDClient draws the wheel.
local wheel = group("SpinWheel")
local W = CF(40, 0, 12)
cyl(wheel, "WheelBase", 4.15, 0.5, W * CF(0, 0.25, 0), STONE, M.Limestone, true)
part(wheel, "WheelPost", V(1.2, 8, 1.2), W * CF(0.6, 4, 0), SLATE, M.Slate, true)
part(wheel, "WheelBack", V(0.5, 10.2, 10.2), W * CF(0.1, 9, 0), SLATE, M.Slate, false, CYLINDER)
part(wheel, "WheelScreen", V(10, 10, 0.05), W * CF(-0.2, 9, 0) * CFrame.Angles(0, math.pi / 2, 0), INK, M.SmoothPlastic).Transparency = 1 -- Front faces west
part(wheel, "WheelPointer", V(0.3, 1, 1), W * CF(-0.45, 14.4, 0) * CFrame.Angles(math.pi / 4, 0, 0), GOLD, M.Neon)
board(wheel, "WheelSign", V(0.4, 1.8, 7), W * CF(-0.2, 2.6, 0), Enum.NormalId.Left, "DAILY SPIN", "VIPs spin twice", CREAM)

-- The edge wall, 2.4 above the floor (a Humanoid steps up anything under about 2), and its
-- 24 lanterns: gold on the day (west) half, cyan on the night half.
local wall = group("EdgeWall")
for _, w in { { V(96, 2.6, 1), V(0, 1.3, -47.5) }, { V(96, 2.6, 1), V(0, 1.3, 47.5) }, { V(1, 2.6, 94), V(-47.5, 1.3, 0) }, { V(1, 2.6, 94), V(47.5, 1.3, 0) } } do
	part(wall, "EdgeWall", w[1], w[2], STONE, M.Limestone, true)
end
local lanterns = group("Lanterns")
local function lantern(x: number, z: number, tone: Color3)
	local m = Instance.new("Model")
	m.Name = "Lantern"
	m.Parent = lanterns
	part(m, "Post", V(0.5, 5, 0.5), V(x, 5.1, z), SLATE, M.Slate)
	light(part(m, "Lamp", V(1, 1.2, 1), V(x, 8.2, z), tone, M.Neon), tone, 14, 1.2)
	part(m, "Cap", V(1.4, 0.3, 1.4), V(x, 8.95, z), SLATE, M.Slate)
end
for _, v in { -40, -24, -8, 8, 24, 40 } do
	local tone = if v < 0 then GOLD else CYAN
	lantern(v, -47.5, tone)
	lantern(v, 47.5, tone)
	lantern(-47.5, v, GOLD)
	lantern(47.5, v, CYAN)
end

-- Trees (the uploaded oak, or parts) and the planters by the spawn path.
local trees = group("Trees")
for _, t in { { -40, -38, LEAF_DAY }, { -40, 39, LEAF_DAY }, { 40, -38, LEAF_NIGHT }, { 40, 39, LEAF_NIGHT } } do
	local x, z, leaf = t[1], t[2], t[3]
	if hasOak then
		local base = CF(LO + V(x, 0, z)) * CFrame.Angles(0, (x * 7.3 + z * 3.1) % (2 * math.pi), 0)
		mesh(trees, "Oak_Trunk", "Oak_Base", base, 0.7, BARK, M.Wood)
		mesh(trees, "Oak_Leaves", "Oak_Base", base, 0.7, leaf, M.SmoothPlastic)
	else
		cyl(trees, "Trunk", 0.75, 8, CF(x, 4, z), BARK, M.Wood)
		for _, b in { { 0, 10, 0, 3.6 }, { 2.2, 8.6, 1, 2.6 }, { -2, 8.8, -1.2, 2.8 }, { 0.6, 12.2, -0.4, 2.4 } } do
			part(trees, "Leaves", V(b[4] * 2, b[4] * 2, b[4] * 2), V(x + b[1], b[2], z + b[3]), leaf, M.SmoothPlastic, false, Enum.PartType.Ball)
		end
	end
end
local planters = group("Planters")
for _, p in { { -6.5, GOLD, LEAF_DAY }, { 6.5, CYAN, LEAF_NIGHT } } do
	local x = p[1]
	part(planters, "Planter", V(3, 1, 12), V(x, 0.5, 18), CREAM, M.Limestone, true)
	for k = 0, 5 do
		local z = 13.5 + k * 1.8
		if hasBush then
			mesh(planters, "Bush_Leaves", nil, CF(LO + V(x, 1, z)) * CFrame.Angles(0, k * 1.7, 0), 0.6, p[3], M.SmoothPlastic, 0.15)
		else
			part(planters, "Bush", V(1.8, 1.8, 1.8), V(x, 1.4, z), p[3], M.SmoothPlastic, false, Enum.PartType.Ball)
		end
		part(planters, "Flower", V(0.6, 0.6, 0.6), V(x + (if k % 2 == 1 then 0.5 else -0.5), 2.1, z), p[2], M.SmoothPlastic, false, Enum.PartType.Ball)
	end
end

-- The island rock under the floor (the floor's bottom is y -2), down to y -45.
local rock = group("IslandRock")
part(rock, "Rock", V(94, 6, 94), V(0, -5, 0), ROCK, M.Rock)
for _, t in { { 46, -12.5, 1.5, 0 }, { 36, -22, -2, 1.5 }, { 25, -31.5, 1, -2 }, { 13, -40.5, -1, 1 } } do
	cyl(rock, "Rock", t[1], 9.5, CF(t[3], t[2], 2 + t[4]), ROCK, M.Rock)
end

local count = 0
for _, p in decor:GetDescendants() do
	if p:IsA("BasePart") then
		count += 1
	end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Build lobby decor")
print(string.format("[BuildLobbyDecor] done: %d parts, %d guns", count, guns))
