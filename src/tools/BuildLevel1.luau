-- BuildLevel1: NOT a game script. Paste the whole file into Studio's Command Bar (edit mode)
-- and press Enter. It builds the Level 1 greybox, Workspace.Levels.Level1, from the parts
-- list in design/levels/level-1-first-light.md (section 4), puts Workspace.SpawnLocation on
-- its first checkpoint (PLAN.md 5.2), and builds a stand-in Level2 (a floor and a start pad)
-- when no Level 2 exists yet, so the Level 1 exit has somewhere to lead.
-- Safe to run again: it rebuilds only the Level1 folder (and its own stand-in Level2).
-- Not built here: the NPCs with speech bubbles (section 9) and the art pass (section 10).

local CollectionService = game:GetService("CollectionService")

local CREAM = Color3.fromHex("FFF4D6") -- SolaraCream
local GOLD = Color3.fromHex("F2B53A") -- SolaraGold
local TEAL = Color3.fromHex("2BB3A3") -- SolaraTeal
local EMBER = Color3.fromHex("E07A2E") -- SolaraEmber
local CYAN = Color3.fromHex("5CE1E6") -- LunaraCyan
local VIOLET = Color3.fromHex("6C4AB6") -- LunaraViolet
local STAR = Color3.fromHex("E8F0FF") -- LunaraStar

local levels = workspace:FindFirstChild("Levels")
if not levels then
	levels = Instance.new("Folder")
	levels.Name = "Levels"
	levels.Parent = workspace
end

-- A fresh, empty level folder. An old one with the same name is taken out first.
local function levelFolder(name, index, title, killY)
	local old = levels:FindFirstChild(name)
	if old then
		old.Parent = nil -- not Destroy: that word makes Studio show a warning dialog
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder:SetAttribute("LevelIndex", index)
	folder:SetAttribute("Title", title)
	folder:SetAttribute("KillY", killY)
	folder.Parent = levels
	return folder
end

-- One row of a parts list. `spec` may hold: tags = { ... }, attrs = { name = value },
-- solid = false (CanCollide off), see = 0..1 (Transparency), neon = true.
local function part(folder, origin, name, size, position, color, spec)
	spec = spec or {}
	local inst = Instance.new("Part")
	inst.Name = name
	inst.Anchored = true
	inst.Material = if spec.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	inst.Color = color
	inst.Size = size
	inst.Position = origin + position
	inst.CanCollide = spec.solid ~= false
	inst.Transparency = spec.see or 0
	for _, tag in spec.tags or {} do
		CollectionService:AddTag(inst, tag)
	end
	for key, value in spec.attrs or {} do
		inst:SetAttribute(key, value)
	end
	inst.Parent = folder
	return inst
end

-- A checkpoint pad: walk-through, facing east (Orientation Y = -90, PLAN.md 3.4 and V23).
local function pad(folder, origin, order, position)
	local inst = part(folder, origin, "CP" .. order .. "_Pad", Vector3.new(8, 1, 8), position, GOLD, {
		tags = { "Checkpoint" },
		attrs = { Order = order, StartWorld = "Day" },
		solid = false,
		see = 0.3,
	})
	inst.CFrame = CFrame.new(inst.Position) * CFrame.Angles(0, math.rad(-90), 0)
	return inst
end

local V = Vector3.new
local O = Vector3.zero -- Level 1 origin (PLAN.md 3.4: level n starts at X = (n - 1) * 600)
local L1 = levelFolder("Level1", 1, "First Light", -50)

local day = { tags = { "DayOnly" } }
local night = { tags = { "NightOnly" } }
local dayDecor = { tags = { "DayOnly" }, solid = false, see = 0.5 }
local nightDecor = { tags = { "NightOnly" }, solid = false, neon = true }

