-- BuildTutorial: NOT a game script. Paste the whole file into Studio's Command Bar (edit mode)
-- and press Enter, after InstallShared (it reads the sign texts from Shared.tutorialSign).
-- It builds Workspace.Levels.Tutorial (LevelIndex -1, PLAN.md M50): one corridor running east
-- from X = -1400, a station per mechanic, each with a big sign; the next station opens only
-- once this one is done (a step, a wall, a gap or a gate). Safe to run again: it rebuilds only
-- that folder and fills the ocean under it. Never rerun BuildLevels for this.
-- Jump ruler (PLAN.md 3.1): safe gap 6 Day / 12 Night, impossible 11 Day / 20 Night; climb
-- 5 Day / 11 Night; a 14 tall wall stops both worlds' jumps.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage:WaitForChild("Shared"))
assert(Shared.tutorialSign, "[BuildTutorial] install the M50 Shared first (InstallShared)")

local V = Vector3.new
local CF = CFrame.new
local CREAM = Color3.fromHex("FFF4D6")
local GOLD = Color3.fromHex("F2B53A")
local TEAL = Color3.fromHex("2BB3A3")
local EMBER = Color3.fromHex("E07A2E")
local CYAN = Color3.fromHex("5CE1E6")
local STAR = Color3.fromHex("E8F0FF")
local SLATE = Color3.fromHex("2A2F38") -- signs: no indigo or purple on new things (owner)
local NIGHT = Color3.fromHex("1E3A5F") -- the clock's Night half
local STONE = Color3.fromHex("8A8580")
local GLASS = Color3.fromHex("2A1C0A")
local TRIM = Color3.fromHex("C99A3E")

local levels = workspace:FindFirstChild("Levels")
if not levels then
	levels = Instance.new("Folder")
	levels.Name = "Levels"
	levels.Parent = workspace
end
local old = levels:FindFirstChild("Tutorial")
if old then
	old.Parent = nil -- not Destroy: that word makes Studio show a warning dialog
end
local T = Instance.new("Folder")
T.Name = "Tutorial"
T:SetAttribute("LevelIndex", Shared.C.TutorialLevel)
T:SetAttribute("Title", "Tutorial")
T:SetAttribute("KillY", -50)
local O = V(-1400, 0, 0) -- origin; every position below is from here
local H = 14 -- the floor top from station 3 on

-- One part (as BuildLevels `part`). spec: tags, attrs, solid = false, see, neon, mat.
local function part(parent, name, size, position, color, spec)
	spec = spec or {}
	local inst = Instance.new("Part")
	inst.Name = name
	inst.Anchored = true
	inst.Material = spec.mat or if spec.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	inst.Color = color
	inst.Size = size
	inst.Position = O + position
	inst.CanCollide = spec.solid ~= false
	inst.Transparency = spec.see or 0
	for _, tag in spec.tags or {} do
		CollectionService:AddTag(inst, tag)
	end
	for key, value in spec.attrs or {} do
		inst:SetAttribute(key, value)
	end
	inst.Parent = parent
	return inst
end
local function face(inst, facing)
	inst.CFrame = CFrame.lookAt(inst.Position, inst.Position + facing)
	return inst
end
local function quiet(inst) -- seen only: never touched, hit by a ray or stood on
	inst.CanCollide = false
	inst.CanTouch = false
	inst.CanQuery = false
	return inst
end
-- A floor from x1 to x2 (28 wide), its top at `top`.
local function floor(name, x1, x2, top, color, tags)
	return part(T, name, V(x2 - x1, 2, 28), V((x1 + x2) / 2, top - 1, 0), color or CREAM, { tags = tags })
end
-- A checkpoint pad (as BuildLevels `pad`): walk-through, facing east.
local function pad(order, x, top, startWorld, z)
	local inst = part(T, "CP" .. order .. "_Pad", V(8, 1, 8), V(x, top + 0.5, z or 0), GOLD, {
		tags = { "Checkpoint" },
		attrs = { Order = order, StartWorld = startWorld or "Day" },
		solid = false,
		see = 0.3,
	})
	inst.CFrame = CF(inst.Position) * CFrame.Angles(0, math.rad(-90), 0)
	return inst
