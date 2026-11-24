-- BuildLevels: NOT a game script. Paste the whole file into Studio's Command Bar (edit mode)
-- and press Enter. It builds the level greyboxes from the parts lists (section 4) of the
-- level documents in design/levels:
--   Workspace.Levels.Level1  level-1-first-light.md        (M5)
--   Workspace.Levels.Level2  level-2-sleeping-sentries.md  (M6)
--   Workspace.Levels.Level3  level-3-the-relay.md          (M7)
--   Workspace.Levels.Level4  level-4-seesaw.md             (M8)
--   Workspace.Levels.Level5  level-5-lens-workshop.md      (M18)
--   Workspace.Levels.Level6  level-6-mirror-works.md       (M18)
--   Workspace.Levels.Level7  level-5-eclipse-tower.md      (M9; Level 5 until M18)
-- It also puts Workspace.SpawnLocation on Level 1's first checkpoint (PLAN.md 5.2).
-- Safe to run again: it rebuilds only the level folders named above (and its own stand-in).
-- Not built here: the NPCs with speech bubbles (section 9), decor models and the art pass
-- (section 10). Colours are greybox colours: floors are light so the route reads clearly.

local CollectionService = game:GetService("CollectionService")

local CREAM = Color3.fromHex("FFF4D6") -- SolaraCream
local GOLD = Color3.fromHex("F2B53A") -- SolaraGold
local TEAL = Color3.fromHex("2BB3A3") -- SolaraTeal
local EMBER = Color3.fromHex("E07A2E") -- SolaraEmber
local CYAN = Color3.fromHex("5CE1E6") -- LunaraCyan
local VIOLET = Color3.fromHex("6C4AB6") -- LunaraViolet
local STAR = Color3.fromHex("E8F0FF") -- LunaraStar
local INDIGO = Color3.fromHex("2A2466") -- LunaraIndigo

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
-- solid = false (CanCollide off), see = 0..1 (Transparency), neon = true, mat = Enum.Material
-- (M21: each place's own materials, PLAN.md 2.15; mat wins over neon).
local function part(folder, origin, name, size, position, color, spec)
	spec = spec or {}
	local inst = Instance.new("Part")
	inst.Name = name
	inst.Anchored = true
	inst.Material = spec.mat or if spec.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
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
local function pad(folder, origin, order, position, startWorld)
	local inst = part(folder, origin, "CP" .. order .. "_Pad", Vector3.new(8, 1, 8), position, GOLD, {
		tags = { "Checkpoint" },
		attrs = { Order = order, StartWorld = startWorld or "Day" },
		solid = false,
		see = 0.3,
	})
	inst.CFrame = CFrame.new(inst.Position) * CFrame.Angles(0, math.rad(-90), 0)
	return inst
end

-- A pedestal (PLAN.md 2.7): 4 x 4 x 4, solid, never world-tagged, facing east like a pad.
local function pedestal(folder, origin, order, position, startWorld, name)
	local inst = part(folder, origin, name or ("P" .. order), Vector3.new(4, 4, 4), position, CREAM, {
		tags = { "Pedestal" },
		attrs = { Order = order, StartWorld = startWorld },
	})
	inst.CFrame = CFrame.new(inst.Position) * CFrame.Angles(0, math.rad(-90), 0)
	return inst
end

-- A walk-through sign on the north wall, with its text facing south into the corridor.
local function sign(folder, origin, name, position, text)
	local inst = part(folder, origin, name, Vector3.new(8, 4, 0.5), position, INDIGO, { solid = false })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- the +Z face
	gui.Parent = inst
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = STAR
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextWrapped = true
	label.Text = text
	label.Parent = gui
	return inst
end

local V = Vector3.new

----------------------------------------------------------------------------------------
-- Level 1: First Light
----------------------------------------------------------------------------------------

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
part(L1, O, "Sunwater", V(250, 1, 80), V(105, -10.5, 0), TEAL, { tags = { "Hazard" }, solid = false, see = 1 }) -- M25: invisible, the ocean far below is the look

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

----------------------------------------------------------------------------------------
-- Level 2: Sleeping Sentries
----------------------------------------------------------------------------------------

local O2 = V(600, 0, 0)
local L2 = levelFolder("Level2", 2, "Sleeping Sentries", -50)

-- Floors (top y 0) and hedges (18 tall; the three nook walls are 22)
part(L2, O2, "Floor_Hall", V(156, 2, 12), V(72, -1, 0), CREAM)
part(L2, O2, "Floor_Dais", V(12, 2, 12), V(144, -1, 12), CREAM)
part(L2, O2, "Floor_Nook", V(16, 2, 22), V(92, -1, -17), CREAM)
part(L2, O2, "Floor_I1", V(50, 2, 12), V(197, -1, 0), CREAM)
part(L2, O2, "Floor_N2", V(106, 2, 12), V(297, -1, 0), CREAM)
part(L2, O2, "Hedge_W", V(2, 18, 12), V(-7, 9, 0), TEAL)
part(L2, O2, "Hedge_HallN1", V(90, 18, 2), V(39, 9, -7), TEAL)
part(L2, O2, "Hedge_HallN2", V(50, 18, 2), V(125, 9, -7), TEAL)
part(L2, O2, "Hedge_S1", V(144, 18, 2), V(66, 9, 7), TEAL)
part(L2, O2, "Hedge_Nook_W", V(2, 22, 22), V(83, 11, -17), TEAL)
part(L2, O2, "Hedge_Nook_E", V(2, 22, 22), V(101, 11, -17), TEAL)
part(L2, O2, "Hedge_Nook_N", V(18, 22, 2), V(92, 11, -29), TEAL)
part(L2, O2, "Hedge_Dais_W", V(2, 18, 12), V(137, 9, 12), TEAL)
part(L2, O2, "Hedge_Dais_E", V(2, 18, 12), V(151, 9, 12), TEAL)
part(L2, O2, "Hedge_Dais_S", V(16, 18, 2), V(144, 9, 19), TEAL)
part(L2, O2, "Hedge_I1N", V(50, 18, 2), V(197, 9, -7), TEAL)
part(L2, O2, "Hedge_I1S", V(50, 18, 2), V(197, 9, 7), TEAL)
part(L2, O2, "Hedge_N2N", V(106, 18, 2), V(297, 9, -7), TEAL)
part(L2, O2, "Hedge_N2S", V(106, 18, 2), V(297, 9, 7), TEAL)
part(L2, O2, "CloudSea", V(400, 1, 140), V(160, -10.5, 0), CREAM, { tags = { "Hazard" }, solid = false, see = 1 }) -- M25: invisible, the ocean far below is the look

-- Checkpoints. CP3 starts in Night: you arrive on the island over the Night bridge.
pad(L2, O2, 0, V(0, 0.5, 0))
pad(L2, O2, 1, V(40, 0.5, 0))
pad(L2, O2, 2, V(114, 0.5, 0))
pad(L2, O2, 3, V(178, 0.5, 0), "Night")
pad(L2, O2, 4, V(248, 0.5, 0))
pad(L2, O2, 5, V(309, 0.5, 0))

-- Thorns: a hazard in Night only, walk-through
for index, x in { 72, 266, 324 } do
	part(L2, O2, "ThornField_" .. index, V(20, 1, 12), V(x, 0.5, 0), VIOLET, { tags = { "Hazard", "NightOnly" }, solid = false })
end

-- The two cross-world levers: a Day plate swings in a Night bridge, and the other way round.
-- Each bridge rests under the cloud sea, lying north-south, and turns 90 degrees as it rises.
part(L2, O2, "PlateSun", V(6, 1, 6), V(144, 0, 12), GOLD, { tags = { "Plate", "DayOnly" }, attrs = { Signal = "L2_Bridge" } })
part(L2, O2, "SundialBridge", V(6, 1, 28), V(161, -14.5, 0), GOLD, {
	tags = { "Mover", "NightOnly" },
	attrs = { Signal = "L2_Bridge", MoveOffset = V(0, 14, 0), TurnDegrees = 90, MoveTime = 3, Latch = true },
})
part(L2, O2, "PlateMoon", V(6, 1, 6), V(214, 0, 0), CYAN, { tags = { "Plate", "NightOnly" }, attrs = { Signal = "L2_MoonBridge" } })
part(L2, O2, "MoonBridge", V(6, 1, 28), V(233, -14.5, 0), STAR, {
	tags = { "Mover", "DayOnly" },
	attrs = { Signal = "L2_MoonBridge", MoveOffset = V(0, 14, 0), TurnDegrees = 90, MoveTime = 3, Latch = true },
})
part(L2, O2, "Sundial_Decor", V(3, 6, 3), V(144, 3, 15.5), EMBER, { solid = false })
part(L2, O2, "Moondial_Decor", V(3, 6, 3), V(214, 3, 3), CYAN, { solid = false })

-- The shard nook: a Day-only balcony 11 up
part(L2, O2, "ShardLedge", V(8, 2, 8), V(92, 10, -23), GOLD, day)
part(L2, O2, "StarShard_L2", V(2, 2, 2), V(92, 13, -23), STAR, {
	tags = { "StarShard", "DayOnly" },
	attrs = { ShardId = "L2" },
	solid = false,
	neon = true,
})
part(L2, O2, "MoonRing", V(8, 0.2, 1), V(92, 0.1, -12), CYAN, { solid = false, neon = true })

part(L2, O2, "ExitPortal", V(2, 8, 8), V(344, 4, 0), GOLD, {
	tags = { "Exit" },
	attrs = { NeedsLantern = false },
	solid = false,
	see = 0.3,
	neon = true,
})

-- Sentries: a walk-through statue (PLAN.md Q16) and a Sweeper model. The tags go on the
-- Beam, not on the model, so only the beam disappears at Night. At rest it points south.
for _, row in { { "S1", 24, 8 }, { "S2", 100, 6 }, { "S3", 132, 6 }, { "S4", 196, 6 }, { "S5", 294, 5 } } do
	local name, x, sweepTime = row[1], row[2], row[3]
	local statue = part(L2, O2, "Sentry_" .. name, V(3, 6, 3), V(x, 3, -4.5), CREAM, { solid = false })
	statue.CanTouch = false
	statue.CanQuery = false

	local sweeper = Instance.new("Model")
	sweeper.Name = "Sweeper_" .. name
	sweeper:SetAttribute("SweepDegrees", 120)
	sweeper:SetAttribute("SweepTime", sweepTime)
	CollectionService:AddTag(sweeper, "Sweeper")
	sweeper.PrimaryPart = part(sweeper, O2, "Pivot", V(1, 1, 1), V(x, 3, -3), GOLD, { solid = false })
	part(sweeper, O2, "Beam", V(2, 2, 10), V(x, 3, 2), GOLD, {
		tags = { "Hazard", "DayOnly" },
		solid = false,
		see = 0.3,
		neon = true,
	})
	sweeper.Parent = L2
end

----------------------------------------------------------------------------------------
-- Level 3: The Relay
----------------------------------------------------------------------------------------

local O3 = V(1200, 0, 0)
local L3 = levelFolder("Level3", 3, "The Relay", -52)

-- Cave shell. The walls beside the gates reach y 38, the others y 36; DeepDark is the
-- only hazard.
part(L3, O3, "Cave_WallW", V(2, 48, 24), V(-11, 12, 0), INDIGO)
part(L3, O3, "Cave_WallN", V(520, 50, 2), V(248, 13, -11), INDIGO)
part(L3, O3, "Cave_WallS_1", V(86, 48, 2), V(31, 12, 11), INDIGO)
part(L3, O3, "Cave_WallS_2", V(410, 50, 2), V(303, 13, 11), INDIGO)
part(L3, O3, "Cave_WallE", V(2, 48, 24), V(507, 12, 0), INDIGO)
part(L3, O3, "DeepDark", V(600, 1, 200), V(250, -12.5, 30), INDIGO, { tags = { "Hazard" }, solid = false })

-- Beat 1: lantern hall
part(L3, O3, "Floor_B1", V(54, 2, 20), V(17, -1, 0), CREAM)
pad(L3, O3, 0, V(0, 0.5, 0))
pedestal(L3, O3, 1, V(14, 2, -6), "Day")
pedestal(L3, O3, 2, V(38, 2, -6), "Day")
sign(L3, O3, "Sign_Lantern", V(6, 3, -9.75), "F or X button or tap: take or place the lantern. You cannot press E while you hold it.")

-- The lantern: one Model with a PrimaryPart, standing on P1 (the server keeps it non-solid).
local lantern = Instance.new("Model")
lantern.Name = "Lantern"
CollectionService:AddTag(lantern, "Lantern")
local lanternBody = part(lantern, O3, "Body", V(2, 3, 2), V(14, 5.5, -6), GOLD, { solid = false, neon = true })
lanternBody.CanTouch = false
lanternBody.CanQuery = false
lanternBody.Massless = true
local lanternLight = Instance.new("PointLight")
lanternLight.Color = GOLD
lanternLight.Brightness = 2
lanternLight.Range = 20
lanternLight.Parent = lanternBody
lantern.PrimaryPart = lanternBody
lantern.Parent = L3

-- Beat 2: hand-off. Chasms are 24 wide; bridges are 28 long with 2 of overlap each side.
part(L3, O3, "DayBridge_1", V(28, 2, 8), V(56, -1, 0), TEAL, day)
part(L3, O3, "Floor_I3", V(36, 2, 20), V(86, -1, 0), CREAM)
pedestal(L3, O3, 3, V(86, 2, -6), "Night")
part(L3, O3, "NightBridge_1", V(28, 2, 8), V(116, -1, 0), STAR, night)

-- Beat 3: held gate 1. A Night plate holds the door open; it is NOT latched.
part(L3, O3, "Floor_I4", V(44, 2, 20), V(150, -1, 0), CREAM)
pedestal(L3, O3, 4, V(136, 2, -6), "Day")
part(L3, O3, "PlateNight_1", V(6, 1, 6), V(150, 0, 6), CYAN, { tags = { "Plate", "NightOnly" }, attrs = { Signal = "L3_Gate1" } })
part(L3, O3, "Gate_1", V(4, 20, 22), V(166, 10, 0), EMBER, {
	tags = { "Mover" },
	attrs = { Signal = "L3_Gate1", MoveOffset = V(0, -21, 0), MoveTime = 1 },
})
sign(L3, O3, "Sign_Gate1", V(160, 3, -9.75), "This door is open only while the moon plate is pressed.")
part(L3, O3, "DayBridge_2", V(28, 2, 8), V(184, -1, 0), TEAL, day)

-- Beat 4: stepping stones. A Day plate holds the door; the stretch is Night.
part(L3, O3, "Floor_I5", V(44, 2, 20), V(218, -1, 0), CREAM)
pedestal(L3, O3, 5, V(204, 2, -6), "Night")
part(L3, O3, "PlateDay_2", V(6, 1, 6), V(218, 0, 6), GOLD, { tags = { "Plate", "DayOnly" }, attrs = { Signal = "L3_Gate2" } })
part(L3, O3, "Gate_2", V(4, 20, 22), V(234, 10, 0), EMBER, {
	tags = { "Mover" },
	attrs = { Signal = "L3_Gate2", MoveOffset = V(0, -21, 0), MoveTime = 1 },
})
sign(L3, O3, "Sign_Gate2", V(226, 3, -9.75), "This door is open only while the sun plate is pressed.")
for index, x in { 253, 273, 295 } do
	part(L3, O3, "Stone_" .. index, V(10, 2, 8), V(x, -1, 0), VIOLET, night)
end

-- Beat 5: relay run
part(L3, O3, "Floor_I6", V(40, 2, 20), V(330, -1, 0), CREAM)
pedestal(L3, O3, 6, V(318, 2, -6), "Day")
for index, x in { 359, 371, 383 } do
	part(L3, O3, "DayStep_" .. index, V(6, 2, 6), V(x, -1, 0), GOLD, day)
end
part(L3, O3, "Floor_I7", V(34, 2, 20), V(409, -1, 0), CREAM)
pedestal(L3, O3, 7, V(400, 2, -6), "Night")
part(L3, O3, "NightStone_1", V(10, 2, 8), V(441, -1, 0), VIOLET, night)
part(L3, O3, "NightStone_2", V(10, 2, 8), V(463, -1, 0), VIOLET, night)
part(L3, O3, "Floor_I8", V(28, 2, 20), V(492, -1, 0), CREAM)
part(L3, O3, "ExitPortal", V(2, 8, 8), V(498, 4, 0), GOLD, {
	tags = { "Exit" },
	attrs = { NeedsLantern = true },
	solid = false,
	see = 0.3,
	neon = true,
})

-- Star Shard cove, south of island I3
part(L3, O3, "Floor_Cove", V(24, 2, 12), V(86, -1, 16), CREAM)
part(L3, O3, "TP_Shard", V(8, 2, 8), V(86, -1, 32), GOLD, day)
part(L3, O3, "Cap_Shard", V(8, 2, 8), V(86, -1, 47), VIOLET, night)
part(L3, O3, "StarShard_L3", V(2, 2, 2), V(86, 2, 47), STAR, {
	tags = { "StarShard", "NightOnly" },
	attrs = { ShardId = "L3" },
	solid = false,
	neon = true,
})
part(L3, O3, "Cove_WallW", V(2, 34, 44), V(73, 5, 32), INDIGO)
part(L3, O3, "Cove_WallE", V(2, 34, 44), V(99, 5, 32), INDIGO)
part(L3, O3, "Cove_WallBack", V(28, 34, 2), V(86, 5, 53), INDIGO)

----------------------------------------------------------------------------------------
-- Level 4: Seesaw
----------------------------------------------------------------------------------------

local O4 = V(1800, 0, 0)
local L4 = levelFolder("Level4", 4, "Seesaw", -50)

-- A floating marker lamp, 7 above a stone's top: gold over a Day stone, cyan over a Night
-- stone. Scenery in Both worlds that never blocks (level document 4.3).
local function lamp(folder, origin, stone, color)
	local inst = part(folder, origin, "Lamp_" .. stone.Name, V(1.5, 1.5, 1.5), stone.Position - origin + V(0, stone.Size.Y / 2 + 7, 0), color, { solid = false, neon = true })
	inst.Shape = Enum.PartType.Ball
	inst.CanQuery = false
	inst.CanTouch = false
	return inst
end

-- Beat 1: start deck, plank, Dock1, the 11-tall RimWall and the Rim behind it
part(L4, O4, "L4_StartDeck", V(20, 2, 20), V(0, -1, 0), CREAM)
pad(L4, O4, 0, V(0, 0.5, 0))
part(L4, O4, "L4_Plank", V(16, 2, 8), V(18, -1, 0), CREAM)
part(L4, O4, "L4_Dock1", V(24, 2, 24), V(38, -1, 0), CREAM)
part(L4, O4, "L4_RimWall", V(4, 13, 40), V(48, 4.5, 0), EMBER)
part(L4, O4, "L4_Rim", V(12, 10, 24), V(56, 3, 0), CREAM)
pad(L4, O4, 1, V(56, 8.5, 0))
local zone4 = part(L4, O4, "L4_Zone", V(364, 72, 100), V(212, 24, 0), CYAN, {
	tags = { "Zone" },
	attrs = { SwitchMode = "Linked" },
	solid = false,
	see = 1,
})
zone4.CanTouch = false
zone4.CanQuery = false
part(L4, O4, "L4_CloudSea", V(520, 1, 160), V(190, -10.5, 0), CREAM, { tags = { "Hazard" }, solid = false, see = 1 }) -- M25: invisible, the ocean far below is the look

-- Docks, checkpoints, the Perch side trip
part(L4, O4, "L4_Dock2", V(24, 2, 24), V(142, 7, 0), CREAM)
pad(L4, O4, 2, V(142, 8.5, 0))
part(L4, O4, "L4_Dock3", V(32, 2, 24), V(238, 22, 0), CREAM)
pad(L4, O4, 3, V(238, 23.5, 0))
local perch = part(L4, O4, "L4_Perch", V(12, 2, 12), V(230, 22, 29), INDIGO, night)
local perchReturn = part(L4, O4, "L4_PerchReturn", V(10, 2, 6), V(245, 22, 26), GOLD, day)
lamp(L4, O4, perch, CYAN)
lamp(L4, O4, perchReturn, GOLD)
part(L4, O4, "StarShard_L4", V(2, 2, 2), V(230, 25, 29), STAR, {
	tags = { "StarShard", "NightOnly" },
	attrs = { ShardId = "L4" },
	solid = false,
	neon = true,
})

-- Beat 4: the Turnstile Hall, four walls that each exist in one world
part(L4, O4, "L4_Hall", V(78, 2, 8), V(293, 22, 0), CREAM)
for index, x in { 264, 280, 296, 312 } do
	local isDay = index % 2 == 1
	part(L4, O4, "L4_Wall" .. index, V(4, 18, 24), V(x, 32, 0), if isDay then TEAL else VIOLET, if isDay then day else night)
end

-- Beat 5: the Night leap and the exit
part(L4, O4, "L4_Dock4", V(24, 2, 24), V(344, 22, 0), CREAM)
pad(L4, O4, 4, V(340, 23.5, 0))
part(L4, O4, "L4_FarDock", V(24, 2, 24), V(380, 22, 0), CREAM)
part(L4, O4, "L4_Exit", V(2, 8, 8), V(386, 27, 0), GOLD, {
	tags = { "Exit" },
	attrs = { NeedsLantern = false },
	solid = false,
	see = 0.3,
	neon = true,
})

-- Lane stones (level document 4.2): Night stones 12 x 2 x 8, Day stones 10 x 2 x 6.
for _, row in {
	{ "L4_B2_L1", "N", 74, 7, -9 }, { "L4_B2_L2", "D", 89, 7, -9 }, { "L4_B2_L3", "N", 106, 7, -9 }, { "L4_B2_L4", "D", 121, 7, -9 },
	{ "L4_B2_R1", "D", 71, 7, 9 }, { "L4_B2_R2", "N", 88, 7, 9 }, { "L4_B2_R3", "D", 103, 7, 9 }, { "L4_B2_R4", "N", 120, 7, 9 },
	{ "L4_B3_L1", "N", 166, 10, -9 }, { "L4_B3_L2", "D", 181, 13, -9 }, { "L4_B3_L3", "N", 198, 16, -9 }, { "L4_B3_L4", "D", 213, 19, -9 },
	{ "L4_B3_R1", "D", 163, 10, 9 }, { "L4_B3_R2", "N", 180, 13, 9 }, { "L4_B3_R3", "D", 195, 16, 9 }, { "L4_B3_R4", "N", 212, 19, 9 },
} do
	local isDay = row[2] == "D"
	local stone = part(L4, O4, row[1], if isDay then V(10, 2, 6) else V(12, 2, 8), V(row[3], row[4], row[5]), if isDay then GOLD else INDIGO, if isDay then day else night)
	lamp(L4, O4, stone, if isDay then GOLD else CYAN)
end

----------------------------------------------------------------------------------------
-- Levels 5 and 6: Lens Workshop and Mirror Works (M18, the Portal Lens, PLAN.md 2.14)
----------------------------------------------------------------------------------------

local BRASS = EMBER -- lens panels, the only brass in these levels (level-5-lens-workshop.md 10)

-- An 18-tall, 2-thick wall along z from x0 to x1, leaving out the 8-wide pieces centred on
-- `holes` (lens panels, receivers and the shard wall fill those).
local function wallLine(folder, origin, name, x0, x1, z, holes)
	table.sort(holes)
	local x = x0
	for _, centre in holes do
		if centre - 4 > x then
			part(folder, origin, name, V(centre - 4 - x, 18, 2), V((x + centre - 4) / 2, 9, z), TEAL)
		end
		x = centre + 4
	end
	if x1 > x then
		part(folder, origin, name, V(x1 - x, 18, 2), V((x + x1) / 2, 9, z), TEAL)
	end
end

-- A lens panel (PortalWall, y 0..8) in a wall line, with a plain header above it (y 8..18):
-- the wall stays flat and 18 tall, and every portal on it is centred at y 3.5 to 4.5.
local function lensPanel(folder, origin, name, x, z, spec)
	local inst = part(folder, origin, name, V(8, 8, 2), V(x, 4, z), BRASS, spec)
	CollectionService:AddTag(inst, "PortalWall")
	part(folder, origin, "Header_" .. name, V(8, 10, 2), V(x, 13, z), TEAL)
	return inst
end

-- A Day receiver in the north wall line, a header above it and a wall behind it (in Night
-- the receiver is gone and that wall closes the hole).
local function receiver(folder, origin, name, x, signal)
	part(folder, origin, name, V(8, 8, 2), V(x, 4, -7), GOLD, { tags = { "LaserReceiver", "DayOnly" }, attrs = { Signal = signal } })
	part(folder, origin, "Header_" .. name, V(8, 10, 2), V(x, 13, -7), TEAL)
	part(folder, origin, "Wall_RecvBack", V(8, 8, 2), V(x, 4, -9), TEAL)
end

-- A Night emitter in the south wall line, shooting north (LookVector -Z), flush with the wall.
local function emitter(folder, origin, name, x)
	local inst = part(folder, origin, name, V(2, 2, 2), V(x, 3.5, 6.9), VIOLET, { tags = { "LaserEmitter", "NightOnly" }, neon = true })
	inst.CFrame = CFrame.lookAt(inst.Position, inst.Position - Vector3.zAxis)
end

-- A gate across the corridor that sinks 20 while its Signal is on.
local function gate(folder, origin, name, x, signal, moveTime, latch)
	part(folder, origin, name, V(2, 18, 12), V(x, 9, 0), CREAM, {
		tags = { "Mover" },
		attrs = { Signal = signal, MoveOffset = V(0, -20, 0), MoveTime = moveTime, Latch = latch },
	})
end

local function plate(folder, origin, name, x, z, world, signal)
	part(folder, origin, name, V(6, 1, 6), V(x, 0, z), if world == "Day" then GOLD else CYAN, {
		tags = { "Plate", world .. "Only" },
		attrs = { Signal = signal },
	})
end

local function cube(folder, origin, name, position, world)
	-- M20: metal with the uploaded DD_Cube textures (plain Metal until SetupPlace makes the
	-- MaterialVariant) and a glow in its world's colour (hidden with the cube, PLAN.md 2.1).
	local colour = if world == "Day" then GOLD else CYAN
	local inst = part(folder, origin, name, V(3, 3, 3), position, colour, { tags = { "Cube", world .. "Only" }, mat = Enum.Material.Metal })
	inst.MaterialVariant = "DD_Cube"
	local light = Instance.new("PointLight")
	light.Color = colour
	light.Range = 8
	light.Brightness = 1
	light.Parent = inst
end

local function exitPortal(folder, origin, x)
	part(folder, origin, "ExitPortal", V(2, 8, 8), V(x, 4, 0), GOLD, {
		tags = { "Exit" },
		attrs = { NeedsLantern = false },
		solid = false,
		see = 0.3,
		neon = true,
	})
end

-- The shard ledge: a 30-tall piece of north wall at x, a lens panel at y 20..28 in it and an
-- 8 x 6 ledge in front, top y 20 (no jump reaches it: Night reach 16). `world` "Both" or a world.
local function shardLedge(folder, origin, x, world, id)
	local spec = if world == "Both" then nil else { tags = { world .. "Only" } }
	part(folder, origin, "ShardWall", V(8, 20, 2), V(x, 10, -7), TEAL)
	local panel = part(folder, origin, "Panel_S", V(8, 8, 2), V(x, 24, -7), BRASS, spec)
	CollectionService:AddTag(panel, "PortalWall")
	part(folder, origin, "ShardCap", V(8, 2, 2), V(x, 29, -7), TEAL)
	part(folder, origin, "ShardLedge", V(8, 2, 6), V(x, 19, -3), CREAM, spec)
	local tags = { "StarShard" }
	if spec then
		table.insert(tags, world .. "Only")
	end
	part(folder, origin, "StarShard_" .. id, V(2, 2, 2), V(x, 22, -3), STAR, { tags = tags, attrs = { ShardId = id }, solid = false, neon = true })
end

-- Level 5: Lens Workshop (level-5-lens-workshop.md section 4)
local OW = V(2400, 0, 0)
local LW = levelFolder("Level5", 5, "Lens Workshop", -50)
part(LW, OW, "Floor_A", V(56, 2, 12), V(22, -1, 0), CREAM)
part(LW, OW, "Floor_B", V(56, 2, 12), V(102, -1, 0), CREAM)
part(LW, OW, "Island_N", V(26, 2, 12), V(167, -1, 0), STAR, night)
part(LW, OW, "Floor_C1", V(20, 2, 12), V(190, -1, 0), CREAM)
part(LW, OW, "Bridge_N", V(26, 2, 12), V(213, -1, 0), STAR, night)
part(LW, OW, "Floor_C2", V(74, 2, 12), V(263, -1, 0), CREAM)
part(LW, OW, "Wall_W", V(2, 18, 12), V(-7, 9, 0), TEAL)
part(LW, OW, "Wall_E", V(2, 18, 12), V(301, 9, 0), TEAL)
part(LW, OW, "CloudSea", V(400, 1, 140), V(150, -10.5, 0), CREAM, { tags = { "Hazard" }, solid = false, see = 1 }) -- M25: invisible, the ocean far below is the look
for _, run in { { -6, 50, { 16, 44 }, { 26 } }, { 74, 130, { 82, 102, 120 }, {} }, { 154, 180, { 162 }, {} }, { 180, 300, { 186, 244, 274 }, { 194, 274 } } } do
	wallLine(LW, OW, "WallN", run[1], run[2], -7, run[3])
	wallLine(LW, OW, "WallS", run[1], run[2], 7, run[4])
end
for _, row in { { "Panel_1", 16, -7 }, { "Panel_1S", 26, 7 }, { "Panel_2A", 44, -7 }, { "Panel_2B", 82, -7 }, { "Panel_3A", 120, -7 }, { "Panel_3B", 162, -7 }, { "Panel_4A", 186, -7 }, { "Panel_4B", 194, 7 }, { "Panel_5A", 244, -7 }, { "Panel_5B", 274, 7 } } do
	lensPanel(LW, OW, row[1], row[2], row[3])
end
pad(LW, OW, 0, V(0, 0.5, 0))
pad(LW, OW, 1, V(36, 0.5, 0))
pad(LW, OW, 2, V(92, 0.5, 0))
pad(LW, OW, 3, V(172, 0.5, 0), "Night")
pad(LW, OW, 4, V(236, 0.5, 0), "Night")
cube(LW, OW, "Cube_4", V(186, 1.5, 3), "Day")
plate(LW, OW, "PlateNight_4", 194, -2, "Night", "L5_Gate")
gate(LW, OW, "Gate_4", 229, "L5_Gate", 1, false)
emitter(LW, OW, "Emitter_5", 244)
receiver(LW, OW, "Receiver_5", 274, "L5_Exit")
gate(LW, OW, "Door_5", 289, "L5_Exit", 2, true)
exitPortal(LW, OW, 296)
shardLedge(LW, OW, 102, "Both", "L5")

-- Level 6: Mirror Works (level-6-mirror-works.md section 4)
local OM = V(3000, 0, 0)
local LM = levelFolder("Level6", 6, "Mirror Works", -50)
part(LM, OM, "Floor_A", V(46, 2, 12), V(17, -1, 0), CREAM)
part(LM, OM, "Floor_B", V(86, 2, 12), V(107, -1, 0), CREAM)
part(LM, OM, "Floor_C", V(86, 2, 12), V(217, -1, 0), CREAM)
part(LM, OM, "Wall_W", V(2, 18, 12), V(-7, 9, 0), TEAL)
part(LM, OM, "Wall_E", V(2, 18, 12), V(261, 9, 0), TEAL)
part(LM, OM, "CloudSea", V(360, 1, 140), V(127, -10.5, 0), CREAM, { tags = { "Hazard" }, solid = false, see = 1 }) -- M25: invisible, the ocean far below is the look
for _, run in { { -6, 40, { 32 }, {} }, { 64, 150, { 72, 144 }, {} }, { 174, 260, { 182, 198, 222, 236 }, { 236 } } } do
	wallLine(LM, OM, "WallN", run[1], run[2], -7, run[3])
	wallLine(LM, OM, "WallS", run[1], run[2], 7, run[4])
end
for _, row in { { "Panel_1A", 32, -7 }, { "Panel_1B", 72, -7 }, { "Panel_2A", 144, -7 }, { "Panel_2B", 182, -7 }, { "Panel_3A", 222, -7 }, { "Panel_3B", 236, 7 } } do
	lensPanel(LM, OM, row[1], row[2], row[3])
end
pad(LM, OM, 0, V(0, 0.5, 0))
pad(LM, OM, 1, V(78, 0.5, 0))
pad(LM, OM, 2, V(108, 0.5, 0), "Night")
pad(LM, OM, 3, V(216, 0.5, 0))
plate(LM, OM, "PlateDay_1", 86, 0, "Day", "L6_Hold")
gate(LM, OM, "Gate_1", 101, "L6_Hold", 1, false)
cube(LM, OM, "Cube_2", V(120, 1.5, 3), "Night")
plate(LM, OM, "PlateNight_2", 130, 0, "Night", "L6_Twin")
plate(LM, OM, "PlateDay_2", 192, 0, "Day", "L6_Twin")
gate(LM, OM, "Gate_2", 211, "L6_Twin", 2, true)
emitter(LM, OM, "Emitter_3", 222)
receiver(LM, OM, "Receiver_3", 236, "L6_Exit")
plate(LM, OM, "PlateNight_3", 244, 0, "Night", "L6_Exit")
gate(LM, OM, "Door_3", 249, "L6_Exit", 1, false)
exitPortal(LM, OM, 256)
shardLedge(LM, OM, 198, "Night", "L6")

----------------------------------------------------------------------------------------
-- Level 7: Eclipse Tower (Level 5 until M18; its parts keep their L5_ names, PLAN.md M18)
----------------------------------------------------------------------------------------

local O5 = V(3600, 0, 0)
local L5 = levelFolder("Level7", 7, "Eclipse Tower", -40)

-- A ramp (PLAN.md 3.4): a WedgePart whose high end points east. Orientation Y = 90 turns
-- its own +Z (the high end) to +X. Verify V26.
local function ramp(name, position)
	local inst = Instance.new("WedgePart")
	inst.Name = name
	inst.Anchored = true
	inst.Material = Enum.Material.SmoothPlastic
	inst.Color = CREAM
	inst.Size = V(12, 20, 40)
	inst.CFrame = CFrame.new(O5 + position) * CFrame.Angles(0, math.rad(90), 0)
	inst.Parent = L5
	return inst
end

-- A sentry as in Level 2: walk-through statue, Sweeper model, Day-only beam.
local function sentry(name, statue, pivot, beam, sweepTime)
	local stone = part(L5, O5, name, V(3, 6, 3), statue, CREAM, { solid = false })
	stone.CanTouch = false
	stone.CanQuery = false
	local sweeper = Instance.new("Model")
	sweeper.Name = "Sweeper_" .. name
	sweeper:SetAttribute("SweepDegrees", 120)
	sweeper:SetAttribute("SweepTime", sweepTime)
	CollectionService:AddTag(sweeper, "Sweeper")
	sweeper.PrimaryPart = part(sweeper, O5, "Pivot", V(1, 1, 1), pivot, GOLD, { solid = false })
	part(sweeper, O5, "Beam", V(2, 2, 10), beam, GOLD, { tags = { "Hazard", "DayOnly" }, solid = false, see = 0.3, neon = true })
	sweeper.Parent = L5
end

-- A clock: a dial (right half gold = Day, left half indigo = Night, facing +Z) and a hand
-- model tagged FlipClock whose PrimaryPart sits on the dial centre. WorldClient turns it.
local function clock(name, centre, across)
	local half = across / 2
	for _, side in { { "_DialDay", GOLD, half / 2 }, { "_DialNight", INDIGO, -half / 2 } } do
		local dial = part(L5, O5, name .. side[1], V(half, across, 1), centre + V(side[3], 0, 0), side[2], { solid = false })
		dial.CanQuery = false
		dial.CanTouch = false
	end
	local hand = Instance.new("Model")
	hand.Name = name .. "_Hand"
	CollectionService:AddTag(hand, "FlipClock")
	local pivot = part(hand, O5, "Pivot", V(1, 1, 1), centre + V(0, 0, 1.5), STAR, { solid = false, see = 1 })
	local needle = part(hand, O5, "Hand", V(across / 16, half * 0.9, 0.5), centre + V(0, half * 0.45, 1.5), STAR, { solid = false })
	local weight = part(hand, O5, "Counterweight", V(across / 8, across / 8, 0.5), centre + V(0, -half * 0.2, 1.5), EMBER, { solid = false })
	for _, inst in { pivot, needle, weight } do
		inst.CanQuery = false
		inst.CanTouch = false
	end
	hand.PrimaryPart = pivot
	hand.Parent = L5
end

-- Floor 1, Beat 1: sentries and thorns
part(L5, O5, "L5_G1_Floor", V(120, 2, 12), V(50, -1, 0), CREAM)
part(L5, O5, "L5_G1_WallN", V(120, 18, 2), V(50, 9, -7), INDIGO)
part(L5, O5, "L5_G1_WallS", V(120, 18, 2), V(50, 9, 7), INDIGO)
part(L5, O5, "L5_G1_WallW", V(2, 18, 12), V(-11, 9, 0), INDIGO)
pad(L5, O5, 0, V(0, 0.5, 0))
pad(L5, O5, 1, V(40, 0.5, 0))
part(L5, O5, "L5_ThornField_G1", V(20, 1, 12), V(58, 0.5, 0), VIOLET, { tags = { "Hazard", "NightOnly" }, solid = false })
sentry("L5_Sentry1", V(24, 3, -4.5), V(24, 3, -3), V(24, 3, 2), 8)
sentry("L5_Sentry2", V(90, 3, -4.5), V(90, 3, -3), V(90, 3, 2), 6)
ramp("L5_Ramp1", V(130, 10, 0))

-- Floor 2, Beat 2: the relay
part(L5, O5, "L5_F2_Landing", V(30, 2, 12), V(165, 19, 0), CREAM)
pad(L5, O5, 2, V(158, 20.5, 0))
pedestal(L5, O5, 3, V(172, 22, 0), "Day", "PED_A")
local lantern5 = Instance.new("Model")
lantern5.Name = "L5_Lantern"
CollectionService:AddTag(lantern5, "Lantern")
local lanternBody5 = part(lantern5, O5, "Body", V(2, 3, 2), V(172, 25.5, 0), GOLD, { solid = false, neon = true })
lanternBody5.CanTouch = false
lanternBody5.CanQuery = false
lanternBody5.Massless = true
local lanternLight5 = Instance.new("PointLight")
lanternLight5.Color = GOLD
lanternLight5.Brightness = 2
lanternLight5.Range = 20
lanternLight5.Parent = lanternBody5
lantern5.PrimaryPart = lanternBody5
lantern5.Parent = L5
part(L5, O5, "L5_F2_StretchA", V(32, 2, 8), V(196, 19, 0), TEAL, day)
part(L5, O5, "L5_F2_IslandB", V(24, 2, 24), V(224, 19, 0), CREAM)
pedestal(L5, O5, 4, V(230, 22, 0), "Day", "PED_B")
part(L5, O5, "PlateRelay", V(6, 1, 6), V(221, 20, 8), GOLD, { tags = { "Plate", "DayOnly" }, attrs = { Signal = "L5_RelayGate" } })
part(L5, O5, "GateRelay", V(4, 18, 32), V(240, 29, 0), VIOLET, {
	tags = { "Mover", "NightOnly" },
	attrs = { Signal = "L5_RelayGate", MoveOffset = V(0, -20, 0), MoveTime = 1.5, Latch = false },
})
part(L5, O5, "L5_F2_StretchB", V(32, 2, 8), V(252, 19, 0), INDIGO, night)
part(L5, O5, "L5_F2_IslandC", V(24, 2, 24), V(280, 19, 0), CREAM)
pedestal(L5, O5, 5, V(276, 22, 0), "Night", "PED_C")

-- Floor 3, Beat 3: Seesaw with the lantern
local linked5 = part(L5, O5, "L5_Zone_Linked", V(84, 60, 100), V(330, 30, 0), CYAN, {
	tags = { "Zone" },
	attrs = { SwitchMode = "Linked" },
	solid = false,
	see = 1,
})
linked5.CanTouch = false
linked5.CanQuery = false
for _, row in {
	{ "L5_Seesaw_L1", "N", 304, -9 }, { "L5_Seesaw_L2", "D", 319, -9 }, { "L5_Seesaw_L3", "N", 336, -9 },
	{ "L5_Seesaw_R1", "D", 301, 9 }, { "L5_Seesaw_R2", "N", 318, 9 }, { "L5_Seesaw_R3", "D", 334, 9 },
} do
	local isDay = row[2] == "D"
	local stone = part(L5, O5, row[1], if isDay then V(10, 2, 6) else V(12, 2, 8), V(row[3], 19, row[4]), if isDay then GOLD else INDIGO, if isDay then day else night)
	lamp(L5, O5, stone, if isDay then GOLD else CYAN)
end
part(L5, O5, "L5_IslandD", V(24, 2, 24), V(358, 19, 0), CREAM)
pedestal(L5, O5, 6, V(364, 22, 0), "Day", "PED_D")
ramp("L5_Ramp2", V(390, 30, 0))

-- Top section, Beats 4 to 6: the clock decides
local auto5 = part(L5, O5, "L5_Zone_Auto", V(392, 76, 120), V(606, 62, 0), GOLD, {
	tags = { "Zone" },
	attrs = { SwitchMode = "AutoFlip" },
	solid = false,
	see = 1,
})
auto5.CanTouch = false
auto5.CanQuery = false
part(L5, O5, "L5_K0", V(40, 8, 24), V(430, 36, 0), CREAM)
part(L5, O5, "L5_GearFloor", V(160, 2, 57), V(490, 31, -16.5), EMBER, { tags = { "Hazard" }, solid = false })
part(L5, O5, "L5_K1", V(24, 8, 24), V(494, 36, 0), CREAM)
part(L5, O5, "L5_K2", V(24, 8, 24), V(550, 36, 0), CREAM)
part(L5, O5, "L5_BridgeD", V(32, 2, 8), V(466, 39, 0), TEAL, day)
part(L5, O5, "L5_BridgeN", V(32, 2, 8), V(522, 39, 0), VIOLET, night)
pedestal(L5, O5, 7, V(436, 42, 6), "Day", "PED_E")
pedestal(L5, O5, 8, V(494, 42, 6), "Day", "PED_F")
pedestal(L5, O5, 9, V(550, 42, 6), "Day", "PED_G")
part(L5, O5, "L5_Perch", V(12, 2, 12), V(494, 39, -29), GOLD, day)
part(L5, O5, "StarShard_L7", V(2, 2, 2), V(494, 42, -29), GOLD, {
	tags = { "StarShard", "DayOnly" },
	attrs = { ShardId = "L7" },
	solid = false,
	neon = true,
})
-- The lens-wall way to the shard (Q19): a Day portal on the Perch wall, a Night portal on the
-- wall on K1's north-east corner (clear of the ride-the-flip take-off at x 494). Both 18 tall.
for _, w in { { "L5_PerchLens", "L5_LensHeaderP", V(494, 44, -36) }, { "L5_DaisLens", "L5_LensHeaderD", V(502, 44, -11) } } do
	CollectionService:AddTag(part(L5, O5, w[1], V(8, 8, 2), w[3], BRASS), "PortalWall")
	part(L5, O5, w[2], V(8, 10, 2), w[3] + V(0, 9, 0), CREAM)
end
part(L5, O5, "L5_RunD1", V(10, 2, 8), V(571, 42, 0), GOLD, day)
part(L5, O5, "L5_RunD2", V(10, 2, 8), V(585, 45, 0), GOLD, day)
part(L5, O5, "L5_R1", V(24, 2, 24), V(606, 48, 0), CREAM)
pedestal(L5, O5, 10, V(606, 51, 6), "Day", "PED_H")
part(L5, O5, "L5_RunN1", V(12, 2, 8), V(634, 53, 0), INDIGO, night)
part(L5, O5, "L5_R2", V(24, 2, 24), V(662, 58, 0), CREAM)
pedestal(L5, O5, 11, V(662, 61, 6), "Day", "PED_I")
part(L5, O5, "L5_C1_Floor", V(48, 2, 8), V(698, 58, 0), CREAM)
sentry("L5_Sentry3", V(690, 62, -5.5), V(690, 62, -4), V(690, 62, 1), 6)
sentry("L5_Sentry4", V(706, 62, -5.5), V(706, 62, -4), V(706, 62, 1), 5)
part(L5, O5, "L5_Q1", V(16, 2, 16), V(730, 58, 0), CREAM)
pedestal(L5, O5, 12, V(730, 61, 5), "Day", "PED_J")
part(L5, O5, "L5_C2_Floor", V(48, 2, 8), V(762, 58, 0), CREAM)
part(L5, O5, "L5_ThornField_C2", V(34, 1, 8), V(762, 59.5, 0), VIOLET, { tags = { "Hazard", "NightOnly" }, solid = false })
part(L5, O5, "L5_Q2", V(16, 2, 16), V(794, 58, 0), CREAM)
pedestal(L5, O5, 13, V(794, 61, 5), "Day", "PED_K")
ramp("L5_Ramp3", V(822, 69, 0))

-- Summit: the plate raises the sun; the holder walks into the Eclipse Lamp
part(L5, O5, "L5_Altar", V(24, 2, 24), V(854, 78, 0), CREAM)
part(L5, O5, "PlateDawn", V(6, 1, 6), V(850, 79, 0), GOLD, { tags = { "Plate" }, attrs = { Signal = "L5_Dawn" } })
local sun = part(L5, O5, "SunDisc", V(60, 60, 60), V(960, 20, 0), GOLD, {
	tags = { "Mover" },
	attrs = { Signal = "L5_Dawn", MoveOffset = V(0, 90, 0), MoveTime = 3, Latch = true },
	solid = false,
	neon = true,
})
sun.Shape = Enum.PartType.Ball
sun.CanQuery = false
part(L5, O5, "EclipseLamp", V(2, 8, 8), V(862, 83, 0), GOLD, {
	tags = { "Exit" },
	attrs = { NeedsLantern = true },
	solid = false,
	see = 0.3,
	neon = true,
})

-- Clocks (level document 4.3): the Great Clock and one small clock by each top pedestal,
-- 10 above its floor and 12 north of it.
clock("GreatClock", V(560, 95, -60), 48)
for _, row in { { "E", 436, 40, 6 }, { "F", 494, 40, 6 }, { "G", 550, 40, 6 }, { "H", 606, 49, 6 }, { "I", 662, 59, 6 }, { "Q1", 730, 59, 5 }, { "Q2", 794, 59, 5 } } do
	clock("MiniClock_" .. row[1], V(row[2], row[3] + 10, row[4] - 12), 8)
end

-- The place's one ordinary spawn sits on Level 1's first checkpoint (PLAN.md 5.2). Every
-- other spawn is switched off, and the template's Baseplate would cut through the level.
local baseplate = workspace:FindFirstChild("Baseplate")
if baseplate then
	baseplate.Parent = nil
	print("[BuildLevels] removed Workspace.Baseplate (its top is at y 0, inside the level)")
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
		print("[BuildLevels] switched off spawn: " .. inst:GetFullName())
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

-- The leaderboards (PLAN.md 5.2, 5.8): Workspace.Boards, two walk-through boards on the
-- north side of Level 1's dock, text facing the dock. GameServer writes into each `List`.
-- ponytail: placed by guess from the parts list; move them by eye in Studio.
local boards = workspace:FindFirstChild("Boards")
if not boards then
	boards = Instance.new("Folder")
	boards.Name = "Boards"
	boards.Parent = workspace
end
for index, name in { "SoloBoard", "DuoBoard" } do
	local old = boards:FindFirstChild(name)
	if old then
		old.Parent = nil
	end
	local board = part(boards, O, name, V(10, 12, 1), V(index * 12 - 8, 7, -12), INDIGO, { solid = false })
	board.CanQuery = false
	board.CanTouch = false
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- the +Z face, towards the dock
	gui.Parent = board
	local list = Instance.new("TextLabel")
	list.Name = "List"
	list.Size = UDim2.fromScale(1, 1)
	list.BackgroundTransparency = 1
	list.TextColor3 = STAR
	list.Font = Enum.Font.FredokaOne
	list.TextScaled = true
	list.TextWrapped = true
	list.TextYAlignment = Enum.TextYAlignment.Top
	list.Text = (if index == 1 then "Solo" else "Duo") .. " best times"
	list.Parent = gui
end

game:GetService("ChangeHistoryService"):SetWaypoint("Build levels")
print(
	string.format(
		"[BuildLevels] done: Level1 built (%d parts), Level2 (%d), Level3 (%d), Level4 (%d), Level5 (%d), Level6 (%d), Level7 (%d)",
		#L1:GetChildren(),
		#L2:GetChildren(),
		#L3:GetChildren(),
		#L4:GetChildren(),
		#LW:GetChildren(),
		#LM:GetChildren(),
		#L5:GetChildren()
	)
)