-- Beat 1: dock and tall step
part(L1, O, "DockMain", V(30, 2, 16), V(11, -1, 0), CREAM)
local cp0 = pad(L1, O, 0, V(0, 0.5, 0))
part(L1, O, "DockRail_N", V(8, 2, 1), V(0, 1, -7.5), EMBER)
part(L1, O, "DockRail_S", V(8, 2, 1), V(0, 1, 7.5), EMBER)
part(L1, O, "DockRail_W", V(1, 2, 16), V(-3.5, 1, 0), EMBER)
part(L1, O, "TallStep", V(10, 11, 16), V(21, 5.5, 0), CREAM)
part(L1, O, "NightShroom_1", V(2, 3, 2), V(10, 1.5, -3), CYAN, nightDecor)
part(L1, O, "NightShroom_2", V(2, 3, 2), V(12, 1.5, 0), CYAN, nightDecor)
part(L1, O, "NightShroom_3", V(2, 3, 2), V(14, 1.5, 3), CYAN, nightDecor)
pad(L1, O, 1, V(20, 11.5, 0))

-- Beat 2: glass bridge
part(L1, O, "GlassBridge", V(20, 1, 6), V(36, 10.5, 0), GOLD, { tags = { "DayOnly" }, see = 0.3 })
part(L1, O, "BridgeGlassRail_N", V(20, 2, 0.5), V(36, 12, -3.25), GOLD, dayDecor)
part(L1, O, "BridgeGlassRail_S", V(20, 2, 0.5), V(36, 12, 3.25), GOLD, dayDecor)
part(L1, O, "BrokenStub_W", V(4, 1, 6), V(28, 10.5, 0), CYAN, nightDecor)
part(L1, O, "BrokenStub_E", V(4, 1, 6), V(44, 10.5, 0), CYAN, nightDecor)
part(L1, O, "SunIsland", V(20, 2, 16), V(56, 10, 0), CREAM)
pad(L1, O, 2, V(50, 11.5, 0))
-- The sea: the level's only hazard. Walk-through, but it still feels a touch.
part(L1, O, "Sunwater", V(250, 1, 80), V(105, -10.5, 0), TEAL, { tags = { "Hazard" }, solid = false, see = 0.2 })

-- Beat 3: petal hop
for index, x in { 72, 82, 92 } do
	part(L1, O, "Petal_" .. index, V(4, 2, 4), V(x, 10, 0), GOLD, day)
	part(L1, O, "PetalBud_" .. index, V(3, 3, 3), V(x, 12.5, 0), VIOLET, { tags = { "NightOnly" }, solid = false })
end
part(L1, O, "MoonCap_Route", V(8, 2, 8), V(105, 10, 0), VIOLET, night)
part(L1, O, "MoonCap_Shard", V(8, 2, 8), V(92, 10, -13), VIOLET, night)
part(L1, O, "StarShard_L1", V(2, 2, 2), V(92, 13, -13), STAR, {
	tags = { "StarShard", "NightOnly" },
	attrs = { ShardId = "L1" },
	solid = false,
	neon = true,
})
part(L1, O, "BigSunflower", V(6, 30, 6), V(82, 15, 24), GOLD, { solid = false })

-- Beat 4: twin plates. Plates are half-sunk: their centre is at the floor top.
part(L1, O, "Plaza", V(24, 2, 24), V(125, 10, 0), CREAM)
pad(L1, O, 3, V(118, 11.5, 0))
part(L1, O, "PlateGate_Day", V(6, 1, 6), V(127, 11, -6), GOLD, { tags = { "Plate", "DayOnly" }, attrs = { Signal = "L1_Gate" } })
part(L1, O, "PlateGate_Night", V(6, 1, 6), V(127, 11, 6), CYAN, { tags = { "Plate", "NightOnly" }, attrs = { Signal = "L1_Gate" } })
part(L1, O, "Drawbridge", V(20, 1, 8), V(147, -14.5, 0), EMBER, {
	tags = { "Mover" },
	attrs = { Signal = "L1_Gate", MoveOffset = V(0, 25, 0), MoveTime = 2, Latch = true },
})