end
-- Station k's sign: 14 x 7 over the path, its text facing west (the way players come).
-- HUDClient rewrites the text for the player's device and Mode (tag TutorialSign).
local function sign(k, x, top)
	local inst = quiet(face(part(T, "Sign" .. k, V(14, 7, 0.5), V(x, top + 11, 0), SLATE), V(-1, 0, 0)))
	inst:SetAttribute("Station", k)
	CollectionService:AddTag(inst, "TutorialSign")
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = inst
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = STAR
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextWrapped = true
	label.Text = Shared.tutorialSign(k, "Keyboard", "Solo")
	label.Parent = gui
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0.04, 0), UDim.new(0.04, 0)
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0.05, 0), UDim.new(0.05, 0)
	padding.Parent = label
	return inst
end
-- A gate across the corridor (2 thick, 14 tall) that rises 16 once its Signal is on, and stays.
local function gate(name, x, signal)
	return part(T, name, V(2, 14, 28), V(x, H + 7, 0), EMBER, {
		tags = { "Mover" },
		attrs = { Signal = signal, MoveOffset = V(0, 16, 0), MoveTime = 1.5, Latch = true },
	})
end
-- A lens monolith (as BuildLevels `monolith`): stone slab 12 x 16 x 3 behind an 8 x 8 glass
-- panel (PortalWall) whose face looks along `facing`, with its metal frame.
local function monolith(name, base, facing)
	local look = CFrame.lookAt(O + base, O + base + facing)
	part(T, "Mono_" .. name, V(12, 16, 3), V(), STONE, { mat = Enum.Material.Slate }).CFrame = look * CF(0, 8, 1.5)
	local panel = part(T, "Panel_" .. name, V(8, 8, 2), V(), GLASS, { tags = { "PortalWall" }, mat = Enum.Material.Glass })
	panel.Reflectance = 0.2
	panel.CFrame = look * CF(0, 4, -1)
	for _, row in { { "_T", V(9.2, 0.6, 2.4), CF(0, 4.3, 0) }, { "_L", V(0.6, 8.6, 2.4), CF(-4.3, 0.3, 0) }, { "_R", V(0.6, 8.6, 2.4), CF(4.3, 0.3, 0) } } do
		part(T, "Frame_" .. name .. row[1], row[2], V(), TRIM, { tags = { "LensTrim" }, mat = Enum.Material.Metal }).CFrame = panel.CFrame * row[3]
	end
	return panel
end
local function light(inst, color)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = 8
	l.Brightness = 1
	l.Parent = inst
end

-- The corridor's walls (too tall for any jump) and an invisible catch sheet: a fall respawns.
part(T, "WallN", V(704, 56, 2), V(340, 16, -15), STONE, { mat = Enum.Material.Slate })
part(T, "WallS", V(704, 56, 2), V(340, 16, 15), STONE, { mat = Enum.Material.Slate })
part(T, "WallW", V(2, 56, 32), V(-13, 16, 0), STONE, { mat = Enum.Material.Slate })
part(T, "WallE", V(2, 56, 32), V(693, 16, 0), STONE, { mat = Enum.Material.Slate })
quiet(part(T, "Catch", V(704, 1, 28), V(340, -10.5, 0), CREAM, { tags = { "Hazard" }, solid = false, see = 1 })).CanTouch = true

-- 0. Move, jump, look, camera: hop up a 4 tall step.
floor("F0", -12, 30, 0)
pad(0, 0, 0)
sign(0, 14, 0)
part(T, "Step0", V(6, 6, 28), V(33, 1, 0), CREAM)

-- 1. Switch: a Day-only glass wall 14 tall; in Night it is not there.
floor("F1", 36, 80, 4)
pad(1, 42, 4)
sign(1, 52, 4)
part(T, "DayWall1", V(2, 14, 28), V(65, 11, 0), GOLD, { tags = { "DayOnly" }, mat = Enum.Material.Glass, see = 0.3 })

-- 2. Night jumps: a 10 tall step (Day climbs 5, Night 11).
floor("F2", 80, 104, 4)
pad(2, 86, 4)
sign(2, 94, 4)
part(T, "Step2", V(6, 12, 28), V(107, 8, 0), CREAM)

