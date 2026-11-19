-- BuildDecor: NOT a game script. Run it AFTER BuildLevels (BuildLevels rebuilds the level
-- folders and so wipes both the materials and the decor). Paste the whole file into Studio's
-- Command Bar (edit mode) and press Enter.
-- Milestone M15 (PLAN.md): textured materials on the level parts and the decor of
-- design/art-audio.md section 4, built from plain parts (no free models, no uploads).
--   * Materials: each level part gets the material its name matches in MATERIALS.
--   * Decor: three Models per level, Decor_Day (DayOnly), Decor_Night (NightOnly) and
--     Decor_Both. Every decor part is CanCollide, CanTouch and CanQuery false and Massless,
--     so decor never blocks a switch, presses a plate or stops a jump (art-audio 1.2).
--   * Decor on an island edge is placed only where its box touches no other level part
--     (plates, pads, pedestals, walls, signs), so it never hides the route.
-- Safe to run again: it replaces the Decor_* models it made before.
-- ponytail: decor is static; turning gears and swaying flowers need decor Sweepers (art-audio 1.2).

local CollectionService = game:GetService("CollectionService")

local CREAM = Color3.fromHex("FFF4D6")
local GOLD = Color3.fromHex("F2B53A")
local TEAL = Color3.fromHex("2BB3A3")
local EMBER = Color3.fromHex("E07A2E")
local CYAN = Color3.fromHex("5CE1E6")
local VIOLET = Color3.fromHex("6C4AB6")
local STAR = Color3.fromHex("E8F0FF")
local INDIGO = Color3.fromHex("2A2466")

local M = Enum.Material
local V = Vector3.new
local CF = CFrame.new
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- turns a Cylinder's axis (X) to point up
local MAX_LIGHTS = 20 -- art-audio 1.2 allows 24 per level; the levels' own lanterns use some

local levels = workspace:WaitForChild("Levels")

----------------------------------------------------------------------------------------
-- 1. Materials. First matching pattern wins; `false` means leave the part as it is.
----------------------------------------------------------------------------------------

local MATERIALS = {
	Level1 = {
		{ "^DockRail", M.Wood },
		{ "^DockMain", M.WoodPlanks }, { "^TallStep", M.WoodPlanks }, { "^SunIsland", M.WoodPlanks },
		{ "^Plaza", M.WoodPlanks }, { "^DawnIsle", M.WoodPlanks }, { "^DoorStep", M.WoodPlanks },
		{ "^Drawbridge", M.WoodPlanks }, { "^DawnDoor", M.WoodPlanks }, { "^DoorWall", M.Limestone },
		{ "^GlassBridge", M.Glass }, { "^Sunwater", M.Glass },
	},
	Level2 = {
		{ "^Floor_", M.Cobblestone }, { "^Hedge_", M.LeafyGrass }, { "^Sentry_", M.Marble },
		{ "^ShardLedge", M.Marble }, { "^Sundial", M.Metal },
	},
	Level3 = {
		{ "^Cave_", M.Slate }, { "^Cove_Wall", M.Slate }, { "^Floor_", M.Pebble }, { "^P%d", M.Marble },
		{ "^Gate_", M.Wood }, { "^DayBridge", M.Glass }, { "^NightBridge", M.Glass },
		{ "^Stone_", M.Slate }, { "^NightStone", M.Slate }, { "^DayStep", M.Sandstone },
	},
	Level4 = {
		{ "^L4_Zone", false }, { "^L4_CloudSea", false }, { "^L4_Exit", false },
		{ "^L4_RimWall", M.Sandstone }, { "^L4_Rim", M.Sandstone }, { "^L4_Wall", M.Slate },
		{ "^L4_Perch", M.Slate }, { "^L4_B%d", M.Slate }, { "^L4_", M.WoodPlanks },
	},
	-- M18: the two portal levels. Lens panels are brass (Metal) and nothing else is, so a
	-- player learns "brass = lens wall" (level-5-lens-workshop.md 10).
	Level5 = {
		{ "^CloudSea", false }, { "^Panel_", M.Metal }, { "^Floor_", M.WoodPlanks }, { "^Island_N", M.Glass },
		{ "^Bridge_N", M.Glass }, { "^Wall", M.Brick }, { "^Header_", M.Brick }, { "^Shard", M.Brick },
		{ "^Gate_", M.Wood }, { "^Door_", M.Wood }, { "^Cube_", M.WoodPlanks },
	},
	Level6 = {
		{ "^CloudSea", false }, { "^Panel_", M.Metal }, { "^Floor_", M.Marble }, { "^Wall", M.Slate },
		{ "^Header_", M.Slate }, { "^Shard", M.Slate }, { "^Gate_", M.Glass }, { "^Door_", M.Glass },
		{ "^Cube_", M.Glass },
	},
	-- The Eclipse Tower (Level 5 until M18; its parts keep the L5_ names).
	Level7 = {
		{ "^L5_Zone", false }, { "^L5_ThornField", false },
		{ "^L5_G1_Wall", M.Brick }, { "^L5_GearFloor", M.Metal }, { "^L5_Seesaw", M.Metal },
		{ "^L5_F2_Stretch", M.Metal }, { "^L5_Bridge", M.Metal }, { "^L5_Run", M.Metal },
		{ "^L5_%a+Lens$", M.Metal }, { "^L5_Perch", M.Metal }, { "^L5_", M.Marble }, { "^PED_", M.Marble },
	},
}

