-- BuildM1Course: NOT a game script. Paste the whole file into Studio's Command Bar
-- (View tab -> Command Bar) and press Enter. It builds the milestone M1 test course in
-- Workspace.Levels.M1Test and sets the jump settings from PLAN.md 3.1 and 5.1.
-- Safe to run again: it deletes and rebuilds only the M1Test folder. Undo with Ctrl+Z.

local CollectionService = game:GetService("CollectionService")
local StarterPlayer = game:GetService("StarterPlayer")

-- The course floats here; its ground top is y = 100. Since M5 it is 600 studs north of the
-- levels (which run east from the origin), so it does not hang over Level 1.
local ORIGIN = Vector3.new(0, 100, -600)
local CREAM = Color3.fromHex("FFF4D6")
local GOLD = Color3.fromHex("F2B53A")
local CYAN = Color3.fromHex("5CE1E6")
local GROUND = Color3.fromHex("2BB3A3")

local levels = workspace:FindFirstChild("Levels")
if not levels then
	levels = Instance.new("Folder")
	levels.Name = "Levels"
	levels.Parent = workspace
end
local old = levels:FindFirstChild("M1Test")
if old then
	old.Parent = nil -- not Destroy: that word makes Studio show a warning dialog
end
local folder = Instance.new("Folder")
folder.Name = "M1Test"
folder.Parent = levels

-- A block from x0 (west edge) to x1 (east edge), `height` tall with its top at `top`
-- above the ground, centred on lane `z`, `depth` wide.
local function block(name, x0, x1, top, height, z, depth, color, tag)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = Vector3.new(x1 - x0, height, depth)
	part.Position = ORIGIN + Vector3.new((x0 + x1) / 2, top - height / 2, z)
	if tag then
		CollectionService:AddTag(part, tag)
	end
	part.Parent = folder
	return part
end

-- Floating text. Untagged, so it stays visible in both worlds.
local function label(text, x, y, z)
	local anchor = Instance.new("Part")
	anchor.Name = "Label"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.Position = ORIGIN + Vector3.new(x, y, z)

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(170, 34)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 140
	gui.Parent = anchor

	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundColor3 = Color3.fromHex("1E1B2E")
	textLabel.BackgroundTransparency = 0.25
	textLabel.TextColor3 = Color3.fromHex("FFF8EC")
	textLabel.Font = Enum.Font.GothamBold
	textLabel.TextScaled = true
	textLabel.Text = text
	textLabel.Parent = gui

	anchor.Parent = folder
end

block("Ground", -40, 260, 0, 1, 0, 110, GROUND)

-- The course's start pad, facing east. Since M5 it is switched off as a spawn: players start
-- on Level 1 (src/tools/BuildLevels.luau owns Workspace.SpawnLocation) and the check tools
-- ask the server to move them here.
local spawnPad = Instance.new("SpawnLocation")
spawnPad.Name = "M1Spawn"
spawnPad.Enabled = false
spawnPad.Anchored = true
spawnPad.Neutral = true
spawnPad.Size = Vector3.new(8, 1, 8)
spawnPad.CFrame = CFrame.new(ORIGIN + Vector3.new(-28, 0.5, 0)) * CFrame.Angles(0, math.rad(-90), 0)
spawnPad.Parent = folder

-- Milestone M3 (PLAN.md 2.6): the course is a level of its own. It was level 1 until the
-- real Level1 was built (M5); now it is level 0, which only the Studio-only test remote
-- (GameServer, TestGoToLevel) can reach.
-- KillY is 40 below the ground top. The spawn pad doubles as checkpoint Order 0; it faces
-- east, so a respawn there also tests PLAN.md V23.
folder:SetAttribute("LevelIndex", 0)
folder:SetAttribute("KillY", ORIGIN.Y - 40)
CollectionService:AddTag(spawnPad, "Checkpoint")
spawnPad:SetAttribute("Order", 0)

-- East lane at z = 18: checkpoint 1, a Day-only hazard strip to walk through, checkpoint 2.
local function checkpoint(order, x, startWorld)
	local pad = block("Checkpoint_" .. order, x, x + 8, 1, 1, 18, 8, GOLD, "Checkpoint")
	pad.CanCollide = false
	pad:SetAttribute("Order", order)
	if startWorld then
		pad:SetAttribute("StartWorld", startWorld)
	end
	label("checkpoint " .. order .. (if startWorld then " (" .. startWorld .. ")" else ""), x + 4, 5, 18)
