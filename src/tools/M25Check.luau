-- M25Check (PLAN.md M25): paste into the Command Bar after BuildLevels, BuildDecor and SetupPlace
-- (edit mode or Play). Prints PASS or FAIL per line, then "done".
local failed = 0
local function report(name, ok, detail)
	if not ok then
		failed += 1
	end
	print(string.format("[M25Check] %s  %s  %s", if ok then "PASS" else "FAIL", name, detail))
end

local levels = workspace:WaitForChild("Levels")
local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared")).C

-- 1. No cartoon decor left: sunflower, mushroom and part-cloud pieces.
local old = 0
for _, inst in levels:GetDescendants() do
	if inst:IsA("BasePart") and table.find({ "Petal", "Face", "Bud", "Cap", "Gill", "Spot", "Cloud", "Fruit", "StarRiver" }, inst.Name) then
		old += 1
	end
end
report("decor", old == 0, string.format("%d sunflower, mushroom or cloud parts", old))

-- 2. Every hazard sheet at sea level is invisible.
local seen = {}
for _, part in game:GetService("CollectionService"):GetTagged("Hazard") do
	if part:IsA("BasePart") and part:IsDescendantOf(levels) and (string.find(part.Name, "Sea$") or part.Name == "Sunwater") then
		if part.Transparency < 1 then
			table.insert(seen, part.Name)
		end
	end
end
report("sea sheets", #seen == 0, "visible: " .. (if #seen == 0 then "none" else table.concat(seen, ", ")))

-- 3. Ocean water below every level, under its KillY.
local dry = {}
for _, folder in levels:GetChildren() do
	local index = folder:GetAttribute("LevelIndex")
	local killY = folder:GetAttribute("KillY")
	if typeof(index) == "number" and typeof(killY) == "number" then
		local x = (index - 1) * 600 + 150
		local region = Region3.new(Vector3.new(x - 2, -76, -2), Vector3.new(x + 2, -72, 2)):ExpandToGrid(4)
		local materials = workspace.Terrain:ReadVoxels(region, 4)
		if materials[1][1][1] ~= Enum.Material.Water or killY <= -70 then
			table.insert(dry, folder.Name)
		end
	end
end
report("ocean", #dry == 0, "no water at y -74 or KillY below it: " .. (if #dry == 0 then "none" else table.concat(dry, ", ")))

-- 4. Sky clouds and the moonlit Night preset.
report("clouds", workspace.Terrain:FindFirstChildOfClass("Clouds") ~= nil, "Terrain.Clouds")
local night = C.Lighting.Night.Lighting
report("night", night.Brightness >= 2, string.format("Night Brightness %.1f, OutdoorAmbient %s", night.Brightness, night.OutdoorAmbient:ToHex()))
print(string.format("[M25Check] done: %d failed", failed))