local function applyMaterials(folder: Folder): number
	local rules = MATERIALS[folder.Name]
	local count = 0
	for _, inst in folder:GetChildren() do
		if inst:IsA("BasePart") and inst.Material ~= M.Neon then
			for _, rule in rules do
				if string.find(inst.Name, rule[1]) then
					if rule[2] then
						inst.Material = rule[2]
						count += 1
					end
					break
				end
			end
		end
	end
	return count
end

----------------------------------------------------------------------------------------
-- 2. Decor parts and prefabs. `base` is a CFrame on the ground, Y up.
----------------------------------------------------------------------------------------

local lightsLeft = 0

local function deco(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.CastShadow = math.max(size.X, size.Y, size.Z) >= 4 -- art-audio 1.1
	p.Parent = parent
	return p
end

local function glow(part: BasePart, color: Color3, range: number)
	if lightsLeft <= 0 then
		return
	end
	lightsLeft -= 1
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = 1.5
	light.Shadows = false
	light.Parent = part
end

-- A sunflower: stem, two leaves and a head facing `facing` (open petals) or a closed bud.
local function sunflower(m: Instance, base: CFrame, h: number, facing: Vector3, open: boolean)
	local thick = math.max(0.6, h / 20)
	deco(m, "Stem", V(h, thick, thick), base * CF(0, h / 2, 0) * UPRIGHT, TEAL)
	deco(m, "Leaf", V(h / 6, 0.5, h / 12), base * CF(h / 12, h * 0.4, 0) * CFrame.Angles(0, 0, math.rad(25)), TEAL)
	deco(m, "Leaf", V(h / 6, 0.5, h / 12), base * CF(-h / 12, h * 0.55, 0) * CFrame.Angles(0, 0, math.rad(-25)), TEAL)
	local centre = (base * CF(0, h, 0)).Position
	local head = CFrame.lookAt(centre, centre + facing) * CFrame.Angles(0, math.pi / 2, 0)
	if not open then
		deco(m, "Bud", V(h / 6, h / 6, h / 6), head, VIOLET, M.SmoothPlastic, Enum.PartType.Ball)
		return
	end
	local r = h / 7
	deco(m, "Face", V(0.6, r * 1.6, r * 1.6), head, EMBER, M.Fabric, Enum.PartType.Cylinder)
	for i = 0, 7 do
		deco(m, "Petal", V(0.5, r * 1.1, r * 0.7), head * CFrame.Angles(i * math.pi / 4, 0, 0) * CF(0, r * 1.25, 0), GOLD, M.Fabric)
	end
end

-- A mushroom: pale stem, a wide cap, a glowing underside and spots. `light` adds a PointLight.
local function mushroom(m: Instance, base: CFrame, h: number, capColor: Color3, light: boolean)
	local w = h * 0.9
	deco(m, "Stem", V(h, h / 4, h / 4), base * CF(0, h / 2, 0) * UPRIGHT, STAR)
	local cap = deco(m, "Cap", V(h / 4, w, w), base * CF(0, h + h / 8, 0) * UPRIGHT, capColor, M.SmoothPlastic, Enum.PartType.Cylinder)
	local gill = deco(m, "Gill", V(0.5, w * 0.8, w * 0.8), base * CF(0, h - 0.2, 0) * UPRIGHT, CYAN, M.Neon, Enum.PartType.Cylinder)
	for i = 1, 3 do
		local a = i * 2.1
		deco(m, "Spot", V(w / 6, w / 6, w / 6), base * CF(math.cos(a) * w / 4, h + h / 4, math.sin(a) * w / 4), CYAN, M.Neon, Enum.PartType.Ball)
	end
	if light then
		glow(gill, CYAN, 14)
	end
	return cap
end

-- A tree: a trunk and a three-ball canopy. `fruit` adds glowing balls (Night).
local function tree(m: Instance, base: CFrame, h: number, canopy: Color3, fruit: boolean)
	deco(m, "Trunk", V(1.5, h, 1.5), base * CF(0, h / 2, 0), EMBER, M.Wood)
	local s = h * 0.45
	for _, off in { V(0, h, 0), V(s * 0.35, h - s * 0.25, s * 0.2), V(-s * 0.3, h - s * 0.2, -s * 0.25) } do
		deco(m, "Leaves", V(s, s, s), base * CF(off), canopy, M.LeafyGrass, Enum.PartType.Ball)
	end
	if fruit then
		for _, off in { V(s * 0.5, h - s * 0.1, 0), V(-s * 0.2, h + s * 0.3, s * 0.4) } do
			deco(m, "Fruit", V(1, 1, 1), base * CF(off), CYAN, M.Neon, Enum.PartType.Ball)
		end
	end
end

-- A crystal cluster: three tilted blocks. `neon` for the glowing Night kind.
local function crystals(m: Instance, base: CFrame, h: number, color: Color3, neon: boolean, rng: Random)
	local first
	for i = 1, 3 do
		local hh = h * (1 - (i - 1) * 0.25)
		local tilt = CFrame.Angles(math.rad(rng:NextNumber(-25, 25)), math.rad(rng:NextNumber(0, 90)), math.rad(rng:NextNumber(-25, 25)))
		local p = deco(m, "Crystal", V(hh / 3, hh, hh / 3), base * tilt * CF(0, hh / 2, 0), color, if neon then M.Neon else M.Glass)
		first = first or p
	end
	return first
end

-- A lantern on a post (Night): a wooden post, an arm and a glowing paper shade.
local function lanternPost(m: Instance, base: CFrame, light: boolean)
	deco(m, "Post", V(0.6, 7, 0.6), base * CF(0, 3.5, 0), EMBER, M.Wood)
	deco(m, "Arm", V(2, 0.5, 0.5), base * CF(1, 7, 0), EMBER, M.Wood)
	local shade = deco(m, "Shade", V(1.4, 1.8, 1.4), base * CF(1.8, 6, 0), STAR, M.Neon)
	if light then
		glow(shade, STAR, 12)
	end
end

-- Stepped rock under a floating floor (Both): three layers, each smaller and lower.
local function rockUnder(m: Instance, top: Vector3, sx: number, sz: number)
	local y = top.Y
	for i = 1, 3 do
		local h = 3 + i * 2
		local size = V(math.max(2, sx * (1 - i * 0.22)), h, math.max(2, sz * (1 - i * 0.22)))
		deco(m, "Rock", size, CF(top.X, y - h / 2, top.Z), INDIGO, M.Slate)
		y -= h
	end
end

-- A cloud (Both): four cream balls.
local function cloud(m: Instance, pos: Vector3, s: number)
	for _, off in { V(0, 0, 0), V(s * 0.6, -s * 0.15, 0), V(-s * 0.6, -s * 0.2, s * 0.1), V(s * 0.1, s * 0.25, s * 0.2) } do
		local p = deco(m, "Cloud", V(s, s, s), CF(pos + off), CREAM, M.SmoothPlastic, Enum.PartType.Ball)
		p.CastShadow = false
	end
end

-- A gear: a disc facing +Z with 8 teeth.
local function gear(m: Instance, centre: Vector3, r: number, color: Color3)
	local face = CF(centre) * CFrame.Angles(0, math.pi / 2, 0) -- cylinder axis along Z
	deco(m, "Gear", V(2, r * 2, r * 2), face, color, M.Metal, Enum.PartType.Cylinder)
	deco(m, "Hub", V(2.4, r * 0.5, r * 0.5), face, INDIGO, M.Metal, Enum.PartType.Cylinder)
	for i = 0, 7 do
		deco(m, "Tooth", V(1.6, r * 0.3, r * 0.3), CF(centre) * CFrame.Angles(0, 0, i * math.pi / 4) * CF(r + r * 0.1, 0, 0), color, M.Metal)
	end
end

-- A kite (Day): a diamond sail and a tail of three bows.
local function kite(m: Instance, pos: Vector3, color: Color3)
	deco(m, "Kite", V(3, 3, 0.3), CF(pos) * CFrame.Angles(0, 0, math.pi / 4), color, M.Fabric)
	for i = 1, 3 do
		deco(m, "Bow", V(0.8, 0.5, 0.3), CF(pos + V(0, -2 - i * 1.4, 0)), if i % 2 == 0 then GOLD else EMBER, M.Fabric)
	end
end

----------------------------------------------------------------------------------------
-- 3. Placement
----------------------------------------------------------------------------------------

local function freshModels(folder: Folder)
	for _, child in folder:GetChildren() do
		if child:IsA("Model") and string.find(child.Name, "^Decor_") then
			child.Parent = nil
		end
	end
	local made = {}
	for _, row in { { "Day", "DayOnly" }, { "Night", "NightOnly" }, { "Both" } } do
		local model = Instance.new("Model")
		model.Name = "Decor_" .. row[1]
		if row[2] then
			CollectionService:AddTag(model, row[2])
		end
		model.Parent = folder
		made[row[1]] = model
	end
	return made
end

-- Is a `size` box standing on `base` free of every level part except `floor` and decor?
local function clear(folder: Folder, floor: BasePart, base: CFrame, size: Vector3): boolean
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	for _, hit in workspace:GetPartBoundsInBox(base * CF(0, size.Y / 2 + 0.3, 0), size, params) do
		local model = hit:FindFirstAncestorWhichIsA("Model")
		local isDecor = model and string.find(model.Name, "^Decor_")
		if hit ~= floor and not isDecor and hit.Transparency < 1 then
			return false
		end
	end
	return true
end

-- Spots along the north and south edges of an axis-aligned floor, every `step` studs, on
-- its top, `inset` studs in from the edge. Each spot comes with the direction to the middle.
local function edgeSpots(floor: BasePart, step: number, inset: number): { { any } }
	local spots = {}
	local half = floor.Size / 2
	local top = floor.Position.Y + half.Y
	for _, side in { -1, 1 } do
		local x = -half.X + inset
		while x <= half.X - inset do
			local pos = V(floor.Position.X + x, top, floor.Position.Z + side * (half.Z - inset))
			table.insert(spots, { CF(pos), V(0, 0, -side) })
			x += step
		end
	end
	return spots
end

-- Day flower or Night mushroom on every free edge spot of these floors.
local function dressEdges(folder: Folder, models, names: { string }, step: number, rng: Random)
	local n = 0
	for _, name in names do
		local floor = folder:FindFirstChild(name) :: BasePart
		if floor then
			for _, spot in edgeSpots(floor, step, 1.5) do
				if clear(folder, floor, spot[1], V(3, 8, 3)) then
					n += 1
					sunflower(models.Day, spot[1], rng:NextNumber(6, 9), spot[2], true)
					mushroom(models.Night, spot[1], rng:NextNumber(3, 6), if n % 2 == 0 then VIOLET else CYAN, n % 3 == 0)
				end
			end
		end
	end
end

-- Background islets: rock (Both) with a tree in Day and a glowing mushroom at Night.
local function islets(models, spots: { Vector3 }, rng: Random)
	for _, top in spots do
		local w = rng:NextNumber(10, 16)
		rockUnder(models.Both, top, w, w)
		deco(models.Both, "Turf", V(w, 1, w), CF(top - V(0, 0.5, 0)), TEAL, M.Grass)
		tree(models.Day, CF(top), rng:NextNumber(9, 14), TEAL, false)
		mushroom(models.Night, CF(top), rng:NextNumber(6, 9), VIOLET, false)
	end
end

local function floorTop(floor: BasePart): Vector3
	return floor.Position + V(0, floor.Size.Y / 2, 0)
end

----------------------------------------------------------------------------------------
-- 4. The levels (art-audio section 4; positions are relative to each level's origin)
----------------------------------------------------------------------------------------

local built = {}

local function level1()
	local f = levels:FindFirstChild("Level1")
	if not f then
		return
	end
	local O = V(0, 0, 0)
	local d = freshModels(f)
	local rng = Random.new(1)
	lightsLeft = MAX_LIGHTS
	-- Wooden pilings down into the sea under every dock and island (Both).
	for _, name in { "DockMain", "TallStep", "SunIsland", "Plaza", "DawnIsle", "DoorStep" } do
		local floor = f:FindFirstChild(name) :: BasePart
		if floor then
			local half = floor.Size / 2
			local bottom = floor.Position.Y - half.Y
			for _, c in { V(1, 0, 1), V(-1, 0, 1), V(1, 0, -1), V(-1, 0, -1) } do
				local h = bottom + 11
				deco(d.Both, "Piling", V(1.5, h, 1.5), CF(floor.Position.X + c.X * (half.X - 1), bottom - h / 2, floor.Position.Z + c.Z * (half.Z - 1)), EMBER, M.Wood)
			end
		end
	end
	dressEdges(f, d, { "DockMain", "SunIsland", "Plaza", "DawnIsle" }, 7, rng)
	-- The landmark sunflower (level doc 10): replaces the greybox block, on its own islet.
	local big = f:FindFirstChild("BigSunflower") :: BasePart
	if big then
		big.Transparency = 1
		local foot = big.Position - V(0, big.Size.Y / 2, 0)
		rockUnder(d.Both, foot, 12, 12)
		deco(d.Both, "Turf", V(12, 1, 12), CF(foot - V(0, 0.5, 0)), TEAL, M.Grass)
		sunflower(d.Day, CF(foot), 30, V(0, 0, -1), true)
		sunflower(d.Night, CF(foot), 30, V(0, 0, -1), false)
	end
	-- A windmill on its own islet north of DawnIsle (Day).
	local mill = O + V(176, 6, -34)
	rockUnder(d.Both, mill, 10, 10)
	deco(d.Day, "MillTower", V(5, 14, 5), CF(mill + V(0, 7, 0)), CREAM, M.Limestone)
	deco(d.Day, "MillRoof", V(6, 3, 6), CF(mill + V(0, 15.5, 0)), TEAL, M.Slate)
	for i = 0, 3 do
		deco(d.Day, "Blade", V(0.5, 8, 2), CF(mill + V(0, 13, 3)) * CFrame.Angles(0, 0, i * math.pi / 2 + 0.3) * CF(0, 4.5, 0), CREAM, M.Fabric)
	end
	-- Background islets, kites (Day), a star river and lanterns (Night), clouds (Both).
	islets(d, { O + V(30, 2, -40), O + V(70, 6, 46), O + V(120, 4, -44), O + V(150, 8, 40), O + V(215, 4, -40) }, rng)
	for i, pos in { V(40, 34, -20), V(95, 40, 18), V(150, 36, -22), V(200, 42, 16) } do
		kite(d.Day, O + pos, if i % 2 == 0 then TEAL else GOLD)
	end
	for _, z in { -22, 20, 36 } do
		deco(d.Night, "StarRiver", V(230, 0.5, 2), CF(O + V(105, -9.6, z)), STAR, M.Neon)
	end
	for _, pos in { V(0, 2, -7.5), V(0, 2, 7.5), V(116, 11, -11), V(160, 11, -11) } do
		lanternPost(d.Night, CF(O + pos), true)
	end
	for _, pos in { V(20, 60, -80), V(110, 70, 90), V(190, 55, -90), V(60, 50, 110) } do
		cloud(d.Both, O + pos, 14)
	end
	table.insert(built, f)
end

local function level2()
	local f = levels:FindFirstChild("Level2")
	if not f then
		return
	end
	local O = V(600, 0, 0)
	local d = freshModels(f)
	local rng = Random.new(2)
	lightsLeft = MAX_LIGHTS
	-- Rock under the garden floors (Both).
	for _, name in { "Floor_Hall", "Floor_I1", "Floor_N2", "Floor_Nook", "Floor_Dais" } do
		local floor = f:FindFirstChild(name) :: BasePart
		if floor then
			rockUnder(d.Both, floor.Position - V(0, floor.Size.Y / 2, 0), floor.Size.X, floor.Size.Z + 4)
		end
	end
	-- Trees outside the hedges, taller than them: teal in Day, violet with glowing fruit at Night.
	local x = 0
	while x <= 340 do
		for _, z in { -38, 28 } do -- beyond the Nook (z -29) and the Dais (z 19)
			local base = CF(O + V(x + rng:NextNumber(-3, 3), 0, z + rng:NextNumber(-2, 2)))
			rockUnder(d.Both, base.Position, 7, 7)
			deco(d.Both, "Turf", V(7, 1, 7), base * CF(0, -0.5, 0), TEAL, M.Grass)
			local h = rng:NextNumber(22, 28)
			tree(d.Day, base, h, TEAL, false)
			tree(d.Night, base, h, VIOLET, true)
		end
		x += 30
	end
	-- Lanterns on the hedge tops at Night, a few with light.
	local n = 0
	for _, name in { "Hedge_HallN1", "Hedge_HallN2", "Hedge_S1", "Hedge_I1N", "Hedge_I1S", "Hedge_N2N", "Hedge_N2S" } do
		local hedge = f:FindFirstChild(name) :: BasePart
		if hedge then
			local top = floorTop(hedge)
			for dx = -hedge.Size.X / 2 + 6, hedge.Size.X / 2 - 6, 24 do
				n += 1
				lanternPost(d.Night, CF(top + V(dx, 0, 0)), n % 2 == 0)
			end
		end
	end
	for _, pos in { V(60, 50, -90), V(200, 60, 90), V(300, 45, -80), V(120, 55, 100) } do
		cloud(d.Both, O + pos, 16)
	end
	table.insert(built, f)
end

local function level3()
	local f = levels:FindFirstChild("Level3")
	if not f then
		return
	end
	local d = freshModels(f)
	local rng = Random.new(3)
	lightsLeft = MAX_LIGHTS - 1 -- the lantern's own light
	-- Crystals along the wall feet: dull ember glass in Day, glowing cyan or violet at Night,
	-- every third with a light (the only Night light apart from the lantern, art-audio 4).
	local n = 0
	for _, name in { "Floor_B1", "Floor_I3", "Floor_I4", "Floor_I5", "Floor_I6", "Floor_I7", "Floor_I8", "Floor_Cove" } do
		local floor = f:FindFirstChild(name) :: BasePart
		if floor then
			for _, spot in edgeSpots(floor, 9, 1.2) do
				if clear(f, floor, spot[1], V(3, 6, 2)) then
					n += 1
					local h = rng:NextNumber(3, 6)
					crystals(d.Day, spot[1], h, EMBER, false, rng)
					local glowing = crystals(d.Night, spot[1], h, if n % 2 == 0 then VIOLET else CYAN, true, rng)
					if n % 3 == 0 then
						glow(glowing, CYAN, 14)
					end
				end
			end
		end
	end
	-- Mine timbers (Day): two posts against the walls and a beam across, every 40 studs.
	for x = 1200 + 20, 1200 + 480, 40 do
		for _, z in { -9.5, 9.5 } do
			deco(d.Day, "Timber", V(1.5, 30, 1.5), CF(x, 3, z), EMBER, M.Wood)
		end
		deco(d.Day, "Beam", V(1.5, 1.5, 20), CF(x, 18.5, 0), EMBER, M.Wood)
	end
	-- Gold shafts of sun from the cracks above (Day), see-through.
	for x = 1200 + 40, 1200 + 470, 70 do
		local shaft = deco(d.Day, "SunShaft", V(4, 34, 4), CF(x, 17, -3) * CFrame.Angles(math.rad(12), 0, math.rad(8)), CREAM, M.Neon)
		shaft.Transparency = 0.88 -- cream, not gold: gold neon means a hazard beam (Level 5)
		shaft.CastShadow = false
	end
	table.insert(built, f)
end

local function level4()
	local f = levels:FindFirstChild("Level4")
	if not f then
		return
	end
	local O = V(1800, 0, 0)
	local d = freshModels(f)
	local rng = Random.new(4)
	lightsLeft = MAX_LIGHTS
	for _, name in { "L4_StartDeck", "L4_Dock1", "L4_Rim", "L4_Dock2", "L4_Dock3", "L4_Dock4", "L4_FarDock" } do
		local floor = f:FindFirstChild(name) :: BasePart
		if floor then
			rockUnder(d.Both, floor.Position - V(0, floor.Size.Y / 2, 0), floor.Size.X, floor.Size.Z)
		end
	end
	dressEdges(f, d, { "L4_StartDeck", "L4_Dock2", "L4_Dock3", "L4_Dock4", "L4_FarDock" }, 14, rng) -- 14 apart keeps Level 4 under 600 parts
	-- Canyon walls far to each side (Both): tall stepped stone stacks.
	for x = -20, 400, 45 do
		for _, z in { -75, 75 } do
			local h = rng:NextNumber(50, 80)
			local base = O + V(x + rng:NextNumber(-8, 8), -12, z + rng:NextNumber(-6, 6))
			deco(d.Both, "Cliff", V(26, h, 22), CF(base + V(0, h / 2, 0)), INDIGO, M.Slate)
			deco(d.Both, "CliffTop", V(18, 6, 16), CF(base + V(2, h + 3, -1)), INDIGO, M.Slate)
		end
	end
	-- The broken chain bridge across the canyon (Both, never in a jump path): two sagging
	-- chains, each missing its middle.
	for _, z in { -50, -44 } do
		for i = 0, 40 do
			if i < 17 or i > 23 then
				local t = i / 40
				local pos = O + V(-10 + t * 400, 40 - math.sin(t * math.pi) * 18, z)
				deco(d.Both, "Link", V(4, 1.2, 0.6), CF(pos) * CFrame.Angles(if i % 2 == 0 then 0 else math.pi / 2, 0, 0), INDIGO, M.Metal)
			end
		end
	end
	-- The giant lantern over the Far Dock, gold half and blue half (Both), lit.
	local top = O + V(380, 52, 0)
	deco(d.Both, "BigLantern_Gold", V(5, 10, 10), CF(top - V(2.5, 0, 0)), GOLD, M.Neon)
	local blue = deco(d.Both, "BigLantern_Blue", V(5, 10, 10), CF(top + V(2.5, 0, 0)), CYAN, M.Neon)
	glow(blue, STAR, 30)
	deco(d.Both, "BigLantern_Cap", V(12, 2, 12), CF(top + V(0, 6, 0)), INDIGO, M.Metal)
	for i, pos in { V(80, 30, -16), V(170, 36, 16), V(260, 40, -16) } do
		kite(d.Day, O + pos, if i % 2 == 0 then TEAL else GOLD)
	end
	for _, z in { -30, 30 } do
		deco(d.Night, "StarRiver", V(500, 0.5, 2), CF(O + V(190, -9.6, z)), STAR, M.Neon)
	end
	table.insert(built, f)
end

-- Levels 5 and 6 (M18): only clouds under the floors, so the lens panels stay the thing to
-- look at. ponytail: no lights or props yet; add them after the owner has played the levels.
local function portalLevel(name: string, O: Vector3, length: number)
	local f = levels:FindFirstChild(name)
	if not f then
		return
	end
	local d = freshModels(f)
	for x = 0, length, 60 do
		for _, z in { -40, 40 } do
			cloud(d.Both, O + V(x + (z / 4), -18, z), 20)
		end
	end
	table.insert(built, f)
end

local function tower()
	local f = levels:FindFirstChild("Level7")
	if not f then
		return
	end
	local O = V(3600, 0, 0)
	local d = freshModels(f)
	lightsLeft = MAX_LIGHTS - 1 -- the lantern's own light
	-- Brass pillars under every floor, down into the clouds (Both).
	for _, inst in f:GetChildren() do
		if inst:IsA("Part") and inst.Material == M.Marble and inst.Size.X >= 16 and inst.Size.Z >= 8 then
			local bottom = inst.Position.Y - inst.Size.Y / 2
			local h = bottom + 25
			deco(d.Both, "Pillar", V(h, 4, 4), CF(inst.Position.X, bottom - h / 2, inst.Position.Z) * UPRIGHT, EMBER, M.Metal, Enum.PartType.Cylinder)
		end
	end
	-- Big gears behind the path to the north: brass in Day, violet at Night.
	for i, row in { { 60, 20, 12 }, { 170, 34, 16 }, { 280, 36, 14 }, { 440, 60, 18 }, { 620, 76, 16 }, { 760, 84, 14 } } do
		local centre = O + V(row[1], row[2], -66 - (i % 2) * 8) -- beyond the Gear Hall floor (z -45)
		gear(d.Day, centre, row[3], EMBER)
		gear(d.Night, centre, row[3], VIOLET)
	end
	-- A cloud sea below the tower (Both).
	for x = 0, 900, 60 do
		for _, z in { -50, 0, 50 } do
			cloud(d.Both, O + V(x + (z / 5), -18, z), 22)
		end
	end
	table.insert(built, f)
end

-- Materials first: the tower's pillars look for its Marble floors.
local materialCount = {}
for _, f in levels:GetChildren() do
	if MATERIALS[f.Name] then
		materialCount[f] = applyMaterials(f)
	end
end
level1()
level2()
level3()
level4()
portalLevel("Level5", V(2400, 0, 0), 300)
portalLevel("Level6", V(3000, 0, 0), 260)
tower()

game:GetService("ChangeHistoryService"):SetWaypoint("Build decor")
local lines = {}
for _, f in built do
	local parts, lights = 0, 0
	for _, model in f:GetChildren() do
		if model:IsA("Model") and string.find(model.Name, "^Decor_") then
			for _, inst in model:GetDescendants() do
				if inst:IsA("BasePart") then
					parts += 1
				elseif inst:IsA("Light") then
					lights += 1
				end
			end
		end
	end
	table.insert(lines, string.format("%s %d materials, %d decor parts, %d lights", f.Name, materialCount[f] or 0, parts, lights))
end
print("[BuildDecor] done: " .. table.concat(lines, "; "))
