-- BuildDecor: NOT a game script. Run it AFTER BuildLevels (BuildLevels rebuilds the level
-- folders and so wipes both the materials and the decor). Paste the whole file into Studio's
-- Command Bar (edit mode) and press Enter.
-- Milestone M15 (PLAN.md): textured materials on the level parts and the decor of
-- design/art-audio.md section 4, built from plain parts (no free models; the island trees and
-- rocks are the owner's own uploaded meshes, M24c).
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
-- M25 (owner: "these sunflowers look really dumb"): natural tints over the M22 photo textures.
local BARK = Color3.fromHex("6B4F38")
local LEAF = Color3.fromHex("5E7D34")
local LEAF_NIGHT = Color3.fromHex("3E5A4A")
local STONE = Color3.fromHex("8A8580")
local TURF = Color3.fromHex("7A9A48")
local FIREFLY = Color3.fromHex("FFE9A8")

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
	-- Levels 5 and 6 (M24 islands): BuildLevels sets their materials itself.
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

-- Leaf balls are flat colour, a shade darker per ball for depth: Roblox draws PBR textures on
-- Ball parts only up close, so photo leaves popped between textured and flat as you turned.
local function shade(c: Color3, i: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), (i - 1) * 0.07)
end

-- M24c: the uploaded low-poly meshes (`ServerStorage.NatureMeshes`, from make_nature.py and
-- Studio's 3D importer). A tree's pieces keep their place relative to its `<Kind>_Base` marker
-- (its ground point; the importer turns the model round), scaled. A piece with no marker (bush,
-- rocks) sits on the ground with `sink` of its height buried. Without NatureMeshes the part
-- trees and bushes below are used.
local NATURE = game:GetService("ServerStorage"):FindFirstChild("NatureMeshes")
local function mesh(parent: Instance, name: string, marker: string?, base: CFrame, scale: number, color: Color3, material: Enum.Material, sink: number?)
	local src = (NATURE :: Instance):FindFirstChild(name, true) :: BasePart
	local rel = if marker
		then ((NATURE :: Instance):FindFirstChild(marker, true) :: BasePart).CFrame:ToObjectSpace(src.CFrame)
		else src.CFrame.Rotation + Vector3.new(0, src.Size.Y * (0.5 - (sink or 0)), 0)
	local p = src:Clone()
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, true
	p.Size = src.Size * scale
	p.CFrame = base * CF(rel.Position * scale) * rel.Rotation
	p.Color = color
	p.Material = material
	p.CastShadow = true
	p.Parent = parent
end
-- Levels 1 to 4 build trees from fixed spots, so each gets a turn from its position.
local function turned(base: CFrame): CFrame
	return base * CFrame.Angles(0, (base.X * 7.3 + base.Z * 3.1) % (2 * math.pi), 0)
end

-- A bush: three leafy balls of different sizes (or the mesh bush, M24c). `firefly` adds a small
-- warm glow (Night).
local function bush(m: Instance, base: CFrame, h: number, leaf: Color3, firefly: boolean)
	if NATURE then
		mesh(m, "Bush_Leaves", nil, turned(base), h / 2.7, leaf, M.SmoothPlastic, 0.15)
	else
		for i, row in { { 0, 0.45, 0, 1 }, { 0.35, 0.3, 0.2, 0.75 }, { -0.3, 0.3, -0.25, 0.7 } } do
			local s = h * row[4]
			deco(m, "Leaves", V(s, s * 0.85, s), base * CF(row[1] * h, row[2] * h, row[3] * h), shade(leaf, i), M.SmoothPlastic, Enum.PartType.Ball)
		end
	end
	if firefly then
		glow(deco(m, "Firefly", V(0.3, 0.3, 0.3), base * CF(h * 0.4, h * 1.1, 0), FIREFLY, M.Neon, Enum.PartType.Ball), FIREFLY, 8)
	end
end

-- A tree: a bark trunk, two branches and a canopy of five leafy balls (or the mesh oak, M24c,
-- scaled so its top is near the old canopy top, about 1.17 h; the oak mesh is 21.7 tall).
local function tree(m: Instance, base: CFrame, h: number, canopy: Color3)
	if NATURE then
		local at, scale = turned(base), h * 1.17 / 21.7
		mesh(m, "Oak_Trunk", "Oak_Base", at, scale, BARK, M.Wood)
		mesh(m, "Oak_Leaves", "Oak_Base", at, scale, canopy, M.SmoothPlastic)
		return
	end
	local w = math.max(1.2, h / 12)
	deco(m, "Trunk", V(h * 0.8, w, w), base * CF(0, h * 0.4, 0) * UPRIGHT, BARK, M.Wood, Enum.PartType.Cylinder)
	deco(m, "Trunk", V(h * 0.3, w * 0.7, w * 0.7), base * CF(0, h * 0.85, 0) * UPRIGHT, BARK, M.Wood, Enum.PartType.Cylinder)
	for _, a in { 0.6, 2.8 } do
		deco(m, "Branch", V(h * 0.3, w * 0.45, w * 0.45), base * CF(0, h * 0.6, 0) * CFrame.Angles(0, a, math.rad(40)) * CF(h * 0.13, 0, 0), BARK, M.Wood, Enum.PartType.Cylinder)
	end
	local s = h * 0.42
	for i, off in { V(0, 1, 0), V(0.3, 0.85, 0.2), V(-0.3, 0.88, -0.2), V(0.1, 0.8, -0.32), V(-0.15, 0.95, 0.3) } do
		deco(m, "Leaves", V(s, s * 0.8, s), base * CF(off.X * h, off.Y * h, off.Z * h), shade(canopy, i), M.SmoothPlastic, Enum.PartType.Ball)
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
		deco(m, "Rock", size, CF(top.X, y - h / 2, top.Z), STONE, M.Slate)
		y -= h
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

-- A bush (Day and Night) on every free edge spot of these floors.
local function dressEdges(folder: Folder, models, names: { string }, step: number, rng: Random)
	local n = 0
	for _, name in names do
		local floor = folder:FindFirstChild(name) :: BasePart
		if floor then
			for _, spot in edgeSpots(floor, step, 1.5) do
				if clear(folder, floor, spot[1], V(3, 8, 3)) then
					n += 1
					local h = rng:NextNumber(3, 5)
					bush(models.Day, spot[1], h, LEAF, false)
					bush(models.Night, spot[1], h, LEAF_NIGHT, n % 3 == 0)
				end
			end
		end
	end
end

-- Background islets: rock (Both) with a tree in each world.
local function islets(models, spots: { Vector3 }, rng: Random)
	for _, top in spots do
		local w = rng:NextNumber(10, 16)
		rockUnder(models.Both, top, w, w)
		deco(models.Both, "Turf", V(w, 1, w), CF(top + V(0, 0.4, 0)), TURF, M.Grass) -- 0.9 over the rock top, so the two never z-fight (M28)
		local h = rng:NextNumber(9, 14)
		tree(models.Day, CF(top), h, LEAF)
		tree(models.Night, CF(top), h, LEAF_NIGHT)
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
				deco(d.Both, "Piling", V(1.5, h, 1.5), CF(floor.Position.X + c.X * (half.X - 1), bottom - h / 2, floor.Position.Z + c.Z * (half.Z - 1)), BARK, M.Wood)
			end
		end
	end
	dressEdges(f, d, { "DockMain", "SunIsland", "Plaza", "DawnIsle" }, 7, rng)
	-- The landmark tree (level doc 10; a sunflower until M25): replaces the greybox block, on its own islet.
	local big = f:FindFirstChild("BigSunflower") :: BasePart
	if big then
		big.Transparency = 1
		local foot = big.Position - V(0, big.Size.Y / 2, 0)
		rockUnder(d.Both, foot, 12, 12)
		deco(d.Both, "Turf", V(12, 1, 12), CF(foot + V(0, 0.4, 0)), TURF, M.Grass)
		tree(d.Day, CF(foot), 30, LEAF)
		tree(d.Night, CF(foot), 30, LEAF_NIGHT)
	end
	-- A windmill on its own islet north of DawnIsle (Day).
	local mill = O + V(176, 6, -34)
	rockUnder(d.Both, mill, 10, 10)
	deco(d.Day, "MillTower", V(5, 14, 5), CF(mill + V(0, 7, 0)), CREAM, M.Limestone)
	deco(d.Day, "MillRoof", V(6, 3, 6), CF(mill + V(0, 15.5, 0)), TEAL, M.Slate)
	for i = 0, 3 do
		deco(d.Day, "Blade", V(0.5, 8, 2), CF(mill + V(0, 13, 3)) * CFrame.Angles(0, 0, i * math.pi / 2 + 0.3) * CF(0, 4.5, 0), CREAM, M.Fabric)
	end
	-- Background islets, kites (Day) and lanterns (Night).
	islets(d, { O + V(30, 2, -40), O + V(70, 6, 46), O + V(120, 4, -44), O + V(150, 8, 40), O + V(215, 4, -40) }, rng)
	for i, pos in { V(40, 34, -20), V(95, 40, 18), V(150, 36, -22), V(200, 42, 16) } do
		kite(d.Day, O + pos, if i % 2 == 0 then TEAL else GOLD)
	end
	for _, pos in { V(0, 2, -7.5), V(0, 2, 7.5), V(116, 11, -11), V(160, 11, -11) } do
		lanternPost(d.Night, CF(O + pos), true)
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
	-- Trees outside the hedges, taller than them.
	local x = 0
	while x <= 340 do
		for _, z in { -38, 28 } do -- beyond the Nook (z -29) and the Dais (z 19)
			local base = CF(O + V(x + rng:NextNumber(-3, 3), 0, z + rng:NextNumber(-2, 2)))
			rockUnder(d.Both, base.Position, 7, 7)
			deco(d.Both, "Turf", V(7, 1, 7), base * CF(0, 0.4, 0), TURF, M.Grass)
			local h = rng:NextNumber(22, 28)
			tree(d.Day, base, h, LEAF)
			tree(d.Night, base, h, LEAF_NIGHT)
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
	table.insert(built, f)
end

-- Levels 5 and 6 (M24 islands, M24b variety): plants by the ground they stand on (oaks, birches
-- and bushes on grass, pines on leafy grass, logs and stumps on dirt, dry shrubs on sand and the
-- mesa), and old limestone ruins at the edges of site C. Wood and stone are the same in both
-- worlds (Decor_Both); leaves are a darker, cooler shade at night. Nothing stands within 12 of
-- a level part, and the island stays under 1500 parts (PLAN.md 2.16).
local GREENS = { LEAF, Color3.fromHex("4F7A2E"), Color3.fromHex("6E8B3D") }
local AUTUMN = { Color3.fromHex("C27A2C"), Color3.fromHex("D9A441") }
local PINE = Color3.fromHex("2F5A3A")
local BIRCH = Color3.fromHex("E3DED0")
local OLIVE = Color3.fromHex("8A8A4A")
local LIMESTONE = Color3.fromHex("CFC6B0")

local function night(c: Color3): Color3
	return c:Lerp(LEAF_NIGHT, 0.6)
end

-- Leaf balls in both worlds: `balls` is a list of { offset, size }.
local function leaves(d, base: CFrame, balls, colour: Color3)
	for i, b in balls do
		deco(d.Day, "Leaves", b[2], base * CF(b[1]), shade(colour, i), M.SmoothPlastic, Enum.PartType.Ball)
		deco(d.Night, "Leaves", b[2], base * CF(b[1]), shade(night(colour), i), M.SmoothPlastic, Enum.PartType.Ball)
	end
end

local function trunk(d, base: CFrame, h: number, w: number, colour: Color3, material: Enum.Material)
	deco(d.Both, "Trunk", V(h, w, w), base * CF(0, h / 2, 0) * UPRIGHT, colour, material, Enum.PartType.Cylinder)
end

local function oak(d, base: CFrame, h: number, colour: Color3)
	local w = math.max(1.2, h / 12)
	trunk(d, base, h * 0.85, w, BARK, M.Wood)
	for _, a in { 0.6, 2.8 } do
		deco(d.Both, "Branch", V(h * 0.3, w * 0.45, w * 0.45), base * CF(0, h * 0.6, 0) * CFrame.Angles(0, a, math.rad(40)) * CF(h * 0.13, 0, 0), BARK, M.Wood, Enum.PartType.Cylinder)
	end
	local s = h * 0.42
	leaves(d, base, {
		{ V(0, h, 0), V(s, s * 0.8, s) }, { V(0.3 * h, 0.85 * h, 0.2 * h), V(s, s * 0.8, s) }, { V(-0.3 * h, 0.88 * h, -0.2 * h), V(s, s * 0.8, s) },
		{ V(0.1 * h, 0.8 * h, -0.32 * h), V(s, s * 0.8, s) }, { V(-0.15 * h, 0.95 * h, 0.3 * h), V(s, s * 0.8, s) },
	}, colour)
end

-- A fir: a thin trunk and four flattened balls getting smaller to the top.
local function pine(d, base: CFrame, h: number)
	trunk(d, base, h * 0.7, math.max(0.8, h / 20), BARK, M.Wood)
	local balls = {}
	for k = 0, 3 do
		local w = h * 0.42 * (1 - k * 0.22)
		table.insert(balls, { V(0, h * (0.32 + k * 0.19), 0), V(w, h * 0.24, w) })
	end
	leaves(d, base, balls, PINE)
end

local function birch(d, base: CFrame, h: number)
	trunk(d, base, h * 0.9, 0.8, BIRCH, M.SmoothPlastic)
	local s = h * 0.3
	leaves(d, base, { { V(0, h * 0.9, 0), V(s, s * 1.2, s) }, { V(0.18 * h, h * 0.72, 0.1 * h), V(s * 0.8, s, s * 0.8) }, { V(-0.16 * h, h * 0.78, -0.12 * h), V(s * 0.8, s, s * 0.8) } }, Color3.fromHex("8FB04A"))
end

local function shrub(d, base: CFrame, h: number, colour: Color3, firefly: boolean)
	leaves(d, base, { { V(0, 0.45 * h, 0), V(h, h * 0.85, h) }, { V(0.35 * h, 0.3 * h, 0.2 * h), V(h * 0.75, h * 0.64, h * 0.75) }, { V(-0.3 * h, 0.3 * h, -0.25 * h), V(h * 0.7, h * 0.6, h * 0.7) } }, colour)
	if firefly then
		glow(deco(d.Night, "Firefly", V(0.3, 0.3, 0.3), base * CF(h * 0.4, h * 1.1, 0), FIREFLY, M.Neon, Enum.PartType.Ball), FIREFLY, 8)
	end
end

local function log(d, base: CFrame, rng: Random)
	local l = rng:NextNumber(6, 12)
	deco(d.Both, "Log", V(l, 1.6, 1.6), base * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0) * CF(0, 0.6, 0), BARK, M.Wood, Enum.PartType.Cylinder)