-- Beat 5: dawn door
part(L1, O, "DawnIsle", V(24, 2, 24), V(169, 10, 0), CREAM)
pad(L1, O, 4, V(162, 11.5, 0))
part(L1, O, "SunPetal_Plate", V(6, 2, 6), V(190, 10, -9), CREAM, day)
part(L1, O, "PlateExit_Day", V(6, 1, 6), V(190, 11, -9), GOLD, { tags = { "Plate", "DayOnly" }, attrs = { Signal = "L1_Exit" } })
part(L1, O, "MoonCap_Plate", V(8, 2, 8), V(191, 10, 5), VIOLET, night)
part(L1, O, "PlateExit_Night", V(6, 1, 6), V(191, 11, 5), CYAN, { tags = { "Plate", "NightOnly" }, attrs = { Signal = "L1_Exit" } })
part(L1, O, "DoorStep", V(10, 2, 10), V(210, 10, 0), CREAM)
part(L1, O, "DawnDoor", V(1, 18, 10), V(211, 20, 0), EMBER, {
	tags = { "Mover" },
	attrs = { Signal = "L1_Exit", MoveOffset = V(0, 18, 0), MoveTime = 1.5, Latch = true },
})
part(L1, O, "DoorWall_N", V(1, 18, 10), V(211, 20, -10), CREAM)
part(L1, O, "DoorWall_S", V(1, 18, 10), V(211, 20, 10), CREAM)
part(L1, O, "ExitPortal", V(2, 8, 8), V(213.5, 15, 0), GOLD, {
	tags = { "Exit" },
	attrs = { NeedsLantern = false },
	solid = false,
	see = 0.3,
	neon = true,
})

-- Stand-in Level 2, only until the real one is built (M6). Never replaces a real Level 2.
local level2 = nil
for _, folder in levels:GetChildren() do
	if folder:GetAttribute("LevelIndex") == 2 and not folder:GetAttribute("StandIn") then
		level2 = folder
	end
end
if not level2 then
	local L2 = levelFolder("Level2", 2, "Sleeping Sentries", -50)
	L2:SetAttribute("StandIn", true)
	local origin = V(600, 0, 0)
	part(L2, origin, "Floor", V(24, 2, 24), V(0, -1, 0), CREAM)
	pad(L2, origin, 0, V(0, 0.5, 0))
	print("[BuildLevel1] built a stand-in Level2 (floor and start pad) at X = 600")
end

-- The place's one ordinary spawn sits on Level 1's first checkpoint (PLAN.md 5.2). Every
-- other spawn is switched off, and the template's Baseplate would cut through the level.
local baseplate = workspace:FindFirstChild("Baseplate")
if baseplate then
	baseplate.Parent = nil
	print("[BuildLevel1] removed Workspace.Baseplate (its top is at y 0, inside the level)")
end
local spawnPad = workspace:FindFirstChild("SpawnLocation")
if not (spawnPad and spawnPad:IsA("SpawnLocation")) then
	spawnPad = Instance.new("SpawnLocation")
	spawnPad.Name = "SpawnLocation"
	spawnPad.Parent = workspace
end
for _, inst in workspace:GetDescendants() do
	if inst:IsA("SpawnLocation") and inst ~= spawnPad and inst.Enabled then
		inst.Enabled = false
		print("[BuildLevel1] switched off spawn: " .. inst:GetFullName())
	end
end
for _, child in spawnPad:GetChildren() do
	if child:IsA("Decal") then
		child.Parent = nil
	end
end
spawnPad.Enabled = true
spawnPad.Neutral = true
spawnPad.Duration = 0 -- no force-field bubble
spawnPad.Anchored = true
spawnPad.CanCollide = false
spawnPad.CanTouch = false
spawnPad.CanQuery = false
spawnPad.Transparency = 1
spawnPad.Size = Vector3.new(8, 1, 8)
spawnPad.CFrame = cp0.CFrame

game:GetService("ChangeHistoryService"):SetWaypoint("Build Level 1")
print(string.format("[BuildLevel1] done: Workspace.Levels.Level1 built, %d parts", #L1:GetChildren()))
