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
--   Workspace.Levels.Level8  level-8-mirage-mesas.md       (M54)
--   Workspace.Levels.Level9  level-9-cinder-isles.md       (M54)
--   Workspace.Levels.Level10 level-10-dawnspire.md         (M54)
-- M54: run `_G.BuildOnly = { Level8 = true, Level9 = true, Level10 = true }` first to rebuild only those.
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

-- M54: `_G.BuildOnly = { Level8 = true, ... }` before a run rebuilds only those folders: every
-- other level is built detached (never parented, its terrain untouched), and the spawn, lobby
-- and boards are left alone, so BuildDecor and BuildLobbyDecor work survives.
-- ponytail: the skipped levels are still built in memory (a second or two), not skipped outright.
local ONLY = _G.BuildOnly
_G.BuildOnly = nil -- one run only

-- A fresh, empty level folder. An old one with the same name is taken out first.
local function levelFolder(name, index, title, killY)
	if ONLY and not ONLY[name] then
		local detached = Instance.new("Folder")
		detached.Name = name
		return detached
	end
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
-- Each bridge is exactly as long as its gap (22): an overlap on the floors z-fights (M28).
part(L2, O2, "SundialBridge", V(6, 1, 22), V(161, -14.5, 0), GOLD, {
	tags = { "Mover", "NightOnly" },
	attrs = { Signal = "L2_Bridge", MoveOffset = V(0, 14, 0), TurnDegrees = 90, MoveTime = 3, Latch = true },
})
part(L2, O2, "PlateMoon", V(6, 1, 6), V(214, 0, 0), CYAN, { tags = { "Plate", "NightOnly" }, attrs = { Signal = "L2_MoonBridge" } })
part(L2, O2, "MoonBridge", V(6, 1, 22), V(233, -14.5, 0), STAR, {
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

-- Beat 2: hand-off. Chasms are 24 wide; bridges are 24 long, flush with the floors (an overlap z-fights, M28).
part(L3, O3, "DayBridge_1", V(24, 2, 8), V(56, -1, 0), TEAL, day)
part(L3, O3, "Floor_I3", V(36, 2, 20), V(86, -1, 0), CREAM)
pedestal(L3, O3, 3, V(86, 2, -6), "Night")
part(L3, O3, "NightBridge_1", V(24, 2, 8), V(116, -1, 0), STAR, night)

-- Beat 3: held gate 1. A Night plate holds the door open; it is NOT latched.
part(L3, O3, "Floor_I4", V(44, 2, 20), V(150, -1, 0), CREAM)
pedestal(L3, O3, 4, V(136, 2, -6), "Day")
part(L3, O3, "PlateNight_1", V(6, 1, 6), V(150, 0, 6), CYAN, { tags = { "Plate", "NightOnly" }, attrs = { Signal = "L3_Gate1" } })
part(L3, O3, "Gate_1", V(4, 20, 22), V(166, 10, 0), EMBER, {
	tags = { "Mover" },
	attrs = { Signal = "L3_Gate1", MoveOffset = V(0, -21, 0), MoveTime = 1 },
})
sign(L3, O3, "Sign_Gate1", V(160, 3, -9.75), "This door is open only while the moon plate is pressed.")
part(L3, O3, "DayBridge_2", V(24, 2, 8), V(184, -1, 0), TEAL, day)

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
-- Levels 5 and 6: open islands (M24, PLAN.md 2.16; the Portal Lens, 2.14)
----------------------------------------------------------------------------------------
-- Owner, 24 Nov 2026: "make the world in portal level wayy open its closed like with all these
-- big walls". Each level is an island of Terrain (grass on rock cliffs rising out of the M25
-- ocean) in the box x -40..440, z -280..280 around its origin: a hub (CP0) on the south-west,
-- a moat crossed by portal, then three sites A, B, C in any order, each with a landmark tower.
-- Each site's seal Signal raises its Beacon and sinks its SealGate on the exit bridge (east).
-- Lens panels stand on free monoliths; there are no corridor walls. Terrain is shared by both
-- worlds; world-only pieces are Parts. Positions below are relative to the level origin.
-- ponytail: 2.15's two places per island (a Day and a Night route) are not built yet; the
-- ground is the same in both worlds and the sites carry the world puzzles.

local BRASS = EMBER -- lens panels, the only brass in these levels (level-5-lens-workshop.md 10)
local STONE = Color3.fromHex("8A8580")
local BARK = Color3.fromHex("6B4F38")
local terrain = workspace.Terrain
local CF = CFrame.new

-- Island ground. `ground` only records a rectangle (corners on a 4-stud grid, `top` its height);
-- `sculpt` turns an island's rectangles into shaped Terrain once its parts exist.
local islandRects = {}
local function ground(origin, x1, z1, x2, z2, top)
	islandRects[origin.X] = islandRects[origin.X] or {}
	table.insert(islandRects[origin.X], { x1, z1, x2, z2, top or 0 })
end

-- Paths from the hub landing to the three site pads and the exit bridge (both islands).
local PATHS = {
	{ V(0, 0, 210), V(4, 0, 176) }, { V(4, 0, 100), V(60, 0, 40) }, { V(60, 0, 40), V(30, 0, -96) },
	{ V(60, 0, 40), V(200, 0, 20) }, { V(200, 0, 20), V(240, 0, 88) }, { V(200, 0, 20), V(220, 0, -120) },
	{ V(200, 0, 20), V(372, 0, -24) },
}

-- M42: an island's ground materials. GREEN is Level 5's (M24); FROST is Level 6's.
local MAT = Enum.Material
local GREEN = {
	ground = MAT.Grass, patchA = MAT.LeafyGrass, patchB = MAT.Ground, path = MAT.Pebble, shore = MAT.Sand, coast = MAT.Rock,
	under = MAT.Ground, bands = { MAT.Limestone, MAT.Sandstone }, mesa = { MAT.Sand, MAT.Sandstone }, beach = { MAT.Rock, MAT.Sand },
	lakeBed = MAT.Mud, lake = MAT.Water,
}
local FROST = {
	ground = MAT.Snow, patchA = MAT.Glacier, patchB = MAT.Rock, path = MAT.Salt, shore = MAT.Glacier, coast = MAT.Slate,
	under = MAT.Snow, bands = { MAT.Glacier, MAT.Snow }, mesa = { MAT.Snow, MAT.Glacier }, beach = { MAT.Slate, MAT.Snow },
	lakeBed = MAT.Ice, lake = MAT.Ice, -- a frozen lake you can walk on
}

-- M24b (owner: "way too basic, just blocky"): one WriteVoxels pass per island over x -40..440,
-- y -72..48, z -280..280. The coast is eroded by noise (only ever inward, so no gap gets
-- narrower), cliffs are rough and banded in `style.strata`, gentle hills rise away from the
-- coast, the paths and every level part (flat and whole within 10 studs), a pond lies at
-- `style.lake`, the mesa is sandstone, the ground mixes Grass, LeafyGrass, dirt, Pebble paths
-- and Rock, and boulders are scattered last.
-- M42: `style.palette` (GREEN), `style.paths` (PATHS) and `style.hill` (18) can change per island.
local function sculpt(folder, origin, style)
	if not folder.Parent then -- M54: a level BuildOnly skips keeps its terrain
		return
	end
	local NX, NY, NZ = 120, 30, 140
	local seed = style.seed
	local P, paths, hillH = style.palette or GREEN, style.paths or PATHS, style.hill or 18
	local rects = islandRects[origin.X]
	local function clamp01(v)
		return math.clamp(v, 0, 1)
	end
	local function idx(i, j)
		return i + (j - 1) * NX
	end
	local function cx(i)
		return -42 + 4 * i
	end
	local function cz(j)
		return -282 + 4 * j
	end
	-- Masks: in the island, and on the mesa (any rectangle with top > 0).
	local inside, mesa, top = {}, {}, {}
	for j = 1, NZ do
		for i = 1, NX do
			local x, z, c = cx(i), cz(j), idx(i, j)
			top[c] = 0
			for _, r in rects do
				if x > r[1] and x < r[3] and z > r[2] and z < r[4] then
					inside[c] = true
					if r[5] > 0 then
						mesa[c] = true
						top[c] = math.max(top[c], r[5])
					end
				end
			end
		end
	end
	-- Chamfer distance (studs) from every column where `has` is true to the nearest where it is not.
	-- `beyond` is the value outside the box (0: the box edge counts as a "not").
	local function distance(has, beyond)
		local d = {}
		for c = 1, NX * NZ do
			d[c] = if has(c) then 1e6 else 0
		end
		local function relax(i, j, di, dj, cost)
			local ni, nj = i + di, j + dj
			local c = idx(i, j)
			local n = if ni >= 1 and ni <= NX and nj >= 1 and nj <= NZ then d[idx(ni, nj)] else (beyond or 0)
			if n + cost < d[c] then
				d[c] = n + cost
			end
		end
		for j = 1, NZ do
			for i = 1, NX do
				relax(i, j, -1, 0, 4)
				relax(i, j, 0, -1, 4)
				relax(i, j, -1, -1, 5.66)
				relax(i, j, 1, -1, 5.66)
			end
		end
		for j = NZ, 1, -1 do
			for i = NX, 1, -1 do
				relax(i, j, 1, 0, 4)
				relax(i, j, 0, 1, 4)
				relax(i, j, 1, 1, 5.66)
				relax(i, j, -1, 1, 5.66)
			end
		end
		return d
	end
	local coast = distance(function(c)
		return inside[c] == true
	end)
	local mesaEdge = distance(function(c)
		return mesa[c] == true
	end)
	local toMesa = distance(function(c)
		return mesa[c] ~= true
	end)
	local offshore = distance(function(c) -- M24d: how far out to sea, for the beaches
		return inside[c] ~= true
	end, 1e6)
	-- Every level part, as a circle on the ground plan. M54: `style.keep` adds circles { x, z, r }
	-- kept whole (no crumbled mesa edge, no erosion), e.g. Level 8's buttes.
	local parts = table.clone(style.keep or {})
	for _, p in folder:GetDescendants() do
		if p:IsA("BasePart") then
			local at = p.Position - origin
			table.insert(parts, { at.X, at.Z, math.max(p.Size.X, p.Size.Z) / 2 })
		end
	end
	local function segment(x, z, a, b)
		local ab = Vector2.new(b.X - a.X, b.Z - a.Z)
		local ap = Vector2.new(x - a.X, z - a.Z)
		local t = math.clamp(ap:Dot(ab) / ab:Dot(ab), 0, 1)
		return (ap - ab * t).Magnitude
	end
	local h, mat, erodeOf, protectOf, lakeOf, slopeH = {}, {}, {}, {}, {}, {}
	for j = 1, NZ do
		for i = 1, NX do
			local x, z, c = cx(i), cz(j), idx(i, j)
			if inside[c] then
				local protect = 1e6
				for _, p in parts do
					protect = math.min(protect, math.max(0, math.sqrt((x - p[1]) ^ 2 + (z - p[2]) ^ 2) - p[3]))
				end
				local path = 1e6
				for _, s in paths do
					path = math.min(path, segment(x, z, s[1], s[2]))
				end
				-- M24d (owner: "only got blocky terrain"): two noise scales cut bays and headlands up
				-- to 30 deep, fading in from 10 studs off any part and 6 off any path.
				local erode = clamp01((protect - 10) / 16) * clamp01((path - 6) / 10)
					* (clamp01(math.noise(x / 60, z / 60, seed) * 1.5 + 0.35) * 24 + (math.noise(x / 15, z / 15, seed + 10) * 0.5 + 0.5) * 6)
				local t = top[c]
				if mesa[c] and protect >= 10 and mesaEdge[c] < clamp01(math.noise(x / 20, z / 20, seed + 5) + 0.3) * 8 then
					t = 0 -- the mesa's own edge crumbles too
				end
				local ramp = clamp01((protect - 10) / 24) * clamp01((coast[c] - erode - 6) / 20) * clamp01((path - 3) / 12)
					* (if mesa[c] then 0 else clamp01((toMesa[c] - 8) / 24))
				local hill = (math.max(0, math.noise(x / 70, z / 70, seed + 1) + 0.15) * hillH + math.noise(x / 18, z / 18, seed + 2) * 2) * ramp
				-- Round the cliff top over its last 12 studs (no table edge), away from parts.
				local edgeIn = coast[c] - erode
				local shoulder = if edgeIn < 12 then (1 - edgeIn / 12) ^ 2 * 8 * clamp01((protect - 14) / 10) else 0
				lakeOf[c] = nil
				if style.lake and protect > 14 and path > 8 then
					local lake = (Vector2.new(x, z) - Vector2.new(style.lake[1].X, style.lake[1].Z)).Magnitude
					local lakeR = style.lake[2] * (1 + 0.25 * math.noise(x / 15, z / 15, seed + 4))
					lakeOf[c] = if lake < lakeR then "water" elseif lake < lakeR + 5 then "shore" else nil
				end
				h[c] = if lakeOf[c] == "water" then -8 else t + hill - shoulder
				erodeOf[c], protectOf[c] = erode, protect
				-- Surface material.
				local n2 = math.noise(x / 34, z / 34, seed + 6)
				mat[c] = if lakeOf[c] == "water" then P.lakeBed
					elseif t > 0 then (if math.noise(x / 12, z / 12, seed + 8) > 0.2 then P.mesa[1] else P.mesa[2])
					elseif path < 3 + math.noise(x / 9, z / 9, seed + 3) * 2 then P.path
					elseif lakeOf[c] == "shore" then P.shore
					elseif coast[c] - erode < 5 then P.coast
					elseif n2 > 0.22 then P.patchA
					elseif n2 < -0.3 then P.patchB
					else P.ground
			end
		end
	end
	for j = 2, NZ - 1 do
		for i = 2, NX - 1 do
			local c = idx(i, j)
			if inside[c] then
				local dx = (h[idx(i + 1, j)] or 0) - (h[idx(i - 1, j)] or 0)
				local dz = (h[idx(i, j + 1)] or 0) - (h[idx(i, j - 1)] or 0)
				slopeH[c] = math.max(math.abs(dx), math.abs(dz)) / 8
			end
		end
	end
	-- Voxels.
	local materials, occupancy = {}, {}
	local solid = 0
	for i = 1, NX do
		materials[i], occupancy[i] = {}, {}
		for k = 1, NY do
			materials[i][k], occupancy[i][k] = {}, {}
			local yb = -76 + 4 * k -- bottom of this voxel layer
			local yc = yb + 2
			for j = 1, NZ do
				local x, z, c = cx(i), cz(j), idx(i, j)
				local m, o = Enum.Material.Air, 0
				if inside[c] and yb < h[c] then
					local jitter = if protectOf[c] < 10 then 0 else math.max(0, math.noise(x / 22, yc / 14, z / 22 + seed) + 0.25) * 9
					-- M24d: part-filled edge voxels, so the cliff face is smooth, not 4-stud steps.
					local across = clamp01((coast[c] - erodeOf[c] - jitter + 2) / 4)
					if across > 0.05 then
						o = math.min(clamp01((h[c] - yb) / 4), across)
						local depth = h[c] - yc
						if depth < 4 then
							m = if (slopeH[c] or 0) > 0.6 and mat[c] ~= P.path then Enum.Material.Rock else mat[c]
						elseif yc > 0 then
							m = if math.floor((yc + 3 * math.noise(x / 30, z / 30, seed + 9)) / 5) % 3 == 2 then P.bands[1] else P.bands[2]
						elseif depth < 10 and mat[c] ~= P.coast then
							m = P.under
						else
							local band = math.floor((yc + 10 * math.noise(x / 80, z / 80, seed + 7)) / 9) % #style.strata
							m = style.strata[band + 1]
						end
						solid += 1
					end
				end
				if m == Enum.Material.Air then
					-- M24d beach: a sand and rock shelf round the cliff foot, at most 26 out, its top at
					-- most -53 (under KillY -50, so a fall still respawns) and sinking near the box edge.
					local out = if inside[c] then -(coast[c] - erodeOf[c]) else offshore[c]
					local rim = math.min(i - 1, NX - i, j - 1, NZ - j) * 4
					local beach = math.min(-53, -56 - math.max(out, 0) * 0.55 + math.noise(x / 20, z / 20, seed + 11) * 3)
						- clamp01(1 - rim / 16) * 16
					if out > -4 and out < 26 and yb < beach then
						o = clamp01((beach - yb) / 4)
						m = if math.noise(x / 16, yc / 10, z / 16 + seed + 12) > 0.25 then P.beach[1] else P.beach[2]
					end
				end
				if m == Enum.Material.Air then
					if lakeOf[c] == "water" and (yb == -8 or yb == -4) then
						m, o = P.lake, if yb == -8 then 1 else 0.5
					elseif k == 1 then
						m, o = Enum.Material.Water, 0.5 -- the ocean's top (its surface is at y -70)
					end
				end
				materials[i][k][j], occupancy[i][k][j] = m, o
			end
		end
	end
	local region = Region3.new(origin + V(-40, -72, -280), origin + V(440, 48, 280))
	terrain:WriteVoxels(region, 4, materials, occupancy)
	-- M43c (owner, 27 Nov 2026: "i dont see a moon plate near the teal tower"): the 4-stud voxels
	-- put the ground's surface up to 2 above `top`, which buried both PlateSeal_B plates; a plate
	-- the terrain covers now sits on its surface. M54: voxels just written are not raycastable until
	-- a frame or so later (a first build left Levels 8 to 10's plates buried), hence the wait.
	task.wait(1)
	local onlyTerrain = RaycastParams.new()
	onlyTerrain.FilterType = Enum.RaycastFilterType.Include
	onlyTerrain.FilterDescendantsInstances = { terrain }
	for _, p in folder:GetDescendants() do
		if p:IsA("BasePart") and CollectionService:HasTag(p, "Plate") then
			local hit = workspace:Raycast(p.Position + V(0, 30, 0), V(0, -30, 0), onlyTerrain)
			if hit then
				p.Position = V(p.Position.X, hit.Position.Y + p.Size.Y / 2, p.Position.Z)
			end
		end
	end
	-- Boulders: 1 to 3 rock balls half sunk, well away from parts, paths and the coast.
	local rng = Random.new(seed)
	local stones = { Enum.Material.Rock, Enum.Material.Basalt, Enum.Material.Slate }
	local placed = 0
	for _ = 1, 600 do
		if placed >= style.boulders then
			break
		end
		local i, j = rng:NextInteger(2, NX - 1), rng:NextInteger(2, NZ - 1)
		local c = idx(i, j)
		if inside[c] and not lakeOf[c] and top[c] == 0 and protectOf[c] > 20 and coast[c] - erodeOf[c] > 8 and mat[c] ~= P.path then
			placed += 1
			local stone = stones[rng:NextInteger(1, #stones)]
			for n = 1, rng:NextInteger(1, 3) do
				local r = rng:NextNumber(2.5, 6) / n
				local at = V(cx(i) + rng:NextNumber(-4, 4) * (n - 1), h[c] - r * 0.35, cz(j) + rng:NextNumber(-4, 4) * (n - 1))
				terrain:FillBall(origin + at, r, stone)
			end
		end
	end
	print(string.format("[BuildLevels] %s terrain: %d solid voxels, %d boulders", folder.Name, solid, placed))
end

-- Rotate a part built by `part` so its front (-Z) looks along `facing`.
local function face(inst, facing)
	inst.CFrame = CFrame.lookAt(inst.Position, inst.Position + facing)
	return inst
end

-- M36: a lens panel is smoked glass in a frame of three Metal bars (top, left, right) that
-- carry the panel's world tags; WorldClient colours glass and frame by world and adds the guis.
local GLASS = Color3.fromHex("2A1C0A")
local TRIM = Color3.fromHex("C99A3E")
local function lensTrim(folder, panel, name, tags)
	panel.Material = Enum.Material.Glass
	panel.Color = GLASS
	panel.Reflectance = 0.2
	local frameTags = table.clone(tags)
	table.insert(frameTags, "LensTrim")
	for _, row in { { "_T", V(9.2, 0.6, 2.4), CF(0, 4.3, 0) }, { "_L", V(0.6, 8.6, 2.4), CF(-4.3, 0.3, 0) }, { "_R", V(0.6, 8.6, 2.4), CF(4.3, 0.3, 0) } } do
		part(folder, V(), "Frame_" .. name .. row[1], row[2], V(), TRIM, { tags = frameTags, mat = Enum.Material.Metal }).CFrame = panel.CFrame * row[3]
	end
end

-- A free lens monolith: a stone slab 12 wide, 16 tall, 3 deep behind an 8 x 8 glass panel
-- (PortalWall) whose face looks along `facing` (an axis). `y` lifts the panel (shard ledge).
-- M36: a cornice and a low gable (15 degrees) on top, and the panel's frame.
local function monolith(folder, origin, name, base, facing, spec, y)
	y = y or 0
	local tags = spec and spec.tags or {}
	local look = CFrame.lookAt(origin + base, origin + base + facing)
	local top = 16 + y
	local slab = part(folder, origin, "Mono_" .. name, V(12, top, 3), V(), STONE, { tags = tags, mat = Enum.Material.Slate })
	slab.CFrame = look * CF(0, top / 2, 1.5)
	part(folder, origin, "Cornice_" .. name, V(13, 0.6, 3.6), V(), STONE, { tags = tags, mat = Enum.Material.Slate }).CFrame = look * CF(0, top + 0.3, 1.5)
	for side, s in { L = -1, R = 1 } do
		part(folder, origin, "Gable_" .. name .. "_" .. side, V(6.9, 0.9, 3), V(), STONE, { tags = tags, mat = Enum.Material.Slate }).CFrame = look
			* CF(s * 3.25, top + 1.03, 1.5)
			* CFrame.Angles(0, 0, -s * math.rad(15))
	end
	local panel = part(folder, origin, "Panel_" .. name, V(8, 8, 2), V(), BRASS, { tags = tags })
	panel.CFrame = look * CF(0, 4 + y, -1)
	CollectionService:AddTag(panel, "PortalWall")
	lensTrim(folder, panel, name, tags)
	return panel
end

-- M54: `holdTime` makes an ember plate (level-9-cinder-isles.md 4.1), coloured Ember.
local function plate(folder, origin, name, position, world, signal, holdTime)
	return part(folder, origin, name, V(6, 1, 6), position, if holdTime then EMBER elseif world == "Day" then GOLD else CYAN, {
		tags = { "Plate", world .. "Only" },
		attrs = { Signal = signal, HoldTime = holdTime },
	})
end

local function cube(folder, origin, name, position, world)
	-- M20: metal with the uploaded DD_Cube textures and a glow in its world's colour.
	local colour = if world == "Day" then GOLD else CYAN
	local inst = part(folder, origin, name, V(3, 3, 3), position, colour, { tags = { "Cube", world .. "Only" }, mat = Enum.Material.Metal })
	inst.MaterialVariant = "DD_Cube"
	local light = Instance.new("PointLight")
	light.Color = colour
	light.Range = 8
	light.Brightness = 1
	light.Parent = inst
end

-- A lamp on a stone plinth, shooting along `facing` 3.5 above the ground. M42: `world` is
-- "Night" unless given; a lamp has its beam's colour (Portals LASER_COLOR, never gold).
local function emitter(folder, origin, name, base, facing, world)
	world = world or "Night"
	part(folder, origin, "Plinth_" .. name, V(3, 2.5, 3), base + V(0, 1.25, 0), STONE, { mat = Enum.Material.Slate })
	face(part(folder, origin, name, V(2, 2, 2), base + V(0, 3.5, 0), if world == "Day" then EMBER else VIOLET, { tags = { "LaserEmitter", world .. "Only" }, neon = true }), facing)
end

-- A receiver 8 x 8 on a stone back, its face looking along `facing`. M42: `world` is "Day" unless given.
local function receiver(folder, origin, name, base, facing, signal, world)
	world = world or "Day"
	face(part(folder, origin, name, V(8, 8, 2), base + V(0, 4, 0), if world == "Day" then GOLD else CYAN, { tags = { "LaserReceiver", world .. "Only" }, attrs = { Signal = signal } }), facing)
	face(part(folder, origin, "Back_" .. name, V(10, 10, 1), base + V(0, 5, 0) - facing * 1.5, STONE, { mat = Enum.Material.Slate }), facing)
end

-- Site pads (AnyOrder, 2.16), landmark towers (Neon cap in the site colour) and beacons that
-- rise on the site's seal. `rows`: { site, order, pad, tower foot, colour }.
local function sites(folder, origin, n, rows)
	for _, row in rows do
		local site, order, padAt, towerAt, colour = row[1], row[2], row[3], row[4], row[5]
		pad(folder, origin, order, padAt):SetAttribute("AnyOrder", true)
		part(folder, origin, "Tower_" .. site, V(8, 44, 8), towerAt + V(0, 22, 0), STONE, { mat = Enum.Material.Basalt })
		part(folder, origin, "TowerCap_" .. site, V(10, 2, 10), towerAt + V(0, 45, 0), colour, { neon = true })
		part(folder, origin, "Beacon_" .. site, V(4, 20, 4), towerAt + V(0, 34, 0), colour, {
			tags = { "Mover" },
			attrs = { Signal = "L" .. n .. "_Seal" .. site, MoveOffset = V(0, 20, 0), MoveTime = 3, Latch = true },
			solid = false,
			neon = true,
		})
	end
end

-- The parts every island shares. `n` is the level number, `title` its name. Returns the folder.
local function island(name, n, title, origin)
	local folder = levelFolder(name, n, title, -50)
	-- Clear the box (not the ocean below y -70), then lay the ground.
	if folder.Parent then
		terrain:FillBlock(CF(origin + V(200, 6, 0)), V(488, 148, 568), Enum.Material.Air)
	end
	ground(origin, -36, 160, 44, 260) -- the hub
	ground(origin, -36, -120, 372, 132) -- the main plain
	ground(origin, 160, -252, 372, -120) -- site C's ground
	ground(origin, 316, 52, 364, 124, 20) -- site B's mesa, 20 high (no jump reaches it)
	ground(origin, 404, -40, 436, -8) -- the exit islet
	-- Hub (CP0) and the moat (28 wide, z 132..160): far panel first (it faces the hub), then
	-- the near one; you come out on the plain, 20 north of the moat.
	pad(folder, origin, 0, V(0, 0.5, 210))
	monolith(folder, origin, "Hub_Near", V(4, 0, 172), Vector3.zAxis)
	monolith(folder, origin, "Hub_Far", V(4, 0, 112), Vector3.zAxis)
	sites(folder, origin, n, { { "A", 1, V(30, 0.5, -96), V(-20, 0, -100), GOLD }, { "B", 2, V(240, 0.5, 88), V(356, 20, 116), TEAL }, { "C", 3, V(220, 0.5, -120), V(330, 0, -130), VIOLET } })
	-- The exit: a bridge (x 372..404) to the islet, three seal gates across it, wider than it.
	part(folder, origin, "Bridge_Exit", V(32, 2, 8), V(388, -1, -24), BARK, { mat = Enum.Material.WoodPlanks })
	for i, site in { "A", "B", "C" } do
		part(folder, origin, "SealGate_" .. site, V(2, 18, 28), V(372 + i * 8, 9, -24), STONE, {
			tags = { "Mover" },
			attrs = { Signal = "L" .. n .. "_Seal" .. site, MoveOffset = V(0, -20, 0), MoveTime = 2, Latch = true },
			mat = Enum.Material.Slate,
		})
	end
	part(folder, origin, "ExitPortal", V(2, 8, 8), V(424, 4, -24), GOLD, { tags = { "Exit" }, attrs = { NeedsLantern = false }, solid = false, see = 0.3, neon = true })
	-- The Star Shard: a 24-tall rock pillar off the routes with a ledge on top; a high lens
	-- panel stands on the ledge facing west, its partner on the ground west of the pillar.
	part(folder, origin, "ShardPillar", V(16, 24, 16), V(150, 12, 40), STONE, { mat = Enum.Material.Basalt })
	monolith(folder, origin, "Shard_High", V(156, 24, 40), -Vector3.xAxis)
	monolith(folder, origin, "Shard_Low", V(110, 0, 40), -Vector3.xAxis)
	part(folder, origin, "StarShard_L" .. n, V(2, 2, 2), V(146, 26, 40), STAR, { tags = { "StarShard" }, attrs = { ShardId = "L" .. n }, solid = false, neon = true })
	return folder
end

-- Level 5: Lens Workshop (level-5-lens-workshop.md, M24 island)
local OW = V(2400, 0, 0)
local LW = island("Level5", 5, "Lens Workshop", OW)
-- M26 (owner: "combine world switching logic in the puzzles along with teleports"): every site
-- needs a switch on a world-only part and a portal trip.
-- A: a sea stack that is only there at night, 38 north of the plain. Night portal on its
-- panel (it faces the plain), Day portal on the near panel. The seal plate is on a Day lookout
-- deck 10 above the stack: jump in Night under it and press E near the top to land on it.
part(LW, OW, "Stack_A", V(36, 74, 36), V(30, -37, -176), STONE, { tags = { "NightOnly" }, mat = Enum.Material.Basalt })
monolith(LW, OW, "A_Near", V(30, 0, -108), Vector3.zAxis)
monolith(LW, OW, "A_Far", V(30, 0, -186), Vector3.zAxis, night)
part(LW, OW, "Lookout_A", V(12, 2, 12), V(30, 9, -172), BARK, { tags = { "DayOnly" }, mat = Enum.Material.WoodPlanks })
part(LW, OW, "LookoutPost_A", V(3, 78, 3), V(30, -31, -172), BARK, { tags = { "DayOnly" }, mat = Enum.Material.Wood })
plate(LW, OW, "PlateSeal_A", V(30, 10, -172), "Day", "L5_SealA")
-- B: the Day cube is in a Day pen with no door (12 tall). Walk in at night, press E inside, put
-- your Day portal on the pen's brass wall, then carry the cube through it up onto the mesa,
-- where it turns Night, and set it on the Night plate.
cube(LW, OW, "Cube_B", V(264, 1.5, 104), "Day")
for _, w in { { "PenN_B", V(24, 12, 2), V(264, 6, 93) }, { "PenS_B", V(24, 12, 2), V(264, 6, 115) }, { "PenW_B", V(2, 12, 20), V(253, 6, 104) }, { "PenE_B", V(2, 12, 20), V(275, 6, 104) } } do
	part(LW, OW, w[1], w[2], w[3], CREAM, { tags = { "DayOnly" }, mat = Enum.Material.Brick })
end
monolith(LW, OW, "B_Near", V(258, 0, 104), Vector3.xAxis, day)
monolith(LW, OW, "B_Far", V(332, 20, 88), -Vector3.xAxis)
plate(LW, OW, "PlateSeal_B", V(348, 20, 72), "Night", "L5_SealB")
-- C: a Night lamp shoots east at a panel; out of the Day panel the beam goes north to the
-- Day receiver, through a Day shutter that sinks only while the moon plate on the Night
-- stepping stones off the east shore is pressed.
emitter(LW, OW, "Emitter_C", V(240, 0, -150), Vector3.xAxis)
monolith(LW, OW, "C_Beam", V(270, 0, -150), -Vector3.xAxis)
monolith(LW, OW, "C_Out", V(300, 0, -190), -Vector3.zAxis)
receiver(LW, OW, "Receiver_C", V(300, 0, -224), Vector3.zAxis, "L5_SealC")
part(LW, OW, "Shutter_C", V(12, 14, 2), V(300, 7, -207), CREAM, {
	tags = { "Mover", "DayOnly" },
	attrs = { Signal = "L5_ShutterC", MoveOffset = V(0, -16, 0), MoveTime = 1, Latch = false },
	mat = Enum.Material.Brick,
})
for _, s in { { "Stone1_C", V(8, 2, 8), 382 }, { "Stone2_C", V(8, 2, 8), 398 }, { "Islet_C", V(12, 2, 12), 414 } } do
	part(LW, OW, s[1], s[2], V(s[3], -1, -180), STONE, { tags = { "NightOnly" }, mat = Enum.Material.Basalt })
end
plate(LW, OW, "PlateShutter_C", V(414, 0, -180), "Night", "L5_ShutterC")
sculpt(LW, OW, { seed = 5, strata = { Enum.Material.Rock, Enum.Material.Slate, Enum.Material.Rock, Enum.Material.Basalt }, lake = { V(110, 0, -30), 20 }, boulders = 30 })

-- Level 6: Frost Isles (M42, design/levels/level-6-mockup.html; until M42 Mirror Works, a copy
-- of Level 5's island). Snow and glacier on Slate cliffs, low hills, a frozen lake. The hub
-- (CP0) is cut off by a 40-wide channel crossed on Day rafts and a Night floe; then three sites
-- in any order, and an exit bridge south to its own islet.
local OM = V(3000, 0, 0)
local LM = levelFolder("Level6", 6, "Frost Isles", -50)
if LM.Parent then
	terrain:FillBlock(CF(OM + V(200, 6, 0)), V(488, 148, 568), Enum.Material.Air)
end
-- The hub, the shelf, site A's ground, B's shore, the dais, site C's ground, the peninsula, the exit islet.
for _, r in { { -36, -272, 60, -188 }, { -36, -148, 340, 64 }, { 260, -272, 436, -120 }, { -36, 60, 106, 150 }, { 20, 176, 84, 240 }, { 236, 60, 436, 272 }, { 130, 60, 210, 124 }, { 136, 156, 206, 216 } } do
	ground(OM, r[1], r[2], r[3], r[4])
end
pad(LM, OM, 0, V(12, 0.5, -230))
sites(LM, OM, 6, { { "A", 1, V(276, 0.5, -196), V(420, 0, -260), GOLD }, { "B", 2, V(80, 0.5, 96), V(-20, 0, 110), TEAL }, { "C", 3, V(250, 0.5, 116), V(410, 0, 230), VIOLET } })
local ICE = Color3.fromHex("A9D3EE")
local RAFT = { tags = { "DayOnly" }, mat = Enum.Material.WoodPlanks }
local FLOE = { tags = { "NightOnly" }, mat = Enum.Material.Glacier }
-- The floe crossing: gaps of 4; jump and press E in the air onto the next one.
part(LM, OM, "Floe1", V(8, 2, 8), V(12, -1, -180), BARK, RAFT)
part(LM, OM, "Floe2", V(8, 2, 8), V(12, -1, -168), ICE, FLOE)
part(LM, OM, "Floe3", V(8, 2, 8), V(12, -1, -156), BARK, RAFT)
-- The Star Shard: a Night floe 10 off the shelf's north shore (a night jump), then a Day raft 4 on.
part(LM, OM, "ShardFloe1", V(8, 2, 8), V(160, -1, -162), ICE, FLOE)
part(LM, OM, "ShardFloe2", V(8, 2, 8), V(160, -1, -174), BARK, RAFT)
part(LM, OM, "StarShard_L6", V(2, 2, 2), V(160, 2, -174), STAR, { tags = { "StarShard" }, attrs = { ShardId = "L6" }, solid = false, neon = true })
-- A, Frost Spire: two ice pillars no jump reaches (20 and 40 high, 32 apart). Night portal on
-- the far panel, E, Day portal on the near one, walk in: ground to low, then low to tall.
-- ponytail: a long angled shot from the ground north-west of Pillar_A1 may reach A_High and
-- skip the first climb; accepted (a trick shot, still a portal trip).
part(LM, OM, "Pillar_A1", V(24, 20, 24), V(340, 10, -200), ICE, { mat = Enum.Material.Glacier })
part(LM, OM, "Pillar_A2", V(24, 40, 24), V(396, 20, -236), ICE, { mat = Enum.Material.Glacier })
monolith(LM, OM, "A_Low", V(286, 0, -222), Vector3.zAxis, day)
monolith(LM, OM, "A_Mid", V(338, 20, -206), -Vector3.xAxis)
monolith(LM, OM, "A_High", V(394, 40, -236), -Vector3.xAxis)
plate(LM, OM, "PlateSeal_A", V(388, 40, -244), "Night", "L6_SealA")
-- B, The Watcher: the dais sits in a 26-wide moat under a swinging Day beam (a Level 2 sentry,
-- built here because `sentry` below is Level 7's). Night portal on B_Near, Day portal on B_Far,
-- walk in by day: you arrive at night, where the beam cannot touch you. On the Day plate,
-- press E while the beam is away.
monolith(LM, OM, "B_Far", V(40, 0, 120), Vector3.zAxis)
monolith(LM, OM, "B_Near", V(40, 0, 192), -Vector3.zAxis)
plate(LM, OM, "PlateSeal_B", V(52, 0, 204), "Day", "L6_SealB")
local watcher = part(LM, OM, "Watcher_B", V(3, 6, 3), V(52, 3, 220), ICE, { solid = false, mat = Enum.Material.Glacier })
watcher.CanTouch = false
watcher.CanQuery = false
local sweeper = Instance.new("Model")
sweeper.Name = "Sweeper_Watcher_B"
sweeper:SetAttribute("SweepDegrees", 120)
sweeper:SetAttribute("SweepTime", 6)
CollectionService:AddTag(sweeper, "Sweeper")
sweeper.PrimaryPart = part(sweeper, OM, "Pivot", V(1, 1, 1), V(52, 3, 220), GOLD, { solid = false })
part(sweeper, OM, "Beam", V(2, 2, 22), V(52, 3, 209), GOLD, { tags = { "Hazard", "DayOnly" }, solid = false, see = 0.3, neon = true })
sweeper.Parent = LM
-- C, Twin Lights: a Night lamp and a Day lamp, each aimed at its own panel. One pair carries
-- both: Night portal on C_West, Day portal on C_North, and each beam comes out in the other
-- world onto its receiver. Both receivers are one Signal, so both must be lit at once.
local DIAG = V(1, 0, -1).Unit
monolith(LM, OM, "C_West", V(301, 0, 160), -Vector3.xAxis)
monolith(LM, OM, "C_North", V(340, 0, 99), Vector3.zAxis)
emitter(LM, OM, "Emitter_C_Night", V(269, 0, 190), DIAG, "Night")
emitter(LM, OM, "Emitter_C_Day", V(310, 0, 131), DIAG, "Day")
receiver(LM, OM, "Receiver_C_Night", V(269, 0, 130), V(1, 0, 1).Unit, "L6_SealC", "Night")
receiver(LM, OM, "Receiver_C_Day", V(370, 0, 131), V(-1, 0, -1).Unit, "L6_SealC", "Day")
-- The exit: a bridge south from the peninsula to the islet, three seal gates across it.
part(LM, OM, "Bridge_Exit", V(8, 2, 32), V(170, -1, 140), BARK, { mat = Enum.Material.WoodPlanks })
for i, site in { "A", "B", "C" } do
	part(LM, OM, "SealGate_" .. site, V(28, 18, 2), V(170, 9, 124 + i * 8), STONE, {
		tags = { "Mover" },
		attrs = { Signal = "L6_Seal" .. site, MoveOffset = V(0, -20, 0), MoveTime = 2, Latch = true },
		mat = Enum.Material.Slate,
	})
end
local exit6 = part(LM, OM, "ExitPortal", V(2, 8, 8), V(171, 4, 190), GOLD, { tags = { "Exit" }, attrs = { NeedsLantern = false }, solid = false, see = 0.3, neon = true })
exit6.CFrame *= CFrame.Angles(0, math.rad(-90), 0) -- walked through southwards; dawnGate turns with it
sculpt(LM, OM, {
	seed = 6,
	strata = { Enum.Material.Slate, Enum.Material.Basalt, Enum.Material.Rock, Enum.Material.Slate },
	lake = { V(110, 0, -40), 22 },
	boulders = 20,
	hill = 8,
	palette = FROST,
	paths = { -- the routes, plus flat ground under site C's four beam lines
		{ V(12, 0, -230), V(12, 0, -188) }, { V(12, 0, -148), V(60, 0, -112) }, { V(60, 0, -112), V(150, 0, -96) },
		{ V(150, 0, -96), V(276, 0, -196) }, { V(276, 0, -196), V(328, 0, -200) }, { V(150, 0, -96), V(176, 0, -8) },
		{ V(176, 0, -8), V(170, 0, 124) }, { V(170, 0, 156), V(171, 0, 186) }, { V(176, 0, -8), V(80, 0, 96) },
		{ V(80, 0, 96), V(40, 0, 132) }, { V(40, 0, 186), V(52, 0, 204) }, { V(176, 0, -8), V(250, 0, 116) },
		{ V(269, 0, 190), V(299, 0, 160) }, { V(299, 0, 160), V(269, 0, 130) }, { V(310, 0, 131), V(340, 0, 101) }, { V(340, 0, 101), V(370, 0, 131) },
	},
})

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
local function clock(name, centre, across, folder, origin) -- M54: folder and origin (Level 7's if not given)
	folder, origin = folder or L5, origin or O5
	local half = across / 2
	for _, side in { { "_DialDay", GOLD, half / 2 }, { "_DialNight", INDIGO, -half / 2 } } do
		local dial = part(folder, origin, name .. side[1], V(half, across, 1), centre + V(side[3], 0, 0), side[2], { solid = false })
		dial.CanQuery = false
		dial.CanTouch = false
	end
	local hand = Instance.new("Model")
	hand.Name = name .. "_Hand"
	CollectionService:AddTag(hand, "FlipClock")
	local pivot = part(hand, origin, "Pivot", V(1, 1, 1), centre + V(0, 0, 1.5), STAR, { solid = false, see = 1 })
	local needle = part(hand, origin, "Hand", V(across / 16, half * 0.9, 0.5), centre + V(0, half * 0.45, 1.5), STAR, { solid = false })
	local weight = part(hand, origin, "Counterweight", V(across / 8, across / 8, 0.5), centre + V(0, -half * 0.2, 1.5), EMBER, { solid = false })
	for _, inst in { pivot, needle, weight } do
		inst.CanQuery = false
		inst.CanTouch = false
	end
	hand.PrimaryPart = pivot
	hand.Parent = folder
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
	local panel = part(L5, O5, w[1], V(8, 8, 2), w[3], BRASS)
	CollectionService:AddTag(panel, "PortalWall")
	lensTrim(L5, panel, w[1], {})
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

----------------------------------------------------------------------------------------
-- Levels 8 to 10 (PLAN.md M54): design/levels/level-8-mirage-mesas.md, level-9-cinder-isles.md
-- and level-10-dawnspire.md. Islands like Levels 5 and 6; each ends in an exit vault.
----------------------------------------------------------------------------------------

local CANYON = {
	ground = MAT.Sand, patchA = MAT.Sandstone, patchB = MAT.Salt, path = MAT.Limestone, shore = MAT.Sand, coast = MAT.Sandstone,
	under = MAT.Sandstone, bands = { MAT.Sandstone, MAT.Rock }, mesa = { MAT.Sandstone, MAT.Rock }, beach = { MAT.Sand, MAT.Rock },
	lakeBed = MAT.Salt, lake = MAT.Salt, -- a dry salt pan you can walk on
}
local CINDER = {
	ground = MAT.Basalt, patchA = MAT.Rock, patchB = MAT.Ground, path = MAT.Ground, shore = MAT.Basalt, coast = MAT.Basalt,
	under = MAT.Rock, bands = { MAT.Basalt, MAT.Slate }, mesa = { MAT.Basalt, MAT.Rock }, beach = { MAT.Basalt, MAT.Rock },
	lakeBed = MAT.Rock, lake = MAT.Water, -- no lake on Level 9
}
local DAWN = {
	ground = MAT.Limestone, patchA = MAT.Grass, patchB = MAT.Pebble, path = MAT.Cobblestone, shore = MAT.Sand, coast = MAT.Granite,
	under = MAT.Limestone, bands = { MAT.Granite, MAT.Marble }, mesa = { MAT.Granite, MAT.Limestone }, beach = { MAT.Granite, MAT.Sand },
	lakeBed = MAT.Mud, lake = MAT.Water,
}

-- A mirror (level 8, 4.1): glass 8 x 8 x 1 standing on `base`, its front looking along `facing`,
-- in one world. Its frame (gold by day, pewter by night) is welded to it as its children, so the
-- bars share its world and turn with it. `spec` may add tags and attrs (a turning Mover).
local function mirror(folder, origin, name, base, facing, world, spec)
	spec = spec or {}
	local tags = { "Mirror", world .. "Only" }
	for _, tag in spec.tags or {} do
		table.insert(tags, tag)
	end
	local glass = face(part(folder, origin, name, V(8, 8, 1), base + V(0, 4, 0), STAR, { tags = tags, attrs = spec.attrs, mat = Enum.Material.Glass }), facing)
	glass.Reflectance = 0.6
	for _, row in { { V(9.2, 0.6, 1.4), CF(0, 4.3, 0) }, { V(9.2, 0.6, 1.4), CF(0, -4.3, 0) }, { V(0.6, 8, 1.4), CF(-4.3, 0, 0) }, { V(0.6, 8, 1.4), CF(4.3, 0, 0) } } do
		local bar = part(glass, V(), "Frame", row[1], V(), if world == "Day" then GOLD else Color3.fromHex("8C96A0"), { solid = false, mat = Enum.Material.Metal })
		bar.CFrame = glass.CFrame * row[2]
		bar.Anchored = false
		bar.Massless = true
		bar.CanQuery = false
		bar.CanTouch = false
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = glass
		weld.Part1 = bar
		weld.Parent = bar
	end
	return glass
end

-- The exit vault (level 8, 4.2) at anchor G: a closed hall round the Dawn Gate, one passage
-- in from the west (8 wide, 10 high) filled by the three seal gates. All Both-world and solid.
local function vault(folder, origin, n, G, mat, needsLantern)
	for _, w in {
		{ "Vault_Floor", V(48, 4, 36), V(20, -2, 0) }, { "Vault_E", V(4, 28, 36), V(42, 14, 0) },
		{ "Vault_N", V(48, 28, 4), V(20, 14, -16) }, { "Vault_S", V(48, 28, 4), V(20, 14, 16) },
		{ "Vault_WN", V(4, 28, 14), V(-2, 14, -11) }, { "Vault_WS", V(4, 28, 14), V(-2, 14, 11) }, { "Vault_WTop", V(4, 18, 8), V(-2, 19, 0) },
		{ "Pass_Floor", V(24, 2, 8), V(-16, -1, 0) }, { "Pass_N", V(24, 14, 4), V(-16, 7, -6) }, { "Pass_S", V(24, 14, 4), V(-16, 7, 6) },
		{ "Pass_Roof", V(24, 4, 16), V(-16, 12, 0) },
	} do
		part(folder, origin, w[1], w[2], G + w[3], STONE, { mat = mat })
	end
	part(folder, origin, "Vault_Roof", V(48, 2, 36), G + V(20, 29, 0), CREAM, { mat = Enum.Material.Glass, see = 0.4 })
	for i, site in { "A", "B", "C" } do
		part(folder, origin, "SealGate_" .. site, V(2, 10, 8), G + V(-28 + 6 * i, 5, 0), STONE, {
			tags = { "Mover" },
			attrs = { Signal = "L" .. n .. "_Seal" .. site, MoveOffset = V(0, -12, 0), MoveTime = 2, Latch = true },
			mat = mat,
		})
	end
	part(folder, origin, "ExitPortal", V(2, 8, 8), G + V(30, 4, 0), GOLD, { tags = { "Exit" }, attrs = { NeedsLantern = needsLantern }, solid = false, see = 0.3, neon = true })
end

-- A switch zone (PLAN.md 2.8): invisible, not solid, not touched or hit by rays.
local function zone(folder, origin, name, size, position, mode)
	local inst = part(folder, origin, name, size, position, CYAN, { tags = { "Zone" }, attrs = { SwitchMode = mode }, solid = false, see = 1 })
	inst.CanTouch = false
	inst.CanQuery = false
end

local SALT = { tags = { "NightOnly" }, mat = Enum.Material.Basalt } -- night stepping stones

-- Level 8: Mirage Mesas. Mirrors bounce a beam of their own world; plates turn them.
local O8 = V(5000, 0, 0)
local L8 = levelFolder("Level8", 8, "Mirage Mesas", -50)
if L8.Parent then
	terrain:FillBlock(CF(O8 + V(200, 6, 0)), V(488, 148, 568), Enum.Material.Air)
end
-- Hub, slot, the two 40-high buttes, plain, site A, site B east, site C, exit islet.
for _, r in { { -36, 184, 60, 260 }, { 4, 140, 20, 184 }, { -36, 140, 4, 184, 40 }, { 20, 140, 60, 184, 40 }, { -36, -120, 316, 140 }, { -36, -272, 120, -152 }, { 340, 40, 436, 200 }, { 180, -272, 436, -150 }, { 356, -60, 440, 0 } } do
	ground(O8, r[1], r[2], r[3], r[4], r[5])
end
pad(L8, O8, 0, V(12, 0.5, 236))
-- Hub: the night lamp hits the night mirror, which throws the beam south into the sea. Your echo
-- on the sun plate turns the mirror (-90): the beam goes north into the receiver, the gate sinks.
emitter(L8, O8, "Emitter_Hub", V(-24, 0, 208), Vector3.xAxis, "Night")
mirror(L8, O8, "Mirror_Hub", V(44, 0, 208), V(-1, 0, 1).Unit, "Night", { tags = { "Mover" }, attrs = { Signal = "L8_HubTurn", TurnDegrees = -90, MoveTime = 1, Latch = false } })
plate(L8, O8, "PlateTurn_Hub", V(0, 0, 220), "Day", "L8_HubTurn")
receiver(L8, O8, "Receiver_Hub", V(44, 0, 188), Vector3.zAxis, "L8_Hub", "Night")
part(L8, O8, "Gate_Hub", V(16, 30, 2), V(12, 15, 162), STONE, {
	tags = { "Mover" },
	attrs = { Signal = "L8_Hub", MoveOffset = V(0, -32, 0), MoveTime = 2, Latch = true },
	mat = Enum.Material.Sandstone,
})
sites(L8, O8, 8, { { "A", 1, V(60, 0.5, -164), V(-20, 0, -256), GOLD }, { "B", 2, V(296, 0.5, 120), V(420, 0, 56), TEAL }, { "C", 3, V(240, 0.5, -164), V(420, 0, -256), EMBER } })
part(L8, O8, "Bridge_A", V(8, 2, 32), V(20, -1, -136), BARK, RAFT)
part(L8, O8, "StoneA1", V(8, 2, 8), V(100, -1, -130), STONE, SALT)
part(L8, O8, "StoneA2", V(8, 2, 8), V(100, -1, -142), STONE, SALT)
part(L8, O8, "Bridge_C", V(8, 2, 30), V(240, -1, -135), BARK, RAFT)
part(L8, O8, "StoneC1", V(8, 2, 8), V(300, -1, -129), STONE, SALT)
part(L8, O8, "StoneC2", V(8, 2, 8), V(300, -1, -141), STONE, SALT)
part(L8, O8, "Bridge_Exit", V(40, 2, 8), V(336, -1, -30), BARK, RAFT)
part(L8, O8, "ExitStone1", V(8, 2, 8), V(328, -1, -30), STONE, SALT)
part(L8, O8, "ExitStone2", V(8, 2, 8), V(344, -1, -30), STONE, SALT)
-- A, Heliograph: Day portal where the sun lamp lands, Night portal on A_Throw; the beam comes out
-- in Night and the fixed night mirror turns it north into the receiver.
emitter(L8, O8, "Emitter_A", V(0, 0, -200), Vector3.xAxis, "Day")
monolith(L8, O8, "A_Catch", V(40, 0, -200), -Vector3.xAxis)
monolith(L8, O8, "A_Throw", V(60, 0, -240), Vector3.xAxis)
mirror(L8, O8, "Mirror_A", V(104, 0, -240), V(-1, 0, -1).Unit, "Night")
receiver(L8, O8, "Receiver_A", V(104, 0, -264), Vector3.zAxis, "L8_SealA", "Night")
-- B, Twin Turn: a sun plate on the plain turns Mirror_B1 east across the 24 chasm; a moon plate
-- on the far side turns Mirror_B2 south into the receiver. The cube holds the far plate.
emitter(L8, O8, "Emitter_B", V(260, 0, 130), -Vector3.zAxis, "Day")
mirror(L8, O8, "Mirror_B1", V(260, 0, 80), V(-1, 0, 1).Unit, "Day", { tags = { "Mover" }, attrs = { Signal = "L8_TurnB1", TurnDegrees = 90, MoveTime = 1, Latch = false } })
plate(L8, O8, "PlateB1", V(284, 0, 100), "Day", "L8_TurnB1")
mirror(L8, O8, "Mirror_B2", V(380, 0, 80), V(-1, 0, -1).Unit, "Day", { tags = { "Mover" }, attrs = { Signal = "L8_TurnB2", TurnDegrees = 90, MoveTime = 1, Latch = false } })
plate(L8, O8, "PlateB2", V(404, 0, 112), "Night", "L8_TurnB2")
receiver(L8, O8, "Receiver_B", V(380, 0, 150), -Vector3.zAxis, "L8_SealB", "Day")
monolith(L8, O8, "B_West", V(304, 0, 110), Vector3.xAxis)
monolith(L8, O8, "B_East", V(352, 0, 110), -Vector3.xAxis)
cube(L8, O8, "Cube_B", V(290, 1.5, 128), "Day")
-- C, Mirage Stones: portal the night beam into day onto Mirror_C; the moon plate that turns it
-- is on a night islet, reached by a mid-air switch from the sun raft.
emitter(L8, O8, "Emitter_C", V(200, 0, -190), Vector3.xAxis, "Night")
monolith(L8, O8, "C_Catch", V(240, 0, -190), -Vector3.xAxis)
monolith(L8, O8, "C_Throw", V(260, 0, -220), Vector3.xAxis)
mirror(L8, O8, "Mirror_C", V(320, 0, -220), V(-1, 0, 1).Unit, "Day", { tags = { "Mover" }, attrs = { Signal = "L8_TurnC", TurnDegrees = -90, MoveTime = 1, Latch = false } })
receiver(L8, O8, "Receiver_C", V(320, 0, -262), Vector3.zAxis, "L8_SealC", "Day")
part(L8, O8, "Raft_C", V(8, 2, 8), V(170, -1, -230), BARK, RAFT)
part(L8, O8, "Islet_C", V(12, 2, 12), V(154, -1, -230), STONE, SALT)
plate(L8, O8, "PlateTurn_C", V(154, 0, -230), "Night", "L8_TurnC")
-- The Star Shard: on a 30-high mesa, by portal from Shard_Low to Shard_High (as Level 5).
part(L8, O8, "ShardMesa", V(16, 30, 16), V(150, 15, 60), STONE, { mat = Enum.Material.Sandstone })
monolith(L8, O8, "Shard_High", V(156, 30, 60), -Vector3.xAxis)
monolith(L8, O8, "Shard_Low", V(110, 0, 60), -Vector3.xAxis)
part(L8, O8, "StarShard_L8", V(2, 2, 2), V(146, 32, 60), STAR, { tags = { "StarShard" }, attrs = { ShardId = "L8" }, solid = false, neon = true })
vault(L8, O8, 8, V(392, 0, -30), Enum.Material.Slate, false)
sculpt(L8, O8, {
	seed = 8,
	strata = { Enum.Material.Sandstone, Enum.Material.Rock, Enum.Material.Sandstone, Enum.Material.Slate },
	lake = { V(150, 0, 20), 22 },
	boulders = 20,
	hill = 6,
	palette = CANYON,
	keep = { { -16, 162, 30 }, { 40, 162, 30 } }, -- the buttes stay whole and 40 high either side of the slot
	paths = { -- the routes, plus flat ground under every beam line
		{ V(12, 0, 236), V(12, 0, 140) }, { V(12, 0, 140), V(20, 0, -120) }, { V(20, 0, -152), V(60, 0, -164) }, { V(12, 0, 140), V(296, 0, 120) },
		{ V(12, 0, 140), V(240, 0, -120) }, { V(240, 0, -150), V(240, 0, -164) }, { V(296, 0, 120), V(316, 0, -30) }, { V(356, 0, -30), V(368, 0, -30) },
		{ V(-24, 0, 208), V(44, 0, 208) }, { V(44, 0, 208), V(44, 0, 188) }, { V(0, 0, -200), V(40, 0, -200) }, { V(60, 0, -240), V(104, 0, -240) },
		{ V(104, 0, -240), V(104, 0, -264) }, { V(260, 0, 130), V(260, 0, 80) }, { V(260, 0, 80), V(316, 0, 80) }, { V(340, 0, 80), V(380, 0, 80) },
		{ V(380, 0, 80), V(380, 0, 150) }, { V(200, 0, -190), V(240, 0, -190) }, { V(260, 0, -220), V(320, 0, -220) }, { V(320, 0, -220), V(320, 0, -262) },
	},
})

-- Level 9: Cinder Isles. Ember plates stay pressed HoldTime seconds after you step off. By day
-- the caldera is crust you can walk on; by night it is lava.
local O9 = V(5700, 0, 0)
local L9 = levelFolder("Level9", 9, "Cinder Isles", -50)
if L9.Parent then
	terrain:FillBlock(CF(O9 + V(200, 6, 0)), V(488, 148, 568), Enum.Material.Air)
end
-- Hub, neck, south shelf, west shelves, north shelf, east shelf, the plateau (30), site C's islet, exit islet.
for _, r in { { -36, 190, 60, 270 }, { 4, 150, 20, 190 }, { -36, 40, 340, 150 }, { -36, -10, 80, 40 }, { -36, -210, 80, -40 }, { -36, -272, 360, -210 }, { 340, -210, 436, 150 }, { 384, -120, 436, -40, 30 }, { 388, -272, 436, -230 }, { 356, 180, 440, 250 } } do
	ground(O9, r[1], r[2], r[3], r[4], r[5])
end
pad(L9, O9, 0, V(12, 0.5, 240))
-- Hub: no switching; the ember plate holds the gate open 6 s, time to walk the neck.
zone(L9, O9, "Zone_Hub", V(96, 70, 98), V(12, 25, 221), "NoSwitch")
plate(L9, O9, "PlateFuse_Hub", V(12, 0, 216), "Day", "L9_Hub", 6)
part(L9, O9, "Gate_Hub", V(56, 30, 2), V(12, 15, 170), STONE, {
	tags = { "Mover" },
	attrs = { Signal = "L9_Hub", MoveOffset = V(0, -32, 0), MoveTime = 1, Latch = false },
	mat = Enum.Material.Basalt,
})
local LAVA = { tags = { "Hazard", "NightOnly" }, solid = false, neon = true }
part(L9, O9, "Crust_Caldera", V(260, 2, 250), V(210, -1, -85), STONE, { tags = { "DayOnly" }, mat = Enum.Material.Basalt })
part(L9, O9, "Lava_Caldera", V(260, 1, 250), V(210, -2.5, -85), EMBER, LAVA)
part(L9, O9, "Crust_A", V(116, 2, 30), V(22, -1, -25), STONE, { tags = { "DayOnly" }, mat = Enum.Material.Basalt })
part(L9, O9, "Lava_A", V(116, 1, 30), V(22, -2.5, -25), EMBER, LAVA)
sites(L9, O9, 9, { { "A", 1, V(20, 0.5, 30), V(-20, 0, -180), GOLD }, { "B", 2, V(360, 0.5, 0), V(420, 0, 120), TEAL }, { "C", 3, V(300, 0.5, -230), V(428, 0, -240), EMBER } })
part(L9, O9, "Bridge_Exit", V(8, 2, 30), V(400, -1, 165), BARK, RAFT)
part(L9, O9, "ExitStone1", V(8, 2, 8), V(384, -1, 159), STONE, SALT)
part(L9, O9, "ExitStone2", V(8, 2, 8), V(384, -1, 171), STONE, SALT)
-- A, Fuse Run: the echo on the moon plate on the spire, the ember plate, then the last sun plate.
plate(L9, O9, "PlateA1", V(60, 0, 20), "Day", "L9_SealA", 12)
part(L9, O9, "Spire_A", V(12, 11, 12), V(20, 5.5, -80), STONE, { mat = Enum.Material.Basalt })
plate(L9, O9, "PlateA2", V(20, 11, -80), "Night", "L9_SealA")
plate(L9, O9, "PlateA3", V(-10, 0, -120), "Day", "L9_SealA")
-- B, Ember Lift: step off the ember plate, portal up the plateau, reach the top plate in time.
plate(L9, O9, "PlateB1", V(352, 0, -64), "Day", "L9_SealB", 6)
monolith(L9, O9, "B_Low", V(366, 0, -80), -Vector3.xAxis)
monolith(L9, O9, "B_High", V(392, 30, -80), -Vector3.xAxis, nil, 4)
plate(L9, O9, "PlateB2", V(420, 30, -80), "Day", "L9_SealB")
-- C, Lava Lamp: the ember plate sinks the shutter; raft, floe and islet by mid-air switches.
emitter(L9, O9, "Emitter_C", V(240, 0, -236), Vector3.xAxis, "Night")
monolith(L9, O9, "C_Catch", V(280, 0, -236), -Vector3.xAxis)
monolith(L9, O9, "C_Throw", V(320, 0, -262), Vector3.xAxis)
plate(L9, O9, "PlateFuse_C", V(350, 0, -250), "Day", "L9_ShutterC", 10)
part(L9, O9, "Raft_C", V(8, 2, 8), V(368, -1, -250), BARK, RAFT)
part(L9, O9, "Floe_C", V(8, 2, 8), V(380, -1, -250), STONE, SALT)
part(L9, O9, "Shutter_C", V(2, 14, 12), V(396, 7, -262), CREAM, {
	tags = { "Mover", "DayOnly" },
	attrs = { Signal = "L9_ShutterC", MoveOffset = V(0, -16, 0), MoveTime = 0.5, Latch = false },
	mat = Enum.Material.Brick,
})
receiver(L9, O9, "Receiver_C", V(420, 0, -262), -Vector3.xAxis, "L9_SealC", "Day")
plate(L9, O9, "PlateSeal_C", V(404, 0, -240), "Day", "L9_SealC")
-- The Star Shard: a night column in the caldera centre (switch at the top of a day jump).
part(L9, O9, "ShardColumn", V(6, 6, 6), V(210, 3, -85), STONE, SALT)
part(L9, O9, "StarShard_L9", V(2, 2, 2), V(210, 7, -85), STAR, { tags = { "StarShard", "NightOnly" }, attrs = { ShardId = "L9" }, solid = false, neon = true })
vault(L9, O9, 9, V(392, 0, 215), Enum.Material.Basalt, false)
sculpt(L9, O9, {
	seed = 9,
	strata = { Enum.Material.Basalt, Enum.Material.Slate, Enum.Material.Rock, Enum.Material.Basalt },
	boulders = 20,
	hill = 4,
	palette = CINDER,
	paths = {
		{ V(12, 0, 240), V(12, 0, 150) }, { V(12, 0, 150), V(20, 0, 30) }, { V(20, 0, 30), V(60, 0, 20) }, { V(20, 0, -40), V(-10, 0, -120) },
		{ V(12, 0, 150), V(340, 0, 40) }, { V(340, 0, 40), V(360, 0, 0) }, { V(360, 0, 0), V(352, 0, -64) }, { V(352, 0, -64), V(366, 0, -80) },
		{ V(360, 0, 0), V(400, 0, 150) }, { V(400, 0, 180), V(364, 0, 215) }, { V(300, 0, -230), V(350, 0, -250) },
		{ V(240, 0, -236), V(280, 0, -236) }, { V(320, 0, -262), V(360, 0, -262) }, { V(388, 0, -262), V(420, 0, -262) },
	},
})

-- Level 10: Dawnspire, the finale. The lantern goes from P10 over the clock bridge to the vault;
-- three sites mix every tool. Pedestals take Orders 10 to 13 (the site pads are 1 to 3).
local O10 = V(6400, 0, 0)
local L10 = levelFolder("Level10", 10, "Dawnspire", -50)
if L10.Parent then
	terrain:FillBlock(CF(O10 + V(200, 6, 0)), V(488, 148, 568), Enum.Material.Air)
end
-- Hub, west plain, east plain, site A, site B west and east, site C south, east strip, north.
for _, r in { { -36, 190, 60, 270 }, { -36, -120, 120, 150 }, { 272, -120, 440, 150 }, { -36, -272, 200, -160 }, { 300, 180, 360, 272 }, { 384, 180, 436, 272 }, { 260, -200, 436, -160 }, { 380, -236, 436, -200 }, { 260, -272, 436, -236 } } do
	ground(O10, r[1], r[2], r[3], r[4])
end
pad(L10, O10, 0, V(12, 0.5, 250))
pedestal(L10, O10, 10, V(12, 2, 222), "Day")
local lantern10 = Instance.new("Model") -- as Level 7's lantern
lantern10.Name = "L10_Lantern"
CollectionService:AddTag(lantern10, "Lantern")
local lanternBody10 = part(lantern10, O10, "Body", V(2, 3, 2), V(12, 5.5, 222), GOLD, { solid = false, neon = true })
lanternBody10.CanTouch = false
lanternBody10.CanQuery = false
lanternBody10.Massless = true
local lanternLight10 = Instance.new("PointLight")
lanternLight10.Color = GOLD
lanternLight10.Brightness = 2
lanternLight10.Range = 20
lanternLight10.Parent = lanternBody10
lantern10.PrimaryPart = lanternBody10
lantern10.Parent = L10
part(L10, O10, "Bridge_Hub", V(8, 2, 40), V(12, -1, 170), BARK, RAFT)
for i, z in { 182, 170, 158 } do
	part(L10, O10, "HubStone" .. i, V(8, 2, 8), V(40, -1, z), STONE, SALT)
end
-- The clock bridge: Day and Night planks with grey rest stones, inside an AutoFlip zone.
pedestal(L10, O10, 11, V(112, 2, 100), "Day")
zone(L10, O10, "Zone_Cw", V(184, 70, 40), V(196, 25, 100), "AutoFlip")
part(L10, O10, "Cw_D1", V(40, 2, 8), V(140, -1, 100), BARK, RAFT)
part(L10, O10, "Cw_Rest1", V(16, 2, 8), V(168, -1, 100), STONE, { mat = Enum.Material.Granite })
part(L10, O10, "Cw_N1", V(40, 2, 8), V(196, -1, 100), STONE, { tags = { "NightOnly" }, mat = Enum.Material.Marble })
part(L10, O10, "Cw_Rest2", V(16, 2, 8), V(224, -1, 100), STONE, { mat = Enum.Material.Granite })
part(L10, O10, "Cw_D2", V(40, 2, 8), V(252, -1, 100), BARK, RAFT)
clock("Clock_Cw", V(196, 30, 70), 16, L10, O10)
pedestal(L10, O10, 12, V(284, 2, 100), "Day")
pedestal(L10, O10, 13, V(354, 2, -40), "Day")
sites(L10, O10, 10, { { "A", 1, V(60, 0.5, -110), V(-20, 0, -256), GOLD }, { "B", 2, V(330, 0.5, 140), V(428, 0, 264), TEAL }, { "C", 3, V(300, 0.5, -112), V(420, 0, -262), EMBER } })
part(L10, O10, "Bridge_A", V(8, 2, 40), V(40, -1, -140), BARK, RAFT)
part(L10, O10, "Bridge_B", V(8, 2, 30), V(330, -1, 165), BARK, RAFT)
part(L10, O10, "Bridge_C", V(8, 2, 40), V(300, -1, -140), BARK, RAFT)
for i, z in { -128, -140, -152 } do
	part(L10, O10, "StonesA" .. i, V(8, 2, 8), V(100, -1, z), STONE, SALT)
	part(L10, O10, "StonesC" .. i, V(8, 2, 8), V(330, -1, z), STONE, SALT)
end
for i, z in { 159, 171 } do
	part(L10, O10, "StonesB" .. i, V(8, 2, 8), V(316, -1, z), STONE, SALT)
end
-- A, Clockwork Gallery: in a clock zone, portal onto the low ledge, step off the ember plate, then
-- cross the night span to the moon plate within 12 s.
zone(L10, O10, "Zone_A", V(176, 90, 112), V(52, 35, -216), "AutoFlip")
part(L10, O10, "Ledge_A1", V(16, 20, 16), V(40, 10, -220), STONE, { mat = Enum.Material.Granite })
part(L10, O10, "Ledge_A2", V(16, 20, 16), V(96, 10, -220), STONE, { mat = Enum.Material.Granite })
part(L10, O10, "Span_A", V(40, 2, 8), V(68, 19, -220), STONE, { tags = { "NightOnly" }, mat = Enum.Material.Marble })
monolith(L10, O10, "A_Ground", V(0, 0, -180), Vector3.xAxis)
monolith(L10, O10, "A_Up", V(40, 20, -222), Vector3.zAxis, nil, 4)
plate(L10, O10, "PlateA1", V(44, 20, -215), "Day", "L10_SealA", 12)
plate(L10, O10, "PlateA2", V(96, 20, -220), "Night", "L10_SealA")
clock("Clock_A", V(68, 40, -250), 10, L10, O10)
-- B, Grand Lock: the moon cube through a portal onto the far sun plate, the ember moon plate,
-- then back through the portal to the near sun plate.
monolith(L10, O10, "B_W", V(352, 0, 220), Vector3.xAxis)
monolith(L10, O10, "B_E", V(392, 0, 220), -Vector3.xAxis)
cube(L10, O10, "Cube_B", V(340, 1.5, 256), "Night")
plate(L10, O10, "PlateB1", V(320, 0, 240), "Day", "L10_SealB")
plate(L10, O10, "PlateB2", V(420, 0, 200), "Night", "L10_SealB", 8)
plate(L10, O10, "PlateB3", V(420, 0, 250), "Day", "L10_SealB")
-- C, Seesaw Spire: a Linked zone; every jump flips you onto a stone of the other world.
zone(L10, O10, "Zone_C", V(80, 80, 54), V(320, 30, -223), "Linked")
for _, s in { { "S1", "Night", 300, 5, -210 }, { "S2", "Day", 300, 8, -222 }, { "S3", "Night", 300, 14, -234 }, { "S4", "Day", 312, 17, -234 }, { "S5", "Night", 324, 23, -234 } } do
	local isDay = s[2] == "Day"
	part(L10, O10, s[1], V(8, 2, 8), V(s[3], s[4], s[5]), if isDay then GOLD else STONE, { tags = { s[2] .. "Only" }, mat = if isDay then Enum.Material.Granite else Enum.Material.Marble })
end
part(L10, O10, "Spire_C", V(16, 27, 16), V(340, 13.5, -234), STONE, { mat = Enum.Material.Granite })
plate(L10, O10, "PlateSeal_C", V(340, 27, -234), "Day", "L10_SealC")
-- The Star Shard: a day perch 7 north of the night plank (ride the flip).
part(L10, O10, "ShardPerch", V(6, 2, 6), V(196, 7, 86), GOLD, { tags = { "DayOnly" }, mat = Enum.Material.Granite })
part(L10, O10, "StarShard_L10", V(2, 2, 2), V(196, 10, 86), STAR, { tags = { "StarShard", "DayOnly" }, attrs = { ShardId = "L10" }, solid = false, neon = true })
vault(L10, O10, 10, V(392, 0, -30), Enum.Material.Granite, true)
sculpt(L10, O10, {
	seed = 10,
	strata = { Enum.Material.Granite, Enum.Material.Marble, Enum.Material.Limestone, Enum.Material.Granite },
	lake = { V(40, 0, 40), 20 },
	boulders = 20,
	hill = 10,
	palette = DAWN,
	paths = {
		{ V(12, 0, 250), V(12, 0, 190) }, { V(12, 0, 150), V(112, 0, 100) }, { V(112, 0, 100), V(40, 0, -120) }, { V(112, 0, 100), V(60, 0, -110) },
		{ V(100, 0, -120), V(60, 0, -110) }, { V(40, 0, -160), V(0, 0, -180) }, { V(284, 0, 100), V(354, 0, -40) }, { V(354, 0, -40), V(368, 0, -30) },
		{ V(284, 0, 100), V(330, 0, 140) }, { V(284, 0, 100), V(300, 0, -112) }, { V(330, 0, 180), V(320, 0, 240) }, { V(340, 0, 256), V(352, 0, 220) },
		{ V(392, 0, 220), V(420, 0, 200) }, { V(392, 0, 220), V(420, 0, 250) }, { V(300, 0, -160), V(300, 0, -200) },
	},
})

-- M36: the Dawn Gate round every exit. The exit part keeps its size, place and tags and
-- becomes the gate's curtain of light. Every exit is reached from -X, so the gate faces -X.
local LIME = Color3.fromHex("E8DCC0")
local function circleGui(parent, name, size, position, colour)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = size
	frame.Position = position
	frame.BackgroundColor3 = colour
	frame.BorderSizePixel = 0
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0.5, 0)
	frame.Parent = parent
	return frame
end
local function spinGui(inst, face, canvas)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(canvas, canvas)
	gui.LightInfluence = 0
	gui.ClipsDescendants = true
	gui.Parent = inst
	local spin = Instance.new("Frame")
	spin.Name = "Spin"
	spin.Size = UDim2.fromScale(1, 1)
	spin.BackgroundTransparency = 1
	spin.Parent = gui
	return gui, spin
end
local function dawnGate(folder, exit)
	local gate = Instance.new("Model")
	gate.Name = "DawnGate"
	-- Local -Z is world -X for an unturned exit; M42: a turned exit (Level 6) turns its gate.
	local g = CFrame.new(exit.Position - V(0, exit.Size.Y / 2, 0)) * exit.CFrame.Rotation * CFrame.Angles(0, math.rad(90), 0)
	local function piece(name, size, at, colour, mat)
		local inst = part(gate, V(), name, size, V(), colour, { mat = mat })
		inst.CFrame = g * at
		return inst
	end
	for side, s in { L = -1, R = 1 } do
		local x = s * 5.2
		piece("Gate_Base" .. side, V(3.2, 1, 2.4), CF(x, 0.5, 0), LIME, Enum.Material.Limestone)
		piece("Gate_Pillar" .. side, V(2.4, 10, 1.6), CF(x, 6, 0), LIME, Enum.Material.Limestone)
		piece("Gate_Band" .. side .. "1", V(2.6, 0.4, 1.8), CF(x, 3, 0), TRIM, Enum.Material.Metal)
		piece("Gate_Band" .. side .. "2", V(2.6, 0.4, 1.8), CF(x, 8.5, 0), TRIM, Enum.Material.Metal)
		piece("Gate_Cap" .. side, V(3, 0.6, 2.2), CF(x, 11.3, 0), TRIM, Enum.Material.Metal)
		piece("Gate_Gable" .. side, V(7.4, 0.8, 2), CF(s * 3.3, 13.5, 0) * CFrame.Angles(0, 0, -s * math.rad(12)), LIME, Enum.Material.Limestone)
	end
	piece("Gate_Lintel", V(13.6, 1.4, 2.2), CF(0, 12.3, 0), LIME, Enum.Material.Limestone)
	-- The keystone's flat face (+X of a Cylinder) looks out of the gate.
	local key = piece("Gate_Keystone", V(0.6, 2.6, 2.6), CF(0, 12.3, -1.3) * CFrame.Angles(0, math.rad(90), 0), TRIM, Enum.Material.Metal)
	key.Shape = Enum.PartType.Cylinder
	local keyGui, keySpin = spinGui(key, Enum.NormalId.Right, 200)
	keyGui.Name = "KeyGui"
	local rim = circleGui(keyGui, "Rim", UDim2.fromScale(0.9, 0.9), UDim2.fromScale(0.5, 0.5), TRIM)
	rim.BackgroundTransparency = 1
	local stroke = Instance.new("UIStroke", rim)
	stroke.Color = Color3.fromHex("FFD66B")
	stroke.Thickness = 6
	circleGui(keySpin, "Sun", UDim2.fromScale(0.34, 0.34), UDim2.fromScale(0.5, 0.28), Color3.fromHex("FFD36B"))
	local moon = circleGui(keySpin, "Moon", UDim2.fromScale(0.3, 0.3), UDim2.fromScale(0.5, 0.72), STAR)
	moon.BackgroundTransparency = 1
	local moonStroke = Instance.new("UIStroke", moon)
	moonStroke.Color = STAR
	moonStroke.Thickness = 10
	local fade = Instance.new("UIGradient", moonStroke) -- a crescent: the stroke's right side fades out
	fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.8, 1), NumberSequenceKeypoint.new(1, 1) })
	-- The dais: a disc, not solid, its flat top (+X of the Cylinder) facing up.
	local dais = piece("Gate_Dais", V(0.3, 9, 9), CF(0, 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)), LIME, Enum.Material.Limestone)
	dais.Shape = Enum.PartType.Cylinder
	dais.CanCollide = false
	dais.CastShadow = false
	local runeGui, runeSpin = spinGui(dais, Enum.NormalId.Right, 360)
	runeGui.Name = "RuneGui"
	for _, row in { { "Ring", 0.94, 5 }, { "Ring2", 0.72, 2 } } do
		local ring = circleGui(runeSpin, row[1], UDim2.fromScale(row[2], row[2]), UDim2.fromScale(0.5, 0.5), GOLD)
		ring.BackgroundTransparency = 1
		local line = Instance.new("UIStroke", ring)
		line.Color = GOLD
		line.Thickness = row[3]
		line.Transparency = 0.2
	end
	for i = 0, 11 do
		local tick = Instance.new("Frame")
		tick.Name = "Rune" .. i
		tick.AnchorPoint = Vector2.new(0.5, 0.5)
		tick.Size = UDim2.fromOffset(5, if i % 3 == 0 then 30 else 18)
		tick.Position = UDim2.new(0.5, 148 * math.sin(i * math.pi / 6), 0.5, -148 * math.cos(i * math.pi / 6))
		tick.Rotation = i * 30
		tick.BackgroundColor3 = if i % 2 == 0 then GOLD else CYAN
		tick.BorderSizePixel = 0
		tick.Parent = runeSpin
	end
	local base = Instance.new("Attachment")
	base.Name = "BeamBase"
	base.Position = V(15, 0, 0) -- the dais's +X is up; the beam rises from above the gable, not through the doorway (it bloomed white there)
	base.Parent = dais
	local top = Instance.new("Attachment")
	top.Name = "BeamTop"
	top.Position = V(315, 0, 0)
	top.Parent = dais
	local beam = Instance.new("Beam")
	beam.Name = "SkyBeam"
	beam.Attachment0 = base
	beam.Attachment1 = top
	beam.Width0 = 2.5
	beam.Width1 = 5
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Brightness = 1.5
	beam.Segments = 1
	beam.Color = ColorSequence.new(Color3.fromHex("FFE7A8"), GOLD)
	beam.Transparency = NumberSequence.new(0.15, 1)
	beam.Parent = dais
	local motes = Instance.new("ParticleEmitter")
	motes.Name = "Motes"
	motes.EmissionDirection = Enum.NormalId.Right -- up
	motes.Rate = 5
	motes.Lifetime = NumberRange.new(3, 5)
	motes.Speed = NumberRange.new(0.8, 1.6)
	motes.SpreadAngle = Vector2.new(25, 25)
	motes.Size = NumberSequence.new(0.18, 0)
	motes.LightEmission = 1
	motes.Color = ColorSequence.new(GOLD, CYAN)
	motes.Parent = dais
	-- The curtain: the exit part itself.
	exit.Color = Color3.fromHex("E9A23B") -- a deep gold: a pale Neon blooms to white
	exit.Material = Enum.Material.Neon
	exit.Transparency = 0.6
	local streaks = Instance.new("ParticleEmitter")
	streaks.Name = "Streaks"
	streaks.EmissionDirection = Enum.NormalId.Top
	streaks.Rate = 18
	streaks.Lifetime = NumberRange.new(1.2, 2)
	streaks.Speed = NumberRange.new(1.5, 3)
	streaks.SpreadAngle = Vector2.new(0, 0)
	streaks.Squash = NumberSequence.new(1.2)
	streaks.Size = NumberSequence.new(0.25, 0)
	streaks.Transparency = NumberSequence.new(0.2, 1)
	streaks.LightEmission = 1
	streaks.Color = ColorSequence.new(GOLD, Color3.fromHex("FFF6D6"))
	streaks.Parent = exit
	local light = Instance.new("PointLight")
	light.Name = "GateLight"
	light.Color = Color3.fromHex("FFD88A")
	light.Range = 16
	light.Brightness = 1.2
	light.Parent = exit
	gate.Parent = folder
	return gate
end
for _, folder in { L1, L2, L3, L4, LW, LM, L5, L8, L9, L10 } do
	for _, child in folder:GetChildren() do
		if CollectionService:HasTag(child, "Exit") then
			dawnGate(folder, child)
		end
	end
end

if ONLY then -- M54: only the named levels; the spawn, the lobby and the boards stay as they are
	game:GetService("ChangeHistoryService"):SetWaypoint("Build levels")
	local built = {}
	for _, folder in { L1, L2, L3, L4, LW, LM, L5, L8, L9, L10 } do
		if folder.Parent then
			table.insert(built, string.format("%s (%d)", folder.Name, #folder:GetChildren()))
		end
	end
	print("[BuildLevels] done (BuildOnly): " .. table.concat(built, ", "))
	return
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

-- The lobby (PLAN.md M29): a plaza west of Level 1 where a lobby server's players meet. Stand
-- alone on SoloPad, or two together on DuoPad, for 5 s to start a run. GameServer drives it.
local oldLobby = workspace:FindFirstChild("Lobby")
if oldLobby then
	oldLobby.Parent = nil
end
local lobby = Instance.new("Folder")
lobby.Name = "Lobby"
lobby.Parent = workspace
local LO = V(-400, 0, 0)
part(lobby, LO, "LobbyFloor", V(96, 2, 96), V(0, -1, 0), CREAM, { mat = Enum.Material.Limestone })
part(lobby, LO, "LobbySpawn", V(8, 1, 8), V(0, 0.5, 30), GOLD, { solid = false, see = 0.3 })
part(lobby, LO, "SoloPad", V(12, 1, 12), V(-20, 0.5, -20), GOLD)
part(lobby, LO, "DuoPad", V(16, 1, 12), V(20, 0.5, -20), CYAN)
sign(lobby, LO, "SoloSign", V(-20, 6, -27), "SOLO\nstand here alone")
sign(lobby, LO, "DuoSign", V(20, 6, -27), "DUO\ntwo players stand here")
-- M43: the PvP pads on the south side, behind the spawn; their signs face north, into the plaza.
local PVP_SLATE = Color3.fromHex("2A2F38") -- no indigo or purple on new things (owner)
part(lobby, LO, "PvpFriendPad", V(16, 1, 12), V(-24, 0.5, 36), EMBER)
part(lobby, LO, "PvpRandomPad", V(12, 1, 12), V(24, 0.5, 36), EMBER)
for _, row in { { "PvpFriendSign", -24, "PVP FRIEND\ntwo players stand here" }, { "PvpRandomSign", 24, "PVP RANDOM\nrace anyone online" } } do
	local board = sign(lobby, LO, row[1], V(row[2], 6, 43), row[3])
	board.Color = PVP_SLATE
	board.CFrame *= CFrame.Angles(0, math.pi, 0) -- the text on the +Z face now faces north
end

-- The leaderboards (PLAN.md 5.2, 5.8): Workspace.Boards, two walk-through boards on the
-- north side of the lobby, text facing the plaza (M29; they were by Level 1's dock).
-- GameServer writes into each `List`.
local boards = workspace:FindFirstChild("Boards")
if not boards then
	boards = Instance.new("Folder")
	boards.Name = "Boards"
	boards.Parent = workspace
end
for index, name in { "SoloBoard", "DuoBoard", "PvpBoard", "HallOfFameBoard" } do -- M43: PvpBoard; M46: HallOfFameBoard, west of Solo
	local old = boards:FindFirstChild(name)
	if old then
		old.Parent = nil
	end
	local board = part(boards, LO, name, V(10, 12, 1), V(if index == 4 then -8 else index * 12 - 8, 7, -44), if index >= 3 then Color3.fromHex("2A2F38") else INDIGO, { solid = false })
	board.CanQuery = false
	board.CanTouch = false
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- the +Z face, towards the plaza
	gui.Parent = board
	local list = Instance.new("TextLabel")
	list.Name = "List"
	list.Size = UDim2.fromScale(1, 1)
	list.BackgroundTransparency = 1
	list.TextColor3 = if index == 4 then GOLD else STAR
	list.Font = Enum.Font.FredokaOne
	list.TextScaled = true
	list.TextWrapped = true
	list.TextYAlignment = Enum.TextYAlignment.Top
	list.Text = if index == 4 then "Hall of Fame" elseif index == 3 then "PvP ratings" else (if index == 1 then "Solo" else "Duo") .. " best times"
	list.Parent = gui
end

game:GetService("ChangeHistoryService"):SetWaypoint("Build levels")
print(
	string.format(
		"[BuildLevels] done: Level1 built (%d parts), Level2 (%d), Level3 (%d), Level4 (%d), Level5 (%d), Level6 (%d), Level7 (%d), Level8 (%d), Level9 (%d), Level10 (%d)",
		#L1:GetChildren(),
		#L2:GetChildren(),
		#L3:GetChildren(),
		#L4:GetChildren(),
		#LW:GetChildren(),
		#LM:GetChildren(),
		#L5:GetChildren(),
		#L8:GetChildren(),
		#L9:GetChildren(),
		#L10:GetChildren()
	)
)