end

local function stump(d, base: CFrame)
	deco(d.Both, "Stump", V(1.6, 2.2, 2.2), base * CF(0, 0.6, 0) * UPRIGHT, BARK, M.Wood, Enum.PartType.Cylinder)
end

-- Ruins: broken square pillars (some fallen) and a low wall with a stepped top, solid stone.
local function ruin(d, base: CFrame, rng: Random)
	local turn = base * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
	for k = 0, rng:NextInteger(2, 4) do
		local hgt = rng:NextNumber(5, 15)
		local at = turn * CF(k * 7 - 10, 0, 0)
		local p = if rng:NextNumber() < 0.25
			then deco(d.Both, "Pillar", V(3, 3, hgt), at * CF(0, 1.5, hgt / 2) * CFrame.Angles(0, 0, rng:NextNumber(-0.2, 0.2)), LIMESTONE, M.Limestone)
			else deco(d.Both, "Pillar", V(3, hgt, 3), at * CF(0, hgt / 2 - 0.5, 0), LIMESTONE, M.Limestone)
		p.CanCollide = true
	end
	for k = 0, 3 do
		local w = deco(d.Both, "Wall", V(4, 4 - k * 0.8, 1.6), turn * CF(k * 4 - 6, (4 - k * 0.8) / 2 - 0.3, 6), STONE, M.Cobblestone)
		w.CanCollide = true
	end