-- 3. Danger and Reset: a Night-only blue strip, then a Day-only gold one.
floor("F3", 110, 160, H)
pad(3, 116, H, "Day")
sign(3, 122, H)
part(T, "NightHazard3", V(10, 0.4, 28), V(131, H + 0.2, 0), CYAN, { tags = { "Hazard", "NightOnly" }, solid = false, neon = true })
part(T, "DayHazard3", V(10, 0.4, 28), V(149, H + 0.2, 0), GOLD, { tags = { "Hazard", "DayOnly" }, solid = false, neon = true })

-- 4. Switch in the air: Day take-off, an 11 gap (no Day jump), a Night landing. In Night
-- from F4 the gap is 21 (no Night jump either).
floor("F4", 160, 180, H)
pad(4, 166, H, "Day")
sign(4, 172, H)
floor("TakeOff4", 180, 190, H, GOLD, { "DayOnly" })
floor("Landing4", 201, 211, H, CYAN, { "NightOnly" })

-- 5. Twin plates: gold (Day) and blue (Night) on one Signal; both pressed lift the gate.
-- Solo: the echo holds the gold plate. Plates are half-sunk (centre at the floor top).
floor("F5", 211, 262, H)
pad(5, 217, H)
sign(5, 226, H)
part(T, "PlateDay5", V(6, 1, 6), V(238, H, -7), GOLD, { tags = { "Plate", "DayOnly" }, attrs = { Signal = "T_Plates" } })
part(T, "PlateNight5", V(6, 1, 6), V(238, H, 7), CYAN, { tags = { "Plate", "NightOnly" }, attrs = { Signal = "T_Plates" } })
gate("Gate5", 255, "T_Plates")

-- 6. A Linked zone: alone in it, every jump flips you (jump-flip). Night, Day, Night stones
-- 4 apart; F6's edge and every stone's edge are inside the zone.
floor("F6", 262, 276, H)
pad(6, 268, H, "Day")
sign(6, 270, H)
floor("Stone6_N1", 280, 296, H, CYAN, { "NightOnly" })
floor("Stone6_D1", 300, 308, H, GOLD, { "DayOnly" })
floor("Stone6_N2", 312, 328, H, CYAN, { "NightOnly" })
quiet(part(T, "Zone6", V(58, 24, 28), V(301, H + 8, 0), CYAN, { tags = { "Zone" }, attrs = { SwitchMode = "Linked" }, solid = false, see = 1 }))

-- 7. AutoFlip: the clock flips the world every 6 s; a Day bridge, an island, a Night bridge.
floor("F7", 332, 350, H)
pad(7, 338, H)
sign(7, 344, H)
floor("Bridge7_Day", 350, 374, H, TEAL, { "DayOnly" })
floor("Island7", 374, 386, H)
floor("Bridge7_Night", 386, 410, H, CYAN, { "NightOnly" })
quiet(part(T, "Zone7", V(60, 24, 28), V(379, H + 8, 0), GOLD, { tags = { "Zone" }, attrs = { SwitchMode = "AutoFlip" }, solid = false, see = 1 }))
do -- the clock on the north wall, facing south (as BuildLevels `clock`): right half Day, left half Night
	local centre, across = V(380, H + 12, -13), 8
	local half = across / 2
	for _, side in { { "_DialDay", GOLD, half / 2 }, { "_DialNight", NIGHT, -half / 2 } } do
		quiet(part(T, "Clock7" .. side[1], V(half, across, 1), centre + V(side[3], 0, 0), side[2], { solid = false }))
	end
	local hand = Instance.new("Model")
	hand.Name = "Clock7_Hand"
	CollectionService:AddTag(hand, "FlipClock")
	local pivot = quiet(part(hand, "Pivot", V(1, 1, 1), centre + V(0, 0, 1.5), STAR, { solid = false, see = 1 }))
	quiet(part(hand, "Hand", V(across / 16, half * 0.9, 0.5), centre + V(0, half * 0.45, 1.5), STAR, { solid = false }))
	quiet(part(hand, "Counterweight", V(across / 8, across / 8, 0.5), centre + V(0, -half * 0.2, 1.5), EMBER, { solid = false }))
	hand.PrimaryPart = pivot
	hand.Parent = T
end

-- 8. The portal gun: a 24 wide moat (no jump crosses it); panel A on this side, B beyond.
floor("F8", 410, 450, H)
pad(8, 416, H)
sign(8, 424, H)
monolith("A8", V(440, H, -7), V(-1, 0, 0))
monolith("B8", V(496, H, 7), V(-1, 0, 0))

