-- M21Check: NOT a game script. Press Play, then paste the whole file into Studio's Command Bar
-- (it runs on the client) and press Enter. It runs the milestone M21 checks from PLAN.md
-- (2.15 two places) and prints four lines per level, Level1 to Level7: every part in a world,
-- no twins, each place's materials, checkpoint pads are switch spots. About 2 seconds. It
-- switches once (stand where you can switch, a checkpoint pad): WorldClient hides the other
-- world's parts with CanCollide false, so a part's built CanCollide is read while you are in
-- its world. Then run M5Check to M9Check, M15Check, M17Check and M18Check (the rest of M21).
-- Since M29 Play starts in the lobby, where switching is refused: start a run first (the Solo
-- pad, or ReplicatedStorage.Remotes.TestGoToLevel:FireServer(1)).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Shared = require(ReplicatedStorage.Shared)
local player = Players.LocalPlayer
local levels = workspace.Levels

local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M21Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end
local function names(list: { string }): string
	return if #list == 0 then "" else ": " .. table.concat(list, ", ", 1, math.min(#list, 8))
end

-- PLAN.md 2.15. Parts that stay Both; parts that keep their own look; each place's materials.
local BOTH_TAGS = { "Checkpoint", "Pedestal", "Exit", "Zone", "Lantern" } -- the server finds the lantern by its tag
local LOOK_TAGS = { "Plate", "Mover", "Hazard", "Sweeper", "PortalWall", "Cube", "LaserEmitter", "LaserReceiver", "StarShard", "FlipClock" }
local MATERIALS = {
	Day = { Grass = true, WoodPlanks = true, Wood = true, Brick = true, Sandstone = true, Cobblestone = true, Fabric = true },
	Night = { Slate = true, Basalt = true, Granite = true, Glacier = true, Ice = true, Glass = true, Marble = true },
}

-- Does inst, or a parent of it inside folder, carry one of these tags? (Tags on Models count, 2.1.)
local function tagUp(inst: Instance, folder: Instance, tags: { string }): boolean
	local current: Instance? = inst
	while current and current ~= folder do
		for _, tag in tags do
			if CollectionService:HasTag(current, tag) then
				return true
			end
		end
		current = current.Parent
	end
	return false
end

-- Built CanCollide of every level part, read in each world (see the header).
local worldOf: { [BasePart]: string } = {}
local solid: { [BasePart]: boolean } = {}
for _, inst in levels:GetDescendants() do
	if inst:IsA("BasePart") then
		worldOf[inst] = Shared.partWorld(inst)
	end
end
local function snapshot()
	local world = player:GetAttribute("World")
	for part, partWorld in worldOf do
		if partWorld == "Both" or partWorld == world then
			solid[part] = part.CanCollide
		end
	end
end
snapshot()
local startWorld = player:GetAttribute("World")
player:SetAttribute("TestSwitch", (player:GetAttribute("TestSwitch") or 0) + 1)
task.wait(1.2)
if player:GetAttribute("World") == startWorld then
	report("one switch to read the other world", false, "refused in " .. tostring(startWorld) .. " (stand on a checkpoint pad)")
	print(string.format("[M21Check] done: %d failed", failed))
	return
end
snapshot()
local function isSolid(part: BasePart): boolean
	return if solid[part] == nil then part.CanCollide else solid[part]
end

local function cell(part: BasePart, dx: number, dy: number, dz: number): string
	local p = part.Position
	local shape = if part:IsA("Part") then part.Shape.Name else part.ClassName
	return string.format("%s %d %d %d", shape, math.floor(p.X * 10) + dx, math.floor(p.Y * 10) + dy, math.floor(p.Z * 10) + dz)
end
local function near(a: Vector3, b: Vector3): boolean
	local d = a - b
	return math.max(math.abs(d.X), math.abs(d.Y), math.abs(d.Z)) <= 0.1
end