end

-- M24c island trees: trunks and rocks in both worlds, leaves a Day and a darker Night copy.
local function meshTree(d, kind: string, base: CFrame, scale: number, bark: Color3, leaf: Color3)
	mesh(d.Both, kind .. "_Trunk", kind .. "_Base", base, scale, bark, if kind == "Birch" then M.SmoothPlastic else M.Wood)
	mesh(d.Day, kind .. "_Leaves", kind .. "_Base", base, scale, leaf, M.SmoothPlastic)
	mesh(d.Night, kind .. "_Leaves", kind .. "_Base", base, scale, night(leaf), M.SmoothPlastic)
end
local function meshBush(d, base: CFrame, scale: number, leaf: Color3, firefly: boolean?)
	mesh(d.Day, "Bush_Leaves", nil, base, scale, leaf, M.SmoothPlastic, 0.15)
	mesh(d.Night, "Bush_Leaves", nil, base, scale, night(leaf), M.SmoothPlastic, 0.15)
	if firefly then
		glow(deco(d.Night, "Firefly", V(0.3, 0.3, 0.3), base * CF(scale * 1.5, scale * 3, 0), FIREFLY, M.Neon, Enum.PartType.Ball), FIREFLY, 8)
	end
end
local function meshRock(d, base: CFrame, rng: Random)
	mesh(d.Both, "Rock" .. rng:NextInteger(1, 3), nil, base, rng:NextNumber(0.5, 1.6), STONE:Lerp(Color3.fromHex("6E6A64"), rng:NextNumber()), M.Rock, 0.3)