end
checkpoint(1, 0)
checkpoint(2, 40, "Night")
local hazard = block("HazardDay", 20, 24, 4, 4, 18, 8, Color3.fromHex("FF5A5A"), "DayOnly")
hazard.CanCollide = false
CollectionService:AddTag(hazard, "Hazard")
label("Day-only hazard", 22, 7, 18)

-- Milestone M4 (PLAN.md 2.5, 5.5): west lane at z = -18. Plates are half-sunk (top 0.5).
local function plate(name, x, signal, tag)
	local part = block(name, x, x + 6, 0.5, 1, -18, 6, if tag == "NightOnly" then CYAN else GOLD, tag)
	CollectionService:AddTag(part, "Plate")
	if signal then
		part:SetAttribute("Signal", signal)
	end
	return part
end
local function mover(name, x, signal, latch)
	local part = block(name, x, x + 2, 10, 10, -18, 8, CREAM)
	CollectionService:AddTag(part, "Mover")
	part:SetAttribute("Signal", signal)
	part:SetAttribute("MoveOffset", Vector3.new(0, 12, 0))
	part:SetAttribute("MoveTime", 1)
	if latch then
		part:SetAttribute("Latch", true)
	end
end
-- One Day-only plate lifts a gate while it is pressed.
plate("PlateDay", 0, "L1_Gate", "DayOnly")
mover("Gate", 14, "L1_Gate")
label("Day plate -> gate", 8, 5, -18)
-- Two plates together lift a door that then stays up (Latch).
plate("PlateA", 30, "L1_Latch")
plate("PlateB", 44, "L1_Latch")
mover("LatchDoor", 58, "L1_Latch", true)
label("plates A + B -> door stays up", 44, 5, -18)
-- A plate with no Signal, on purpose: the server must print exactly one builder error (5.6).
plate("PlateBroken", 70)
label("broken plate (no Signal)", 73, 5, -18)

-- Middle lane: one part per world, then the 10-stud gap.
block("DayBlock", -20, -16, 6, 6, -8, 4, GOLD, "DayOnly")
label("DayOnly block", -18, 9, -8)
block("NightBlock", -20, -16, 6, 6, 8, 4, CYAN, "NightOnly")
label("NightOnly block", -18, 9, 8)
block("GapStart", -10, 6, 4, 4, 0, 12, CREAM)
block("GapLanding", 16, 32, 4, 4, 0, 12, CREAM)
label("gap 10: Day fails, Night lands", 11, 10, 0)

-- Milestone M2 blocking check (PLAN.md 2.3): stand here in Day; switching must be refused.
block("SwitchBlockTest", 44, 52, 10, 10, 0, 8, CYAN, "NightOnly")
label("NightOnly 8x10x8: no switch inside", 48, 13, 0)

-- South lane: gap ruler. Run east and jump each gap in turn.
local x = -10
for index, gap in { 6, 8, 10, 12, 15, 17, 19 } do
	block("GapRuler_" .. index, x, x + 12, 4, 4, 35, 10, CREAM)
	label("gap " .. gap, x + 12 + gap / 2, 10, 35)
	x += 12 + gap
end
block("GapRuler_8", x, x + 12, 4, 4, 35, 10, CREAM)

-- North lane: ledge ruler. Jump up onto each one from the ground.
-- 8 to 10 and 14 to 17 were added later (PLAN.md V32), after the first six, so those kept their places.
for index, height in { 5, 6, 7, 11, 12, 13, 8, 9, 10, 14, 15, 16, 17, 18, 19, 20 } do
	local west = -10 + (index - 1) * 16
	block("Ledge_" .. height, west, west + 8, height, height, -35, 8, CREAM)
	label("ledge " .. height, west + 4, height + 4, -35)
end