-- 9. A cube: carry the Day cube onto the Day plate to lift the gate.
floor("F9", 474, 548, H)
pad(9, 504, H, "Day", -7)
sign(9, 512, H)
local cube = part(T, "Cube9", V(3, 3, 3), V(516, H + 1.5, -9), GOLD, { tags = { "Cube", "DayOnly" }, mat = Enum.Material.Metal })
cube.MaterialVariant = "DD_Cube"
light(cube, GOLD)
part(T, "PlateCube9", V(6, 1, 6), V(530, H, 8), GOLD, { tags = { "Plate", "DayOnly" }, attrs = { Signal = "T_Cube" } })
gate("Gate9", 539, "T_Cube")

-- 10. Beams: a Day lamp shoots east at panel A; a Night target faces panel B. A Day portal on
-- A and a Night portal on B bring the beam (now Night) back onto the target, which lifts the
-- gate. The target is 10 wide: a portal sits within 2 of a panel's centre (portalSpot).
floor("F10", 548, 604, H)
pad(10, 554, H)
sign(10, 560, H)
part(T, "Plinth10", V(3, 2.5, 3), V(566, H + 1.25, -8), STONE, { mat = Enum.Material.Slate })
face(part(T, "Lamp10", V(2, 2, 2), V(566, H + 3.5, -8), EMBER, { tags = { "LaserEmitter", "DayOnly" }, neon = true }), V(1, 0, 0))
face(part(T, "Target10", V(10, 8, 2), V(568, H + 4, 8), CYAN, { tags = { "LaserReceiver", "NightOnly" }, attrs = { Signal = "T_Beam" } }), V(1, 0, 0))
face(part(T, "TargetBack10", V(12, 10, 1), V(566.5, H + 5, 8), STONE, { mat = Enum.Material.Slate }), V(1, 0, 0))
monolith("A10", V(586, H, -8), V(-1, 0, 0))
monolith("B10", V(586, H, 8), V(-1, 0, 0))
gate("Gate10", 601, "T_Beam")

-- 11. A practice Star Shard (ShardId "T": GameServer never saves it, M50).
floor("F11", 604, 640, H)
pad(11, 610, H)
sign(11, 618, H)
part(T, "StarShard_T", V(2, 2, 2), V(628, H + 3, -8), STAR, { tags = { "StarShard" }, attrs = { ShardId = "T" }, solid = false, neon = true })

-- 12. The lantern: take it at the stand (pedestal Order 13, after every plain checkpoint) and
-- carry it into the exit.
floor("F12", 640, 692, H)
pad(12, 646, H)
sign(12, 654, H)
local stand = part(T, "P13", V(4, 4, 4), V(666, H + 2, 0), CREAM, { tags = { "Pedestal" }, attrs = { Order = 13, StartWorld = "Day" } })
stand.CFrame = CF(stand.Position) * CFrame.Angles(0, math.rad(-90), 0)
local lantern = Instance.new("Model")
lantern.Name = "Lantern"
CollectionService:AddTag(lantern, "Lantern")
local body = part(lantern, "Body", V(2, 3, 2), V(666, H + 5.5, 0), GOLD, { solid = false, neon = true })
body.CanTouch = false
body.CanQuery = false
body.Massless = true
local glow = Instance.new("PointLight")
glow.Color = GOLD
glow.Brightness = 2
glow.Range = 20
glow.Parent = body
lantern.PrimaryPart = body
lantern.Parent = T
part(T, "ExitPortal", V(2, 8, 8), V(686, H + 4, 0), GOLD, { tags = { "Exit" }, attrs = { NeedsLantern = true }, solid = false, see = 0.3, neon = true })

T.Parent = levels
-- The ocean under it (BuildDecor's ocean starts at X = -800; M25Check probes X = -1050).
workspace.Terrain:FillBlock(CF(-1125, -82, 0), V(680, 24, 2400), Enum.Material.Water)

local count = 0
for _, inst in T:GetDescendants() do
	count += if inst:IsA("BasePart") then 1 else 0
end
print(string.format("[BuildTutorial] Tutorial: %d parts, 14 stations, LevelIndex %d. Save the place.", count, Shared.C.TutorialLevel))