end

-- M42: Level 6's snow. An ice crystal cluster is Glass by day and the same shapes glowing at night.
local ICE = Color3.fromHex("BFEFFF")
local SNOWPINE = Color3.fromHex("DDE8EC")
local function iceCluster(d, base: CFrame, rng: Random)
	local h, shape = rng:NextNumber(4, 9), rng:NextInteger(1, 1e6)
	crystals(d.Day, base, h, ICE, false, Random.new(shape))
	crystals(d.Night, base, h, CYAN, true, Random.new(shape))
end

local function islandDecor(name: string, O: Vector3, seed: number, frost: boolean?)
	local f = levels:FindFirstChild(name)
	if not f then
		return
	end
	local d = freshModels(f)
	local rng = Random.new(seed)
	lightsLeft = MAX_LIGHTS
	local down = RaycastParams.new()
	down.FilterType = Enum.RaycastFilterType.Include
	down.FilterDescendantsInstances = { workspace.Terrain }
	down.IgnoreWater = true
	local near = OverlapParams.new()
	near.FilterType = Enum.RaycastFilterType.Include
	near.FilterDescendantsInstances = { f }
	local taken = {} -- decor is CanQuery false, so the box query only sees level parts
	local function free(at: Vector3, r: number): boolean
		for _, t in taken do
			if (Vector2.new(at.X, at.Z) - t[1]).Magnitude < r + t[2] then
				return false
			end
		end
		if #workspace:GetPartBoundsInBox(CF(at + V(0, 10, 0)), V(2 * r, 20, 2 * r), near) > 0 then
			return false
		end
		table.insert(taken, { Vector2.new(at.X, at.Z), r * 0.5 })
		return true
	end
	local function count(): number
		local n = 0
		for _, p in f:GetDescendants() do
			if p:IsA("BasePart") then
				n += 1
			end
		end
		return n
	end
	-- Ruins first (site C's edges), so plants keep clear of them. None on the snow (M42).
	for _, at in (if frost then {} else { V(186, 0, -204), V(204, 0, -238), V(352, 0, -200), V(344, 0, -242), V(178, 0, -150) }) do
		local hit = workspace:Raycast(O + at + V(0, 60, 0), V(0, -120, 0), down)
		if hit and free(hit.Position, 14) then
			ruin(d, CF(hit.Position), rng)
		end
	end
	local plants, budget = 0, 1350 - count()
	for n = 1, 1500 do
		if budget < 20 then
			break
		end
		local hit = workspace:Raycast(O + V(rng:NextNumber(-30, 430), 100, rng:NextNumber(-270, 270)), V(0, -200, 0), down)
		local m = hit and hit.Material
		local base = hit and CF(hit.Position) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
		local roll = rng:NextNumber()
		local before = budget
		if frost and m == M.Snow and free(hit.Position, 10) then
			if roll < 0.65 then
				if NATURE then
					meshTree(d, "Pine", base, rng:NextNumber(0.6, 1.1), BARK, SNOWPINE)
					budget -= 3
				else
					pine(d, base, rng:NextNumber(16, 26))
					budget -= 9
				end
			else
				iceCluster(d, base, rng)
				budget -= 6
			end
		elseif frost and m == M.Glacier and free(hit.Position, 7) then
			iceCluster(d, base, rng)
			budget -= 6
		elseif frost and m == M.Rock and roll < 0.4 and NATURE and free(hit.Position, 7) then
			meshRock(d, base, rng)
			budget -= 1
		elseif m == M.Grass and free(hit.Position, 12) then
			if roll < 0.4 then
				local leaf = if rng:NextNumber() < 0.15 then AUTUMN[rng:NextInteger(1, 2)] else GREENS[rng:NextInteger(1, 3)]
				if NATURE then
					meshTree(d, "Oak", base, rng:NextNumber(0.65, 1.1), BARK, leaf)
					budget -= 3
				else
					oak(d, base, rng:NextNumber(14, 24), leaf)
					budget -= 14
				end
			elseif roll < 0.55 then
				if NATURE then
					meshTree(d, "Birch", base, rng:NextNumber(0.6, 0.9), BIRCH, Color3.fromHex("8FB04A"))
					budget -= 3
				else
					birch(d, base, rng:NextNumber(12, 18))
					budget -= 7
				end
			elseif NATURE then
				meshBush(d, base, rng:NextNumber(1, 2), GREENS[rng:NextInteger(1, 3)], n % 5 == 0)
				budget -= 2
			else
				shrub(d, base, rng:NextNumber(3, 6), GREENS[rng:NextInteger(1, 3)], n % 5 == 0)
				budget -= 6
			end
		elseif m == M.LeafyGrass and free(hit.Position, 10) then
			if roll < 0.6 then
				if NATURE then
					meshTree(d, "Pine", base, rng:NextNumber(0.65, 1.15), BARK, PINE)
					budget -= 3
				else
					pine(d, base, rng:NextNumber(16, 28))
					budget -= 9
				end
			elseif NATURE then
				meshBush(d, base, rng:NextNumber(1, 1.8), PINE, n % 5 == 0)
				budget -= 2
			else
				shrub(d, base, rng:NextNumber(3, 5), PINE, n % 5 == 0)
				budget -= 6
			end
		elseif m == M.Ground and free(hit.Position, 7) then
			if roll < 0.35 then
				log(d, base, rng)
			elseif roll < 0.6 or not NATURE then
				stump(d, base)
			else
				meshRock(d, base, rng)
			end
			budget -= 1
		elseif (m == M.Sand or m == M.Sandstone) and roll < 0.5 and free(hit.Position, 7) then
			if NATURE then
				if roll < 0.25 then
					meshBush(d, base, rng:NextNumber(0.8, 1.2), OLIVE)
					budget -= 2
				else
					meshRock(d, base, rng)
					budget -= 1
				end
			else
				shrub(d, base, rng:NextNumber(2, 3.5), OLIVE, false)
				budget -= 6
			end
		end
		if budget < before then
			plants += 1
		end
	end
	print(string.format("[BuildDecor] %s: %d plants and props, %d parts", name, plants, count()))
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
	-- Brass pillars under every floor (Both).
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
	table.insert(built, f)
end

-- Materials first: the tower's pillars look for its Marble floors.
local materialCount = {}
for _, f in levels:GetChildren() do
	if MATERIALS[f.Name] then
		materialCount[f] = applyMaterials(f)
	end
end
-- M25: an ocean of Terrain water under every level (owner: "when we fall down the down view is
-- also bad"). Its top (y -70) is below every KillY (-40 to -52), so a fall respawns you before
-- you reach it; the hazard sheets at y -10.5 are invisible now. Filling again changes nothing.
local terrain = workspace.Terrain
terrain:FillBlock(CF(2200, -82, 0), V(6000, 24, 2400), Enum.Material.Water)
terrain.WaterColor = Color3.fromHex("1E5A6E")
terrain.WaterTransparency = 0.3
terrain.WaterReflectance = 0.6
terrain.WaterWaveSize = 0.3
terrain.WaterWaveSpeed = 8

level1()
level2()
level3()
level4()
islandDecor("Level5", V(2400, 0, 0), 5)
islandDecor("Level6", V(3000, 0, 0), 6, true)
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