-- Milestone M16 (PLAN.md 2.14): the portal lane in the north-west corner, walls along z = -50
-- with their lens face toward the spawn (+Z). Stand at about (-26, 0, -38) to shoot them.
-- (Not z = -36 as M16 first said: the ledge ruler is there.)
local STAR = Color3.fromHex("E8F0FF")
local function lensWall(name, x0, x1, tag)
	local wall = block(name, x0, x1, 10, 10, -50, 2, if tag == "NightOnly" then CYAN else STAR, tag)
	CollectionService:AddTag(wall, "PortalWall")
	return wall
end
lensWall("LensWall_Both", -38, -30)
label("lens wall (both worlds)", -34, 13, -50)
lensWall("LensWall_Night", -28, -20, "NightOnly")
label("lens wall (Night only)", -24, 13, -50)
block("PlainWall", -18, -14, 10, 10, -50, 2, CREAM)
label("plain wall", -16, 13, -50)
lensWall("LensWall_Narrow", -11, -8)
label("lens wall 3 wide", -9.5, 13, -50)

-- Milestone M17 (PLAN.md 2.14): cubes and lasers, in the strip z -55 to -44 east of the M16
-- walls (the ledge ruler starts at z -39). Two lens walls face east (+X): A at x = 2, B at
-- x = 62. The Night beam runs west along z = -48 at y 3.5 (a carried cube's height) into a
-- Night portal on A, and out of a Day portal on B to the Day receiver at x = 80.
local function signalPart(part, tag, signal)
	CollectionService:AddTag(part, tag)
	part:SetAttribute("Signal", signal)
	return part
end
local function gate(name, x0, x1, z0, z1, signal)
	local part = signalPart(block(name, x0, x1, 10, 10, (z0 + z1) / 2, z1 - z0, CREAM), "Mover", signal)
	part:SetAttribute("MoveOffset", Vector3.new(0, 12, 0))
	part:SetAttribute("MoveTime", 0.5)
	return part
end
CollectionService:AddTag(block("CubeWall_A", 0, 2, 10, 10, -48, 8, STAR), "PortalWall")
CollectionService:AddTag(block("CubeWall_B", 60, 62, 10, 10, -48, 8, STAR), "PortalWall")
label("lens wall A", 1, 13, -48)
label("lens wall B", 61, 13, -48)
local cube = block("CubeNight", 8.5, 11.5, 3, 3, -52, 3, CYAN, "NightOnly")
CollectionService:AddTag(cube, "Cube")
cube.Material = Enum.Material.Metal -- M20: as BuildLevels' cube helper
cube.MaterialVariant = "DD_Cube"
local cubeLight = Instance.new("PointLight")
cubeLight.Color = CYAN
cubeLight.Range = 8
cubeLight.Brightness = 1
cubeLight.Parent = cube
label("Night cube", 10, 6, -52)
local emitter = block("EmitterNight", 20.5, 21.5, 4, 1, -48, 1, CYAN, "NightOnly")
emitter.Material = Enum.Material.Neon
emitter.CFrame = CFrame.lookAt(emitter.Position, emitter.Position - Vector3.xAxis) -- shoots west
CollectionService:AddTag(emitter, "LaserEmitter")
label("Night laser", 21, 7, -48)
block("DayFloor", 30, 40, 4, 1, -52, 6, GOLD, "DayOnly")
label("DayOnly shelf: Night cubes fall through", 35, 7, -52)
signalPart(block("PlateCube", 66, 72, 0.5, 1, -53, 4, GOLD, "DayOnly"), "Plate", "M17_Cube")
gate("GateCube", 74, 76, -55, -51, "M17_Cube")
label("Day plate -> gate", 69, 5, -53)
signalPart(block("ReceiverDay", 80, 81, 6, 6, -48, 6, GOLD, "DayOnly"), "LaserReceiver", "M17_Laser")
gate("GateLaser", 84, 86, -52, -44, "M17_Laser")
label("Day receiver -> gate", 82, 9, -48)

-- Jump settings (PLAN.md 3.1 and 5.1).
workspace.Gravity = 196.2
StarterPlayer.CharacterUseJumpPower = true
StarterPlayer.CharacterJumpPower = 50
StarterPlayer.CharacterWalkSpeed = 16

game:GetService("ChangeHistoryService"):SetWaypoint("Build M1 course")
print("[BuildM1Course] done: Workspace.Levels.M1Test built, jump settings applied")