for n = 1, 7 do
	local folder = levels:FindFirstChild("Level" .. n)
	local name = "Level" .. n
	if not folder then
		report(name .. " folder", false, "missing (run BuildLevels)")
		continue
	end
	local loose, wrongLook, twins, padProblems = {}, {}, {}, {}
	local dayParts, nightCells = {}, {}
	local all, ground = {}, { Day = {}, Night = {} } -- solid parts; ground of each world (Both counts in both)
	for _, part in folder:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		local world = worldOf[part] or Shared.partWorld(part)
		local hard = isSolid(part)
		if hard then
			table.insert(all, part)
			if world ~= "Night" then
				table.insert(ground.Day, part)
			end
			if world ~= "Day" then
				table.insert(ground.Night, part)
			end
		end
		if world == "Both" then
			local allowed = tagUp(part, folder, BOTH_TAGS)
				or part:FindFirstAncestor("Lantern") ~= nil
				or part:FindFirstAncestor("L5_Lantern") ~= nil
				or (part.Transparency == 1 and not hard)
			if not allowed then
				table.insert(loose, part.Name)
			end
			continue
		end
		if world == "Day" then
			table.insert(dayParts, part)
		else
			local key = cell(part, 0, 0, 0)
			nightCells[key] = nightCells[key] or {}
			table.insert(nightCells[key], part)
		end
		local model = part:FindFirstAncestorWhichIsA("Model")
		local decor = model ~= nil and string.find(model.Name, "^Decor_") ~= nil
		local glow = part.Material == Enum.Material.Neon and not hard
		if not (decor or glow or MATERIALS[world][part.Material.Name] or tagUp(part, folder, LOOK_TAGS)) then
			table.insert(wrongLook, string.format("%s (%s)", part.Name, part.Material.Name))
		end
	end

	-- Twins: same shape, Size and Position within 0.1. Night parts sit in 0.1-stud cells, so a
	-- twin of a Day part is in its cell or a neighbouring one.
	for _, day in dayParts do
		for dx = -1, 1 do
			for dy = -1, 1 do
				for dz = -1, 1 do
					for _, night in nightCells[cell(day, dx, dy, dz)] or {} do
						if near(day.Position, night.Position) and near(day.Size, night.Size) then
							table.insert(twins, day.Name .. " = " .. night.Name)
						end
					end
				end
			end
		end
	end

	-- Pads: ground of each world 0 to 6 studs below the pad centre, and the 2.3 box (root 3 above
	-- that ground top) clear of every solid part. A pad lying on a floor: centre 0.5 above it.
	local pads = 0
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = all
	for _, pad in CollectionService:GetTagged("Checkpoint") do
		if not pad:IsDescendantOf(folder) then
			continue
		end
		pads += 1
		for _, world in { "Day", "Night" } do
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = ground[world]
			local hit = workspace:Raycast(pad.Position + Vector3.new(0, 3, 0), Vector3.new(0, -9, 0), params)
			if not hit or hit.Position.Y > pad.Position.Y then
				table.insert(padProblems, pad.Name .. " no " .. world .. " ground")
				continue
			end
			local box = CFrame.new(pad.Position.X, hit.Position.Y + 3, pad.Position.Z) * pad.CFrame.Rotation
			local inside = workspace:GetPartBoundsInBox(box, Shared.C.BlockBoxSize, overlap)
			if #inside > 0 then
				table.insert(padProblems, string.format("%s on %s ground: box hits %s", pad.Name, world, inside[1].Name))
			end
		end
	end

	report(name .. " every part in a world", #loose == 0, #loose .. " Both parts outside the 2.15 list" .. names(loose))
	report(name .. " no twins", #twins == 0, #twins .. " twins" .. names(twins))
	report(name .. " materials", #wrongLook == 0, #wrongLook .. " parts outside their world's materials" .. names(wrongLook))
	report(name .. " pads are switch spots", pads > 0 and #padProblems == 0, pads .. " pads, " .. #padProblems .. " problems" .. names(padProblems))
end

print(string.format("[M21Check] done: %d failed", failed))
